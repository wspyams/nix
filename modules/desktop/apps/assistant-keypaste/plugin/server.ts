// A secret source (the assistant's docs/API.md, "Secret sources") over the socket of assistant-keypaste.service, which
// asks keypaste. Only the backend calls the two tools, so the model never sees a value.
// MCP over stdio (newline-delimited JSON-RPC), with no dependencies.
import { createConnection } from "node:net";
import { createInterface } from "node:readline";

const LIST = "list_entries";
const RESOLVE = "resolve_entry";
/** The backend gives up after 20 s and the service after 17. */
const TIMEOUT_MS = 19_000;

type Entry = { id: string; name: string; website: string; kind: "login" | "code" };
type Reply = { error?: string; entries?: Entry[]; skipped?: number; values?: Record<string, string> };

class SourceError extends Error {}

function ask(request: Record<string, unknown>): Promise<Reply> {
	return new Promise((resolve, reject) => {
		const socket = createConnection(process.env.KEYPASTE_SOCKET ?? "/run/assistant-keypaste/socket");
		const timer = setTimeout(() => socket.destroy(new SourceError("keypaste didn't answer in time")), TIMEOUT_MS);
		let text = "";
		socket.setEncoding("utf8");
		socket.on("connect", () => socket.write(`${JSON.stringify(request)}\n`));
		socket.on("data", (chunk: string) => (text += chunk));
		socket.on("error", (error: NodeJS.ErrnoException) => reject(error instanceof SourceError ? error : new SourceError(`can't reach keypaste's socket (${error.code ?? error.message}); is assistant-keypaste.socket running?`)));
		socket.on("close", () => {
			clearTimeout(timer);
			let reply: Reply;
			try {
				reply = JSON.parse(text) as Reply;
			} catch {
				// Without the text: it could be part of a value.
				return reject(new SourceError("keypaste's service closed the connection without an answer"));
			}
			if (reply.error !== undefined) reject(new SourceError(reply.error));
			else resolve(reply);
		});
	});
}

async function list(query: string) {
	const words = query.toLowerCase().split(/\s+/).filter((word) => word !== "");
	const { entries = [], skipped = 0 } = await ask({ op: "list" });
	return {
		entries: entries
			.map(({ id, name, website, kind }) =>
				kind === "login"
					? {
							id,
							name,
							websites: [website],
							fields: [
								{ name: "username", format: "username", label: "Username" },
								{ name: "password", format: "password", label: "Password" },
							],
						}
					: {
							id,
							name: `${name} (one-time code)`,
							websites: [website],
							// Not one-time-code: the backend shows that format to the agent. keypaste never gives the seed, only a code.
							fields: [{ name: "code", format: "secret", label: "One-time code" }],
							details: [{ label: "when to ask", value: "only once the page asks for the code, and type it at once: it is valid for less than a minute" }],
						},
			)
			.filter((entry) => words.every((word) => `${entry.name} ${entry.websites.join(" ")}`.toLowerCase().includes(word))),
		searched:
			entries.length === 0 && skipped === 0
				? "the one folder of the vault that keypaste shares, and keypaste shows nothing in it: it is empty, or not picked in keypaste under Agents › All agents › Can see"
				: `logins in the one folder of the vault that keypaste shares${skipped === 0 ? "" : `; ${skipped} without an https website left out`}`,
	};
}

async function resolveEntry(entry: string) {
	const { values = {} } = await ask({ op: "resolve", entry });
	return { fields: Object.entries(values).map(([name, value]) => ({ name: name === "totp" ? "code" : name, value })) };
}

const TOOLS = [
	{
		name: LIST,
		description: "List the logins keypaste shares: names and websites, never values.",
		inputSchema: { type: "object", properties: { query: { type: "string" } }, additionalProperties: false },
		annotations: { readOnlyHint: true },
	},
	{
		name: RESOLVE,
		description: "One entry's values, by its id from list_entries, once allowed in keypaste.",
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
			return reply(id, { result: { protocolVersion: params.protocolVersion, capabilities: { tools: {} }, serverInfo: { name: "keypaste", version: "1.0.0" } } });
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
