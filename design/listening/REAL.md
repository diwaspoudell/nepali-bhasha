# Listening on recordings of real people

Run 26 December 2026 with `tools/listening/real.py`: the model in
`ci/model.sh` (AI4Bharat's Nepali IndicConformer, ONNX int8) and the limits
as they are in `tools/listening/cost.py` (wanted line 2.5 a letter, another
line 1.75). Each recording's written words stand in for the line asked for,
among 18 others of a similar length from the same collection. Counts by
group are in `real.json` (9,570 bytes); no recording is in this repository.
There is no one number over all collections, on purpose: they differ in who
spoke, how, and whether the model may have learned from them.

## Did the model learn from it?

The released model's card names no training data at all
(https://huggingface.co/ai4bharat/indicconformer_stt_ne_hybrid_ctc_rnnt_large,
read 26 December 2026: architecture and usage only). The IndicVoices paper
(https://arxiv.org/abs/2403.01926) says its IndicASR was built using
IndicVoices, trained only on IndicVoices training data. That makes
IndicVoices **yes**. It does not prove the released checkpoint is that same
training run, so for every other collection the honest answer is **can't
tell**, not no — and they are counted apart below. The one **no** has no
audio in it yet, so it can't be tested on. There is no usable "no"
collection: that is a finding, not a choice. (Kathbath and IndicTTS were
checked too; neither has Nepali.)

## The collections

| Collection (address) | Who made it | Licence, in its own words | People / hours | How recorded; phrases or sentences | Learned from it? |
| --- | --- | --- | --- | --- | --- |
| FLEURS `ne_np` (https://huggingface.co/datasets/google/fleurs) | Google | "cc-by-4.0"; "All datasets are licensed under the Creative Commons license (CC-BY)" | test: 726 recordings, 2.28 h, no speaker labels, every one labelled male; ~12 h in the language | read whole sentences (FLoRes), 1–3 recordings a sentence | can't tell |
| OpenSLR SLR54 (https://www.openslr.org/54) | Google, collected in Nepal 2015 | "Attribution-ShareAlike 4.0 International" | 157,905 recordings, 165 h, 527 speakers (counted in its index) | native-speaker volunteers, portable consumer electronics, reasonably quiet; mostly 2–3-word phrases | can't tell |
| OpenSLR SLR43 (https://www.openslr.org/43/) | Google, collected in Nepal | "Attribution-ShareAlike 4.0 (CC BY-SA 4.0)" | 2,064 recordings, ~2.8 h, 18 women (counted in its index) | high-quality TTS recordings, read whole sentences | can't tell |
| OpenSLR SLR143 (https://www.openslr.org/143/) | Khadka et al. (SIGUL 2023) | "Attribution-ShareAlike 4.0 (CC BY-NC-SA 4.0)" — words and code disagree; the NC code is why it isn't used here | 1 man, 1 woman, ~1.25 h | read whole sentences for TTS | can't tell |
| Common Voice, Nepali 28.0 (https://mozilladatacollective.com/datasets/cmxntzxrv005s06mnkb8ycz8q) | Mozilla / volunteers | "released under the Creative Commons Zero (CC-0) licence. By downloading this data you agree to not determine the identity of speakers" | 1,873 clips, 2.18 h, 66 speakers | volunteers reading sentences on their own devices | can't tell; needs the owner (account) |
| IndicVoices (https://huggingface.co/datasets/ai4bharat/IndicVoices) | AI4Bharat | CC BY 4.0 | Nepali ~106 h (100 h train + 5 h held out in the paper) | read, extempore and conversational, in the field | **yes** (paper); needs the owner (gated) |
| IndicVoices-R (https://huggingface.co/datasets/ai4bharat/indicvoices_r) | AI4Bharat | CC BY 4.0 | Nepali 104.31 h | cleaned IndicVoices audio for TTS | can't tell (derived from IndicVoices; exact overlap not shown); needs the owner (gated) |
| Rasa (https://huggingface.co/datasets/ai4bharat/Rasa) | AI4Bharat | "CC-BY-4.0" | Nepali 2 speakers (1 woman 28.74 h, 1 man 26.36 h) | studio, expressive read sentences | can't tell; needs the owner (gated) |
| Vaani (https://vaani.iisc.ac.in/) | IISc / ARTPARK | CC BY 4.0 | Nepali a small transcribed part of 31,278 h / 156K speakers in 105 languages | spontaneous, image-prompted talk | can't tell; needs the owner (gated) |
| nepali-speech (https://github.com/Samir-Khadka/nepali-speech) | Samir Khadka | dataset "CC0 1.0 Universal" | nobody yet: "No dataset has been published yet, and no audio has been collected yet" | planned: read prompts, web/Telegram | **no** — nothing to learn from, nothing to test on |
| Nepali Spoken Corpus, ELRA-S0368 (http://catalog.elra.info/product_info.php?products_id=1219) | ELRA catalogue | research / not-for-profit terms through the catalogue | 31 h 26 min, speakers not stated | natural social activities, whole talk | can't tell; needs the owner |
| Nepali Sentence Aligned Speech Corpus (https://data.ldcil.org/nepali-sentence-aligned-speech-corpus) | LDC-IL | paid catalogue item, no open licence stated | 346 speakers (187 women, 159 men), 43 h | read sentences, on field | can't tell; needs the owner |
| ILPRL KU Nep_DS (https://huggingface.co/datasets/kiranpantha/ILPRL_KU_Nep_DS) | Kathmandu University lab | no licence stated on the card | 6,262 recordings, hours/speakers not stated | not stated | can't tell; needs the owner (gated) |

OpenSLR's resource list has exactly three Nepali speech collections —
SLR43, SLR54, SLR143 (https://www.openslr.org/resources.php). The first
three rows are the ones that download without an account under a licence
that allows this use, so they are the ones tested.

## English speakers learning Nepali

Looked for properly — learner/non-native Nepali corpora, university
collections, teaching-material recordings — and found nothing we may use.
Teaching audio (Peace Corps, Cornell primer, commercial courses) is native
speakers reading, with no licence for this and no learner voices. The one
accent corpus found is the other way round: Nepali-accented English
(https://arxiv.org/abs/2611.28263). So nothing takes its place: how a real
English-speaking learner is understood waits for the owner on a real
iPhone, exactly as 006 left it.

## What was run

842 recordings: FLEURS test a seeded sample of 120 of its 533 clean
(no digits, no Latin) recordings; SLR54 from one of its sixteen zips, all
15 one-word phrases in it and 200 each of two, three and more words (615
recordings, 352 labelled speakers); SLR43 six recordings from each of its
18 women (107). Every test once in quiet and once with three other people
of the same collection behind it, together 10 dB softer. "Right" is the
words that were said among 18 others; "wrong" is a line that wasn't said
among 19 that don't include it; "nearly" is the wanted line differing in
one word or only in the verb's ending; "scene" is one of the 19 learner
lines in `design/scenes/scenes.js` wanted in turn. Wrong and scene count
a recording that passed as any of the 19.

| Collection, who | Quiet: right / wrong passed / nearly passed / scene passed | Voices behind: same |
| --- | --- | --- |
| FLEURS, 120, all labelled male, speakers unlabelled | 120/120, 0/120, 120/120, 0/120 | 115/120, 0/120, 115/120, 0/120 |
| SLR54, 615, 352 speakers, gender not stated | 615/615, 0/615, 283/615, 0/615 | 586/615, 0/615, 311/615, 0/615 |
| SLR43, 107, 18 women | 105/107, 0/107, 99/107, 0/107 | 105/107, 0/107, 99/107, 0/107 |

No wrong line passed, in either condition, in any collection — so there
are no ten wrong lines to show; `real.json`'s list of them is empty. The
misses on the right line are all "nothing", never another line.

By length, the voices behind hurt short phrases: SLR54 one word 15/15
quiet, 11/15 behind; two–three words 400/400, 378/400; more words 200/200,
197/200. FLEURS and nearly all of SLR43 are more-words sentences. By man
or woman there is nothing to compare: FLEURS here is all labelled male,
SLR43 is women only, SLR54 doesn't say — so that split is the collection
split above, and `real.json` holds it as such.

"Nearly" is where it lets mistakes through, and length decides. A changed
verb ending passed almost always: quiet 68/68 FLEURS, 110/116 SLR54,
65/65 SLR43. One changed word passed 52/52 in FLEURS' long sentences and
34/42 in SLR43's, but 173/499 in SLR54's short phrases (204/499 behind).
So on lines as short as ours, a wrong word is caught about two times in
three, and a wrong verb ending almost never. That is the same limit
`HANDOFF.md` already states — it tells lines apart, it doesn't judge how
a line was said — now with real voices behind it.

## What this can't show

- These aren't our lines: long read sentences and short read phrases stand
  in for 19 short scene lines, and a long line is easier to tell from 18
  others than a one-word answer is.
- The people aren't learners: native speakers reading, in quiet rooms or a
  studio. Nobody here has an English accent or is guessing.
- Nobody spoke to an iPhone: no microphone, no room, no distance, no voice
  processing. "Voices behind" is three recordings mixed in at −10 dB
  together, starting at the same moment — not people talking nearby.
- Whether the model learned from these three collections is can't tell, so
  these numbers may flatter it. They are not a held-out test, and the
  near-perfect quiet scores should be read with that in mind.
- The app now also goes by meaning (build 21); this measures the exact-line
  judge in `cost.py` that the job named, not that layer.
- FLEURS gives no speaker labels, so its three voices behind may include
  the same person; SLR54 is one zip of sixteen, chosen for its short
  phrases, not a sample of the whole collection's lengths.
