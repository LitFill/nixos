// Persistent Nix REPL (`nix repl`) as an omp custom tool.
// Pipe mode has no prompt: batch completion is detected by a unique
// sentinel string printed after each batch. Results go to stdout,
// errors and the startup banner go to stderr; both streams are merged
// (banner lines stripped) so evaluation errors survive. Bindings
// assigned in the REPL (`x = ...;`) persist across calls, as do
// `:load`ed files and installable variables.

import type { CustomToolFactory } from "@oh-my-pi/pi-coding-agent";
import { spawn, type ChildProcess } from "node:child_process";
import { randomBytes } from "node:crypto";
import { resolve } from "node:path";

const SPAWN_TIMEOUT_MS = 180_000;
// Startup chatter on stderr: version banner, installable-loading notes.
const NOISE =
	/^Nix \d+\.\d+(\.\d+)?\s*$|^Type :\? for help\.\s*$|^Loading installable |^Added \d+ variables\.|^\.\.\. and \d+ more; view with :ll\s*$|^$|^Starting Nix REPL/;

function clean(text: string): string {
	const lines = text
		.replace(/\r\n/g, "\n")
		.split("\n")
		.filter(line => !NOISE.test(line));
	while (lines.length && lines[0]!.trim() === "") lines.shift();
	while (lines.length && lines[lines.length - 1]!.trim() === "") lines.pop();
	return lines.join("\n").replace(/\n{3,}/g, "\n\n");
}

interface BatchResult {
	text: string;
	timedOut: boolean;
	exited: boolean;
	exitCode: number | null;
}

const factory: CustomToolFactory = pi => {
	let proc: ChildProcess | null = null;
	let procKey: string | null = null;
	let buffer = "";
	let spawnError: Error | null = null;
	let seq = 0;
	let queue = Promise.resolve();
	const killRepl = () => {
		if (proc) {
			try {
				proc.kill("SIGKILL");
			} catch {
				/* gone */
			}
		}
		proc = null;
		procKey = null;
		buffer = "";
	};
	const sendBatch = (lines: string[], timeoutMs: number, signal?: AbortSignal) => {
		const { promise, resolve: resolvePromise, reject: rejectPromise } = Promise.withResolvers();
		const sentinel = "__OMP_NIX_DONE_" + String(++seq) + "_" + randomBytes(6).toString("hex") + "__";
		if (!proc || !proc.stdin) {
			rejectPromise(new Error("nix repl is not running"));
			return promise;
		}
		const finish = (timedOut: boolean, exited: boolean, exitCode: number | null) => {
			clearTimeout(timer);
			proc?.stdout?.off("data", onData);
			proc?.stderr?.off("data", onData);
			proc?.off("exit", onExit);
			signal?.removeEventListener("abort", onAbort);
			const idx = buffer.indexOf(sentinel);
			let text = idx >= 0 ? buffer.slice(0, idx) : buffer;
			let rest = idx >= 0 ? buffer.slice(idx + sentinel.length) : "";
			// The sentinel is echoed as a quoted Nix string; drop its quotes.
			if (idx >= 0 && text.endsWith('"')) text = text.slice(0, -1);
			if (idx >= 0 && rest.startsWith('"')) rest = rest.slice(1);
			buffer = rest;
			resolvePromise({ text: clean(text), timedOut, exited, exitCode });
		};
		const onData = () => {
			if (buffer.includes(sentinel)) finish(false, false, null);
		};
		const onExit = (code: number | null) => finish(false, true, code);
		const onAbort = () => {
			finish(true, false, null);
			killRepl();
		};
		const timer = setTimeout(() => {
			finish(true, false, null);
			killRepl();
		}, timeoutMs);
		proc.stdout?.on("data", onData);
		proc.stderr?.on("data", onData);
		proc.on("exit", onExit);
		signal?.addEventListener("abort", onAbort, { once: true });
		for (const line of lines) proc.stdin.write(line + "\n");
		proc.stdin.write('"' + sentinel + '"\n');
		return promise;
	};
	const spawnRepl = async (key: string, cwd: string, installable?: string) => {
		spawnError = null;
		buffer = "";
		const args = installable ? ["repl", installable] : ["repl"];
		const child = spawn("nix", args, { cwd, env: process.env });
		proc = child;
		procKey = key;
		child.stdin?.on("error", () => {
			/* peer gone; exit handler resolves waiters */
		});
		child.on("error", () => {
			/* recorded by spawn wait; later errors surface via exit */
		});
		// Results (stdout) and errors/banner (stderr) both land in the
		// batch buffer; clean() strips the banner lines.
		child.stdout?.on("data", chunk => {
			buffer += String(chunk);
		});
		child.stderr?.on("data", chunk => {
			buffer += String(chunk);
		});
		const spawned = Promise.withResolvers();
		child.once("spawn", spawned.resolve);
		child.once("error", err => {
			spawnError = err;
			spawned.resolve();
		});
		await spawned.promise;
		if (spawnError)
			throw new Error(
				"failed to start 'nix repl' in " + cwd + ": " + spawnError.message + " (is nix on PATH?)",
			);
		await sendBatch([], SPAWN_TIMEOUT_MS);
		buffer = "";
	};
	return {
		name: "nix",
		label: "Nix REPL",
		summary: "Evaluate Nix expressions in a persistent REPL (nix repl)",
		loadMode: "essential",
		description:
			"Nix REPL (nix repl), persistent per session. Code is sent verbatim; multi-line expressions work (incomplete input is accumulated). Assignments persist across calls. Errors are returned as text and do not kill the REPL. Optional installable is passed to nix repl and loads its attributes as variables. timeout seconds, default 30. reset=true restarts the REPL.",
		parameters: pi.zod.object({
			code: pi.zod.string(),
			timeout: pi.zod.number().optional(),
			reset: pi.zod.boolean().optional(),
			cwd: pi.zod.string().optional(),
			installable: pi.zod.string().optional(),
		}),
		async execute(_toolCallId, params, _onUpdate, _ctx, signal) {
			const run = async () => {
				const cwd = params.cwd ? resolve(pi.cwd, params.cwd) : pi.cwd;
				const key = cwd + "\n" + (params.installable ?? "");
				if (params.reset) killRepl();
				let restarted = false;
				if (!proc || procKey !== key) {
					killRepl();
					await spawnRepl(key, cwd, params.installable);
					restarted = true;
				}
				const secs = Math.min(Math.max(params.timeout ?? 30, 1), 600);
				const started = Date.now();
				const hasCode = params.code.trim() !== "";
				const result = hasCode
					? await sendBatch(params.code.split("\n"), secs * 1000, signal)
					: { text: "", timedOut: false, exited: false, exitCode: null };
				if (result.exited) {
					proc = null;
					procKey = null;
				}
				const notes: string[] = [];
				if (restarted) notes.push("[REPL (re)started in " + cwd + "]");
				if (result.timedOut)
					notes.push("[timed out after " + String(secs) + "s; REPL killed, next call restarts it]");
				if (result.exited)
					notes.push(
						"[REPL exited (code " + String(result.exitCode) + ") during this batch; next call restarts it]",
					);
				const body = result.text || "(no output)";
				return {
					content: [{ type: "text", text: notes.length ? body + "\n" + notes.join("\n") : body }],
					details: {
						output: result.text,
						timedOut: result.timedOut,
						exited: result.exited,
						restarted,
						durationMs: Date.now() - started,
					},
				};
			};
			const settled = queue.then(run, run);
			queue = settled.catch(() => {
				/* next call still runs */
			});
			return settled;
		},
		onSession(event) {
			if (event.reason === "shutdown") killRepl();
		},
	};
};
export default factory;