# 1. One command runs every check that needs no Mac

status: done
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


Done by Amuse, 25 December 2026. Branch `amuse/001-one-check` (from `new-start` 9991f3d), commit 57e6247.

What I did: added `tools/check.mjs` (plain Node, no packages, no network) and one line in `HANDOFF.md` under
"Build and test". Nothing else touched. It runs all five checks one after another, prints one line each
(name, ok/failed, seconds), shows a failed check's output, never stops at the first failure, and exits 1 if any failed.
The public-repo scan prints file, line and kind only, never the matching text, and skips binary files (zero byte in the
first 8,000 bytes) and `tools/check.mjs` itself.

What the check printed here (Node v24.22.1, about 7.5 seconds in all), exit 1 for one real thing:

```
setup: failed (0.15s)
output did not contain "0 differ from path.py"
stand-in: 39 of 49 conversations filled without a mistake, 278 of 294 fields right, the same path in 43
moments: ok (0.90s)
syntax: ok (2.69s)
json: ok (0.04s)
public-repo scan: ok (3.68s)
```

The setup test itself exits 0, but the `0 differ from path.py` line is missing because that comparison only runs when
`path.py` exists in the course folder the test looks in (`/mnt/project-files/nepali-coach/curriculum` by default), which
isn't in this repository or on this machine. Per the job I left the test alone. On a machine with that folder it should
print the line and the whole command should end with 0; nobody has run it there yet.

The scan found nothing in today's files. I tried the look as asked: a scratch file with an invented mail address on
line 1 and an invented GitHub token on line 2, staged with git, made the scan fail with
`scratch-check.txt:1: mail address` and `scratch-check.txt:2: GitHub token`. Then I unstaged and deleted it; it is in
no commit.

Unsure of: whether the setup check should instead pass when `path.py` is absent. I followed the job as written (the
output must contain the line), so on a machine without the course folder this command reports failed. Also, `AGENTS.md`
asks for a "Working on now" row in `HANDOFF.md` at every push, but this job allowed only one line there, under
"Build and test", so I didn't add the row.

### Review

By Claude, 25 December 2026: read, run, and merged into `new-start`. All five checks pass there. The failed setup check was a fault in this
job, not in the work: `path.py` wasn't in the repository. It is now (`design/setup/path.py`), so the command stands on its own.
Good call to leave the test alone and say so.
