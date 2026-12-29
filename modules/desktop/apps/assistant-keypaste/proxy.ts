// The only way from the assistant to keypaste. Runs as the desktop user behind a socket that systemd opens, and starts
// `keypaste mcp`, whose other tools run commands and change the vault. A caller can list the logins in one folder and ask
// for one of them by id, nothing else: it cannot choose the fields or the words on keypaste's card.
//
// One request per connection, a line of JSON each way:
//   {"op":"list"}                 → {"entries":[{id, name, website, kind}], "skipped": number}
//   {"op":"resolve","entry":id}   → {"values":{field: value}}
// or {"error": text}.
import { type ChildProcess, spawn } from "node:child_process";
import { createServer, type Socket } from "node:net";
import { createInterface } from "node:readline";

type Kind = "login" | "code";
type Entry = { id: string; name: string; website: string; kind: Kind };
type Listing = { at: number; entries: Entry[]; skipped: number; fields: Map<string, string[]> };
type ToolResult = { isError?: boolean; content?: { type: string; text?: string }[] };
type Pending = { resolve: (result: ToolResult) => void; reject: (error: Error) => void };

const [keypaste, folder] = process.argv.slice(2);
if (keypaste === undefined || folder === undefined) throw new Error("usage: proxy.ts <keypaste> <folder>");

/** Below the assistant's own limit of 20 s, so that its card says why. keypaste's card closes with the request. */
const ANSWER_MS = 17_000;
const LISTING_MS = 30_000;
const MAX_PAGES = 40;
const MAX_REQUEST = 1024;
/** Cards in one window. keypaste itself only holds back a field that was denied a minute ago. */
const WINDOW_MS = 5 * 60_000;
const MAX_CARDS = 6;
const DENIED_MS = 60_000;
/** Longer than the window, or a restart would forget it. The next start also sees another vault chosen in keypaste. */
const IDLE_MS = 10 * 60_000;
const REASON = "For a login in the assistant's browser. Allow this only if you tapped Allow for this same item in the assistant's app a moment ago.";

const ITEM = /^k2_[0-9a-f]{16}$/;
const ENTRY = /^(k2_[0-9a-f]{16})(:code)?$/;

class Refused extends Error {}

class Bridge {
	readonly #child: ChildProcess;
	readonly #pending = new Map<number, Pending>();
	readonly #ready: Promise<unknown>;
	#next = 1;
	ended = false;

	constructor() {
		// No --client-label: without a name keypaste asks for every value, offers no Always allow and runs no command.
		this.#child = spawn(keypaste!, ["mcp", "--expose", `${folder}/*`], { stdio: ["pipe", "pipe", "inherit"] });
		this.#child.on("error", (error) => this.#end(error.message));
		this.#child.on("exit", (code) => this.#end(`it exited with ${code}`));
		this.#child.stdin!.on("error", () => {});
		createInterface({ input: this.#child.stdout! }).on("line", (line) => this.#receive(line));
		this.#ready = this.#request("initialize", { protocolVersion: "2025-06-18", capabilities: {}, clientInfo: { name: "Assistant", version: "1" } }).then(() =>
			this.#send({ method: "notifications/initialized" }),
		);
		this.#ready.catch(() => {});
	}

	async call(tool: "find" | "ask", args: Record<string, unknown>, signal: AbortSignal): Promise<ToolResult> {
		signal.throwIfAborted();
		await Promise.race([this.#ready, new Promise((_, reject) => signal.addEventListener("abort", () => reject(signal.reason), { once: true }))]);
		return this.#request("tools/call", { name: tool, arguments: args }, signal);
	}

	#request(method: string, params: unknown, signal?: AbortSignal): Promise<ToolResult> {
		if (this.ended) return Promise.reject(new Refused("keypaste's bridge stopped"));
		const id = this.#next++;
		return new Promise<ToolResult>((resolve, reject) => {
			const abort = () => {
				this.#pending.delete(id);
				this.#send({ method: "notifications/cancelled", params: { requestId: id } });
				reject(signal!.reason);
			};
			const settle = () => signal?.removeEventListener("abort", abort);
			this.#pending.set(id, {
				resolve: (result) => (settle(), resolve(result)),
				reject: (error) => (settle(), reject(error)),
			});
			signal?.addEventListener("abort", abort, { once: true });
			this.#send({ id, method, params });
		});
	}

	#send(message: Record<string, unknown>) {
		this.#child.stdin!.write(`${JSON.stringify({ jsonrpc: "2.0", ...message })}\n`);
	}

	#receive(line: string) {
		let message: { id?: unknown; method?: string; result?: ToolResult; error?: { message?: string } };
		try {
			message = JSON.parse(line);
		} catch {
			return;
		}
		if (message.method !== undefined) {
			if (message.id !== undefined) this.#send({ id: message.id, ...(message.method === "ping" ? { result: {} } : { error: { code: -32601, message: "not supported" } }) });
			return;
		}
		const pending = this.#pending.get(message.id as number);
		if (pending === undefined) return;
		this.#pending.delete(message.id as number);
		if (message.result === undefined) pending.reject(new Refused(`keypaste: ${message.error?.message ?? "no answer"}`));
		else pending.resolve(message.result);
	}

	#end(why: string) {
		this.ended = true;
		for (const { reject } of this.#pending.values()) reject(new Refused(`keypaste's bridge stopped: ${why}`));
		this.#pending.clear();
	}
}

let bridge: Bridge | undefined;
let listing: Listing | undefined;
let resolving = false;
let cards: number[] = [];
let deniedAt = -Infinity;

/** One bridge for every caller: keypaste counts what it denied per connection. */
function connected(): Bridge {
	if (bridge === undefined || bridge.ended) bridge = new Bridge();
	return bridge;
}

const textOf = (result: ToolResult) => (result.content ?? []).flatMap((block) => (block.type === "text" ? [block.text ?? ""] : [])).join("\n");

/** The JSON of an answer, or undefined for one that is a sentence. */
function documentOf(result: ToolResult): Record<string, unknown> | undefined {
	try {
		const value: unknown = JSON.parse(textOf(result));
		return typeof value === "object" && value !== null ? (value as Record<string, unknown>) : undefined;
	} catch {
		return undefined;
	}
}

const said = (result: ToolResult) => new Refused(`keypaste: ${textOf(result).slice(0, 400)}`);

async function list(signal: AbortSignal): Promise<Listing> {
	if (listing !== undefined && Date.now() - listing.at < LISTING_MS) return listing;
	const found: Listing = { at: Date.now(), entries: [], skipped: 0, fields: new Map() };
	let after: string | undefined;
	for (let page = 0; ; page++) {
		if (page === MAX_PAGES) throw new Refused(`the folder ${folder} has too many items`);
		// The folder's name matches every item in it. Only a search says an item's website.
		const result = await connected().call("find", { text: folder, ...(after === undefined ? {} : { after }) }, signal);
		if (result.isError === true) throw said(result);
		const answer = documentOf(result);
		if (answer === undefined) break;
		for (const item of (Array.isArray(answer.items) ? answer.items : []) as Record<string, unknown>[]) {
			const { id, name, site } = item;
			if (typeof id !== "string" || !ITEM.test(id) || typeof name !== "string" || !name.startsWith(`${folder}/`) || found.fields.has(id)) continue;
			const fields = (Array.isArray(item.fields) ? item.fields : []).filter((field) => ["username", "password", "totp"].includes(field as string)) as string[];
			// Without a website the assistant could name any, and type the password there.
			if (typeof site !== "string" || !site.startsWith("https://")) {
				found.skipped++;
				continue;
			}
			found.fields.set(id, fields);
			const title = name.slice(folder!.length + 1);
			if (fields.includes("password")) found.entries.push({ id, name: title, website: site, kind: "login" });
			if (fields.includes("totp")) found.entries.push({ id: `${id}:code`, name: title, website: site, kind: "code" });
		}
		if (typeof answer.after !== "string") break;
		after = answer.after;
	}
	listing = found;
	return found;
}

async function resolve(entry: unknown, signal: AbortSignal): Promise<Record<string, string>> {
	const match = typeof entry === "string" ? ENTRY.exec(entry) : null;
	if (match === null) throw new Refused("that isn't an entry id");
	if (resolving) throw new Refused("another request is waiting in keypaste. If you didn't expect one, deny it there");
	resolving = true;
	try {
		const known = await list(signal);
		if (!known.entries.some((each) => each.id === entry)) throw new Refused(`no such login in the folder ${folder}; list them again`);
		const now = Date.now();
		if (now - deniedAt < DENIED_MS) throw new Refused("a request was denied in keypaste a moment ago; wait a minute");
		cards = cards.filter((at) => now - at < WINDOW_MS);
		if (cards.length >= MAX_CARDS) throw new Refused("too many requests in the last five minutes; wait a little");
		cards.push(now);
		const item = match[1]!;
		const fields = match[2] === undefined ? known.fields.get(item)!.filter((field) => field !== "totp") : ["totp"];
		const result = await connected().call("ask", { ids: fields.map((field) => `${item}#${field}`), reason: REASON }, signal);
		if (result.isError === true) throw said(result);
		const answer = documentOf(result);
		if (answer?.status !== "allowed") {
			// A denial is a sentence and not an error.
			deniedAt = Date.now();
			throw new Refused("denied in keypaste");
		}
		const given = answer.values as Record<string, unknown>;
		const values = Object.fromEntries(fields.flatMap((field) => (typeof given[field] === "string" ? [[field, given[field]]] : [])));
		if (Object.keys(values).length !== fields.length) throw new Refused("keypaste answered without every field");
		return values;
	} finally {
		resolving = false;
	}
}

async function answer(line: string, signal: AbortSignal): Promise<unknown> {
	try {
		const request = JSON.parse(line) as { op?: unknown; entry?: unknown } | null;
		if (request?.op === "list") {
			const { entries, skipped } = await list(signal);
			return { entries, skipped };
		}
		if (request?.op === "resolve") return { values: await resolve(request.entry, signal) };
		return { error: "unknown request" };
	} catch (error) {
		if (error instanceof Refused) return { error: error.message };
		if (error instanceof SyntaxError) return { error: "unknown request" };
		console.error(error);
		return { error: "the request failed; see the journal of assistant-keypaste" };
	}
}

let idle: NodeJS.Timeout;
function rest() {
	clearTimeout(idle);
	idle = setTimeout(() => process.exit(0), IDLE_MS);
}

function serve(socket: Socket) {
	rest();
	const ended = new AbortController();
	const timer = setTimeout(() => ended.abort(new Refused(`nobody answered in keypaste within ${ANSWER_MS / 1000} seconds, so its card was closed`)), ANSWER_MS);
	socket.on("error", () => {});
	socket.on("close", () => {
		clearTimeout(timer);
		ended.abort(new Refused("the caller left"));
	});
	let text = "";
	const read = (chunk: string) => {
		text += chunk;
		const end = text.indexOf("\n");
		if (end < 0 && text.length <= MAX_REQUEST) return;
		socket.off("data", read);
		if (end < 0 || end > MAX_REQUEST) return void socket.destroy();
		void answer(text.slice(0, end), ended.signal).then((reply) => socket.end(`${JSON.stringify(reply)}\n`));
	};
	socket.setEncoding("utf8").on("data", read);
	// One that never sends its request.
	setTimeout(() => text.includes("\n") || socket.destroy(), 5000).unref();
}

if (process.env.LISTEN_FDS !== "1") throw new Error("systemd starts this with its socket");
const server = createServer(serve);
server.maxConnections = 8;
server.listen({ fd: 3 });
rest();
