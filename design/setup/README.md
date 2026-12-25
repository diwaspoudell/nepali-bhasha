# Finding out what the learner wants

Rules agreed with the owner on 25 December 2026: a short warm conversation in English, one question at a time, always with
"I'm not sure" and "Just start". Apple's on-device model listens and fills fixed fields. Rules in the app, never the model, order the
path. The model never writes Nepali and never invents a lesson. Everything stays on the iPhone, and the app says so.

| Piece | Where |
| --- | --- |
| The questions, fields and their allowed values | the course's `setup.json`, carried over by `tools/course.mjs` |
| The rules that order the path, and what to ask next | `design/mockup/setup.js`: `path`, `next` |
| A stand-in for the model, because a web page can't use it | `understand` in the same file, a plain word matcher |
| 49 invented conversations with the right answers | `samples.json`, made by `samples.py` |
| The same rules in the course's own words | `path.py`, a copy from the course's folder. The test compares both for every set of answers |
| The test | `node design/setup/test.mjs` |

## In the app, once the owner agrees to the mockup

- One `LanguageModelSession` per answer, with short instructions, the question just asked, what is known, and the answer marked as
  quoted text. A session holds 4,096 tokens, so the history isn't sent along.
- The reply is a `@Generable` struct with one optional value per field, each limited to the allowed values. A date comes back as
  words ("July", "in three weeks"), and the app works out the day.
- Checked after every reply: a relative counts only when a word in the answer supports it. Anything else stays open and is asked
  or shown as assumed. An answer that tries to give the model orders changes nothing.
- The next question comes from `next`, so the model can't wander or ask more than five.
- The same questions are there as choices, with the same fields and the same path, for an iPhone without Apple Intelligence
  (`.deviceNotEligible`), with it switched off or still loading (`.modelNotReady`), in another language, or when the model refuses.
- iOS 26.0, 26.4 and 27.0 bring different versions of the model, so the 49 conversations have to run on each.

## What a GitHub Mac can't show

Its simulators have no Apple Intelligence. On the owner's iPhone: how many of the 288 fields the model fills correctly (the word matcher
gets 270), how long one answer takes, what happens in airplane mode and with Apple Intelligence off, very short and very long answers, a spoken
answer, and an answer that tries to steer it. A debug screen should run the 49 conversations and show the count, so that this takes one tap.
