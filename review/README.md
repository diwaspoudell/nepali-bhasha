# Review page — code only, not put up yet

Where the owner sees what the model on the phone got right and wrong in
free talks. A model judges every reply first; the owner's mark replaces
it, and both are kept apart. The talk stays on the phone; only text
records come here. Nothing in this folder is private, and no key or
store lives in the repository.

## Putting it up (Claude's part, not done)

1. A Vercel project on the free plan with this folder (`review/`) as its
   root directory. No framework; the only package is `@vercel/blob`.
2. A **private** Blob store connected to the project.
3. Environment: `APP_KEY` — the key the phone sends as `x-app-key`.
   Without it, `POST /api/talk` answers 503 and stores nothing.
4. Vercel Authentication (deployment protection) on, so deployment
   addresses need Vercel's own sign-in. The page and the reads answer
   404 on the production address (`VERCEL_PROJECT_PRODUCTION_URL`),
   because that address is open for the phone to write to; the owner
   reads on a protected deployment address instead.

## How it works

- `POST /api/talk` (production address, `x-app-key` header): one talk,
  stored as one private blob `talks/<prompt>/<date>-<random>.json`.
  Write-only — no answer ever holds stored text. Refused: over 40 KB,
  over 80 turns, fields outside the list, a wrong key, a 61st talk in
  a day, and any text holding an `@` or digits like a phone number.
  No names, no voice, no device, no address.
- A talk: `{"app", "model", "prompt", "person", "goal", "level",
  "turns": [{"heard", "means", "plan", "reply", "ms", "tries",
  "check": [..], "signs": ["repeated"|"didnt_understand"|"silent"|"thats_off"]}]}`,
  plus optionally `judge`: `{"model", "version", "turns": [{"points":
  {"understood", "fits", "natural", "address", "no_repeat", "teaches"},
  "why", "instead"}]}` — one verdict per reply, each point `yes`, `no`
  or `unsure` (`teaches` may also be `none`), the six points of
  `design/talk/README.md`.
- `GET /` is the page; `GET /api/talks` and `POST /api/mark` serve it.
  Owner marks (`right` or `wrong`, and what they'd really say) are
  stored apart, in `marks/<prompt>/<date>-<random>.json`, and always
  count over the judge's. The page shows rates per version for the six
  points, the worst talks first, each talk as a conversation with
  English small below, and how often the judge agreed with the owner —
  calling the judge's numbers **unproven** until 50 owner marks exist.
  One press downloads every turn with an owner's mark as JSON.

## Trying it here

`node review/try.mjs` runs all of it on this computer with a folder in
place of the store (`REVIEW_STORE_DIR`), sends 30 made-up talks over
HTTP, and checks the refusals. No packages needed.
