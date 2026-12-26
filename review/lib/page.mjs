// The one page, served by api/page.js only away from the production host.
// Calm, the app's warm cream and plum, light and dark, readable on a phone.
// Judge and owner verdicts are shown apart; the owner's always counts, and
// the judge's numbers are called unproven until 50 owner marks exist.

export const PAGE_HTML = `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="robots" content="noindex, nofollow">
<title>What the model got right and wrong</title>
<style>
  :root {
    --bg: #faf1ea; --card: #fffaf4; --ink: #2b1620; --soft: #7a5c66;
    --line: #e8d5c8; --accent: #8a3b4f; --good: #2e6b46; --bad: #a02c2c;
    --unsure: #8a6d1f; --bubble: #f3e2d3; --mine: #e9d8e4;
  }
  @media (prefers-color-scheme: dark) {
    :root {
      --bg: #16050b; --card: #22101a; --ink: #f5e8dd; --soft: #b99aa4;
      --line: #3d2230; --accent: #e08aa0; --good: #7fc79a; --bad: #f08a8a;
      --unsure: #e3c878; --bubble: #2e1824; --mine: #38202e;
    }
  }
  * { box-sizing: border-box; }
  body { margin: 0; background: var(--bg); color: var(--ink);
    font: 16px/1.5 -apple-system, "Segoe UI", Roboto, sans-serif; }
  main { max-width: 860px; margin: 0 auto; padding: 20px 16px 64px; }
  h1 { font-size: 24px; margin: 8px 0 4px; font-weight: 650; }
  h2 { font-size: 17px; margin: 28px 0 8px; }
  .soft { color: var(--soft); font-size: 14px; }
  .banner { border: 1px solid var(--line); background: var(--card);
    border-radius: 12px; padding: 12px 14px; margin: 14px 0; }
  .banner strong { color: var(--accent); }
  button { font: inherit; cursor: pointer; border-radius: 999px;
    border: 1px solid var(--line); background: var(--card); color: var(--ink);
    padding: 6px 14px; }
  button:hover { border-color: var(--accent); }
  button[aria-pressed="true"].right { background: var(--good); color: #fff; border-color: var(--good); }
  button[aria-pressed="true"].wrong { background: var(--bad); color: #fff; border-color: var(--bad); }
  .tablewrap { overflow-x: auto; }
  table { border-collapse: collapse; width: 100%; font-size: 14px; }
  th, td { text-align: right; padding: 6px 8px; border-bottom: 1px solid var(--line); white-space: nowrap; }
  th:first-child, td:first-child { text-align: left; white-space: normal; }
  .talk { border: 1px solid var(--line); background: var(--card);
    border-radius: 14px; padding: 14px; margin: 14px 0; }
  .talk header { display: flex; flex-wrap: wrap; gap: 6px 10px; align-items: baseline; }
  .talk header .who { font-weight: 650; text-transform: capitalize; }
  .chip { font-size: 12px; border: 1px solid var(--line); border-radius: 999px; padding: 1px 8px; color: var(--soft); }
  .chip.bad { color: var(--bad); border-color: var(--bad); }
  .turn { margin: 14px 0; }
  .said { max-width: 88%; border-radius: 14px; padding: 8px 12px; margin: 4px 0; }
  .learner { background: var(--mine); margin-left: auto; border-bottom-right-radius: 4px; }
  .person { background: var(--bubble); border-bottom-left-radius: 4px; }
  .who-small { font-size: 11px; letter-spacing: .04em; text-transform: uppercase; color: var(--soft); }
  .english { font-size: 13px; color: var(--soft); margin: 2px 4px; }
  .verdict { font-size: 13px; margin: 6px 4px; display: flex; flex-wrap: wrap; gap: 4px 6px; align-items: center; }
  .point { border-radius: 999px; padding: 0 8px; border: 1px solid var(--line); }
  .point.yes { color: var(--good); } .point.no { color: var(--bad); border-color: var(--bad); }
  .point.unsure, .point.none { color: var(--unsure); }
  .why { width: 100%; color: var(--soft); }
  .mark { display: flex; flex-wrap: wrap; gap: 8px; align-items: center; margin: 8px 4px 0; }
  .mark input { flex: 1 1 200px; font: inherit; padding: 6px 10px; border-radius: 10px;
    border: 1px solid var(--line); background: var(--bg); color: var(--ink); }
  .saved { font-size: 13px; color: var(--good); }
  .empty { padding: 32px 0; color: var(--soft); }
</style>
</head>
<body>
<main>
  <h1>What the model got right and wrong</h1>
  <p class="soft">Free talks from the phone, judged first by a model. Your mark replaces the judge's, and both are kept.</p>
  <div class="banner" id="judge-banner">Loading…</div>
  <p><button id="download" type="button">Download every turn you've marked (JSON)</button></p>
  <h2>Rates per version</h2>
  <div class="tablewrap"><table id="rates"></table></div>
  <p class="soft">Each point: how often the judge said yes, of the replies it called yes or no. Owner: how often you marked a reply right.</p>
  <h2>Talks, worst first</h2>
  <div id="talks"><p class="empty">Loading…</p></div>
</main>
<script>
"use strict";
const POINTS = ["understood", "fits", "natural", "address", "no_repeat", "teaches"];
const LABELS = { understood: "understood", fits: "fits", natural: "natural",
  address: "address", no_repeat: "no repeat", teaches: "teaches" };
let talks = [];

const esc = (s) => String(s ?? "").replace(/[&<>"']/g,
  (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));

function judgeCall(points) {
  if (!points) return null;
  if (POINTS.some((p) => points[p] === "no")) return "wrong";
  if (POINTS.slice(0, 5).every((p) => points[p] === "yes")) return "right";
  return "unsure";
}
const judgeOf = (talk, i) => talk.judge && talk.judge.turns && talk.judge.turns[i];
const ownerOf = (talk, i) => talk.owner && talk.owner[String(i)];

function ownerMarkCount() {
  return talks.reduce((n, t) => n + Object.keys(t.owner || {}).length, 0);
}

function renderBanner() {
  const marks = ownerMarkCount();
  let compared = 0, agreed = 0;
  for (const talk of talks) {
    talk.turns.forEach((_, i) => {
      const owner = ownerOf(talk, i);
      const call = judgeCall(judgeOf(talk, i) && judgeOf(talk, i).points);
      if (owner && (call === "right" || call === "wrong")) {
        compared++;
        if (call === owner.verdict) agreed++;
      }
    });
  }
  const proven = marks >= 50;
  const agreement = compared
    ? "Where you've marked and the judge was sure, it agreed " + agreed + " of " + compared +
      " (" + Math.round(100 * agreed / compared) + "%)."
    : "No reply yet carries both your mark and a sure judge call.";
  document.getElementById("judge-banner").innerHTML =
    (proven
      ? "<strong>The judge is proven</strong> against " + marks + " of your marks. "
      : "<strong>The judge's numbers are unproven</strong> until there are 50 of your marks — " +
        marks + " so far. ") + esc(agreement);
}

function versionOf(t) { return t.model + " · " + t.prompt + " · app " + t.app; }

function renderRates() {
  const byVersion = new Map();
  for (const talk of talks) {
    const v = versionOf(talk);
    if (!byVersion.has(v)) {
      byVersion.set(v, { talks: 0, replies: 0, ownerRight: 0, ownerAll: 0,
        points: Object.fromEntries(POINTS.map((p) => [p, { yes: 0, no: 0 }])) });
    }
    const row = byVersion.get(v);
    row.talks++;
    talk.turns.forEach((_, i) => {
      row.replies++;
      const judge = judgeOf(talk, i);
      if (judge) for (const p of POINTS) {
        if (judge.points[p] === "yes") row.points[p].yes++;
        if (judge.points[p] === "no") row.points[p].no++;
      }
      const owner = ownerOf(talk, i);
      if (owner) { row.ownerAll++; if (owner.verdict === "right") row.ownerRight++; }
    });
  }
  const pct = (a, b) => (b ? Math.round(100 * a / b) + "%" : "—");
  let html = "<tr><th>Version</th><th>Talks</th>" +
    POINTS.map((p) => "<th>" + LABELS[p] + "</th>").join("") + "<th>Owner right</th></tr>";
  for (const [v, row] of [...byVersion.entries()].sort()) {
    html += "<tr><td>" + esc(v) + "</td><td>" + row.talks + "</td>" +
      POINTS.map((p) => "<td>" + pct(row.points[p].yes, row.points[p].yes + row.points[p].no) +
        ' <span class="soft">(' + (row.points[p].yes + row.points[p].no) + ")</span></td>").join("") +
      "<td>" + pct(row.ownerRight, row.ownerAll) +
      ' <span class="soft">(' + row.ownerAll + ")</span></td></tr>";
  }
  document.getElementById("rates").innerHTML =
    byVersion.size ? html : '<tr><td class="soft">No talks yet.</td></tr>';
}

function badness(talk) {
  let ownerWrong = 0, judgeNo = 0, signs = 0;
  talk.turns.forEach((turn, i) => {
    if (ownerOf(talk, i) && ownerOf(talk, i).verdict === "wrong") ownerWrong++;
    const judge = judgeOf(talk, i);
    if (judge) judgeNo += POINTS.filter((p) => judge.points[p] === "no").length;
    signs += (turn.signs || []).length;
  });
  return { ownerWrong, judgeNo, signs };
}

function turnHtml(talk, turn, i) {
  const judge = judgeOf(talk, i);
  const owner = ownerOf(talk, i);
  let html = '<div class="turn">';
  html += '<div class="said learner"><div class="who-small">Learner</div>' + esc(turn.heard) + "</div>";
  if (turn.means) html += '<p class="english">Taken to mean: ' + esc(turn.means) + "</p>";
  html += '<div class="said person"><div class="who-small">' + esc(talk.person) + "</div>" +
    esc(turn.reply) + "</div>";
  if (turn.plan) html += '<p class="english">' + esc(turn.plan) + "</p>";
  const meta = [];
  if (turn.ms != null) meta.push(Math.round(turn.ms) + " ms");
  if (turn.tries) meta.push(turn.tries + (turn.tries === 1 ? " try" : " tries"));
  for (const c of turn.check || []) meta.push("check: " + c);
  if (meta.length) html += '<p class="english">' + esc(meta.join(" · ")) + "</p>";
  if ((turn.signs || []).length) {
    html += '<div class="verdict">' + turn.signs.map((s) =>
      '<span class="chip bad">' + esc(s.replace(/_/g, " ")) + "</span>").join("") + "</div>";
  }
  if (judge) {
    html += '<div class="verdict"><span class="who-small">Judge</span>' +
      POINTS.map((p) => '<span class="point ' + esc(judge.points[p]) + '">' +
        LABELS[p] + ": " + esc(judge.points[p]) + "</span>").join("");
    if (judge.why) html += '<span class="why">' + esc(judge.why) + "</span>";
    if (judge.instead) html += '<span class="why">Judge would say: ' + esc(judge.instead) + "</span>";
    html += "</div>";
  }
  html += '<div class="mark" data-talk="' + esc(talk.id) + '" data-turn="' + i + '">' +
    '<button type="button" class="right" data-verdict="right" aria-pressed="' +
      Boolean(owner && owner.verdict === "right") + '">Right</button>' +
    '<button type="button" class="wrong" data-verdict="wrong" aria-pressed="' +
      Boolean(owner && owner.verdict === "wrong") + '">Wrong</button>' +
    '<input type="text" placeholder="They\\u2019d really say" aria-label="They\\u2019d really say" value="' +
      esc(owner ? owner.instead || "" : "") + '">' +
    '<span class="saved" role="status"></span></div>';
  return html + "</div>";
}

function renderTalks() {
  const sorted = [...talks].sort((a, b) => {
    const x = badness(a), y = badness(b);
    return y.ownerWrong - x.ownerWrong || y.judgeNo - x.judgeNo || y.signs - x.signs ||
      String(b.receivedAt || "").localeCompare(String(a.receivedAt || ""));
  });
  document.getElementById("talks").innerHTML = sorted.length ? sorted.map((talk) => {
    const b = badness(talk);
    const when = talk.receivedAt ? talk.receivedAt.slice(0, 10) : "";
    return '<section class="talk"><header><span class="who">' + esc(talk.person) + "</span>" +
      '<span class="chip">' + esc(talk.goal) + "</span>" +
      '<span class="chip">' + esc(talk.level) + "</span>" +
      '<span class="chip">' + esc(versionOf(talk)) + "</span>" +
      (when ? '<span class="chip">' + esc(when) + "</span>" : "") +
      (b.ownerWrong ? '<span class="chip bad">' + b.ownerWrong + " marked wrong</span>" : "") +
      (b.judgeNo ? '<span class="chip bad">' + b.judgeNo + " judge no</span>" : "") +
      "</header>" +
      talk.turns.map((turn, i) => turnHtml(talk, turn, i)).join("") + "</section>";
  }).join("") : '<p class="empty">No talks have come in yet.</p>';
}

function render() { renderBanner(); renderRates(); renderTalks(); }

async function load() {
  try {
    const r = await fetch("/api/talks");
    if (!r.ok) throw new Error(r.status);
    talks = (await r.json()).talks || [];
    render();
  } catch {
    document.getElementById("judge-banner").textContent = "The talks could not be read here.";
    document.getElementById("talks").innerHTML = "";
  }
}

document.getElementById("talks").addEventListener("click", async (event) => {
  const button = event.target.closest("button[data-verdict]");
  if (!button) return;
  const box = button.closest(".mark");
  const talk = talks.find((t) => t.id === box.dataset.talk);
  const turn = Number(box.dataset.turn);
  const instead = box.querySelector("input").value.trim();
  const current = ownerOf(talk, turn);
  // Pressing the same verdict again clears the mark.
  const verdict = current && current.verdict === button.dataset.verdict && !instead
    ? "clear" : button.dataset.verdict;
  const saved = box.querySelector(".saved");
  saved.textContent = "Saving…";
  try {
    const r = await fetch("/api/mark", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ talk: talk.id, turn, verdict, instead }),
    });
    if (!r.ok) throw new Error(r.status);
    talk.owner = (await r.json()).owner || {};
    render();
  } catch {
    saved.textContent = "Not saved — try again.";
  }
});

document.getElementById("download").addEventListener("click", () => {
  const marked = [];
  for (const talk of talks) {
    talk.turns.forEach((turn, i) => {
      const owner = ownerOf(talk, i);
      if (!owner) return;
      marked.push({
        talk: talk.id, receivedAt: talk.receivedAt, app: talk.app, model: talk.model,
        prompt: talk.prompt, person: talk.person, goal: talk.goal, level: talk.level,
        turn: i, heard: turn.heard, means: turn.means || null, plan: turn.plan || null,
        reply: turn.reply, signs: turn.signs || [],
        judge: talk.judge ? { model: talk.judge.model, version: talk.judge.version,
          ...(judgeOf(talk, i) || {}) } : null,
        owner,
      });
    });
  }
  const blob = new Blob([JSON.stringify({ marked }, null, 2)], { type: "application/json" });
  const a = document.createElement("a");
  a.href = URL.createObjectURL(blob);
  a.download = "owner-marks.json";
  a.click();
  URL.revokeObjectURL(a.href);
});

load();
</script>
</body>
</html>
`;
