# Short moments

**The owner turned this version down on 25 December 2026.** The feed isn't built further. The limits per day and what the research says
stay useful for what comes next.

The app opens on the next short moment, full screen, with a relative and sound. One thing to do in each, a swipe up for the next. Leave at any second.

- `design/mockup/moments.js`: which moment comes next. No screens in it.
- `design/mockup/family.js`, from "short moments": the screens, the swipe, the Lock Screen.
- `node design/moments/test.mjs [-v]`: over a thousand pretend learners over several days. `-v` prints what five of them meet.
- `ci/moments.js`: a pretend learner that plays the mockup itself.

The rules
1. The six steps of a call keep their order, cut into moments.
2. A new line returns after 2 more moments, after 5, and then on other days.
3. Swiping past never counts as knowing a line. It comes back.
4. Nothing is asked for before it was taught.
5. The call without help comes on a later day, before any review.
6. A break of ten minutes or a new day: up to three due lines first.
7. A call that was left goes on at the same turn.
8. Every day ends, also for someone who gets nothing right: four tries a line, with more help each time, then it waits for tomorrow.
   No streaks, points, reminders to keep a run going, or guilt.
9. The setup questions are moments too. Passing them gives the ready path.

The pictures show one call from both ends: the relative at home, and the learner on a train, in the kitchen or at a table. The same
picture never comes twice running (`SHOTS` and `FIT` in `family.js`).

Waiting for a yes on the mockup before the app's home screen is built this way.
