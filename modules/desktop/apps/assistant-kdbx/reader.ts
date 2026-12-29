// The only way to the vault. Runs as a user of its own with the vault's password, behind two sockets that systemd opens:
//
// - "assistant", for the assistant's user, everything it runs included:
//     {"op":"list","query":text}      → {"entries":[Entry], "more": boolean, "skipped": number}
//     {"op":"resolve","entry":id}     → {"values":{field: value}}, once, and only after an "allow"
//     {"op":"passkey","origin":url,"rpId":text,"challenge":base64url,"credentials":[id],"purpose":text}
//                                     → {"credential":Assertion}, once the bot said "sign"; closing the connection takes it back
// - "bot", for the Discord bot, which knows what the owner pressed:
//     {"op":"describe","entry":id}    → {"entry":Entry} or {"entry":null}
//     {"op":"allow","entry":Entry}    → {}, if the vault still says the same
//     {"op":"withdraw","entry":Entry} → {}
//     {"op":"passkeys"}               → {"requests":[Passkey]}, the one that waits
//     {"op":"sign","request":Passkey} → {}, if it still waits and the vault still says the same
//     {"op":"refuse","request":Passkey} → {}
//
// One request per connection, a line of JSON each way; or {"error": text}.
import { spawn } from "node:child_process";
import { createHash, createHmac, createPrivateKey, type KeyObject, randomBytes, sign as signWith } from "node:crypto";
import { existsSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { createServer, type Server, type Socket } from "node:net";
import { join } from "node:path";
import { setTimeout as sleep } from "node:timers/promises";
import { isDeepStrictEqual } from "node:util";

type Field = "username" | "password" | "code";
type Entry = { id: string; name: string; website: string; fields: Field[] };
type Login = { entry: Entry; values: () => Promise<Record<string, string>> };
type Raw = { uuid: string; group: string[]; binned: boolean; tags: string; strings: Map<string, string> };
type Request = Record<string, unknown>;
/** A sign-in that waits for the owner. `site` and `origin` are what gets signed. */
type Passkey = { id: string; name: string; username: string; site: string; origin: string; purpose: string; expires: number };
type Credential = { name: string; username: string; site: string; id: string; userHandle: string; key: KeyObject; flags: number };
type Assertion = { id: string; clientDataJSON: string; authenticatorData: string; signature: string; userHandle: string };

const [cli, dir] = process.argv.slice(2);
const credentials = process.env.CREDENTIALS_DIRECTORY;
const runtime = process.env.RUNTIME_DIRECTORY;
if (cli === undefined || dir === undefined || credentials === undefined || runtime === undefined) throw new Error("usage, with $CREDENTIALS_DIRECTORY and $RUNTIME_DIRECTORY: reader.ts <keepassxc-cli> <directory>");
const DATABASE = join(dir, "vault.kdbx");
const KEY_FILE = join(dir, "vault.keyx");
const PASSWORD = join(credentials, "vault-password");
/** Exists while a passkey request waits, so that the bot need not keep this process running to find out. */
const WAITING = join(runtime, "waiting");

/** An entry with this tag is never offered, whatever else it has. */
const EXCLUDED_TAG = "no-assistant";
/** A passkey is only used from an entry with this tag. The entry's password is never offered. */
const PASSKEY_TAG = "assistant-passkey";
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
/** From the request until the owner's press. Sites give up on a sign-in after a few minutes. */
const PASSKEY_MS = 2 * 60_000;
const MAX_PASSKEYS = 5;
const MAX_PURPOSE = 300;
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

const tagged = ({ tags }: Raw, wanted: string) => tags.split(/[;,]/).some((tag) => tag.trim().toLowerCase() === wanted);
/** What the owner did not leave out. */
const kept = (raw: Raw) => /^[0-9a-f]{32}$/.test(raw.uuid) && !raw.binned && !tagged(raw, EXCLUDED_TAG);
const offered = (raw: Raw) => kept(raw) && ![...raw.strings.keys()].some((key) => /passkey/i.test(key));

function nameOf({ group, strings }: Raw): string {
	const title = [...group, strings.get("Title") ?? ""].join("/").replace(/\s+/g, " ").trim();
	return title.length > MAX_NAME ? `…${title.slice(1 - MAX_NAME).trim()}` : title;
}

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
		const name = nameOf(raw);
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

const base64url = (text: string) => text.trim().replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");

/** The passkeys the owner allowed with the tag, in KeePassXC's fields. */
function passkeysOf(xml: string): Credential[] {
	return entriesOf(xml).filter((raw) => kept(raw) && tagged(raw, PASSKEY_TAG)).flatMap((raw) => {
		const field = (name: string) => raw.strings.get(`KPEX_PASSKEY_${name}`);
		const [site, pem] = [field("RELYING_PARTY") ?? "", field("PRIVATE_KEY_PEM") ?? ""];
		// The first is what older versions of KeePassXC called it.
		const id = base64url(field("GENERATED_USER_ID") ?? field("CREDENTIAL_ID") ?? "");
		if (site === "" || pem === "" || id === "") return [];
		let key: KeyObject;
		try {
			key = createPrivateKey(pem);
		} catch {
			// Without the error: it could be about the key's text.
			console.log(`The passkey of ${JSON.stringify(nameOf(raw))} has an unreadable key`);
			return [];
		}
		const usable = key.asymmetricKeyType === "ed25519" || key.asymmetricKeyType === "rsa" || key.asymmetricKeyDetails?.namedCurve === "prime256v1";
		if (!usable) return [];
		// As KeePassXC: present and verified, and backed up unless the entry says otherwise. A site refuses a sign-in whose flags differ from the registration's.
		const on = (name: string) => ["1", "true"].includes((field(name) ?? "1").toLowerCase());
		const flags = 0x01 | 0x04 | (on("FLAG_BE") ? 0x08 : 0) | (on("FLAG_BS") ? 0x10 : 0);
		return [{ name: nameOf(raw), username: (field("USERNAME") || raw.strings.get("UserName") || "").slice(0, MAX_NAME), site, id, userHandle: base64url(field("USER_HANDLE") ?? ""), key, flags }];
	});
}

/** The one passkey that the page may use. The rules are the browser's, checked again: whoever has the socket can say anything. */
async function passkeyFor(origin: string, rpId: string, ids: readonly string[]): Promise<Credential> {
	const page = URL.canParse(origin) ? new URL(origin) : undefined;
	if (page?.protocol !== "https:" || page.origin !== origin) throw new Refused("passkeys work only on an https page");
	if (page.hostname !== rpId && !page.hostname.endsWith(`.${rpId}`)) throw new Refused(`${page.hostname} can't use a passkey of another site`);
	const found = passkeysOf(await exported()).filter(({ site, id }) => site === rpId && (ids.length === 0 || ids.includes(id)));
	if (found.length === 0) throw new Refused(`the owner allowed no passkey for ${rpId}; they do it with the tag ${PASSKEY_TAG} on its entry in KeePassXC`);
	if (found.length > 1) throw new Refused(`the owner allowed several passkeys for ${rpId}, and the page doesn't say which; only one of them can have the tag ${PASSKEY_TAG}`);
	return found[0]!;
}

/** WebAuthn's assertion. The client data is made here, so what the owner saw as the page's address is what the site checks. */
function assertion({ id, site, userHandle, key, flags }: Credential, origin: string, challenge: string): Assertion {
	const clientData = Buffer.from(JSON.stringify({ type: "webauthn.get", challenge, origin, crossOrigin: false }));
	const sha256 = (data: string | Buffer) => createHash("sha256").update(data).digest();
	// The counter stays 0, which says that there is none.
	const authenticatorData = Buffer.concat([sha256(site), Buffer.from([flags]), Buffer.alloc(4)]);
	const signature = signWith(key.asymmetricKeyType === "ed25519" ? null : "sha256", Buffer.concat([authenticatorData, sha256(clientData)]), key);
	return { id, clientDataJSON: clientData.toString("base64url"), authenticatorData: authenticatorData.toString("base64url"), signature: signature.toString("base64url"), userHandle };
}

/** Without the ending that the plugin adds, or undefined. */
const idOf = (id: unknown) => (typeof id === "string" ? /^(k_[0-9a-f]{32}(?:_code)?)(?::[0-9a-f]{8})?$/.exec(id)?.[1] : undefined);
const same = (a: Entry, b: Entry) => a.id === b.id && a.name === b.name && a.website === b.website && a.fields.join() === b.fields.join();
const shown = ({ name, fields }: Entry) => `${fields.includes("code") ? "the current code" : "the login"} of ${JSON.stringify(name)}`;

async function find(id: string): Promise<Login | undefined> {
	return loginsOf(await exported()).logins.find(({ entry }) => entry.id === id);
}

/** At most `max` in five minutes. */
function limit(max: number, what: string): () => void {
	let times: number[] = [];
	return () => {
		const now = Date.now();
		times = times.filter((at) => now - at < WINDOW_MS);
		if (times.length >= max) throw new Refused(`too many ${what} in the last five minutes; wait a little`);
		times.push(now);
	};
}
const countSearch = limit(MAX_SEARCHES, "searches");
const countPasskey = limit(MAX_PASSKEYS, "passkey requests");

async function list({ query }: Request) {
	const words = (typeof query === "string" ? query : "").toLowerCase().split(/\s+/).filter((word) => word !== "");
	if (!words.some((word) => word.length >= MIN_QUERY)) throw new Refused(`search for a name or website with at least ${MIN_QUERY} letters; the whole list isn't shown`);
	countSearch();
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

type Waiting = { shown: Passkey; challenge: string; ids: string[]; gone: AbortSignal; end: (outcome: Assertion | Refused) => void };
/** One at a time, so that a press can't be meant for another. */
let waiting: Waiting | undefined;

/** Takes the request out: it ends once, whatever comes of it. */
function take(wanted: (each: Waiting) => boolean): Waiting | undefined {
	const taken = waiting !== undefined && wanted(waiting) ? waiting : undefined;
	if (taken !== undefined) {
		waiting = undefined;
		rmSync(WAITING, { force: true });
	}
	return taken;
}

async function passkey({ origin, rpId, challenge, credentials: ids, purpose }: Request, gone: AbortSignal) {
	if (typeof origin !== "string" || typeof rpId !== "string" || typeof challenge !== "string" || typeof purpose !== "string" || !Array.isArray(ids) || !ids.every((id) => typeof id === "string")) throw new Refused("unknown request");
	if (!/^[\w-]+$/.test(challenge)) throw new Refused("the page's challenge is unusable");
	countPasskey();
	const { name, username, site } = await passkeyFor(origin, rpId, ids);
	if (waiting !== undefined) throw new Refused("another passkey request waits for the owner");
	if (gone.aborted) throw new Refused("the request was taken back");
	const shown = { id: `p_${randomBytes(6).toString("hex")}`, name, username, site, origin, purpose: purpose.slice(0, MAX_PURPOSE), expires: Date.now() + PASSKEY_MS };
	const credential = await new Promise<Assertion>((resolve, reject) => {
		const drop = (why: string) => take((each) => each.shown === shown)?.end(new Refused(why));
		const timer = setTimeout(drop, PASSKEY_MS, "the owner didn't answer in time");
		gone.addEventListener("abort", () => drop("the request was taken back"));
		waiting = { shown, challenge, ids, gone, end: (outcome) => (clearTimeout(timer), outcome instanceof Refused ? reject(outcome) : resolve(outcome)) };
		writeFileSync(WAITING, "");
	});
	return { credential };
}

const passkeys = async () => ({ requests: waiting === undefined ? [] : [waiting.shown] });

async function sign({ request }: Request) {
	const taken = take(({ shown }) => isDeepStrictEqual(shown, request));
	if (taken === undefined) throw new Refused("this request doesn't wait any more");
	const { shown, challenge, ids, gone, end } = taken;
	try {
		const credential = await passkeyFor(shown.origin, shown.site, ids);
		if (credential.name !== shown.name || credential.username !== shown.username) throw new Refused("the vault says something else now");
		if (gone.aborted) throw new Refused("the page stopped waiting");
		end(assertion(credential, shown.origin, challenge));
	} catch (error) {
		end(error instanceof Refused ? error : new Refused("the passkey couldn't be used; see the journal of assistant-kdbx"));
		throw error;
	}
	console.log(`The owner allowed one sign-in at ${shown.origin} with the passkey of ${JSON.stringify(shown.name)}`);
	return {};
}

async function refuse({ request }: Request) {
	take(({ shown }) => isDeepStrictEqual(shown, request))?.end(new Refused("the owner declined"));
	return {};
}

const OPERATIONS: Record<string, Record<string, (request: Request, gone: AbortSignal) => Promise<object>>> = {
	assistant: { list, resolve, passkey },
	bot: { describe, allow, withdraw, passkeys, sign, refuse },
};

async function answer(operations: (typeof OPERATIONS)[string], line: string, gone: AbortSignal): Promise<object> {
	try {
		const request = JSON.parse(line) as Request | null;
		const operation = typeof request?.op === "string" && Object.hasOwn(operations, request.op) ? operations[request.op] : undefined;
		return operation === undefined ? { error: "unknown request" } : await operation(request!, gone);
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
		const gone = new AbortController();
		socket.on("close", () => gone.abort());
		const read = (chunk: string) => {
			text += chunk;
			const end = text.indexOf("\n");
			if (end < 0 && text.length <= MAX_REQUEST) return;
			socket.off("data", read);
			if (end < 0 || end > MAX_REQUEST) return void socket.destroy();
			void answer(operations, text.slice(0, end), gone.signal).then((reply) => socket.end(`${JSON.stringify(reply)}\n`));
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
