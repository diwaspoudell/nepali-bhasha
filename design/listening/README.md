# Which lines the listening gets wrong

Every line the learner says in the course — 190 lines counting a line again
in a later unit, 176 different ones — said by computer voices and judged the
way the app judges, against all lines of its unit and the units before it.
**Computer voices aren't learners.** The Nepali voices are Piper's
`ne_NP-google-medium`, six speakers at normal speed and 1.3 times slower.
The English voices are four Piper voices (two American, two British) reading
the romanisation, respelled so they read it sensibly (ā as aa, ī as ee, ū as
oo, ṭ as t, ḍ as d, ṣ as sh, chh as ch, a tilde as n). That stands in for a
strong English accent, not for a learner who is trying. Each recording was
also made with three other lines behind it, 10 dB softer, and 0.3 s of
silence on both ends: 5,632 recordings, 6,080 answers. Every answer is in
`results.json`. The lines are unchecked by a native speaker, as everywhere.

| Voice | Right | Nothing | Another line | Of |
| --- | ---: | ---: | ---: | ---: |
| Nepali, quiet | 2,161 (95%) | 62 | 57 | 2,280 |
| Nepali, voices behind | 1,645 (72%) | 295 | 340 | 2,280 |
| English, quiet | 235 (31%) | 478 | 47 | 760 |
| English, voices behind | 190 (25%) | 449 | 121 | 760 |

Slow Nepali voices did no better than normal ones in quiet (1,076 against
1,085 of 1,140) and worse with voices behind (791 against 854). Short lines
are the risky ones: lines of up to four letters were right 363 of 432 (84%)
with Nepali voices in quiet, the rest 1,798 of 1,848 (97%).

The candidate set here is wider than the app's: the app judges against the
`say` lines only (`Course.lines(upTo:)`), this run against those and the
learner's call sentences too, so a sentence is judged against its own parts.
Against the app's set alone the same recordings were right 1,215 of 1,296
(94%) Nepali quiet, 993 of 1,296 (77%) with voices behind, 163 of 432 (38%)
English quiet and 118 of 432 (27%) English with voices behind — of the lines
that are in that set. Most pairs below are a sentence taken for a part of
itself, which the app's set mostly avoids; asking for a whole call sentence
among its own parts would not.

## The 30 lines that go wrong most

Right, of 12 Nepali recordings (six speakers, two speeds) and 4 English
voices, each in quiet and with voices behind. Ordered by how many of the 32
answers were not right.

| Unit | Line | Romanisation | Nepali quiet | Nepali behind | English quiet | English behind |
| ---: | --- | --- | ---: | ---: | ---: | ---: |
| 6 | हैन। काम गर्दै छु। | haina. kām gardai chhu. | 0/12 | 0/12 | 2/4 | 0/4 |
| 3 | ए! खाएको छैन। | e! khāeko chhaina. | 1/12 | 0/12 | 1/4 | 2/4 |
| 7 | पिरो | piro | 3/12 | 1/12 | 0/4 | 0/4 |
| 12 | बिहे | bihe | 5/12 | 0/12 | 0/4 | 0/4 |
| 3 | खाएँ। के गर्दै हुनुहुन्छ? | khāẽ. ke gardai hunuhunchha? | 5/12 | 0/12 | 0/4 | 1/4 |
| 12 | रे | re | 5/12 | 0/12 | 1/4 | 0/4 |
| 6 | हैन | haina | 0/12 | 2/12 | 4/4 | 2/4 |
| 10 | खायौ? | khāyau? | 6/12 | 3/12 | 0/4 | 2/4 |
| 5 | उहाँ | uhā̃ | 11/12 | 0/12 | 0/4 | 0/4 |
| 11 | छिट्टै | chhiṭṭai | 10/12 | 2/12 | 0/4 | 0/4 |
| 5 | नमस्ते। घरमा सबै सन्चै हुनुहुन्छ? | namaste. gharmā sabai sanchai hunuhunchha? | 12/12 | 1/12 | 0/4 | 0/4 |
| 3 | ए | e | 10/12 | 0/12 | 2/4 | 1/4 |
| 2 | पनि | pani | 5/12 | 7/12 | 1/4 | 0/4 |
| 10 | हेलो? तिम्रो नाम के हो? | helo? timro nām ke ho? | 12/12 | 0/12 | 1/4 | 1/4 |
| 3 | बुझिनँ। बिस्तारै भन्नुस् न। | bujhinã. bistārai bhannus na. | 12/12 | 1/12 | 0/4 | 1/4 |
| 12 | ए, हो? कहिले? | e, ho? kahile? | 12/12 | 2/12 | 0/4 | 0/4 |
| 8 | धेरै रमाइलो भयो। हिजो के गर्नुभयो? | dherai ramāilo bhayo. hijo ke garnubhayo? | 12/12 | 1/12 | 1/4 | 0/4 |
| 5 | ठीकै | ṭhīkai | 10/12 | 4/12 | 0/4 | 0/4 |
| 4 | धेरै | dherai | 10/12 | 4/12 | 0/4 | 0/4 |
| 2 | दाल भात। तपाईंले के खानुभयो? | dāl bhāt. tapāīle ke khānubhayo? | 12/12 | 2/12 | 0/4 | 0/4 |
| 3 | ए। ल, भोलि फोन गर्छु है। | e. la, bholi phon garchhu hai. | 12/12 | 2/12 | 1/4 | 0/4 |
| 4 | ए। आराम गर्नुस् है। खाना खानुभयो? | e. ārām garnus hai. khānā khānubhayo? | 12/12 | 1/12 | 1/4 | 1/4 |
| 10 | खेल्दै | kheldai | 11/12 | 2/12 | 2/4 | 0/4 |
| 7 | मलाई पनि। ल, भोलि फोन गर्छु है। | malāī pani. la, bholi phon garchhu hai. | 12/12 | 2/12 | 1/4 | 1/4 |
| 4 | नमस्ते। के गर्दै हुनुहुन्छ? | namaste. ke gardai hunuhunchha? | 12/12 | 4/12 | 0/4 | 0/4 |
| 7 | नमस्ते। के गर्दै हुनुहुन्छ? | namaste. ke gardai hunuhunchha? | 12/12 | 4/12 | 0/4 | 0/4 |
| 8 | अनि | ani | 10/12 | 4/12 | 1/4 | 1/4 |
| 12 | हजुर, आउँछु। खुसी लाग्यो! घरमा सबै सन्चै हुनुहुन्छ? | hajur, āũchhu. khusī lāgyo! gharmā sabai sanchai hunuhunchha? | 12/12 | 4/12 | 0/4 | 0/4 |
| 3 | चिया | chiyā | 10/12 | 2/12 | 3/4 | 1/4 |
| 3 | हुन्छ। भोलि फोन गर्छु है। | hunchha. bholi phon garchhu hai. | 11/12 | 2/12 | 2/4 | 2/4 |

## Pairs taken for each other

How often a recording of the first line was taken for the second, and the
other way round, of all 32 recordings of each.

| Said | Taken for | That way | The other way |
| --- | --- | ---: | ---: |
| भोलि फोन गर्छु है। | हुन्छ। भोलि फोन गर्छु है। | 0 | 39 |
| काम गर्दै छु। | हैन। काम गर्दै छु। | 0 | 25 |
| ए! खाएको छैन। | खाएको छैन। | 23 | 0 |
| तिम्रो नाम के हो? | हेलो? तिम्रो नाम के हो? | 0 | 16 |
| के गर्दै हुनुहुन्छ? | नमस्ते। के गर्दै हुनुहुन्छ? | 0 | 16 |
| के गर्दै हुनुहुन्छ? | खाएँ। के गर्दै हुनुहुन्छ? | 0 | 16 |
| ए। ल, भोलि फोन गर्छु है। | भोलि फोन गर्छु है। | 14 | 0 |
| घरमा सबै सन्चै हुनुहुन्छ? | नमस्ते। घरमा सबै सन्चै हुनुहुन्छ? | 0 | 13 |
| बिस्तारै भन्नुस् न। | बुझिनँ। बिस्तारै भन्नुस् न। | 0 | 11 |
| ए, हो? यहाँ जाडो छ। | यहाँ पनि जाडो छ। | 11 | 0 |
| मलाई पनि। ल, भोलि फोन गर्छु है। | ल, भोलि फोन गर्छु है। | 10 | 0 |
| आज | हजुर | 9 | 0 |

## Right less than 7 times in 10 with Nepali voices in quiet

10 of the 190 lines. For each, the shortest sentence already in the course
that holds it as a whole word, so the app could ask for that instead, and
how that sentence did. हैन is the odd one: the Nepali voices' हैन was heard
as ह or हो in 10 of 12 quiet recordings, while all four English voices
reading "haina" were taken as right. Whether the voice or the model is
wrong about that word, a native speaker should say; the same doubt hangs
over पिरो (heard as तलो) and पनि (heard as फल).

| Unit | Line | Romanisation | Right | Shortest sentence holding it |
| ---: | --- | --- | ---: | --- |
| 6 | हैन | haina | 0/12 | हैन। काम गर्दै छु। (unit 6, 0/12) |
| 6 | हैन। काम गर्दै छु। | haina. kām gardai chhu. | 0/12 | none in the course |
| 3 | ए! खाएको छैन। | e! khāeko chhaina. | 1/12 | none in the course |
| 7 | पिरो | piro | 3/12 | धेरै पिरो मन पर्दैन। (unit 7, 12/12) |
| 2 | पनि | pani | 5/12 | यहाँ पनि जाडो छ। (unit 4, 12/12) |
| 3 | खाएँ। के गर्दै हुनुहुन्छ? | khāẽ. ke gardai hunuhunchha? | 5/12 | none in the course |
| 12 | बिहे | bihe | 5/12 | none in the course |
| 12 | रे | re | 5/12 | थाहा छैन। छुट्टी छैन रे। (unit 12, 12/12) |
| 10 | खायौ? | khāyau? | 6/12 | खाना खायौ? (unit 10, 12/12) |
| 2 | खाना | khānā | 8/12 | खाना खायौ? (unit 10, 12/12) |

## The limits, left as they are

Nothing here says the limits (2.5 for the line asked for, 1.75 for another)
should move. Raising the first to 3.5 would take 84 more of these 6,080
answers as right and no more as another line, and lowering the second to
1.25 would turn 125 "another line" answers into "nothing" — but every
recording here really is the line asked for, so this run can't measure how
often a wrong line would be let through. That needs recordings of lines
that weren't asked for.

## How it was made

```
python3 tools/listening/cost.py          # 5 of 5, 65 of 65 turned down
python3 tools/listening/voices.py <folder>
python3 tools/listening/run.py <folder>  # writes results.json here
python3 tools/listening/run.py <folder> --only 20   # same answers again
```

`cost.py` is `Catching.parts`, `cost`, `rank` and `judge` in Python, checked
against the five recordings in Core's tests. `voices.py` needs `piper-tts`;
`run.py` needs `onnx-asr`, `onnxruntime` and `numpy`, and fetches the model
with the address and hash in `ci/model.sh`. No sound, voice or model is
committed. Ten English-voice recordings were transcribed by the model
itself before the rest were made — नमस्ते came back नमस्ट, तपाईं नि? as
थाहा पाइन आए, बिस्तारै भन्नुस् न। as हाई पेनास्ना — a strong accent indeed,
and the respelling was kept. What nobody has checked: a real learner, a
real room, and whether the background here (the same voice saying other
lines, silent at both ends) is anything like either.
