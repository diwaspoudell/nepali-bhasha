# A small Nepali model beside Apple's

The owner on 27 December, about the 3.6 GB model that the app loads by itself: "not the right paradigm .. it should be similar to foundational model". So the thinking could be done by the model that is
already on the iPhone, in English, and only the Nepali by something small of our own. Tried on paper first; nothing of it is in the app.

- **Apple's model** knows neither Nepali nor Hindi (asked on two Macs, `tools/mac`), and GitHub's Macs say "device not eligible", so it can't be tried there. It has 3 billion numbers on an iPhone 15 Pro, 16 and 17 and
  more on the 17 Pro and Air, 4,096 tokens a talk (8,192 from iOS 27.2 on the newer chips). It can't be taught in iOS 27. A model of our own runs inside the app, also behind Apple's own interface: the system never holds it.
- **The small Nepali part**: `mt.py`, 212 million numbers a direction, about 210 MB each at 8 bits, MIT. As it comes it writes like an official letter: everybody is तपाईं. After three rounds over our 447 home lines
  (`tune.py`, four minutes on four processor cores) it says तिमी, drops who does it, and ends in नि and है. On 40 lines kept back: 16 with तपाईं before, none after; letters in common 47.5, then 55.7.
- **What's still wrong**: single words (प्यारी for "dear"), and now and then the meaning. It needs more lines from home, a few thousand, checked.
- **Understanding is the weaker half.** On real, fluent lines (`design/meaning/VOICES.md`) the untrained Nepali to English half gets the sense of about one in three: "भन्नुहोस् न" (tell me) becomes "don't tell me", "म एैले आउँछु" gets lost.
  Learning from our own 447 home lines didn't help it either (what it held back got worse).
  The learner lines it did well on before (13 of 16) were short and clear. So both halves have to learn from real lines. `lines.py` makes the pairs: a real line, and what Gemma 4 E4B says it means (about 1.4 s a line on four processor cores).
- **Real lines do it** (28 December, by Claude, not blind). `lines.py` with the bigger Gemma 4 26B wrote the meaning of 477 real lines, `heard.py` had one of twenty voices say each and the app's listening write it down (15.9% of the
  letters wrong, real people give 15.0%), and `understand.py` taught the small model four rounds of that, in four minutes. On fifteen lines by real speakers it never saw, as the listening wrote them down, it gets the sense of about ten;
  untaught it was about three, and the 3.6 GB model gets 8 of 10. "Don't say no" became "Please tell me". After the second round it only learned by heart: it needs more lines, and Amuse is making 6,000 (job 025). Twice the lines (797) made what was held back only a little better, 3.04 to 3.00 as heard, and still about 10 or 11 of the fifteen: two rounds are enough.
  Still wrong: हिजो as "tomorrow", which is Hindi, and what depends on one misheard word.
- **They help it speak, too.** The speakers are from Darjeeling, Kalimpong and Sikkim (मो, अन्त, चैँ, हजर, तपै) and mostly talk business, politely. `usual.py` writes the known local forms the usual way and keeps only what could be said at home:
  312 of 1,372 lines. Learned beside our own 447 home phrases (`tune.py 3 <those lines>`, three minutes), the same sixteen thoughts sound more like talk, by Claude's reading and not blind: "सधैँ धेरै व्यस्त रहन्छन्" became
  "जहिले पनि धेरै व्यस्त हुन्छन्", "धेरै ढिलो नगर्नुपर्छ" became "ढिलो नगर न", "म हेरौँ" became "म चेक गर्छु". About 10 of 16 natural, 7 before. New fault: once it got stuck on one word ("चाहिँ चाहिँ चाहिँ"), so a word must not come twice in a row.
  Two rounds are enough here as well. With the 6,000 lines of job 025 there should be about 1,300 such lines. What stays wrong is English pictures word by word ("निकै रमाइलो यात्रा थियो" for "quite a journey", "ए प्यारी" for "oh dear"): the thoughts have to be plainer, or those lines caught.
