// Every Nepali line is written by hand here. None has been checked by a native speaker yet.
const l = (ne, ro, en, x) => ({ ne, ro, en, ...x });
const COVERS = {
  taxi: { w: "कति?", ro: "kati?", t: "A taxi to Patan", s: "He'll ask for too much. Get him down.", g: "#AE1730", i: "#FFF", go: "taxi" },
  dinner: { w: "मिठो", ro: "miṭho", t: "Dinner with the family", s: "One word won't stop the rice.", g: "#0E4A3F", i: "#C9EBD8", go: "dinner" },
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

/* Everything a learner can own, smallest first: words, then the phrase they make, then the whole sentence.
   need: what must be steady before this one appears. New lessons are new entries here, so they join after what someone already knows. */
const it = (sit, fam, lv, ne, ro, en, say, need, w, note) => ({ sit, fam, lv, ne, ro, en, say, need, w, note });
const SYL = { kati: "क ka ति ti", mahango: "म ma हँ hã गो go", dai: "दा dā इ i", five: "पाँच pā̃ch सय say", bhaigo: "भै bhai गो go", huncha: "हुन् hun छ chha", aama: "आ ā मा mā", buba: "बु bu बा bā", mitho: "मि mi ठो ṭho", pugyo: "पु pu ग्यो gyo", sanchai: "सन् san चै chai" };
const ITEMS = {
  kati: it("taxi", "ask", 0, "कति?", "kati?", "how much?", "Ask how much", [], 0, "The one word you need tonight."),
  mahango: it("taxi", "soft", 0, "महँगो", "mahãgo", "expensive", "Say it's expensive, in one word", [], 0, "He knows. Say it anyway."),
  dai: it("taxi", "name", 0, "दाइ", "dāi", "older brother", "Call him “brother”", [], 0, "A family word for someone you don't know. It keeps the bargaining friendly."),
  pmahango: it("taxi", "soft", 1, "महँगो भयो दाइ।", "mahãgo bhayo dāi.", "that's expensive, brother", "Tell him it's expensive, and call him brother", ["mahango", "dai"], [["महँगो", "expensive"], ["भयो", "it became"], ["दाइ", "older brother"]]),
  five: it("taxi", "offer", 0, "पाँच सय।", "pā̃ch say.", "five hundred", "Say five hundred", ["kati"], 0, "पाँच is five, सय is hundred."),
  fares: { sit: "taxi", fam: "ear", lv: 1, ne: "छ सय", ro: "chha say", en: "fares by ear", say: "Catch the fare by ear", need: ["five"], fares: [500, 600, 800, 400, 700] },
  bhaigo: it("taxi", "walk", 0, "भैगो।", "bhaigo.", "never mind", "Say never mind, and turn away", ["mahango"], 0, "Your strongest move. It only works once."),
  huncha: it("taxi", "yes", 0, "हुन्छ।", "hunchha", "okay, agreed", "Agree", [], 0, "It settles a fare, and it gets you more rice."),
  lkati: it("taxi", "ask", 2, "कति लिनुहुन्छ?", "kati linuhunchha?", "how much do you charge?", "Ask politely how much he charges", ["kati", "pmahango"], [["कति", "how much"], ["लिनुहुन्छ", "you take, politely"]]),
  lmahango: it("taxi", "soft", 2, "अलि महँगो भयो दाइ।", "ali mahãgo bhayo dāi.", "that's a bit expensive, brother", "Tell him it's a bit expensive", ["pmahango"], [["अलि", "a little"], ["महँगो भयो", "it became expensive"], ["दाइ", "older brother"]]),
  loffer: it("taxi", "offer", 2, "पाँच सयमा मिलाउनुस् न।", "pā̃ch sayamā milāunus na.", "settle for five hundred, come on", "Ask him to settle for 500", ["five", "fares"], [["पाँच सयमा", "at five hundred"], ["मिलाउनुस्", "settle, politely"], ["न", "a soft “come on”"]]),
  lwalk: it("taxi", "walk", 2, "भैगो, अर्को ट्याक्सी हेर्छु।", "bhaigo, arko ṭyāksī herchhu.", "never mind, I'll look for another taxi", "Say you'll find another taxi", ["bhaigo", "pmahango"], [["भैगो", "never mind"], ["अर्को ट्याक्सी", "another taxi"], ["हेर्छु", "I'll look"]]),

  aama: it("dinner", "name", 0, "आमा", "āmā", "mother", "Call her “mother”", [], 0, "The word the family uses. Ask if you should say it too."),
  mitho: it("dinner", "food", 0, "मिठो", "miṭho", "delicious", "Say it's delicious, in one word", [], 0, "Say it early and often."),
  pugyo: it("dinner", "stop", 0, "पुग्यो", "pugyo", "that's enough", "Say that's enough", [], 0, "Your only defence against more rice."),
  pmitho: it("dinner", "food", 1, "मिठो छ आमा।", "miṭho chha āmā.", "it's delicious, mother", "Tell her it's delicious", ["mitho", "aama"], [["मिठो", "delicious"], ["छ", "is"], ["आमा", "mother"]]),
  ppugyo: it("dinner", "stop", 1, "पुग्यो आमा।", "pugyo āmā.", "that's enough, mother", "Tell her you've had enough", ["pugyo", "aama"], [["पुग्यो", "that's enough"], ["आमा", "mother"]]),
  sanchai: it("dinner", "well", 0, "सन्चै", "sanchai", "well, healthy", "Say you're well, in one word", ["aama"], 0, "What you answer when she asks how you are."),
  psanchai: it("dinner", "well", 1, "सन्चै छु आमा।", "sanchai chhu āmā.", "I'm well, mother", "Tell her you're well", ["sanchai"], [["सन्चै", "well"], ["छु", "I am"], ["आमा", "mother"]]),
  lpugyo: it("dinner", "stop", 2, "मिठो छ आमा, तर पुग्यो।", "miṭho chha āmā, tara pugyo.", "it's delicious, mother, but I've had enough", "Say it's delicious, but you've had enough", ["pmitho", "ppugyo"], [["मिठो छ आमा", "it's delicious, mother"], ["तर", "but"], ["पुग्यो", "that's enough"]]),
  lgreet: it("dinner", "greet", 2, "नमस्ते आमा। तपाईंलाई कस्तो छ?", "namaste āmā. tapāīlāī kasto chha?", "hello, mother, how are you?", "Greet her and ask how she is", ["aama", "psanchai"], [["नमस्ते आमा", "hello, mother"], ["तपाईंलाई", "to you, with respect"], ["कस्तो छ", "how is it"]]),
  llearn: it("dinner", "learn", 2, "घरमै, अलि अलि। अझै सिक्दै छु।", "gharmai, ali ali. ajhai sikdai chhu.", "at home, a little, I'm still learning", "Tell her you're still learning", ["psanchai"], [["घरमै", "at home"], ["अलि अलि", "a little"], ["अझै सिक्दै छु", "I'm still learning"]]),
  buba: it("dinner", "elder", 0, "बुबा", "bubā", "father", "Call him “father”", ["aama"], 0, "The word the family uses for him.")
};
/* What people call each other. It's asked and never assumed, because families differ. The lines above are written with the first word of each list. */
const TERMS = {
  mother: { ask: "What does your partner call their mother?", hint: "Families differ, so pick the word they use or type it. You can change it later.", skip: "Not sure yet", type: 1, opts: [
    { id: "aama", ne: "आमा", ro: "āmā", s: "आ ā मा mā", also: "aama aamaa ama āmā" }, { id: "mami", ne: "ममी", ro: "mamī", s: "म ma मी mī", also: "mummy mommy mammy mamy mami मम्मी" }, { id: "muma", ne: "मुमा", ro: "mumā", s: "मु mu मा mā", also: "muma mumaa mumma" },
    { id: "maa", ne: "माँ", ro: "mā̃", s: "माँ mā̃", also: "maa ma" }, { id: "maai", ne: "माई", ro: "māī", s: "मा mā ई ī", also: "maai mai maaee माइ" }] },
  father: { ask: "And their father?", hint: "He's home tonight too.", skip: "Not sure yet", none: "He won't be there", type: 1, opts: [
    { id: "buba", ne: "बुबा", ro: "bubā", s: "बु bu बा bā", also: "buba bubaa buwa bua बुवा" }, { id: "baa", ne: "बा", ro: "bā", s: "बा bā", also: "ba baa" }, { id: "daddy", ne: "ड्याडी", ro: "ḍyāḍī", s: "ड्या ḍyā डी ḍī", also: "daddy dady dyadi dad डेडी ड्याड" },
    { id: "baaba", ne: "बाबा", ro: "bābā", s: "बा bā बा bā", also: "baba baaba" }, { id: "baabuji", ne: "बाबुजी", ro: "bābujī", s: "बा bā बु bu जी jī", also: "babuji baabuji babujee" }] },
  driver: { ask: "What will you call him?", hint: "A family word warms a stranger up. Which one depends on his age and yours.", again: "Someone new. Which word fits his age?", skip: "Not sure yet", none: "No word", type: 1, opts: [
    { id: "dai", ne: "दाइ", ro: "dāi", en: "older brother", s: "दा dā इ i", also: "dai daai daju" }, { id: "bhai", ne: "भाइ", ro: "bhāi", en: "younger brother", s: "भा bhā इ i", also: "bhai bhaai" }, { id: "ankal", ne: "अङ्कल", ro: "aṅkal", en: "uncle", s: "अङ् aṅ कल kal", also: "uncle ankal अंकल" }] }
};
const HOSTS = { ask: "Whose parents are you visiting?", hint: "Dinner is nearly ready inside.", opts: [{ id: "partner", en: "My partner's" }, { id: "friend", en: "A friend's" }, { id: "own", en: "My own" }] };
/* Dinner in your own family: the same evening, but you're no guest, and she speaks to you as to her child. */
const OWN = [["What does your partner call their mother?", "What do you call your mother?"], ["the word they use", "the word you use"], ["And their father?", "And your father?"], ["He's home tonight too.", "He'll be home later."],
  ["ask your partner which word to use", "ask at home which word to use"], ["Your partner's father sees you to the door. Say namaste to him too.", "Your father comes home as you step outside. Say namaste to him too."], ["He's at the door as you leave.", "He comes home as you step outside."],
  ["Say goodbye to the father", "Greet your father"], ["goodbye, father", "hello, father"], ["On the walk home.", "Later that evening."], ["The word the family uses. Ask if you should say it too.", "The word you picked for her."], ["The word the family uses for him.", "The word you picked for him."], ["Your partner's", "Your"]];
/* what the evening is about: with others, whether she calls you guest or family. At home, whether she stays in Nepali */
const SCORE = {
  guest: { low: "तपाईं", high: "तिमी", what: "What she calls you: guest, or family", close: "She calls you family.", far: "She calls you a guest, for now.", closeEnd: "She stopped treating you as a guest.", farEnd: "She was kind, and kept her distance.", tip: "Longer lines are warmer." },
  own: { low: "English", high: "नेपाली", what: "What she speaks with you", close: "She keeps to Nepali with you.", far: "She slips into English to help you.", closeEnd: "She kept to Nepali with you.", farEnd: "She slipped into English now and then, to help you.", tip: "Longer lines keep her in Nepali." }
};
/* what each family lets you do, for the growth page */
const CAN = { ask: "Ask a price", soft: "Push back on a price", offer: "Name your own price", ear: "Catch a fare by ear", walk: "Walk away politely", yes: "Agree", name: "Address people warmly", elder: "Greet both parents", food: "Praise the food", stop: "Refuse more rice", well: "Say how you are", greet: "Greet an elder", learn: "Talk about your Nepali" };
/* words that later situations share with these, so a new one never starts from nothing */
const SHARES = { intro: [["नमस्कार", 0], ["नाम", 0], ["अलि", "lmahango"], ["सिक्दै छु", "llearn"], ["सन्चै", "sanchai"], ["भेटेर खुसी लाग्यो", 0]], clinic: [["हुन्छ", "huncha"], ["दुख्यो", 0], ["कति", "kati"], ["सन्चै", "sanchai"], ["अलि", "lmahango"], ["टाउको", 0], ["हिजो", 0]], tea: [["चिया", 0], ["मिठो", "mitho"], ["पुग्यो", "pugyo"], ["", "dai"], ["कति", "kati"], ["चिनी", 0]], third: [["पुग्यो", "pugyo"], ["मिठो छ", "pmitho"], ["तर", "lpugyo"], ["", "aama"], ["पेट", 0]] };

const DG = "०१२३४५६७८९", dev = n => String(n).replace(/\d/g, d => DG[d]);
const HUND = { 4: ["चार", "chār"], 5: ["पाँच", "pā̃ch"], 6: ["छ", "chha"], 7: ["सात", "sāt"], 8: ["आठ", "āṭh"], 9: ["नौ", "nau"] };
const say = n => n == 1000 ? ["एक हजार", "ek hajār"] : [0, 1].map(k => HUND[n / 100 | 0][k] + (k ? " say" : " सय") + (n % 100 ? (k ? " pachās" : " पचास") : ""));
const ASKS = [400, 450, 500, 550, 600, 650, 700, 750, 800, 850, 900, 950, 1000], price = n => l(say(n)[0] + "।", say(n)[1] + ".", n + ".");
/* the bargain: each move is a line you say. The driver has a lowest fare you can't see, and patience you can. */
const TAXI = {
  offer: [n => l(say(n)[0] + "।", say(n)[1] + ".", `Offer ${n}`), 0, n => l(say(n)[0] + "मा मिलाउनुस् न।", say(n)[1].replace(/ say$/, " sayamā").replace(/ pachās$/, " pachāsmā") + " milāunus na.", `Offer ${n}`)],
  open: l("कहाँ जाने?", "kahā̃ jāne?", "Where to?"), soft1: l("पेट्रोल महँगो छ।", "peṭrol mahãgo chha.", "Petrol's expensive."), soft2: l("त्यति त लाग्छ।", "tyati ta lāgchha.", "It costs that much."),
  no: l("हुँदैन।", "hũdaina.", "Can't be done."), rude: l("हुँदैन, हुँदैन!", "hũdaina, hũdaina!", "No, no!"), back: l("आउनुस्, आउनुस्!", "āunus, āunus!", "Come, come!"), yes: l("ल, बस्नुस्।", "la, basnus.", "Right, get in."),
  gone: l("त्यसो भए अर्को खोज्नुस्।", "tyaso bhae arko khojnus.", "Then find another one."),
  mood: ["He's gone.", "He starts the engine.", "He gets behind the wheel.", "He looks at the road.", "He has time."]
};
const BUYS = [["चिया", "tea", 50], ["मोमो", "momo", 300], ["सिम", "a SIM card", 500]];
/* what people say when they didn't follow you, and other small replies */
const WHAT = l("के भन्नुभयो?", "ke bhannubhayo?", "What did you say?"), TELL = l("ल, भन्नुस्।", "la, bhannus.", "All right, tell me."), HERE = l("पाटन आइपुग्यो।", "pāṭan āipugyo.", "Here's Patan."), WELL = l("सन्चै हुनुहुन्छ?", "sanchai hunuhunchha?", "Are you well?");
const WHERE = l("मलाई सन्चै छ। नेपाली कहाँ सिक्नुभयो?", "malāī sanchai chha. nepālī kahā̃ siknubhayo?", "I'm well. Where did you learn Nepali?"), WHERE2 = l("नेपाली कहाँ सिक्नुभयो?", "nepālī kahā̃ siknubhayo?", "Where did you learn Nepali?"), TASTY = l("मिठो छ?", "miṭho chha?", "Is it good?"), PAID = l("ट्याक्सीलाई कति दिनुभयो?", "ṭyāksīlāī kati dinubhayo?", "How much did you give the taxi?"), DEAR = l("ए, महँगो!", "e, mahãgo!", "Oh, expensive!"), FAIR = l("ठीकै छ।", "ṭhīkai chha.", "That's about right.");
/* what you want to do, in English. The Nepali is yours to find. */
const WANT = { ask: "Ask how much", soft: "Tell him it's too much", name: "Call him by a family word", offer: "Name your price", walk: "Turn and walk away", yes: "Agree and get in", greet: "Greet her", well: "Say you're well", stop: "Say you've had enough", more: "Say yes to more", food: "Praise the food", learn: "Say you're still learning" };
/* the dinner: v is warmth, r is a helping of rice */
const RICE = l("भात थपौँ?", "bhāt thapaũ?", "Shall I give you more rice?"), FOOD = l("खाना कस्तो छ?", "khānā kasto chha?", "How's the food?"), MORE = l("अलि थप्नुस् न।", "ali thapnus na.", "Do have a little more."), HELLO = l("नमस्ते। आउनुस्, बस्नुस्।", "namaste. āunus, basnus.", "Hello. Come in, sit down.");
const DINNER = {
  warm: l("फेरि आऊ है। यो तिम्रै घर हो।", "pheri āū hai. yo timrai ghar ho.", "Come again. This is your home."),
  cool: l("फेरि आउनुस् है।", "pheri āunus hai.", "Do come again.")
};
/* what she says to her own child instead */
const HOME = { hello: l("आऊ, बस।", "āū, basa.", "Come in, sit down."), well: l("सन्चै छौ?", "sanchai chhau?", "Are you well?"), where: l("मलाई सन्चै छ। यति राम्रो नेपाली कहाँ सिक्यौ?", "malāī sanchai chha. yati rāmro nepālī kahā̃ sikyau?", "I'm well. Where did you learn such good Nepali?"), paid: l("ट्याक्सीलाई कति दियौ?", "ṭyāksīlāī kati diyau?", "How much did you give the taxi?"), more: l("अलि थप न।", "ali thapa na.", "Do have a little more."), what: l("के भन्यौ?", "ke bhanyau?", "What did you say?"), warm: l("राम्रो बोल्यौ। फेरि आऊ है।", "rāmro bolyau. pheri āū hai.", "You spoke well. Come again."), cool: l("फेरि आऊ है।", "pheri āū hai.", "Come again.") };
const CREDIT = "The Nepali voices are computer-made, with Piper and with nepali_tts by paudelapil, and no native speaker has checked them or the lines. Your side uses the google voice, trained on OpenSLR 43 (CC BY-SA 4.0). The driver is the chitwan voice (CC0). The father is trained on AI4Bharat's Rasa and IndicVoices-R (CC BY 4.0). The people and places in the pictures are computer-made too, with FLUX.2 klein. Nobody in them is real.";
const LENS = [
  { ...l("कप", "kap", "cup"), p: [-.86, .45, -.62], at: [.19, .64], f: l("कप टेबलमा छ।", "kap ṭebalmā chha.", "The cup is on the table.") },
  { ...l("किताब", "kitāb", "book"), p: [.62, .2, -.62], at: [.8, .73], f: l("यो मेरो किताब हो।", "yo mero kitāb ho.", "This is my book.") },
  { ...l("बोतल", "botal", "bottle"), p: [-.78, .8, .82], at: [.21, .3], f: l("बोतल खाली छ।", "botal khālī chha.", "The bottle is empty.") },
  { ...l("थाल", "thāl", "plate"), p: [.62, .1, .74], at: [.735, .41], f: l("थाल सफा छ।", "thāl saphā chha.", "The plate is clean.") }
];
const FILM = ["नमस्कार।", "मेरो नाम … हो।", "म … मा बस्छु।", "तपाईंलाई भेटेर खुसी लाग्यो।"];
const BOOK = [
  { ...l("अलि महँगो भयो।", "ali mahãgo bhayo.", "That's a bit expensive."), k: "expensive much price costly bargain cheaper pay shop", d: "Friday" },
  { ...l("कति लिनुहुन्छ?", "kati linuhunchha?", "How much do you charge?"), k: "how much price cost charge fare", d: "Friday" },
  { ...l(LOST.ne, LOST.ro, LOST.en), k: "sorry lost confused understand repeat again", d: "Friday" },
  { ...l("बिस्तारै बोल्नुस् न।", "bistārai bolnus na.", "Please speak slowly."), k: "slow slower slowly fast speak", d: "Next week" },
  { ...l("मिठो छ, तर पुग्यो।", "miṭho chha, tara pugyo.", "It's delicious, but I've had enough."), k: "full enough food stop eat no more delicious tasty rice", d: "Next week" },
  { ...l("शौचालय कहाँ छ?", "shauchālaya kahā̃ chha?", "Where's the toilet?"), k: "toilet bathroom loo restroom wash", d: "Holding" },
  { ...l("यहाँ रोक्नुस्।", "yahā̃ roknus.", "Stop here."), k: "stop here taxi get out drop", d: "Holding" }
];
const NOTES = {
  start: "The app opens on tonight's situation, not a menu. There is no account to make first.",
  seat: "You hear a question, show what you understood, then answer it. The app only uses this as a first guess and corrects it from your next few answers.",
  home: "One situation an evening. When you've done it, the app says so and names the day it comes back.",
  taxi: "Nothing is taught before the scene. A word turns up when you need it, and you need it again a minute later with less help. His lowest fare changes every time. On the iPhone, the phone taps your hand when he loses patience.",
  dinner: "The word she uses for you is the score. तपाईं is for a respected guest, तिमी is for family. With your own mother, the score is whether she stays in Nepali. One word won't stop the rice. A whole sentence might.",
  after: "One line to repair, then the evening ends. The return day also goes to the widget and Siri.",
  lens: "In this mockup the camera picture is a drawing. In the app it's the live camera. Object recognition runs on the phone and offers only words from the fixed list.",
  film: "In this mockup nobody is filmed. In the app you record with the front camera, clips stay on your phone, and your first take plays beside your latest.",
  book: "What you own, from word to sentence, and what comes back when. This mockup remembers it in this browser. In the app it stays on your iPhone. For search, Apple Intelligence picks the closest line from the list.",
  outside: "A Lock Screen widget with one line to recall, and Siri or the Action button for the moment you need a phrase."
};
