# The people and places

Computer-made pictures. **Nobody in them is real**, and the app says so in its credits. Drawn with FLUX.2 klein 4B
(Apache 2.0) on an ordinary processor: about a minute for a new picture, up to three with a reference picture.

| Name | Who or what |
| --- | --- |
| `a`, `b`, `c` + `1 open away shrug lean call door` | The three drivers. `a1` is driver one waiting; the others are redrawn from it |
| `k-` + `rest ask glad serve lean` | The partner's mother, redrawn from `k1` |
| `v` + `1 ask glad hello`, `f` + `1 ask glad` | The mother and the father on the family calls |
| `v` + `tea window ear laugh`, `f` + `tea ear` | The same two in other moments of the day. The text on his newspaper was blurred by hand |
| `v` + `dine serve dine-glad ill ill-glad` | The same mother at dinner, and unwell on the sofa (`design/scenes`) |
| `n` + `rest glad` | The family's granddaughter, about eight, on the carpet with a phone |
| `s` + `rest show` | The woman who keeps the corner shop |
| `me-phone me-train me-kitchen` | The learner's side of a call: a table, a train, a stove. No face, so it can be anyone |
| `house ride sky arrive table self` | Places, the passenger in the next seat, the camera page and the video page |
| `intro clinic tea third` | Covers of scenes that can't be played yet |

`pictures/` has the finished pictures, `faces/` the face crops with an open mouth (`-m`) and closed eyes (`-e`).

## Adding or changing one

You need the model folder as `m/` (black-forest-labs/FLUX.2-klein-4B) and Depth-Anything-V2-Small as `da/`, both from
Hugging Face, plus `torch diffusers transformers pillow opencv-python-headless<5`. Then, in this folder:

1. Add or edit the job in `jobs.json` and delete the old picture. `python 1-prompts.py jobs.json`, then
   `python 2-draw.py jobs.json`. They skip whatever exists. The two are separate because both don't fit in 16 GB.
2. **Look at the picture**: hands, gestures, anything that reads as text, number plates. First tries often overact, so
   ask for something calmer. The plates on driver two's taxi and in `arrive` were painted blank by hand afterwards.
3. `python 3-faces.py pictures/NAME.jpg`, `python 4-patches.py NAME`, then 1 and 2 again with `patches.json`. If the
   head is tilted, check the box in `faces.json` by eye.
4. `python 5-pack.py ../mockup/street-a.js a1=a-wait a-open a-away a-shrug a-lean a-call a-door` (same for `street-b`
   and `street-c`; `kitchen.js`: the five `k-`; `places.js`: `house ride sky arrive table self`; `calls.js`: `v1=v-rest v-ask v-glad v-hello f1=f-rest f-ask f-glad`; `shots.js`: `v-tea f-tea v-window v-ear f-ear v-laugh me-phone me-train me-kitchen`; `covers.js`:
   `intro=c-intro clinic=c-clinic tea=c-tea third=c-third`).
   For the scenes: `5-pack.py ../scenes/people-2.js` with the five `v-`, and `../scenes/people-3.js` with the `n-`, the `s-` and `tea-near` (a close cut of `tea`: 290, 200 to 590, 800, made 640 wide).
   Each picture gets a strip below it with the mouth, the eyes and a depth map, which `film.js` puts back in place.
   `focus.json` says which part must stay in view.
5. A tilted head: `5-pack.py` cuts the mouth and the eyes from fixed places, so one eye may stay open. Read their middles off the picture and
   run `python 6-recut.py f-tea 283 276 298 212` (needs only opencv). **Look at a whole blink and an open mouth of every new picture.** The test
   `bothEyesCloseInABlink` catches a wink.

Never put a real person in here, and no readable words.
