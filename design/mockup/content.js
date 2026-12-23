// All teaching content lives here, apart from the code. Every Nepali line still needs a native speaker's check.
// ne = Devanagari, ro = how it sounds, en = meaning. In answer lists the first one is right.
const UI = {
 "startT": "Learn Nepali by talking to people",
 "whyT": "Who will you speak Nepali with?",
 "whyP": "Your first conversations follow from this.",
 "check": "What do you know already?",
 "notyet": "I don't know yet",
 "next": "Continue",
 "checkP": "Six quick ones. They get harder when you're right and easier when you're not.",
 "ridgeT": "Your starting ridge",
 "ridgeP": "Each peak is one skill. Practice raises them.",
 "skip": "Skipping, you know this",
 "plan": "Your first stop, built from that",
 "toTrail": "Take me to the trail",
 "strong": "Strong",
 "some": "Some",
 "fresh": "New to you",
 "sk": {
  "script": "Reading",
  "words": "Words",
  "grammar": "Sentences",
  "respect": "Respect"
 },
 "go": "Start",
 "again": "Do it again",
 "today": "Next up",
 "talkGo": "Go to the tea stall",
 "trail": "Trail",
 "words": "Words",
 "talk": "Talk",
 "m": "m",
 "right": "Yes",
 "wrong": "Not quite",
 "hold": "Hold and say it",
 "heard": "Example result",
 "type": "Or type your own reply",
 "goals": [
  "Order two teas",
  "Sort out the sugar",
  "Pay"
 ],
 "winT": "You just ordered tea in Nepali",
 "winSolid": "You said these well",
 "winWork": "Bring back tomorrow",
 "back": "Back to the trail",
 "natural": "More natural",
 "listen": "Listen",
 "noVoice": "No Nepali voice on this device to play that with",
 "locked": "You'll get here",
 "close": "Close",
 "day": "Day 1 on the trail",
 "begin": "Find my starting point"
};
const WHY = [
 {
  "id": "family",
  "en": "Family or in-laws",
  "next": "Dinner with the family"
 },
 {
  "id": "travel",
  "en": "People I meet on a trip",
  "next": "Finding the right bus"
 },
 {
  "id": "work",
  "en": "People I work with",
  "next": "Small talk before a meeting"
 },
 {
  "id": "roots",
  "en": "My own community",
  "next": "Meeting an elder at a festival"
 }
];
const CHECK = [
 {
  "sk": "script",
  "lv": 1,
  "ne": "नमस्ते",
  "hide": 1,
  "q": "What does this say?",
  "a": [ "Namaste", "Nepal", "Dhanyabād"
  ]
 },
 {
  "sk": "script",
  "lv": 2,
  "ne": "पानी",
  "hide": 1,
  "q": "How does this sound?",
  "a": [ "pāni", "nāni", "pāti"
  ]
 },
 {
  "sk": "script",
  "lv": 3,
  "ne": "काठमाडौँ",
  "hide": 1,
  "q": "Which place is this?",
  "a": [ "Kathmandu", "Kaski", "Kirtipur"
  ]
 },
 {
  "sk": "words",
  "lv": 1,
  "ne": "टिकट कहाँ छ?",
  "ro": "Ṭikaṭ kahā̃ chha?",
  "q": "What does it mean?",
  "a": [ "Where is the ticket?", "The ticket is cheap", "Is this the bus?"
  ],
  "tip": "Nepali borrowed ticket, bus and cup from English. You have a head start."
 },
 {
  "sk": "words",
  "lv": 1,
  "ne": "धन्यवाद",
  "ro": "Dhanyabād",
  "q": "What does it mean?",
  "a": [ "Thank you", "Good night", "Excuse me"
  ]
 },
 {
  "sk": "words",
  "lv": 2,
  "ne": "मलाई भोक लाग्यो।",
  "ro": "Malāi bhok lāgyo.",
  "q": "What does it mean?",
  "a": [ "I'm hungry", "I'm tired", "I'm lost"
  ]
 },
 {
  "sk": "words",
  "lv": 3,
  "ne": "भोलि भेटौँला।",
  "ro": "Bholi bheṭaũlā.",
  "q": "What does it mean?",
  "a": [ "See you tomorrow", "See you tonight", "I saw you yesterday"
  ]
 },
 {
  "sk": "grammar",
  "lv": 1,
  "ne": "मेरो नाम सारा हो।",
  "ro": "Mero nām Sārā ho.",
  "q": "What does it mean?",
  "a": [ "My name is Sara", "Sara is my friend", "Where is Sara?"
  ]
 },
 {
  "sk": "grammar",
  "lv": 2,
  "say": "I drink tea",
  "q": "Put it in Nepali order",
  "tiles": [ [ "म", "ma" ], [ "चिया", "chiyā" ], [ "पिउँछु", "piũchhu" ]
  ]
 },
 {
  "sk": "grammar",
  "lv": 3,
  "ne": "म हिजो पोखरा गएँ।",
  "ro": "Ma hijo Pokharā gaẽ.",
  "q": "What does it mean?",
  "a": [ "I went to Pokhara yesterday", "I'm going to Pokhara tomorrow", "I live in Pokhara"
  ]
 },
 {
  "sk": "respect",
  "lv": 2,
  "who": "grandma",
  "q": "Ask your friend's grandmother how she is",
  "a": [ [ "तपाईंलाई कस्तो छ?", "Tapāĩlāi kasto chha?" ], [ "तिमीलाई कस्तो छ?", "Timilāi kasto chha?" ], [ "तँलाई कस्तो छ?", "Tãlāi kasto chha?" ]
  ]
 }
];
const ROUNDS = {
 "letters": "Read your first word",
 "order": "The verb goes last",
 "hochha": "Two words for “is”",
 "dial": "The respect dial",
 "say": "Say it out loud",
 "talk": "Order tea from Didi"
};
const HOCHHA = [
 {
  "ne": "यो मेरो घर",
  "ro": "Yo mero ghar",
  "en": "This is my house",
  "a": "ho"
 },
 {
  "ne": "चिया तातो",
  "ro": "Chiyā tāto",
  "en": "The tea is hot",
  "a": "chha"
 },
 {
  "ne": "उनको नाम माया",
  "ro": "Unko nām Māyā",
  "en": "Her name is Maya",
  "a": "ho"
 },
 {
  "ne": "पानी चिसो",
  "ro": "Pāni chiso",
  "en": "The water is cold",
  "a": "chha"
 }
];
const DIAL = {
 "say": "Will you have tea?",
 "lv": [
  { "p": "तँ", "pr": "tã", "ne": "चिया खान्छस्?", "ro": "Chiyā khānchhas?"
  },
  { "p": "तिमी", "pr": "timi", "ne": "चिया खान्छौ?", "ro": "Chiyā khānchhau?"
  },
  { "p": "तपाईं", "pr": "tapāĩ", "ne": "चिया खानुहुन्छ?", "ro": "Chiyā khānuhunchha?"
  }
 ],
 "who": [
  { "id": "grandma", "a": 2, "en": "Your friend's grandmother", "okEn": "तपाईं for elders, always.", "noEn": "Too casual for an elder. Turn it up."
  },
  { "id": "friend", "a": 1, "en": "A close friend your age", "okEn": "तिमी is warm and easy between friends.", "noEn": "तिमी fits here. तपाईं sounds distant, and तँ is only for the very closest."
  },
  { "id": "didi", "a": 2, "en": "A shopkeeper you've just met", "okEn": "New people get तपाईं.", "noEn": "You've just met. Start with तपाईं."
  }
 ]
};
const ORDER = {
 "say": "Two cups of tea, please",
 "tiles": [
  [ "दुई कप", "dui kap"
  ],
  [ "चिया", "chiyā"
  ],
  [ "दिनुस् न", "dinus na"
  ]
 ],
 "ne": "दुई कप चिया दिनुस् न।",
 "ro": "Dui kap chiyā dinus na."
};
const TALK = [
 {
  "d": { "ne": "नमस्ते! के खानुहुन्छ?", "ro": "Namaste! Ke khānuhunchha?", "en": "Hello! What will you have?"
  },
  "o": [ { "ok": 2, "ne": "नमस्ते दिदी, दुई कप चिया दिनुस् न।", "ro": "Namaste didi, dui kap chiyā dinus na.", "en": "Hello, two cups of tea please.", "cEn": "न at the end softens it, the way “please” does." }, { "ok": 0, "ne": "दुई कप चिया देऊ।", "ro": "Dui kap chiyā deu.", "en": "Give me two cups of tea.", "cEn": "देऊ is for close friends. With someone new, say दिनुस्.", "better": "दुई कप चिया दिनुस् न।" }, { "ok": 1, "ne": "चिया?", "ro": "Chiyā?", "en": "Tea?", "cEn": "It works. Add how many, and दिनुस् न to be polite.", "better": "दुई कप चिया दिनुस् न।" }
  ]
 },
 {
  "d": { "ne": "हुन्छ, दुई कप। चिनी हाल्ने कि नहाल्ने?", "ro": "Hunchha, dui kap. Chini hālne ki nahālne?", "en": "Okay, two cups. Sugar or no sugar?"
  },
  "o": [ { "ok": 2, "ne": "अलि कम चिनी हाल्नुस् न।", "ro": "Ali kam chini hālnus na.", "en": "A little less sugar, please.", "cEn": "अलि कम is “a little less”. You'll use it for spice too." }, { "ok": 1, "ne": "चिनी चाहिँदैन।", "ro": "Chini chāhĩdaina.", "en": "I don't need sugar.", "cEn": "Clear and fine. चाहिँदैन is “don't need”." }, { "ok": 0, "ne": "होइन।", "ro": "Hoina.", "en": "No, it isn't.", "cEn": "होइन means “it isn't”. To turn down sugar, say नहाल्नुस्.", "better": "चिनी नहाल्नुस्।" }
  ]
 },
 {
  "d": { "ne": "लिनुस्, तातो छ है।", "ro": "Linus, tāto chha hai.", "en": "Here you go. Careful, it's hot."
  },
  "o": [ { "ok": 2, "ne": "मिठो छ दिदी! कति भयो?", "ro": "Miṭho chha didi! Kati bhayo?", "en": "It's delicious! How much is it?", "cEn": "Praise first, then the price. That gets a smile." }, { "ok": 1, "ne": "कति भयो?", "ro": "Kati bhayo?", "en": "How much is it?", "cEn": "Perfectly normal. A मिठो छ first is warmer." }, { "ok": 0, "ne": "कति बज्यो?", "ro": "Kati bajyo?", "en": "What time is it?", "cEn": "That asks the time. For the price, say कति भयो?", "better": "कति भयो?", "r": { "ne": "दस बज्यो! अनि चियाको पचास रुपैयाँ।", "ro": "Das bajyo! Ani chiyāko pachās rupaiyā̃.", "en": "It's ten! And fifty rupees for the tea." } }
  ]
 },
 {
  "d": { "ne": "पचास रुपैयाँ भयो।", "ro": "Pachās rupaiyā̃ bhayo.", "en": "That's fifty rupees."
  },
  "o": [ { "ok": 2, "ne": "लिनुस् दिदी। फेरि आउँछु।", "ro": "Linus didi. Pheri āũchhu.", "en": "Here you are. I'll come again.", "cEn": "फेरि आउँछु is a lovely way to leave a shop." }, { "ok": 1, "ne": "धन्यवाद।", "ro": "Dhanyabād.", "en": "Thank you.", "cEn": "Fine, if a little formal. फेरि आउँछु, “I'll come again”, is warmer." }
  ]
 }
];
const BYE = {
 "ne": "फेरि आउनुस् है!",
 "ro": "Pheri āunus hai!",
 "en": "Come again!"
};
const STOPS = [
 {
  "n": "Kathmandu",
  "m": 1400,
  "x": 118,
  "y": 1530,
  "en": "Order tea"
 },
 {
  "n": "Lukla",
  "m": 2860,
  "x": 272,
  "y": 1345,
  "why": 1
 },
 {
  "n": "Namche Bazaar",
  "m": 3440,
  "x": 112,
  "y": 1160,
  "en": "Bargain at the Saturday market"
 },
 {
  "n": "Tengboche",
  "m": 3860,
  "x": 268,
  "y": 975,
  "en": "Visit someone's home"
 },
 {
  "n": "Dingboche",
  "m": 4410,
  "x": 122,
  "y": 800,
  "en": "Say what hurts"
 },
 {
  "n": "Lobuche",
  "m": 4940,
  "x": 262,
  "y": 635,
  "en": "Tell what happened yesterday"
 },
 {
  "n": "Gorak Shep",
  "m": 5164,
  "x": 142,
  "y": 490,
  "en": "Disagree, and joke about it"
 },
 {
  "n": "Everest Base Camp",
  "m": 5364,
  "x": 232,
  "y": 350,
  "en": "A whole hour in Nepali"
 }
];
const WORDS = [
 {
  "ne": "नमस्ते",
  "ro": "namaste",
  "en": "hello",
  "g": "same",
  "s": 3
 },
 {
  "ne": "कप",
  "ro": "kap",
  "en": "cup",
  "g": "same",
  "s": 3
 },
 {
  "ne": "टिकट",
  "ro": "ṭikaṭ",
  "en": "ticket",
  "g": "same",
  "s": 3
 },
 {
  "ne": "चिया",
  "ro": "chiyā",
  "en": "tea",
  "g": "new",
  "s": 2,
  "x": [ "चिया तातो छ।", "Chiyā tāto chha.", "The tea is hot."
  ]
 },
 {
  "ne": "मिठो",
  "ro": "miṭho",
  "en": "tasty, sweet",
  "g": "new",
  "s": 2,
  "x": [ "मिठो छ!", "Miṭho chha!", "It's delicious!"
  ]
 },
 {
  "ne": "कति",
  "ro": "kati",
  "en": "how much, how many",
  "g": "new",
  "s": 1,
  "x": [ "कति भयो?", "Kati bhayo?", "How much is it?"
  ]
 },
 {
  "ne": "पसल",
  "ro": "pasal",
  "en": "shop",
  "g": "new",
  "s": 1,
  "x": [ "चिया पसल", "chiyā pasal", "tea shop"
  ]
 },
 {
  "ne": "भोलि",
  "ro": "bholi",
  "en": "tomorrow",
  "g": "new",
  "s": 1,
  "x": [ "भोलि भेटौँला।", "Bholi bheṭaũlā.", "See you tomorrow."
  ]
 },
 {
  "ne": "पानी",
  "ro": "pāni",
  "en": "water, also rain",
  "g": "new",
  "s": 1,
  "x": [ "पानी पर्‍यो।", "Pāni paryo.", "It rained."
  ]
 }
];
const GROUPS = {
 "same": "You already had these",
 "new": "New"
};
const PEOPLE = [
 {
  "id": "didi",
  "ne": "दिदी",
  "en": "Didi at the tea stall",
  "sub": "Order, pay, chat",
  "open": 1
 },
 {
  "id": "dai",
  "ne": "दाइ",
  "en": "Dai at the market",
  "sub": "Bargains hard. Opens at Namche."
 },
 {
  "id": "grandma",
  "ne": "हजुरआमा",
  "en": "Hajuraama, a grandmother",
  "sub": "Notices every pronoun. Opens at Tengboche."
 },
 {
  "id": "friend",
  "ne": "साथी",
  "en": "Sathi, a friend your age",
  "sub": "Talks fast, uses slang. Opens at Lobuche."
 }
];
const NOTES = {
 "start": "English speakers first. The lesson files are kept apart from the app, so Hindi can be added later.",
 "why": "The answer picks which conversations come first.",
 "check": "Runs on the phone with no internet. Questions come from a checked list, so the check itself can't invent bad Nepali.",
 "ridge": "Built from your answers. Known things are skipped and the lesson plan changes to match.",
 "trail": "Altitude is the score. It rises when you use a word in a conversation, not when you tap through a lesson.",
 "lesson": "Lessons use checked sentences only. iOS 26 gives apps no Nepali voice, and I'm still checking iOS 27. A person reading the lines in would sound best.",
 "say": "Apple doesn't offer Nepali speech recognition, so scoring your voice needs an online service. This mockup doesn't listen. The result is an example.",
 "talk": "Apple's on-device AI doesn't list Nepali, so Didi needs an online AI model. The three suggested replies are scripted. If you type your own, a live AI answers and can make mistakes.",
 "win": "Shows what held and what to bring back. Missed words return the next day.",
 "words": "Words fade if you don't use them. The app picks what to bring back.",
 "people": "Each person speaks at a different level of respect and speed."
};

const HUNT = [
 { "at": [92, 418], "ne": "कप", "ro": "kap", "en": "cup" }, { "at": [196, 372], "ne": "किताब", "ro": "kitāb", "en": "book" },
 { "at": [300, 330], "ne": "बोतल", "ro": "botal", "en": "bottle" }, { "at": [296, 118], "ne": "झ्याल", "ro": "jhyāl", "en": "window" },
 { "at": [70, 210], "ne": "घडी", "ro": "ghaḍi", "en": "clock" }, { "at": [186, 500], "ne": "कुर्सी", "ro": "kursi", "en": "chair" }
];
const NUMS = [["एक", "ek"], ["दुई", "dui"], ["तीन", "tin"], ["चार", "chār"], ["पाँच", "pā̃ch"]];
const HELP = [
 { "q": "I'm really thirsty", "ne": "मलाई तिर्खा लाग्यो।", "ro": "Malāi tirkhā lāgyo.", "en": "I'm thirsty" },
 { "q": "She's talking too fast", "ne": "बिस्तारै बोल्नुस् न।", "ro": "Bistārai bolnus na.", "en": "Please speak slowly" },
 { "q": "Where's the bathroom?", "ne": "शौचालय कहाँ छ?", "ro": "Shauchālaya kahā̃ chha?", "en": "Where is the toilet?" },
 { "q": "What do I owe you?", "ne": "कति भयो?", "ro": "Kati bhayo?", "en": "How much is it?" }
];
Object.assign(NOTES, {
 "practice": "Four ways to practise away from the trail. The word hunt, hand signs and letters work with no internet.",
 "hunt": "The camera recognises common objects on the phone and looks up its Nepali name in a checked list. On an iPhone with Apple Intelligence, a second look helps when the first is unsure. Pictures stay on the phone.",
 "hands": "The front camera counts your fingers and sees your palms meet. It runs on the phone, on any recent iPhone.",
 "write": "Try it with your finger. The app compares your strokes with the letter's shape and taps back when you get it.",
 "diary": "You film yourself saying one line at each stop. The clips stay on the phone, and you can play your first beside your latest.",
 "outside": "A widget, Siri and the Action button. All three answer from the checked phrase list."
});
