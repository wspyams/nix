// The only way to the vault. Runs as a user of its own with the vault's password, behind two sockets that systemd opens:
//
// - "assistant", for the assistant's user, everything it runs included:
//     {"op":"list","query":text}      → {"entries":[Entry], "more": boolean, "skipped": number}
//     {"op":"resolve","entry":id}     → {"values":{field: value}}, once, and only after an "allow"
// - "bot", for the Discord bot, which knows what the owner pressed:
//     {"op":"describe","entry":id}    → {"entry":Entry} or {"entry":null}
//     {"op":"allow","entry":Entry}    → {}, if the vault still says the same
//     {"op":"withdraw","entry":Entry} → {}
//
// One request per connection, a line of JSON each way; or {"error": text}.
import { spawn } from "node:child_process";
import { createHmac } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { createServer, type Server, type Socket } from "node:net";
import { join } from "node:path";
import { setTimeout as sleep } from "node:timers/promises";

type Field = "username" | "password" | "code";
type Entry = { id: string; name: string; website: string; fields: Field[] };
type Login = { entry: Entry; values: () => Promise<Record<string, string>> };
type Raw = { uuid: string; group: string[]; binned: boolean; tags: string; strings: Map<string, string> };
type Request = Record<string, unknown>;

const [cli, dir] = process.argv.slice(2);
const credentials = process.env.CREDENTIALS_DIRECTORY;
if (cli === undefined || dir === undefined || credentials === undefined) throw new Error("usage, with $CREDENTIALS_DIRECTORY: reader.ts <keepassxc-cli> <directory>");
const DATABASE = join(dir, "vault.kdbx");
const KEY_FILE = join(dir, "vault.keyx");
const PASSWORD = join(credentials, "vault-password");

/** An entry with this tag, or with a passkey, is never offered. */
const EXCLUDED_TAG = "no-assistant";
/** The assistant gives up after 20 s; waiting for a fresh code takes some of it. */
const CLI_MS = 9_000;
/** A code this close to its end would be old before it is typed. */
const CODE_MARGIN_MS = 10_000;
/** From the owner's press until the assistant's backend has asked. */
const ALLOWED_MS = 60_000;
/** The names in the vault are private too: a search needs a word and shows a few. */
const MIN_QUERY = 3;
const MAX_FOUND = 10;
const WINDOW_MS = 5 * 60_000;
const MAX_SEARCHES = 30;
const MAX_NAME = 80;
const MAX_REQUEST = 8192;
/** Longer than the window, or a restart would forget it. */
const IDLE_MS = 10 * 60_000;

class Refused extends Error {}

let last: Promise<unknown> = Promise.resolve();
/** One after the other: each needs the memory that the database's key derivation asks for. */
function exported(): Promise<string> {
	const next = last.then(run);
	last = next.catch(() => {});
	return next;
}

function run(): Promise<string> {
	if (!existsSync(DATABASE)) throw new Refused("the reader has no copy of the vault; see assistant-kdbx-copy.service");
	const key = existsSync(KEY_FILE) ? ["-k", KEY_FILE] : [];
	return new Promise((resolve, reject) => {
		const child = spawn(cli!, ["export", ...key, "-f", "xml", "--", DATABASE], { env: { HOME: "/nonexistent", LC_ALL: "C.UTF-8" }, stdio: ["pipe", "pipe", "pipe"] });
		const timer = setTimeout(() => child.kill("SIGKILL"), CLI_MS);
		const out: Buffer[] = [];
		let err = "";
		child.stdout.on("data", (chunk: Buffer) => out.push(chunk));
		child.stderr.setEncoding("utf8").on("data", (chunk: string) => (err += chunk));
		child.stdin.on("error", () => {});
		child.on("error", (error) => (clearTimeout(timer), reject(error)));
		child.on("close", (code, signal) => {
			clearTimeout(timer);
			if (code === 0) return resolve(Buffer.concat(out).toString("utf8"));
			if (signal !== null) return reject(new Refused(`the vault took longer than ${CLI_MS / 1000} seconds to open`));
			const why = err.split("\n").filter((line) => line.trim() !== "" && !line.startsWith("Enter password")).join(" ");
			reject(new Refused(`keepassxc-cli: ${why.slice(0, 400) || `it exited with ${code}`}`));
		});
		child.stdin.end(`${readFileSync(PASSWORD, "utf8").replace(/\n$/, "")}\n`);
	});
}

const ENTITIES: Record<string, string> = { amp: "&", lt: "<", gt: ">", quot: '"', apos: "'" };
const decode = (text: string) => text.replace(/&(?:#x([0-9a-f]+)|#(\d+)|(\w+));/gi, (all, hex, dec, name) => (name !== undefined ? (ENTITIES[name] ?? all) : String.fromCodePoint(hex !== undefined ? parseInt(hex, 16) : Number(dec))));

/** The current entries in KeePassXC's XML, without their history. It writes no comments and no CDATA. */
function entriesOf(xml: string): Raw[] {
	const found: Raw[] = [];
	const path: string[] = [];
	const groups: { name: string; uuid: string }[] = [];
	let bin = "";
	let entry: Raw | undefined;
	let key = "";
	let history = 0;
	for (const [, close, tag, attributes, text] of xml.matchAll(/<(\/?)([A-Za-z]\w*)([^<>]*)>([^<]*)/g)) {
		if (close === "/") {
			path.pop();
			if (tag === "History") history--;
			else if (tag === "Group") groups.pop();
			else if (tag === "Entry" && history === 0) entry = undefined;
			continue;
		}
		const parent = path.at(-1);
		const empty = attributes!.endsWith("/");
		const value = empty ? "" : decode(text!);
		if (!empty) path.push(tag!);
		else if (["History", "Group", "Entry"].includes(tag!)) continue;
		if (tag === "History") history++;
		if (history > 0) continue;
		if (tag === "Group") groups.push({ name: "", uuid: "" });
		else if (tag === "Entry") found.push((entry = { uuid: "", group: groups.slice(1).map((group) => group.name), binned: groups.some((group) => group.uuid === bin && bin !== ""), tags: "", strings: new Map() }));
		else if (parent === "Meta" && tag === "RecycleBinUUID") bin = value;
		else if (parent === "Group" && tag === "Name") groups.at(-1)!.name = value;
		else if (parent === "Group" && tag === "UUID") groups.at(-1)!.uuid = value;
		else if (entry === undefined) continue;
		else if (parent === "Entry" && tag === "UUID") entry.uuid = Buffer.from(value, "base64").toString("hex");
		else if (parent === "Entry" && tag === "Tags") entry.tags = value;
		else if (parent === "String" && tag === "Key") key = value;
		else if (parent === "String" && tag === "Value") entry.strings.set(key, value);
	}
	return found;
}

/** The host of an https address, or of one without a scheme. Without one the assistant could name any and type the password there. */
function hostOf(url: string): string | undefined {
	const text = url.trim();
	const address = /^https:\/\//i.test(text) ? text : /^[a-z0-9-]+(\.[a-z0-9-]+)+(:\d+)?(\/|$)/i.test(text) ? `https://${text}` : "";
	return URL.canParse(address) ? new URL(address).hostname || undefined : undefined;
}

/** What the owner did not leave out. */
const offered = ({ uuid, binned, tags, strings }: Raw) =>
	/^[0-9a-f]{32}$/.test(uuid) && !binned && !tags.split(/[;,]/).some((tag) => tag.trim().toLowerCase() === EXCLUDED_TAG) && ![...strings.keys()].some((key) => /passkey/i.test(key));

function loginsOf(xml: string): { logins: Login[]; skipped: number } {
	const all = entriesOf(xml).filter(offered);
	/** A value, following KeePassXC's reference to another entry; undefined where that leads to one that is left out. */
	const valueOf = (raw: Raw, field: "UserName" | "Password", depth = 0): string | undefined => {
		const value = raw.strings.get(field) ?? "";
		if (!/\{REF:/i.test(value)) return value;
		const reference = /^\{REF:([UP])@I:([0-9A-F]{32})\}$/i.exec(value);
		const target = reference === null || depth > 5 ? undefined : all.find((each) => each.uuid === reference[2]!.toLowerCase());
		return target && valueOf(target, reference![1]!.toUpperCase() === "U" ? "UserName" : "Password", depth + 1);
	};
	const logins: Login[] = [];
	let skipped = 0;
	for (const raw of all) {
		const website = hostOf(raw.strings.get("URL") ?? "");
		const title = [...raw.group, raw.strings.get("Title") ?? ""].join("/").replace(/\s+/g, " ").trim();
		const name = title.length > MAX_NAME ? `…${title.slice(1 - MAX_NAME).trim()}` : title;
		const username = valueOf(raw, "UserName");
		const password = valueOf(raw, "Password");
		if (website === undefined || name === "" || username === undefined || password === undefined) {
			skipped++;
			continue;
		}
		if (password !== "") logins.push({ entry: { id: `k_${raw.uuid}`, name, website, fields: [...(username === "" ? [] : ["username" as const]), "password"] }, values: async () => ({ ...(username === "" ? {} : { username }), password }) });
		const code = codeOf(raw.strings.get("otp") ?? "");
		if (code !== undefined) logins.push({ entry: { id: `k_${raw.uuid}_code`, name, website, fields: ["code"] }, values: async () => ({ code: await code() }) });
	}
	return { logins, skipped };
}

/** The one-time password of an otpauth address (RFC 6238), or undefined for one of another kind. */
function codeOf(otp: string): (() => Promise<string>) | undefined {
	if (!/^otpauth:\/\/totp\//i.test(otp) || !URL.canParse(otp)) return undefined;
	const settings = new URL(otp).searchParams;
	const secret = (settings.get("secret") ?? "").toUpperCase().replace(/[\s=-]/g, "");
	const algorithm = (settings.get("algorithm") ?? "SHA1").toLowerCase().replace("-", "");
	const digits = Number(settings.get("digits") ?? 6);
	const period = Number(settings.get("period") ?? 30) * 1000;
	if (!/^[A-Z2-7]+$/.test(secret) || !["sha1", "sha256", "sha512"].includes(algorithm) || !(digits >= 6 && digits <= 10) || !(period >= 1000) || settings.has("encoder")) return undefined;
	const bits = [...secret].map((char) => "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567".indexOf(char).toString(2).padStart(5, "0")).join("");
	const key = Buffer.from((bits.match(/.{8}/g) ?? []).map((byte) => parseInt(byte, 2)));
	return async () => {
		const left = period - (Date.now() % period);
		if (left < CODE_MARGIN_MS && period > CODE_MARGIN_MS) await sleep(left);
		const counter = Buffer.alloc(8);
		counter.writeBigUInt64BE(BigInt(Math.floor(Date.now() / period)));
		const mac = createHmac(algorithm, key).update(counter).digest();
		return String((mac.readUInt32BE(mac.at(-1)! & 15) & 0x7fffffff) % 10 ** digits).padStart(digits, "0");
	};
}

/** Without the ending that the plugin adds, or undefined. */
const idOf = (id: unknown) => (typeof id === "string" ? /^(k_[0-9a-f]{32}(?:_code)?)(?::[0-9a-f]{8})?$/.exec(id)?.[1] : undefined);
const same = (a: Entry, b: Entry) => a.id === b.id && a.name === b.name && a.website === b.website && a.fields.join() === b.fields.join();
const shown = ({ name, fields }: Entry) => `${fields.includes("code") ? "the current code" : "the login"} of ${JSON.stringify(name)}`;

async function find(id: string): Promise<Login | undefined> {
	return loginsOf(await exported()).logins.find(({ entry }) => entry.id === id);
}

let searches: number[] = [];

async function list({ query }: Request) {
	const words = (typeof query === "string" ? query : "").toLowerCase().split(/\s+/).filter((word) => word !== "");
	if (!words.some((word) => word.length >= MIN_QUERY)) throw new Refused(`search for a name or website with at least ${MIN_QUERY} letters; the whole list isn't shown`);
	const now = Date.now();
	searches = searches.filter((at) => now - at < WINDOW_MS);
	if (searches.length >= MAX_SEARCHES) throw new Refused("too many searches in the last five minutes; wait a little");
	searches.push(now);
	const { logins, skipped } = loginsOf(await exported());
	const found = logins.map(({ entry }) => entry).filter((entry) => words.every((word) => `${entry.name} ${entry.website}`.toLowerCase().includes(word)));
	return { entries: found.slice(0, MAX_FOUND), more: found.length > MAX_FOUND, skipped };
}

/** What the owner allowed and nobody has asked for yet, by id. */
const allowed = new Map<string, { entry: Entry; until: number }>();

async function resolve({ entry: given }: Request) {
	const id = idOf(given);
	const grant = id === undefined ? undefined : allowed.get(id);
	if (grant === undefined || Date.now() >= grant.until) throw new Refused("the owner allows this only with the button in the Discord bot's message to them, once per request. Search again and make a new request");
	// Once, whatever comes of it.
	allowed.delete(id!);
	const login = await find(id!);
	if (login === undefined || !same(login.entry, grant.entry)) throw new Refused("it changed in the vault after it was allowed; search again");
	const values = await login.values();
	console.log(`Gave ${shown(login.entry)}`);
	return { values };
}

async function describe({ entry }: Request) {
	const id = idOf(entry);
	return { entry: (id === undefined ? undefined : await find(id))?.entry ?? null };
}

async function allow({ entry }: Request) {
	const asked = entry as Entry;
	const login = await find(idOf(asked?.id) ?? "");
	if (login === undefined || !same(login.entry, asked)) throw new Refused("the vault says something else now");
	allowed.set(login.entry.id, { entry: login.entry, until: Date.now() + ALLOWED_MS });
	console.log(`The owner allowed ${shown(login.entry)}`);
	return {};
}

async function withdraw({ entry }: Request) {
	allowed.delete((entry as Entry | undefined)?.id ?? "");
	return {};
}

const OPERATIONS: Record<string, Record<string, (request: Request) => Promise<object>>> = {
	assistant: { list, resolve },
	bot: { describe, allow, withdraw },
};

async function answer(operations: (typeof OPERATIONS)[string], line: string): Promise<object> {
	try {
		const request = JSON.parse(line) as Request | null;
		const operation = typeof request?.op === "string" && Object.hasOwn(operations, request.op) ? operations[request.op] : undefined;
		return operation === undefined ? { error: "unknown request" } : await operation(request!);
	} catch (error) {
		if (error instanceof Refused) return { error: error.message };
		if (error instanceof SyntaxError) return { error: "unknown request" };
		console.error(error);
		return { error: "the request failed; see the journal of assistant-kdbx" };
	}
}

let idle: NodeJS.Timeout;
function rest() {
	clearTimeout(idle);
	idle = setTimeout(() => process.exit(0), IDLE_MS);
}

function serve(operations: (typeof OPERATIONS)[string]): Server {
	const server = createServer((socket: Socket) => {
		rest();
		let text = "";
		const read = (chunk: string) => {
			text += chunk;
			const end = text.indexOf("\n");
			if (end < 0 && text.length <= MAX_REQUEST) return;
			socket.off("data", read);
			if (end < 0 || end > MAX_REQUEST) return void socket.destroy();
			void answer(operations, text.slice(0, end)).then((reply) => socket.end(`${JSON.stringify(reply)}\n`));
		};
		socket.on("error", () => {});
		socket.setEncoding("utf8").on("data", read);
		// One that never sends its request.
		setTimeout(() => text.includes("\n") || socket.destroy(), 5000).unref();
	});
	server.maxConnections = 4;
	return server;
}

const names = (process.env.LISTEN_FDNAMES ?? "").split(":");
for (const [name, operations] of Object.entries(OPERATIONS)) {
	if (names.filter((each) => each === name).length !== 1) throw new Error(`systemd must pass the socket "${name}"`);
	serve(operations).listen({ fd: 3 + names.indexOf(name) });
}
rest();
