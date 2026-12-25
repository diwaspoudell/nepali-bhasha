# 1. One command runs every check that needs no Mac

status: taken
by: Amuse
taken-at: 2026-12-25T08:45:27Z

**Start from** the branch `new-start`. **Work on** `amuse/001-one-check`. This is a small one, about one file.

## Why

The checks are spread over several scripts, and an agent that joins has to find them first. This repository is also public,
and nothing yet stops a private link or a key from slipping into a commit.

## What to make

`tools/check.mjs`, started with `node tools/check.mjs`. Plain Node 20 or newer, no packages, no network. It runs these one after
another, prints one short line for each (name, ok or failed, seconds), shows the output of a failed one, and exits with 1 if any
failed. It never stops at the first failure.

1. `node design/setup/test.mjs`. It must exit with 0 and its output must contain `0 differ from path.py`.
2. `node design/moments/test.mjs`. It must exit with 0 and its output must contain `0 broken rules`.
3. `node --check` on every `.js` and `.mjs` file that git tracks under `design`, `ci` and `tools`.
4. `JSON.parse` on every `.json` file that git tracks, except those inside an `.xcassets` folder.
5. A look for things that don't belong in a public repository, over every text file that git tracks (`git ls-files -z`, skip a
   file with a zero byte in its first 8,000 bytes, and skip `tools/check.mjs` itself). Print the file, the line number and the
   kind, **never the matching text**, because the log is public too. Kinds:
   - links to private pages: `claude.ai/` followed by `artifact`, `chat`, `share` or `code`
   - private keys: `-----BEGIN` followed by anything with `PRIVATE KEY`
   - GitHub tokens: `ghp_`, `gho_`, `ghs_` or `github_pat_` followed by 20 or more letters, digits or `_`
   - mail addresses, except those ending in `users.noreply.github.com`, `noreply@anthropic.com` or `example.com`. A `@2x` or `@3x`
     in a picture's name isn't one.

If the look finds something in today's files, don't change those files. Say in the report which file and which kind.

## Files you may touch

`tools/check.mjs` (new), and one line in `HANDOFF.md` under "Build and test" that says how to run it.

## Leave alone

Everything else, the tests above included. If one of them fails, report it and don't change it.

## It's done when

- `node tools/check.mjs` ends with 0 on the branch, or with 1 only for something real that you describe in the report.
- You've tried the look: a scratch file with an invented mail address and an invented token, staged with git, makes it fail with
  the right file, line and kind. Then unstage and delete the scratch file. It must not be in any commit.
- It takes under a minute.

## Report

