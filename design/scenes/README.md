# At their place: scenes, and how the next one is picked

25 December 2026. The owner asked for different life experiences, each chosen for what it teaches, and asked how a learner's stage of ability is worked out.
This replaces the family call as the shape of a lesson. A call can come back as one scene among others. **Not agreed yet: the owner plays it first.**

You've been let into one family and its street. The same people come back, each scene is about a minute, and what you say moves it on. It ends on something
they ask you that you may not have met yet. Not a feed: one scene, then a proper end, and you choose to go on.

| Scene | Who | What it asks of you | To follow | Answer or lead |
| --- | --- | --- | --- | --- |
| The first visit | Him | Gets harder until it's clear where you stand | rising | answer |
| Morning tea with her | Her | Say you've eaten and how you are, ask back | little | answer |
| He puts the paper down | Him | Say you've eaten and how work is, ask how he is | little | answer |
| She won't stop serving | Her | Accept food, praise it, say you're full | much | answer |
| The corner shop | A stranger | Say you're learning, say what you like | some | answer |
| She isn't herself today | Her | Ask what's wrong, look after her | some | lead |
| The one with the game | A child | Other word endings, ask things, show what's on your table (camera) | much | lead |

**26 December, after the owner played build 21:** "no one says namaste to family and constantly ask when are you coming". At home nobody says नमस्ते any more, and no scene ends on कहिले आउँछौ?
They open with खाना खायौ?, as in most of the calls home that `design/talk/OPENINGS.md` found. नमस्ते is taught where it belongs, with the stranger in the shop, and the first visit ends on food instead of goodbye.

## How the stage is worked out

There's no level and no score. For **each line** the app keeps what happened, and an ability ("say how you are", "help someone who isn't well") is as far along as
the weakest line it needs. Five steps: new, follows it, says it with help, says it alone, **says it alone in a scene they first met somewhere else**. Only
the last one counts as learned.

It comes from what someone does inside a scene. Nobody is tested, and nobody is asked how good they are.

| What happens | What it tells |
| --- | --- |
| The right line at once, nothing whispered | They follow it, and say it alone |
| The right line at the second go | They follow it. Not alone yet |
| Right after someone whispered it, or later in the same scene | They can say it with help. Nothing about following: the whisper gave the meaning away |
| They ask for help and pick what they'd want to say, in English | They follow it, and don't say it yet |
| They can't follow, or pick something that doesn't fit | Not yet |
| Another line than the one that fits | Once is nothing. Twice brings the help back |
| Put together silently, on mute | They know it. It isn't counted as said aloud until it's been heard |
| Silence, noise, or a line the app can't place | Nothing. After two silences it asks if they'd rather not talk |

**Following and speaking are kept apart**, because many people who grew up around Nepali follow far more than they say. That changes the next scene: how much
there is to follow in it, and whether they answer or have to lead.

**The first visit** is one talk that climbs: hello, how are you, have you eaten, lots of work, what did you do yesterday. It stops after two in a row that
someone can't follow. After two that they follow but can't say, it stops asking them to speak and goes on with following alone. A beginner is out after
three lines. It always ends on something they can do: नमस्ते, which is goodbye too.

## How the next scene is picked

1. **Allowed**: everything it needs is at least followed, and it holds no more new lines than the speed allows: relaxed 2, steady 3, fast 5. If nothing new fits, the
   smallest step above it is allowed, so a slower speed shuts nothing away.
2. **Best**: as much new as fits, lines they follow but don't say yet, abilities that worked with one person only, lines that would fade by now,
   and a scene that matches how much they follow and say. Not the last scene again, and not one that repeats the talk they've just had.
3. In the app, Apple's model picks from the top of that list by what the learner said they want. It never makes one up. The mockup takes the first one.

A line that worked comes back after 1, 2, 4, 8 and then 16 scenes. Nothing counts days. Changing the speed forgets nothing. Skipping ahead is the same first visit
again: whoever answers more starts further on.

The rules are `stage.js`, the scenes `scenes.js`. `node design/scenes/test.mjs` plays eight invented learners through 30 scenes each: a beginner, one who struggles, one who
never speaks, one in a noisy room, one who follows more than they say, a quick one, one who claims too much, and one on mute.

## What it can't judge

- **How good someone's accent is.** It knows what was meant, not how well it was said. The page says so.
- **Free talk.** A good answer that isn't one of the course's lines can't be recognised. It's then "I couldn't make that out, that's on me", and counts for nothing.
- **A lucky guess** out of three meanings. One right pick only means "follows it", and the next scene corrects it.

## What stands behind it

How much was read is in the last column. "Summary" means the abstract or a page about it, not the paper.

| Idea | What was found | How sure | Read |
| --- | --- | --- | --- |
| Learning through situations with something to get done | 52 studies, d 0.93 ([Bryfonski and McKay 2019](https://eld.bl.uk/catalog/100089188607_0x000001)). A later paper in *Studies in Second Language Acquisition* asks for caution with reviews like this one | Good, size uncertain | Summary |
| Fitting the level to the learner | 16 trials, 0.35 where the level is adapted, 0.18 overall ([Major et al. 2021](https://eprints.whiterose.ac.uk/176999)). Learners were 6 to 15, **not adults** | Fair | Summary |
| A talk that climbs, and ends on something easy | The ACTFL interview goes back and forth between what someone holds and one step above it, may use a role play, and winds down on something easy ([ACTFL guide 2024](https://www.actfl.org/uploads/files/general/OPI_Familiarization_Guide_2024_FINAL.pdf)). Trained people run it for up to half an hour. Ours is two minutes and only a first guess | Good for the shape, not for the precision | Summary |
| Following and speaking kept apart | 1,732 people who grew up around a language: 68% called their listening advanced, 44% their speaking ([Carreira and Kagan 2011](https://hwpi.harvard.edu/files/heritagespanish/files/carreira_kagan_survey_0.pdf)). They rated themselves | Good | Whole |
| What people say about their own level isn't used | 67 studies: it fits their real level only partly, r 0.47 ([Li and Zhang 2021](https://eld.bl.uk/catalog/100119085133_0x000001)) | Good | Summary |
| Changing what's said, not only the place | Varied sentences: 52% against 43% recalled, for sentences seen before. No gain on new ones ([48 and 44 bilinguals](https://www.mdpi.com/2227-7102/15/9/1264)) | Mixed | Summary |
| Another place alone | No difference ([46 students](https://pmc.ncbi.nlm.nih.gov/articles/PMC9688041)) | So a scene must change what's said and needed | Summary |
| Recall before help, and coming back later | Strong, in the course's own studies. They measured hours and days, and we count scenes | Strong, our version isn't tested | In the course's evidence list |
| "Learned" means it worked in a scene they first met elsewhere | Follows from the two rows on variety | Our judgement | |
| 2, 3 or 5 new lines, the exact steps back to a line, that an open question at the end brings people back | | **Our guess** | |

## What's real in the mockup, and what is acted out

- **Real**: the rules above, listening through the microphone (a simple comparison with computer voices on the page. It placed 76 of 76 lines from four computer voices it hadn't stored; no human voice has been tried, and the app's Nepali model is much stronger), answering
  silently, the learner's own word for her, the three speeds.
- **Acted out**: the camera always looks at the same table and always finds the tea. Apple's model isn't there: the rules pick.
- "See it as somebody else" is only in the mockup, to feel how the choice differs.
- Every Nepali line is one of the course's, spoken by a computer voice, and nobody who grew up with Nepali has checked them. Nobody in the pictures is real.
- One line is used in two ways: नमस्ते for hello and for goodbye. That's to be asked too.

## Playing it

`node tools/scenes.mjs OUT` puts the page together. `node ci/scenes.mjs quick 393 750 OUT 2` plays it as an invented learner and photographs every step.
