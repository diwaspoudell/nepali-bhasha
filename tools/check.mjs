// One command for every check that needs no Mac: node tools/check.mjs
// Plain Node 20+, no packages, no network. Runs every check, even after a failure.
import { spawnSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const root = path.dirname(path.dirname(fileURLToPath(import.meta.url)));

function run(args) {
  const r = spawnSync(process.execPath, args, { cwd: root, encoding: "utf8", maxBuffer: 64 * 1024 * 1024 });
  return { status: r.status, output: (r.stdout || "") + (r.stderr || ""), error: r.error };
}

function tracked(...dirs) {
  const r = spawnSync("git", ["-C", root, "ls-files", "-z", "--", ...dirs], { encoding: "utf8", maxBuffer: 64 * 1024 * 1024 });
  if (r.error || r.status !== 0) throw new Error("git ls-files failed");
  return r.stdout.split("\0").filter(Boolean);
}

function testWithLine(file, line) {
  return () => {
    const r = run([file]);
    if (r.error) return { ok: false, output: String(r.error.message || r.error) };
    const ok = r.status === 0 && r.output.includes(line);
    const note = r.status === 0 && !ok ? `output did not contain "${line}"\n` : "";
    return { ok, output: note + r.output };
  };
}

function syntax() {
  const files = tracked("design", "ci", "tools").filter((f) => f.endsWith(".js") || f.endsWith(".mjs"));
  const bad = [];
  for (const f of files) {
    const r = run(["--check", f]);
    if (r.error || r.status !== 0) bad.push(`${f}\n${r.error ? r.error.message : r.output}`);
  }
  return { ok: bad.length === 0, output: bad.join("\n"), count: files.length };
}

function json() {
  const files = tracked().filter((f) => f.endsWith(".json") && !f.split("/").includes(".xcassets") && !/\.xcassets\//.test(f));
  const bad = [];
  for (const f of files) {
    try {
      JSON.parse(fs.readFileSync(path.join(root, f), "utf8"));
    } catch {
      bad.push(`${f}: invalid JSON`);
    }
  }
  return { ok: bad.length === 0, output: bad.join("\n"), count: files.length };
}

const kinds = [
  ["private link", /claude\.ai\/(?:artifact|chat|share|code)\b/],
  ["private key", /-----BEGIN[^\n]*PRIVATE KEY/],
  ["GitHub token", /\b(?:ghp_|gho_|ghs_|github_pat_)[A-Za-z0-9_]{20,}/],
];
const mail = /[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}/g;
const mailOk = (a) => {
  const s = a.toLowerCase();
  return s.endsWith("@users.noreply.github.com") || s === "noreply@anthropic.com" ||
    s.endsWith("@example.com") || s.endsWith(".example.com") || /@[23]x\./.test(s);
};

function scan() {
  const found = [];
  for (const f of tracked()) {
    if (f === "tools/check.mjs") continue;
    let buf;
    try {
      buf = fs.readFileSync(path.join(root, f));
    } catch {
      found.push(`${f}: could not be read`);
      continue;
    }
    if (buf.subarray(0, 8000).includes(0)) continue;
    const lines = buf.toString("utf8").split("\n");
    lines.forEach((text, i) => {
      for (const [kind, re] of kinds) if (re.test(text)) found.push(`${f}:${i + 1}: ${kind}`);
      for (const m of text.matchAll(mail)) {
        if (!mailOk(m[0])) {
          found.push(`${f}:${i + 1}: mail address`);
          break;
        }
      }
    });
  }
  // Never print the matching text: the log is public too.
  return { ok: found.length === 0, output: found.join("\n") };
}

function lines() {
  const r = run(["tools/lines.mjs", "--check"]);
  if (r.error) return { ok: false, output: String(r.error.message || r.error) };
  return { ok: r.status === 0, output: r.output };
}

const checks = [
  ["setup", testWithLine("design/setup/test.mjs", "0 differ from path.py")],
  ["scenes", testWithLine("design/scenes/test.mjs", "every rule holds")],
  ["requests", testWithLine("design/scenes/requests.test.mjs", "100 requests")],
  ["moments", testWithLine("design/moments/test.mjs", "0 broken rules")],
  ...[["reading aloud", "tools/talk/heard.py"], ["the hidden teacher", "tools/talk/teacher.py"], ["the course in the talk", "tools/talk/ability.py"]].map(([name, file]) => [name, () => {
    const r = spawnSync("python3", [file], { cwd: root, encoding: "utf8" });
    return { ok: !r.error && r.status === 0, output: r.error ? String(r.error.message) : r.stdout + r.stderr };
  }]),
  ["syntax", syntax],
  ["json", json],
  ["public-repo scan", scan],
  ["lines", lines],
];

let failed = false;
for (const [name, fn] of checks) {
  const start = performance.now();
  let result;
  try {
    result = fn();
  } catch (e) {
    result = { ok: false, output: String(e && e.message || e) };
  }
  const seconds = ((performance.now() - start) / 1000).toFixed(2);
  console.log(`${name}: ${result.ok ? "ok" : "failed"} (${seconds}s)`);
  if (!result.ok) {
    failed = true;
    if (result.output && result.output.trim()) console.log(result.output.trimEnd());
  }
}
process.exitCode = failed ? 1 : 0;
