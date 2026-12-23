// Every Nepali line is written by hand here. None has been checked by a native speaker yet.
const l = (ne, ro, en, x) => ({ ne, ro, en, ...x });
const COVERS = {
  taxi: { w: "कति?", ro: "kati?", t: "A taxi to Patan", s: "He'll ask for too much. Get him down.", g: "#AE1730", i: "#FFF", go: "taxi" },
  dinner: { w: "आमा", ro: "āmā", t: "Dinner with your partner's parents", s: "She decides how close you are.", g: "#0E4A3F", i: "#C9EBD8", go: "dinner" },
  intro: { w: "नमस्कार", ro: "namaskār", t: "A formal introduction", s: "First day at a new office.", g: "#25359E", i: "#F7BDCB" },
  clinic: { w: "दुख्यो", ro: "dukhyo", t: "At the clinic", s: "Say where it hurts, and since when.", g: "#E6E8EC", i: "#A3142D" },
  tea: { w: "चिया", ro: "chiyā", t: "Tea with a neighbour", s: "An hour of small talk.", g: "#D88A17", i: "#2B1405" },
  third: { w: "पुग्यो", ro: "pugyo", t: "Refusing a third helping", s: "Harder than it sounds.", g: "#3B1F45", i: "#F2A78F" }
};
const TRAIL = [["Kathmandu", 1400], ["Lukla", 2860], ["Namche", 3440], ["Tengboche", 3867], ["Dingboche", 4410], ["Lobuche", 4940], ["Base Camp", 5364]];

/* the first conversation: the passenger in the next seat */
const SEAT = [
  { q: l("नमस्ते। यो सिट तपाईंको हो?", "namaste. yo siṭ tapāīko ho?", "Hello. Is this seat yours?"), a: l("हो, मेरो हो।", "ho, mero ho.", "Yes, it's mine."), b: l("मेरो नाम हो।", "mero nām ho.", "It's my name.") },
  { q: l("कहाँबाट आउनुभएको?", "kahā̃bāṭa āunubhaeko?", "Where have you come from?"), a: l("म लन्डनबाट आएको।", "ma lanḍanbāṭa āeko.", "I've come from London."), b: l("म लन्डन जान्छु।", "ma lanḍan jānchhu.", "I'm going to London.") },
  { q: l("नेपालमा कति दिन बस्नुहुन्छ?", "nepālmā kati din basnuhunchha?", "How many days are you staying in Nepal?"), a: l("दुई हप्ता बस्छु।", "duī haptā baschhu.", "I'm staying two weeks."), b: l("दुई जना छौँ।", "duī janā chhaũ.", "There are two of us.") },
  { q: l("नेपाली कहाँ सिक्नुभयो?", "nepālī kahā̃ siknubhayo?", "Where did you learn Nepali?"), a: l("घरमा सिकेँ, अलि अलि।", "gharmā sikẽ, ali ali.", "I learned at home, a little."), b: l("घरमा सिक।", "gharmā sika.", "Learn at home.") },
  { q: l("कसैले लिन आउँछ कि आफैँ जाने?", "kasaile lina āũchha ki āphaĩ jāne?", "Is someone picking you up, or are you making your own way?"), a: l("आफैँ जान्छु, ट्याक्सीमा।", "āphaĩ jānchhu, ṭyāksīmā.", "I'll make my own way, by taxi."), b: l("म लिन आउँछु।", "ma lina āũchhu.", "I'm coming to pick someone up.") }
];
const LOST = l("बुझिनँ, माफ गर्नुस्।", "bujhinã, māph garnus.", "Sorry, I didn't understand.");

/* the lines to have ready: what you want to say, the line, and its words */
const BRIEF = {
  taxi: [
    { say: "Ask how much he charges", easy: 1, ...l("कति लिनुहुन्छ?", "kati linuhunchha?", ""), w: [["कति", "how much"], ["लिनुहुन्छ", "you take, politely"]] },
    { say: "Tell him it's a bit expensive", ...l("अलि महँगो भयो दाइ।", "ali mahãgo bhayo dāi.", ""), w: [["अलि", "a little"], ["महँगो", "expensive"], ["भयो", "became"], ["दाइ", "older brother. It keeps the bargaining friendly."]] },
    { say: "Ask him to settle for 500", ...l("पाँच सयमा मिलाउनुस् न।", "pā̃ch sayamā milāunus na.", ""), w: [["पाँच", "five"], ["सयमा", "at hundred"], ["मिलाउनुस्", "settle, politely"], ["न", "a soft “come on”"]] },
    { say: "Walk away without being rude", ...l("भैगो, अर्को ट्याक्सी हेर्छु।", "bhaigo, arko ṭyāksī herchhu.", ""), w: [["भैगो", "never mind"], ["अर्को", "another"], ["ट्याक्सी", "taxi"], ["हेर्छु", "I'll look"]] }
  ],
  dinner: [
    { say: "Greet her and ask how she is", ...l("नमस्ते आमा। तपाईंलाई कस्तो छ?", "namaste āmā. tapāīlāī kasto chha?", ""), w: [["आमा", "mother"], ["तपाईंलाई", "to you, with respect"], ["कस्तो छ", "how is it"]] },
    { say: "Tell her you're still learning", ...l("अझै सिक्दै छु।", "ajhai sikdai chhu.", ""), w: [["अझै", "still"], ["सिक्दै छु", "I'm learning"]] },
    { say: "Say it's delicious, but you've had enough", ...l("मिठो छ आमा, तर पुग्यो।", "miṭho chha āmā, tara pugyo.", ""), w: [["मिठो", "delicious"], ["तर", "but"], ["पुग्यो", "it's enough"]] }
  ]
};

const DG = "०१२३४५६७८९", dev = n => String(n).replace(/\d/g, d => DG[d]);
const HUND = { 4: ["चार", "chār"], 5: ["पाँच", "pā̃ch"], 6: ["छ", "chha"], 7: ["सात", "sāt"], 8: ["आठ", "āṭh"], 9: ["नौ", "nau"] };
const say = n => n == 1000 ? ["एक हजार", "ek hajār"] : [0, 1].map(k => HUND[n / 100 | 0][k] + (k ? " say" : " सय") + (n % 100 ? (k ? " pachās" : " पचास") : ""));
const TAXI = {
  open: l("कहाँ जाने?", "kahā̃ jāne?", "Where to?"),
  steps: [
    [ { id: "ask", ...l("पाटन जाने। कति लिनुहुन्छ?", "pāṭan jāne. kati linuhunchha?", "To Patan. How much do you charge?"), fare: 800, he: n => l(`${say(n)[0]} रुपैयाँ।`, `${say(n)[1]} rupaiyā̃.`, `${n} rupees.`) },
      { id: "meter", ...l("पाटन। मिटरमा जानुहुन्छ?", "pāṭan. miṭarmā jānuhunchha?", "Patan. Will you go by the meter?"), fare: 800, he: n => l(`मिटर बिग्रेको छ। ${say(n)[0]} दिनुस्।`, `miṭar bigreko chha. ${say(n)[1]} dinus.`, `The meter's broken. Give me ${n}.`) },
      { id: "eng", ne: "Patan, please. How much?", ro: "", en: "In English", fare: 1000, he: n => l(`${say(n)[0]}।`, `${say(n)[1]}.`, `${n}.`) } ],
    [ { id: "soft", ...l("अलि महँगो भयो दाइ, पाँच सयमा मिलाउनुस् न।", "ali mahãgo bhayo dāi, pā̃ch sayamā milāunus na.", "That's a bit much. Settle for 500."), cut: 200, he: n => l(`पेट्रोल महँगो छ। ${say(n)[0]}।`, `peṭrol mahãgo chha. ${say(n)[1]}.`, `Petrol's expensive. ${n}.`) },
      { id: "firm", ...l("धेरै भयो!", "dherai bhayo!", "That's too much!"), cut: 100, he: n => l(`${say(n)[0]}। त्यति त लाग्छ।`, `${say(n)[1]}. tyati ta lāgchha.`, `${n}. It costs that much.`) },
      { id: "ok", ...l("हुन्छ, जाऊँ।", "hunchha, jāū̃.", "All right, let's go."), end: 1, he: () => l("ल, बस्नुस्।", "la, basnus.", "Right, get in.") } ],
    [ { id: "stay", ...l("म यहीँ बस्छु दाइ, मलाई भाडा थाहा छ।", "ma yahī̃ baschhu dāi, malāī bhāḍā thāhā chha.", "I live here. I know the fare."), cut: 100, end: 1, he: n => l(`ल ल, ${say(n)[0]}। आउनुस्।`, `la la, ${say(n)[1]}. āunus.`, `All right, all right, ${n}. Come.`) },
      { id: "walk", ...l("भैगो, अर्को ट्याक्सी हेर्छु।", "bhaigo, arko ṭyāksī herchhu.", "Never mind, I'll find another taxi."), cut: 150, end: 1, he: n => l(`आउनुस्, आउनुस्! ${say(n)[0]}।`, `āunus, āunus! ${say(n)[1]}.`, `Come, come! ${n}.`) },
      { id: "ok", ...l("ठीक छ, जाऊँ।", "ṭhīk chha, jāū̃.", "Fine, let's go."), end: 1, he: () => l("ल, बस्नुस्।", "la, basnus.", "Right, get in.") },
      { id: "rude", ...l("तिमी ठग हौ!", "timī ṭhag hau!", "You're a cheat!"), end: 1, lost: 1, he: () => l("त्यसो भए अर्को खोज्नुस्।", "tyaso bhae arko khojnus.", "Then find another one.") } ]
  ],
  what: l("के भन्नुभयो?", "ke bhannubhayo?", "What did you say?")
};
const DINNER = {
  steps: [
    { she: l("नमस्ते। आउनुस्, बस्नुस्।", "namaste. āunus, basnus.", "Hello. Come in, sit down."), o: [
      { id: "well", ...l("नमस्ते आमा। तपाईंलाई कस्तो छ?", "namaste āmā. tapāīlāī kasto chha?", "Hello, mother. How are you?"), v: 2 },
      { id: "formal", ...l("नमस्कार। तपाईंलाई भेटेर खुसी लाग्यो।", "namaskār. tapāīlāī bheṭera khusī lāgyo.", "Good evening. I'm glad to meet you."), v: 1 },
      { id: "timi", ...l("नमस्ते। तिमीलाई कस्तो छ?", "namaste. timīlāī kasto chha?", "Hi. How are you?"), v: -2, look: "She pauses, then smiles politely." } ] },
    { she: l("मलाई सन्चै छ। नेपाली कहाँ सिक्नुभयो?", "malāī sanchai chha. nepālī kahā̃ siknubhayo?", "I'm well. Where did you learn Nepali?"), o: [
      { id: "home", ...l("घरमै, अलि अलि। अझै सिक्दै छु।", "gharmai, ali ali. ajhai sikdai chhu.", "At home, a little. I'm still learning."), v: 2 },
      { id: "app", ...l("एपबाट सिकेँ।", "epbāṭa sikẽ.", "From an app."), v: 1 },
      { id: "boast", ...l("मलाई नेपाली राम्ररी आउँछ।", "malāī nepālī rāmrarī āũchha.", "I speak Nepali well."), v: 0, look: "She raises an eyebrow." } ] },
    { she: l("राम्रो बोल्नुहुन्छ। अलि भात थप्नुस् न।", "rāmro bolnuhunchha. ali bhāt thapnus na.", "You speak well. Have a little more rice."), o: [
      { id: "little", ...l("अलिकति मात्रै दिनुस् न।", "alikati mātrai dinus na.", "Just a tiny bit, please."), v: 2 },
      { id: "enough", ...l("मिठो छ आमा, तर पुग्यो।", "miṭho chha āmā, tara pugyo.", "It's delicious, mother, but I've had enough."), v: 2 },
      { id: "no", ...l("चाहिँदैन।", "chāhĩdaina.", "I don't need any."), v: -1, look: "She puts the spoon down." } ] }
  ],
  warm: l("फेरि आऊ है। यो तिम्रै घर हो।", "pheri āū hai. yo timrai ghar ho.", "Come again. This is your home."),
  cool: l("फेरि आउनुस् है।", "pheri āunus hai.", "Do come again.")
};
const LENS = [
  { ...l("कप", "kap", "cup"), p: [-.86, .45, -.62], f: l("कप टेबलमा छ।", "kap ṭebalmā chha.", "The cup is on the table.") },
  { ...l("किताब", "kitāb", "book"), p: [.62, .2, -.62], f: l("यो मेरो किताब हो।", "yo mero kitāb ho.", "This is my book.") },
  { ...l("बोतल", "botal", "bottle"), p: [-.78, .8, .82], f: l("बोतल खाली छ।", "botal khālī chha.", "The bottle is empty.") },
  { ...l("थाल", "thāl", "plate"), p: [.62, .1, .74], f: l("थाल सफा छ।", "thāl saphā chha.", "The plate is clean.") }
];
const FILM = ["नमस्कार।", "मेरो नाम … हो।", "म लन्डनमा बस्छु।", "तपाईंलाई भेटेर खुसी लाग्यो।"];
const BOOK = [
  { ...l("अलि महँगो भयो दाइ।", "ali mahãgo bhayo dāi.", "That's a bit expensive."), k: "expensive much price costly bargain cheaper pay shop", d: "Friday" },
  { ...l("कति लिनुहुन्छ?", "kati linuhunchha?", "How much do you charge?"), k: "how much price cost charge fare", d: "Friday" },
  { ...l(LOST.ne, LOST.ro, LOST.en), k: "sorry lost confused understand repeat again", d: "Friday" },
  { ...l("बिस्तारै बोल्नुस् न।", "bistārai bolnus na.", "Please speak slowly."), k: "slow slower slowly fast speak", d: "Next week" },
  { ...l("मिठो छ आमा, तर पुग्यो।", "miṭho chha āmā, tara pugyo.", "It's delicious, but I've had enough."), k: "full enough food stop eat no more delicious tasty rice", d: "Next week" },
  { ...l("शौचालय कहाँ छ?", "shauchālaya kahā̃ chha?", "Where's the toilet?"), k: "toilet bathroom loo restroom wash", d: "Holding" },
  { ...l("यहाँ रोक्नुस्।", "yahā̃ roknus.", "Stop here."), k: "stop here taxi get out drop", d: "Holding" }
];
const NOTES = {
  start: "The app opens on tonight's situation, not a menu. There is no account to make first.",
  seat: "On a real iPhone you answer aloud or tap. The app measures the help you reach for: English letters, the meaning, or getting lost. Nothing is marked right or wrong.",
  result: "This stays on the phone. It decides whether English letters show under each line and how many lines you see before a scene.",
  home: "One situation an evening. When you've done it, the app says so and names the day it comes back.",
  brief: "You say each line before you see it, and judge yourself. Audio comes from recorded native speakers, because iOS 26 has no Nepali voice.",
  taxi: "Apple Intelligence works out in English what you meant and picks one of the written replies, so it never makes up Nepali. The phone taps your hand once, when the fare moves.",
  dinner: "The word she uses for you is the score. तपाईं is for a respected guest, तिमी is for family.",
  after: "One line to repair, then the evening ends. The return day also goes to the widget and Siri.",
  lens: "In this mockup the camera picture is a drawing. In the app it's the live camera. Object recognition runs on the phone and offers only words from the checked list.",
  film: "In this mockup nobody is filmed. In the app you record with the front camera, clips stay on your phone, and your first take plays beside your latest.",
  book: "Say what you mean in English and Apple Intelligence finds the closest checked line. Here in the mockup, search matches words.",
  outside: "A Lock Screen widget with one line to recall, and Siri or the Action button for the moment you need a phrase."
};
