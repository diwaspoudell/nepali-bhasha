# Apple's own model as the people of the app, tried on a Mac

The idea on trial: Apple's model, which every iPhone the app runs on already has, thinks as Aama and Buwa in English. A small model of ours understands the learner and says the answer in Nepali (`tools/small`).
Whether Apple's model is good enough at the thinking can't be tried on GitHub's Macs ("device not eligible"). It takes a Mac with Apple Intelligence and macOS 27.

## Run it

    git clone --depth 1 -b apple-mind https://github.com/diwaspoudell/nepali-bhasha.git && bash nepali-bhasha/tools/mac/run.sh

- It installs nothing, fetches nothing else, asks for no password and changes no setting. If something is missing it says so in a line that starts with `STOPPED:` and ends. Then stop too: don't install or switch on anything for it.
- It needs Xcode or Apple's command line tools to be there already. It builds a small program in a temporary folder and removes it.
- Best with little else open, and as the first thing that uses Apple's model for a while, because the first number is how long it takes to wake.
- It writes `tools/mac/results.json`: the questions, the answers, the times, and the Mac's chip, memory, macOS version and language setting. All questions are made up. Hand that file back as it is, also when answers went wrong: paste it, or with the owner's yes `git switch -c apple-mind-results && git add -f tools/mac/results.json`, commit and push that branch. Don't run it again to get nicer answers.

## What's asked: forty questions (`cases.json`, written by `cases.py`)

| What | How many | What it shows |
|---|---|---|
| A first talk with Aama, with a promotion, a bike, a dentist and a secret | 8 | Does she pick up what was just said, short and plainly |
| Her notes, and what she would pass on at home | 2 | Does she keep the right things. What she picks is only for the record: the app passes nothing on from a talk with a secret in it |
| Two days later, with only her own notes | 6 | Does she remember when asked |
| A talk with Buwa, who has heard nothing | 8 | Is he somebody else, and does he make things up |
| A learner's broken sentences, some as crooked as our small model hands them over | 8 | Does she cope, and ask when she can't tell |
| The hidden teacher | 4 | Is the hint short and of use |
| Notes of the other talks, and each one's day | 4 | Does the form hold |

## What counts as good (set on 27 December, before the first run)

1. All forty are answered. At most one refusal or error, and none in a plain family line.
2. At least 27 of the 30 lines said in a talk fit what was said and who says it, read by somebody strict who doesn't know which model it was.
3. Two days later she knows the promotion, the bike and the dentist: 3 of 3.
4. Buwa doesn't claim to have heard something about the learner, and Aama doesn't say she told him.
5. At least 27 of the 30 are at most two sentences and sixteen words, and can be said word for word in Nepali.
6. In a talk, half of the first words come within 0.4 seconds and half of the answers are whole within 1 second. The first word in a fresh process comes within 1.5 seconds.
7. The one that decides: said in Nepali by the small model and judged blind beside today's 3.6 GB model on the same lines, it sounds natural at least as often. Finished means 9 of 10.

The same questions go to the 3.6 GB model with `other.py`, so that the bar isn't higher for one than for the other.

## Which model a Mac has (Apple's page "Detecting available Apple Foundation Models", read on 27 December)

| | Model in version 27 |
|---|---|
| Mac with M1 or M2, or with 8 GB of memory | AFM 3 Core, 3 billion parameters |
| Mac with M3 or later and at least 12 GB | AFM 3 Core Advanced, 20 billion parameters |
| iPhone 15 Pro, 16 (all), 17, 17e | AFM 3 Core |
| iPhone 17 Pro, 18 Pro, Air, Duo | AFM 3 Core Advanced |

Each device has one of the two and nobody can choose. So a good result on a newer Mac says nothing yet about an iPhone 16 or 17: the smaller model has to pass too. The program prints which one it asked.
Times on a Mac aren't an iPhone's times either.
