# A small Nepali model beside Apple's

The owner on 27 December, about the 3.6 GB model that the app loads by itself: "not the right paradigm .. it should be similar to foundational model". So the thinking could be done by the model that is
already on the iPhone, in English, and only the Nepali by something small of our own. Tried on paper first; nothing of it is in the app.

- **Apple's model** knows neither Nepali nor Hindi (asked on two Macs, `ci/probe.swift`), and GitHub's Macs say "device not eligible", so it can't be tried there. It has 3 billion numbers on an iPhone 15 Pro, 16 and 17 and
  more on the 17 Pro and Air, 4,096 tokens a talk (8,192 from iOS 27.2 on the newer chips). It can't be taught in iOS 27. A model of our own runs inside the app, also behind Apple's own interface: the system never holds it.
- **The small Nepali part**: `mt.py`, 212 million numbers a direction, about 210 MB each at 8 bits, MIT. As it comes it writes like an official letter: everybody is तपाईं. After three rounds over our 447 home lines
  (`tune.py`, four minutes on four processor cores) it says तिमी, drops who does it, and ends in नि and है. On 40 lines kept back: 16 with तपाईं before, none after; letters in common 47.5, then 55.7.
- **What's still wrong**: single words (प्यारी for "dear"), and now and then the meaning. It needs more lines from home, a few thousand, checked.
