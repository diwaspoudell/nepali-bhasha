// The situations. Every Nepali line is one of the course's, and none has been checked by someone who grew up with Nepali.
// them: what they say. say: what fits as an answer (several when it's the learner's own truth). means: what the answer could be, in English, the fitting one first.
// re: what they say to a kind of answer (design/meaning/PLAN.md), where it isn't back. sad: kinds nobody smiles about. skip: kinds that settle the next turn too. asks: they ask back, and wait for the answer. as: the line a kind counts for. Only the app uses these five: this mockup still listens for its own lines.
// open: what they end on, the first of these that the learner can't answer yet.
// listen, lead: how much there is to follow, and whether the learner answers (1) or has to lead (3).
const SCENES = (() => {
  const L = { // the learner's lines
    namaste: ["नमस्ते।", "namaste", "Hello"], fine: ["सन्चै छु।", "sanchai chhu", "I'm well"], how: ["सन्चै हुनुहुन्छ?", "sanchai hunuhunchha?", "Are you well?"], ate: ["खाएँ।", "khāẽ", "Yes, I've eaten"],
    busy: ["हजुर, धेरै काम छ।", "hajur, dherai kām chha", "Yes, a lot of work"], out: ["साथीसँग घुम्न गएँ।", "sāthīsãga ghumna gaẽ", "I went out with a friend"], okay: ["हुन्छ।", "hunchha", "All right"],
    tasty: ["धेरै मिठो छ!", "dherai miṭho chha!", "It's delicious!"], full: ["पुग्यो, पुग्यो।", "pugyo, pugyo", "I'm full, really"], what: ["ए, के भयो?", "e, ke bhayo?", "Oh, what's wrong?"], med: ["औषधि खानुभयो?", "auṣadhi khānubhayo?", "Have you taken medicine?"], take: ["औषधि खानुस् है।", "auṣadhi khānus hai", "Do take some, okay?"],
    hikid: ["हेलो! सन्चै छौ?", "helo! sanchai chhau?", "Hello! Are you well?"], doing: ["के गर्दै छौ?", "ke gardai chhau?", "What are you doing?"], playing: ["ए, के खेल्दै छौ?", "e, ke kheldai chhau?", "Oh, what are you playing?"], tea: ["चिया।", "chiyā", "Tea"],
    learning: ["सिक्दै छु।", "sikdai chhu", "I'm learning"], like: ["मन पर्छ।", "man parchha", "I like it"], nothot: ["धेरै पिरो मन पर्दैन।", "dherai piro man pardaina", "Not very hot"],
  };
  const T = { // theirs
    namaste: ["नमस्ते।", "namaste", "Hello"], well: ["सन्चै छौ?", "sanchai chhau?", "Are you well?"], ate: ["खाना खायौ?", "khānā khāyau?", "Have you eaten?"], work: ["आज धेरै काम छ?", "āja dherai kām chha?", "Lots of work today?"], did: ["हिजो के गर्‍यौ?", "hijo ke garyau?", "What did you do yesterday?"],
    e: ["ए।", "e", "I see"], okay: ["हुन्छ।", "hunchha", "All right"], fine: ["सन्चै छु।", "sanchai chhu", "I'm well"], eat: ["ल, खाना खाऊ।", "la, khānā khāū", "Go on, eat"], hot: ["कस्तो छ? पिरो छ?", "kasto chha? piro chha?", "How is it? Is it hot?"], more: ["अलिकति थप है?", "alikati thapa hai?", "Have a little more, will you?"], little: ["अलिकति!", "alikati!", "Just a little!"],
    ill: ["आज अलि सन्चो छैन।", "āja ali sancho chhaina", "I'm not so well today"], head: ["टाउको दुखेको छ।", "ṭāuko dukheko chha", "I have a headache"], notyet: ["खाएको छैन।", "khāeko chhaina", "I haven't taken any"], when: ["कहिले आउँछौ?", "kahile āũchhau?", "When are you coming?"],
    oh: ["ए, के भयो?", "e, ke bhayo?", "Oh, what's wrong?"], me: ["खाएँ।", "khāẽ", "Yes, I've eaten"],
    helo: ["हेलो!", "helo!", "Hello!"], play: ["खेल्दै छु।", "kheldai chhu", "I'm playing"], game: ["गेम!", "gem!", "A game!"], this: ["यो के हो?", "yo ke ho?", "What's this?"], guess: ["थाहा छ?", "thāhā chha?", "Guess what?"],
    speak: ["नेपाली बोल्नुहुन्छ?", "nepālī bolnuhunchha?", "Do you speak Nepali?"], nice: ["ए, राम्रो!", "e, rāmro!", "Oh, nice!"], piro: ["पिरो मन पर्छ?", "piro man parchha?", "Do you like it hot?"], right: ["ए। हुन्छ, हुन्छ।", "e. hunchha, hunchha", "Ah. All right, all right"], name: ["तपाईंको नाम के हो?", "tapāīko nām ke ho?", "What's your name?"],
  };
  const HE = { voice: "f", they: "he", them: "him" }, SHE = { voice: "m", they: "she", them: "her" };
  // The first visit. Each line is harder than the one before it
  const first = { who: HE, pics: { rest: "f-rest", ask: "f-ask", glad: "f-glad" }, turns: [
    { them: "namaste", say: ["namaste"], means: ["Say hello back", "Say goodbye", "Say thank you"], cue: "Say hello to him.", pic: "rest" },
    { them: "well", say: ["fine"], means: ["Say you're well", "Say your name", "Say you're hungry"], cue: "Say how you are.", back: "e", pic: "ask", re: { back: "fine", notwell: "oh" }, sad: ["notwell"], asks: ["notwell"] },
    { them: "ate", say: ["ate"], means: ["Say you've eaten", "Say you're tired", "Say it's cold"], cue: "Say if you've eaten.", back: "okay", pic: "ask", re: { notyet: "eat", later: "okay", back: "me" } },
    { them: "work", say: ["busy"], means: ["Say it's been a lot of work", "Say you're coming soon", "Say you don't like it"], cue: "Say if there's a lot of work.", back: "e", pic: "rest", re: { back: "" } },
    { them: "did", say: ["out"], means: ["Say you went out with a friend", "Say you're having tea", "Say you're learning Nepali"], cue: "Say what you did.", back: "e", pic: "ask", re: { back: "" } },
  ] };
  const list = [
    { id: "tea", listen: 1, lead: 1, order: 0, title: "Morning tea with her", where: "Her kitchen. She's up before everyone.", who: SHE, asks: 1, pics: { rest: "v-tea", ask: "v-tea", glad: "v-tea" }, turns: [
      { them: "namaste", say: ["namaste"], cue: "Say hello to her.", means: ["Say hello back", "Say goodbye", "Say thank you"] },
      { them: "well", say: ["fine"], cue: "Say how you are.", means: ["Say you're well", "Say your name", "Say you're hungry"], back: "e", re: { back: "fine", notwell: "oh" }, sad: ["notwell"], asks: ["notwell"] },
      { them: null, say: ["how"], cue: "Now ask if she's well.", means: ["Ask if she's well", "Ask where she is", "Ask what it is"], back: "fine" } ], open: ["ate", "did", "when"] },
    { id: "paper", listen: 1, lead: 1, like: "first", order: 1, title: "He puts the paper down", where: "The table by the window. He looks up when you sit.", who: HE, asks: 1, pics: { rest: "f-tea", ask: "f-tea", glad: "f-tea" }, turns: [
      { them: "namaste", say: ["namaste"], cue: "Say hello to him.", means: ["Say hello back", "Say goodbye", "Say thank you"] },
      { them: "well", say: ["fine"], cue: "Say how you are.", means: ["Say you're well", "Say your name", "Say you're hungry"], back: "e", re: { back: "fine", notwell: "oh" }, sad: ["notwell"], asks: ["notwell"] },
      { them: "ate", say: ["ate"], cue: "Say if you've eaten.", means: ["Say you've eaten", "Say you're tired", "Say it's cold"], back: "okay", re: { notyet: "eat", later: "okay", back: "me" } },
      { them: null, say: ["how"], cue: "He's still looking at you. Ask how he is.", means: ["Ask if he's well", "Ask where he is", "Ask what it is"], back: "fine", re: { askate: "me" } } ], open: ["work", "did", "when"] },
    { id: "dinner", listen: 3, lead: 1, order: 2, title: "She won't stop serving", where: "Dinner at hers. Your plate is already full.", who: SHE, asks: 1, pics: { rest: "v-dine", ask: "v-serve", glad: "v-dine-glad" }, turns: [
      { them: "eat", say: ["okay"], cue: "She wants you to eat. Answer her.", means: ["Say all right, and start eating", "Say you're not well", "Ask what it is"], pic: "rest", re: { join: "okay", no: "little" } },
      { them: "hot", say: ["tasty"], cue: "Say how it tastes.", means: ["Say it's delicious", "Say it's cold outside", "Say you're coming soon"], pic: "rest", re: { hot: "e", nothot: "e", bad: "e" }, sad: ["bad"] },
      { them: "more", say: ["full"], cue: "Say if you want more.", means: ["Say you're full", "Say you're well", "Say you have a lot of work"], pic: "ask", re: { yes: "okay" }, skip: ["yes"] },
      { them: "little", say: ["okay"], cue: "She won't give up. What do you say?", means: ["Give in and say all right", "Say goodbye", "Ask how she is"], pic: "ask", re: { no: "okay" } } ], open: ["did", "when"] },
    { id: "shop", listen: 2, lead: 1, order: 3, title: "The corner shop", where: "You only wanted rice. She's never seen you before.", who: { voice: "s", they: "she", them: "her" }, pics: { rest: "s-rest", ask: "s-show", glad: "s-rest" }, turns: [
      { them: "namaste", say: ["namaste"], cue: "Say hello to her.", means: ["Say hello back", "Say goodbye", "Say thank you"], pic: "rest" },
      { them: "speak", say: ["learning"], cue: "Say if you speak it.", means: ["Say you're learning", "Say you're full", "Say you're not well"], back: "nice", pic: "rest", re: { no: "right" } },
      { them: "piro", say: ["like", "nothot"], cue: "She's holding up a jar of pickle. Tell her what's true for you.", means: ["Say whether you like it hot", "Say you've eaten", "Say what you did yesterday"], back: "right", pic: "ask", as: { yes: "like", little: "nothot", no: "nothot" } } ], open: ["name"] },
    { id: "ill", listen: 2, lead: 3, order: 4, title: "She isn't herself today", where: "She's on the sofa under a blanket, and she's quiet.", who: SHE, asks: 1, pics: { rest: "v-ill", ask: "v-ill", glad: "v-ill-glad" }, turns: [
      { them: "ill", say: ["what"], cue: "She isn't so well. Ask what's wrong.", means: ["Ask what's wrong", "Say that's nice", "Say you're full"], back: "head", re: { askmed: "notyet" }, skip: ["askmed"], as: { askmed: "med" }, grave: 1 },
      { them: null, say: ["med"], cue: "Ask if she's taken any medicine.", means: ["Ask if she's taken medicine", "Ask when she's coming", "Ask her name"], back: "notyet", grave: 1, re: { care: "okay" }, skip: ["care"] },
      { them: null, say: ["take"], cue: "Tell her to take some.", means: ["Tell her to take some", "Tell her you've eaten", "Tell her you went out"], back: "okay" } ], open: ["when"] },
    { id: "child", listen: 3, lead: 3, order: 5, title: "The one with the game", where: "A girl of eight, on the carpet. She talks fast.", who: { voice: "k", they: "she", them: "her" }, pics: { rest: "n-rest", ask: "n-rest", glad: "n-glad" }, turns: [
      { them: "helo", say: ["hikid"], cue: "Say hello, and ask if she's well. With a child the end of the word changes.", means: ["Say hello and ask how she is", "Say goodbye", "Say you're full"], back: "fine" },
      { them: null, say: ["doing"], cue: "Ask what she's doing.", means: ["Ask what she's doing", "Ask if she's eaten", "Ask her name"], back: "play" },
      { them: null, say: ["playing"], cue: "Ask what she's playing.", means: ["Ask what she's playing", "Ask where she is", "Ask how old she is"], back: "game" },
      { them: "this", say: ["tea"], cue: "Tell her what it is.", means: ["Tell her what it is", "Say you're well", "Say all right"], back: "e", pic: "ask", camera: 1 } ], open: ["guess"] },
  ];
  return { L, T, first, list };
})();
if (typeof module != "undefined" && module) module.exports = SCENES;
