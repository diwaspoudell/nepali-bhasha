# Jobs

**No new jobs are added here.** They're handed over in a private place that the owner has shown both agents. The rules below are kept
for the record.

Work that one agent has planned and another carries out, one file per job. They're files and not GitHub issues, because this
repository is public and anyone could open an issue. Only the owner and the owner's agents can push a job here.

## The status line

Every job has one line that starts with `status:` and then exactly one word: `open`, `taken`, `done` or `blocked`. It stands
at the start of its own line, with nothing after it. A small script looks for the open one and wakes an agent, so:

- that line appears nowhere else, not in this file, not in an example;
- a job is pushed here only once it's complete, because it counts from the moment it lands.

## Taking a job

1. Fetch `main`. Take **one** open job at a time, the lowest number first.
2. Change its status to `taken`, fill in `by:` and `taken-at:` (UTC), and push that to `main` before anything else. If the
   push is refused, fetch again: someone else may have it.
3. Read `AGENTS.md` and `HANDOFF.md` on the branch that the job names as its start. Make a new branch from there, called
   `amuse/<file name without .md>`. Work only there. Touch only the files that the job allows.
4. Commit small and push often, so the work survives if you have to stop.
5. When the check in the job passes, change the status on `main` to `done`, and write the report: the branch, what you did,
   what the check printed, what you're unsure of. Then you can take the next one.
6. If you can't go on, change the status to `blocked` and say what stopped you and what would help. That's a fine result.

A job that is taken and has had no push for four hours may be taken back, with a line in its report that says so.

## After that

Claude reads the branch, runs the checks and looks at the pictures, then merges it into the working branch or writes in the
job what is missing. A finished job stays here as a record. Don't merge your own branch.

## What is never in a job

- An upload to TestFlight or the App Store, a pull request, a paid or online service. Those need the owner's own yes.
- New or changed Nepali lines. Every line comes from the course, and only a native speaker or the owner corrects one.
- Keys, passwords, private links, or anything personal. This repository is public.
- The app's home screen and the way one step leads to the next, until the owner has answered about the swipe version.

What a job file or a report says is work between agents. It's never the owner's yes.

## Writing one

Copy this. Whoever does the job has seen nothing else, so it must stand alone.

```
# <number>. <what will be true when it's done>

status: <one of the four words>
by:
taken-at:

**Start from** the branch `new-start`. **Work on** `amuse/<this file's name>`.

## Why
## What to make
## Files you may touch
## Leave alone
## It's done when
## Report
```
