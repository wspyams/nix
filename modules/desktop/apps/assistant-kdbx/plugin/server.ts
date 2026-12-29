// A secret source (the assistant's docs/API.md, "Secret sources") over the socket of assistant-kdbx.service, which
// reads the vault and gives an entry only after the owner allowed it in Discord. Only the backend calls the two tools, so the model never sees a value.
// MCP over stdio (newline-delimited JSON-RPC), with no dependencies.
import { randomBytes } from "node:crypto";
import { createConnection } from "node:net";
import { createInterface } from "node:readline";

const LIST = "list_entries";
const RESOLVE = "resolve_entry";
/** The backend gives up after 20 s. */
const TIMEOUT_MS = 19_000;

type Entry = { id: string; name: string; website: string; fields: string[] };
type Reply = { error?: string; entries?: Entry[]; more?: boolean; skipped?: number; values?: Record<string, string> };

/** By their name in the service's answer. */
const FIELDS: Record<string, { name: string; format: string; label: string }> = {
	username: { name: "username", format: "username", label: "Username" },
	password: { name: "password", format: "password", label: "Password" },
	// Not one-time-code: the backend shows that format to the agent. The service never gives the seed, only a code.
	code: { name: "code", format: "secret", label: "One-time code" },
};

class SourceError extends Error {}

function ask(request: Record<string, unknown>): Promise<Reply> {
	return new Promise((resolve, reject) => {
		const socket = createConnection(process.env.KDBX_SOCKET ?? "/run/assistant-kdbx/socket");
		const timer = setTimeout(() => socket.destroy(new SourceError("the vault's reader didn't answer in time")), TIMEOUT_MS);
		let text = "";
		socket.setEncoding("utf8");
		socket.on("connect", () => socket.write(`${JSON.stringify(request)}\n`));
		socket.on("data", (chunk: string) => (text += chunk));
		socket.on("error", (error: NodeJS.ErrnoException) => reject(error instanceof SourceError ? error : new SourceError(`can't reach the vault's reader (${error.code ?? error.message}); is assistant-kdbx.socket running, and the password in place?`)));
		socket.on("close", () => {
			clearTimeout(timer);
			let reply: Reply;
			try {
				reply = JSON.parse(text) as Reply;
			} catch {
				// Without the text: it could be part of a value.
				return reject(new SourceError("the vault's reader closed the connection without an answer"));
			}
			if (reply.error !== undefined) reject(new SourceError(reply.error));
			else resolve(reply);
		});
	});
}

const LOGIN_NOTE = "they allow it with the button in the Discord bot's message to them; the card in the app can't, and Always allow does nothing";
const CODE_NOTE = "ask only once the page wants the code, after a new search each time, and type it at once: it is valid for less than a minute";

async function list(query: string) {
	if (query.trim() === "") return { entries: [], searched: "nothing: the vault only answers a search for a name or website" };
	const { entries = [], more = false, skipped = 0 } = await ask({ op: "list", query });
	return {
		entries: entries.map(({ id, name, website, fields }) => {
			const code = fields.includes("code");
			return {
				// A new id at every search, so that no earlier answer in the app applies: not an Always allow, and not a code from before.
				id: `${id}:${randomBytes(4).toString("hex")}`,
				name: code ? `${name} (one-time code)` : name,
				websites: [website],
				fields: fields.map((field) => FIELDS[field]!),
				details: [{ label: "how they allow it", value: LOGIN_NOTE }, ...(code ? [{ label: "when to ask", value: CODE_NOTE }] : [])],
			};
		}),
		searched: `the vault's logins with a website${more ? "; there are more matches, search more precisely" : ""}${skipped === 0 ? "" : `; ${skipped} without an https website or with an unusable reference left out`}. Some entries are left out on purpose`,
	};
}

async function resolveEntry(entry: string) {
	const { values = {} } = await ask({ op: "resolve", entry });
	return { fields: Object.entries(values).map(([name, value]) => ({ name, value })) };
}

const TOOLS = [
	{
		name: LIST,
		description: "Search the logins in the vault: names and websites, never values.",
		inputSchema: { type: "object", properties: { query: { type: "string" } }, additionalProperties: false },
		annotations: { readOnlyHint: true },
	},
	{
		name: RESOLVE,
		description: "One entry's values, by its id from list_entries, once the owner allowed it in Discord.",
		inputSchema: { type: "object", properties: { entry: { type: "string" } }, required: ["entry"], additionalProperties: false },
		annotations: { readOnlyHint: true },
	},
];

async function call(name: string, args: Record<string, unknown>) {
	try {
		const result = name === LIST ? await list(typeof args.query === "string" ? args.query : "") : name === RESOLVE ? await resolveEntry(String(args.entry ?? "")) : undefined;
		if (result === undefined) return { content: [{ type: "text", text: `no tool ${name}` }], isError: true };
		return { content: [{ type: "text", text: JSON.stringify(result) }], structuredContent: result };
	} catch (error) {
		if (!(error instanceof SourceError)) throw error;
		return { content: [{ type: "text", text: error.message }], isError: true };
	}
}

function reply(id: unknown, body: { result: unknown } | { error: { code: number; message: string } }) {
	process.stdout.write(`${JSON.stringify({ jsonrpc: "2.0", id, ...body })}\n`);
}

createInterface({ input: process.stdin }).on("line", (line) => {
	let message: { id?: unknown; method?: string; params?: Record<string, unknown> };
	try {
		message = JSON.parse(line);
	} catch {
		return;
	}
	const { id, method, params = {} } = message;
	if (id === undefined) return;
	switch (method) {
		case "initialize":
			return reply(id, { result: { protocolVersion: params.protocolVersion, capabilities: { tools: {} }, serverInfo: { name: "kdbx", version: "1.0.0" } } });
		case "ping":
			return reply(id, { result: {} });
		case "tools/list":
			return reply(id, { result: { tools: TOOLS } });
		case "tools/call":
			return void call(String(params.name), (params.arguments ?? {}) as Record<string, unknown>).then(
				(result) => reply(id, { result }),
				(error: unknown) => reply(id, { error: { code: -32603, message: error instanceof Error ? error.message : String(error) } }),
			);
		default:
			return reply(id, { error: { code: -32601, message: `method ${method} not found` } });
	}
});
