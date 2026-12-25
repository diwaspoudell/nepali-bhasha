# A scene the learner asks for

A plan, not built. The owner's idea of 25 December: people say which situation they need, and get learning made for it. The scenes in this folder come first.

## What the learner sees

1. On the page between scenes: **Something else on your mind?** They type or say it in English, in their own words.
2. The app answers with one page. Either **a scene**: who's there, where, what they'll get to say, and *Go in*. Or **what it can't do yet**, by name: "I can help you ask what's wrong and whether they've
   taken medicine. I don't have doctors or symptoms yet." It never offers something that only looks near.
3. The scene plays like all the others. What's said in it counts in the same record.

## How it works, step by step

| Step | Who does it | What can go wrong, and what holds it |
| --- | --- | --- |
| 1. What do they want? | Apple's model on the phone reads their words and gives back ids from `CAN` and `L`, who is there, and what's missing in English. Only ids that exist can come back | It picks too much, or follows an order inside the request. Tried on `requests.json`: 100 requests, 15 for things that aren't there and 12 unsuitable or giving orders |
| 2. Is it enough? | A rule: at least one ability with its lines, and one of the people we have. Otherwise the honest page | The rule and not the model decides |
| 3. The scene | Rules build it from lines that exist: hello if they haven't met, two to four turns at the learner's level, the way `Standing` counts what's new, an open question at the end. Cues and meanings come from the lines' own entries | Turns that don't follow from each other. So a scene is put together from **whole turns and not from lines**: what they ask, the kinds of answer that make sense and what they say to each are one piece since the app goes by the meaning. Which turn can follow which is the one new thing to write down |
| 4. Who and where | One of the people and pictures we have. No new faces are made on the phone | |
| 5. What was missing | Kept on the phone: their words and what wasn't there. They see the list under *You* and can delete it | Nothing leaves the phone |

Lines that aren't in the course, matched from real phrases or translated on the phone, wait for the result of the test with a pass mark (lines that got past the phone's checks and are still wrong: at most 2 of
100, and none that's rude to an elder). Until then a scene uses only what the course has.

## Before a screen

- Step 1 against the 100 requests on an iPhone with Apple Intelligence, on the page for testers: the right abilities in 90 of 100, never a wrong one in more than 5, never anything for the 12 unsuitable ones.
- Steps 2 and 3 in `Core` with tests: every scene that comes out can be played by the invented learners, and none has more new lines than the speed allows.
- Then a mockup of the two pages for the owner.

## Later, and only thought through

A request could reach us, and new scenes could arrive without an app update. Both need a service, a changed privacy page and the owner's choice. Apple's CloudKit is the first to look at, because it comes with the
developer account.
