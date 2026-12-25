# Where the course runs out

Course 2026-12-25b: 6 scenes (tea, paper, dinner, shop, ill, child), 13 abilities. Invented learners only, fixed seeds, so this report is the same every time it is made: `node tools/gaps.mjs`.

The learner kinds are the ones in `design/scenes/test.mjs`, played the same way: the first visit, then always the rules' first choice of scene and the first fitting line, at one fixed speed. “Runs out” means nothing new and nothing in another place is left; it does not mean the learner can do everything, and the levels at that point stand in the table. People are counted by voice: the same voice is the same person. The first visit is not a scene, but it is a place.

## 1. Where it runs out

| Learner | Speed | Scenes before nothing new or in another place is left | Last scene with something new | Last scene that took an ability somewhere new | Levels then |
| --- | --- | --- | --- | --- | --- | --- |
| beginner | relaxed | 6 | 6 | 3 | hello 4, well 2, askwell 2, ate 2, day 0, past 0, offer 2, taste 2, like 2, learning 2, name 2, care 2, kid 2 |
| beginner | steady | 6 | 6 | 3 | hello 4, well 2, askwell 2, ate 2, day 0, past 0, offer 2, taste 2, like 2, learning 2, name 2, care 2, kid 2 |
| beginner | fast | 6 | 6 | 3 | hello 4, well 2, askwell 2, ate 2, day 0, past 0, offer 2, taste 2, like 2, learning 2, name 2, care 2, kid 2 |
| struggling | relaxed | 26 | 26 | — | hello 2, well 2, askwell 2, ate 2, day 0, past 0, offer 2, taste 2, like 2, learning 2, name 2, care 2, kid 2 |
| struggling | steady | 14 | 14 | — | hello 2, well 2, askwell 2, ate 2, day 0, past 0, offer 2, taste 2, like 2, learning 2, name 2, care 2, kid 2 |
| struggling | fast | 30 | 30 | — | hello 2, well 2, askwell 2, ate 2, day 0, past 0, offer 2, taste 2, like 2, learning 2, name 2, care 2, kid 2 |
| silent | relaxed | not in 200 | 200 | — | hello 0, well 0, askwell 0, ate 0, day 0, past 0, offer 0, taste 0, like 0, learning 0, name 0, care 0, kid 0 |
| silent | steady | not in 200 | 200 | — | hello 0, well 0, askwell 0, ate 0, day 0, past 0, offer 0, taste 0, like 0, learning 0, name 0, care 0, kid 0 |
| silent | fast | not in 200 | 200 | — | hello 0, well 0, askwell 0, ate 0, day 0, past 0, offer 0, taste 0, like 0, learning 0, name 0, care 0, kid 0 |
| noisy | relaxed | not in 200 | 200 | — | hello 0, well 0, askwell 0, ate 0, day 0, past 0, offer 0, taste 0, like 0, learning 0, name 0, care 0, kid 0 |
| noisy | steady | not in 200 | 200 | — | hello 0, well 0, askwell 0, ate 0, day 0, past 0, offer 0, taste 0, like 0, learning 0, name 0, care 0, kid 0 |
| noisy | fast | not in 200 | 200 | — | hello 0, well 0, askwell 0, ate 0, day 0, past 0, offer 0, taste 0, like 0, learning 0, name 0, care 0, kid 0 |
| listener | relaxed | 7 | 6 | 7 | hello 4, well 4, askwell 4, ate 2, day 1, past 1, offer 2, taste 2, like 2, learning 2, name 2, care 2, kid 2 |
| listener | steady | 5 | 5 | 2 | hello 4, well 2, askwell 2, ate 2, day 1, past 1, offer 2, taste 2, like 2, learning 2, name 2, care 2, kid 2 |
| listener | fast | 5 | 5 | 2 | hello 4, well 2, askwell 2, ate 2, day 1, past 1, offer 2, taste 2, like 2, learning 2, name 2, care 2, kid 2 |
| quick | relaxed | 5 | 5 | 2 | hello 4, well 4, askwell 2, ate 4, day 3, past 3, offer 2, taste 2, like 2, learning 2, name 2, care 2, kid 2 |
| quick | steady | 5 | 5 | 2 | hello 4, well 4, askwell 2, ate 4, day 3, past 3, offer 2, taste 2, like 2, learning 2, name 2, care 2, kid 2 |
| quick | fast | 5 | 5 | 3 | hello 4, well 4, askwell 2, ate 4, day 3, past 3, offer 2, taste 2, like 2, learning 2, name 2, care 2, kid 2 |
| overclaims | relaxed | 6 | 6 | 2 | hello 2, well 2, askwell 2, ate 2, day 0, past 0, offer 2, taste 2, like 2, learning 2, name 2, care 2, kid 2 |
| overclaims | steady | 7 | 6 | 7 | hello 2, well 2, askwell 2, ate 2, day 0, past 0, offer 2, taste 2, like 2, learning 2, name 2, care 2, kid 2 |
| overclaims | fast | 6 | 6 | 3 | hello 2, well 2, askwell 2, ate 2, day 0, past 0, offer 2, taste 2, like 2, learning 2, name 2, care 2, kid 2 |
| muted | relaxed | 6 | 6 | — | hello 2, well 2, askwell 2, ate 2, day 0, past 0, offer 2, taste 2, like 2, learning 2, name 2, care 2, kid 2 |
| muted | steady | 6 | 6 | — | hello 2, well 2, askwell 2, ate 2, day 0, past 0, offer 2, taste 2, like 2, learning 2, name 2, care 2, kid 2 |
| muted | fast | 6 | 6 | — | hello 2, well 2, askwell 2, ate 2, day 0, past 0, offer 2, taste 2, like 2, learning 2, name 2, care 2, kid 2 |

Levels: 0 new, 1 follows it, 2 with help, 3 alone, 4 alone somewhere new.

## 2. Abilities with too few scenes

| Ability | Scenes | People | Listen/lead | In the first visit |
| --- | --- | --- | --- | --- |
| hello — say hello | 3 (tea, paper, shop) | 3 | 1/1, 1/1, 2/1 | yes |
| well — say how you are | 2 (tea, paper) | 2 | 1/1, 1/1 | yes |
| askwell — ask how someone is | 2 (tea, paper) | 2 | 1/1, 1/1 | no |
| ate — say you've eaten | 1 (paper) | 1 | 1/1 | yes |
| day — talk about your day | 0 | 0 | — | yes |
| past — say what you did | 0 | 0 | — | yes |
| offer — answer when someone serves you | 1 (dinner) | 1 | 3/1 | no |
| taste — praise the food | 1 (dinner) | 1 | 3/1 | no |
| like — say what you like | 1 (shop) | 1 | 2/1 | no |
| learning — say you're learning Nepali | 1 (shop) | 1 | 2/1 | no |
| name — say what something is | 1 (child) | 1 | 3/3 | no |
| care — help someone who isn't well | 1 (ill) | 1 | 2/3 | no |
| kid — chat with a child | 1 (child) | 1 | 3/3 | no |

One scene or one person is not enough: the last step needs a second place, so an ability in one scene and not in the first visit can never reach it.

## 3. Levels without a scene

| Listen | Lead | Scenes at exactly that pair | Reached by | Of 500 invented learners |
| --- | --- | --- | --- | --- |
| 1 | 1 | tea, paper | beginner at relaxed, beginner at steady, beginner at fast, struggling at relaxed, struggling at steady, struggling at fast, silent at relaxed, silent at steady, silent at fast, noisy at relaxed, noisy at steady, noisy at fast, overclaims at relaxed, overclaims at steady, overclaims at fast | 314 |
| 1 | 2 | none | — | 0 |
| 1 | 3 | none | — | 0 |
| 2 | 1 | shop | beginner at relaxed, beginner at steady, beginner at fast, struggling at relaxed, struggling at steady, struggling at fast, overclaims at relaxed, overclaims at steady, overclaims at fast, muted at relaxed, muted at steady, muted at fast | 250 |
| 2 | 2 | none | — | 0 |
| 2 | 3 | ill | — | 0 |
| 3 | 1 | dinner | beginner at relaxed, beginner at steady, beginner at fast, struggling at relaxed, struggling at steady, struggling at fast, listener at relaxed, listener at steady, listener at fast, overclaims at relaxed, overclaims at steady, overclaims at fast, muted at relaxed, muted at steady, muted at fast | 312 |
| 3 | 2 | none | listener at relaxed | 125 |
| 3 | 3 | child | quick at relaxed, quick at steady, quick at fast | 187 |

A pair with a scene that nobody reaches is not a gap yet, and a pair nobody reaches needs no scene: only a reached pair with no scene stands in the gaps below.

## 4. Wants without a scene

- **everyone at home** (everyone at home): tea (fine, how); paper (fine, how). asking how someone is, and answering; nobody asks after the rest of the house.
- **your own life** (showing my life): shop (like, nothot); child (tea). talking about your day, what you did, what something is, what you like.
- **food** (food and cooking): paper (ate); dinner (okay, tasty, full); shop (like, nothot). having eaten, answering when served, praising food, saying what you like.
- **each other's week** (their week and mine): no scene. talking about your day and what you did; asking about theirs has no line at all.
- **how they feel** (health and feelings): tea (fine, how); paper (fine, how); ill (what, med, take). helping someone who isn't well, asking how someone is, saying how you are.
- **the children** (children): child (hikid, doing, playing). chatting with a child.
- **visits** (visits and plans): no scene. no ability is about a visit or a plan; their side asks when you're coming, and the learner has no answer line.

Which abilities serve a want is a judgement, written in `tools/gaps.mjs` so it can be argued with. A scene serves a want when it holds a learner's line of one of those abilities; the lines stand in brackets.

## 5. Lines that hold people up

500 invented learners, every kind and speed in turn, fixed seeds, 30 scenes each. After that, for every ability a learner has started and not finished, the weakest line in it: the best line of the weakest group. Learners who never start an ability say nothing about its lines and are not counted for it.

| Line | Ability | Learners held back | Of those, follows it (level 1) | With help (level 2) | Alone in one place (level 3) | Scenes it stands in |
| --- | --- | --- | --- | --- | --- | --- |
| full — I'm full, really | offer | 374 | 0 | 187 | 187 | dinner |
| okay — All right | offer | 374 | 0 | 187 | 187 | dinner |
| like — I like it | like | 373 | 0 | 186 | 187 | shop |
| tasty — It's delicious! | taste | 373 | 0 | 186 | 187 | dinner |
| learning — I'm learning | learning | 372 | 0 | 185 | 187 | shop |
| med — Have you taken medicine? | care | 371 | 0 | 184 | 187 | ill |
| take — Do take some, okay? | care | 371 | 0 | 184 | 187 | ill |
| what — Oh, what's wrong? | care | 371 | 0 | 184 | 187 | ill |
| tea — Tea | name | 367 | 0 | 180 | 187 | child |
| doing — What are you doing? | kid | 362 | 0 | 175 | 187 | child |
| hikid — Hello! Are you well? | kid | 362 | 0 | 175 | 187 | child |
| playing — Oh, what are you playing? | kid | 362 | 0 | 175 | 187 | child |
| ate — Yes, I've eaten | ate | 312 | 0 | 187 | 125 | paper |
| fine — I'm well | well | 187 | 0 | 187 | 0 | tea, paper |
| how — Are you well? | askwell | 187 | 0 | 187 | 0 | tea, paper |
| namaste — Hello | hello | 187 | 0 | 187 | 0 | tea, paper, shop |
| busy — Yes, a lot of work | day | 124 | 62 | 0 | 62 | none |
| out — I went out with a friend | past | 124 | 62 | 0 | 62 | none |

Read the split, not only the total: a line that stands in one scene holds back everyone who starts it, because the last step needs a second place, so the differences between those lines are only who started them. The kinds decide the rest: nobody who is silent or in a noisy room is counted, and the learners still at “with help” after thirty scenes are the struggling, overclaiming and muted kinds. A line that is never the first fitting line in its turn never stands here at all, however hard it is.

## The gaps, most learners stopped first

The mix of kinds is even and wants are dealt evenly, so the order says where a new scene helps most among invented learners, not how many real people it stops.

1. **The line “Yes, I've eaten” (ate) holds “say you've eaten” back, although it stands in 1 scene.** 312 of the 500 whose weakest line in that ability it is after 30 scenes (187 still with help, 125 alone in one place). A new scene has to need “Yes, I've eaten” again, with a different person, so it is met somewhere it was not learned. The plan for later lessons was not checked here: give it with `--plan <file>`.

2. **The course runs out of new lines almost at once.** 305 of the 500 who have nothing new and nowhere new left after ten scenes or fewer (the rest who run out take longer, and silent and noisy learners never do, because nothing is ever learned). A new scene has to bring lines or an ability the course does not have yet, with a person the learner already knows, at the listen and lead levels learners actually reach. The plan for later lessons was not checked here: give it with `--plan <file>`.

3. **7 abilities stand in one scene with one person each, so none of them can reach the last step: “answer when someone serves you” (dinner), “praise the food” (dinner), “say what you like” (shop), “say you're learning Nepali” (shop), “say what something is” (child), “help someone who isn't well” (ill), “chat with a child” (child).** 187 of the 500 who end 30 scenes saying at least one of them alone in its one place, with no second place to make it theirs. A new scene has to let the learner do at least one of these with a different person in a different place, so it can be said alone somewhere new. The plan for later lessons was not checked here: give it with `--plan <file>`.

4. **No scene fits listen 3, lead 2.** 125 of the 500 who reach listen 3, lead 2 in 30 scenes and are offered a scene made for other levels. A new scene has to ask for listen 3 and lead 2: that much to follow, and taking some of the lead. The plan for later lessons was not checked here: give it with `--plan <file>`.

5. **“talk about your day” and “say what you did” are met in the first visit and in no scene.** 124 of the 500 who start at least one of them in the first visit and can take it no further in 30 scenes. A new scene has to let the learner talk about your day and say what you did with someone they know, more than once and in more than one place. The plan for later lessons was not checked here: give it with `--plan <file>`.

6. **Wanting to talk about each other's week has no scene.** 71 of the 500 dealt that want in an even split; none of them is served a scene for it. A new scene has to be about each other's week, with lines the learner can say about it, not only lines they hear. The plan for later lessons was not checked here: give it with `--plan <file>`.

7. **Wanting to talk about visits has no scene.** 71 of the 500 dealt that want in an even split; none of them is served a scene for it. A new scene has to be about visits, with lines the learner can say about it, not only lines they hear. The plan for later lessons was not checked here: give it with `--plan <file>`.

