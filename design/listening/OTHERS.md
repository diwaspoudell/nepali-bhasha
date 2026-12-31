# Other listening models on the same stretches (job 024, partial)

Made 2026-12-31 UTC. The numbers (logits) for 515 quiet stretches are on
the private desk in `material/nepali-bhasha/heard/` (`index.jsonl` plus
`logs-00.npz` to `logs-02.npz`, each under 20 MB, float16, no sound):
275 `try` by 40 speakers, 120 `sealed` by 20 speakers, 120 `old` by 93
speakers, no speaker in two groups. Greedy reading of the `old` numbers
gives back the text `free.py` wrote for 120 of 120
(`tools/listening/logs.py --check`, "check green").

## The app's model on these stretches (greedy, from the numbers)

Counted with `free.bare`/`free.distance`; folded is `cost.plain`.

| group | stretches | exact | letters wrong, folded | words wrong, folded | letters wrong, raw | words wrong, raw |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| try | 275 | 40 | 1529/12085 (12.7%) | 861/2656 (32.4%) | 1607/12320 (13.0%) | 877/2656 (33.0%) |
| sealed | 120 | 24 | 495/4201 (11.8%) | 288/957 (30.1%) | 529/4275 (12.4%) | 303/957 (31.7%) |
| old | 120 | 24 | 682/4553 (15.0%) | 368/1032 (35.7%) | 736/4651 (15.8%) | 386/1032 (37.4%) |

## How much of the old error is real (part 3, app model)

Of the 368 folded word errors on `old`, marked one by one in the desk's
`old-errors.jsonl`: spelling 238 (64.7%), small 44 (12.0%), sense 86
(23.4%). Only about a quarter would mislead a listener.

## Other models (part 2): not run on this machine

Checked on Hugging Face 2026-12-31, all ungated, Apache 2.0:

- `hf-audio/omniasr-ctc-1b-v2`: 3,903 MB of files.
- `hf-audio/omniasr-ctc-300m-v2`: 1,305 MB of files (the 300M of the
  same family).
- `google/gemma-4-E4B-it`: 16,025 MB of files; bf16 weights alone are
  about 8 GB, more than this machine's 7.8 GB of memory in total, so it
  does not fit here at all.

This box has 7.8 GB of memory with under 1 GB free while other jobs run,
and the run was timeboxed, so no other model was heard on the 120
`sealed` + 120 `old` stretches and there is no `others.jsonl` yet, nor
part 3 shares for a best other model. Remainder: download the two
OmniASR CTC models (about 5.2 GB together) and hear 240 stretches
(926 seconds of sound) with each on a machine with at least 16 GB of
memory free (32 GB for Gemma 4 E4B in bf16, or a quantized audio build),
then count folded/raw letters and words the same way and mark the best
other model's `old` errors. The stretches to hear are exactly the
`sealed` and `old` rows of the desk index; the sound is in the four
IndicVoices archives `free.py` names, at the archive/file/second each
row's id gives.
