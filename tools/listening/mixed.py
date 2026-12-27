"""Nepali sentences with everyday English words in them, said by three of the test voices: does the listening write the English words down? 88 of 96 on 26 December. Needs what tools/meaning/spoken.py needs."""
import pathlib, sys; T = pathlib.Path(__file__).resolve().parents[1]; sys.path[:0] = [str(T / x) for x in ("meaning", "listening", "talk")]
import numpy as np, spoken, english
from words import plain
spoken.start(sys.argv[1], [])
S="""आज अफिसमा धेरै बिजी थिएँ|बिजी
हाकिमले धेरै टेन्सन दियो|टेन्सन
विकेन्डमा मुभी हेर्न जाऔँ|विकेन्ड मुभी
मिटिङ लेट भयो|मिटिङ लेट
आज त एकदम बोर भयो|बोर
मेरो फोनको ब्याट्री सकियो|फोन ब्याट्री
भोलि डाक्टरसँग अपोइन्टमेन्ट छ|डाक्टर अपोइन्टमेन्ट
मैले अनलाइन अर्डर गरेँ|अनलाइन अर्डर
ट्राफिक जाम थियो|ट्राफिक जाम
बसको टिकट महँगो छ|बस टिकट
मलाई चकलेट केक मन पर्छ|चकलेट केक
आज जिम गएको थिएँ|जिम
मेरो बोस एकदम स्ट्रिक्ट छ|बोस स्ट्रिक्ट
प्रोजेक्टको डेडलाइन भोलि हो|प्रोजेक्ट डेडलाइन
हामी रेस्टुरेन्टमा डिनर खायौँ|रेस्टुरेन्ट डिनर
कम्प्युटर बिग्रियो|कम्प्युटर
मैले तपाईंलाई म्यासेज पठाएको थिएँ|म्यासेज
आज एकदम रिल्याक्स भयो|रिल्याक्स
गाडी पार्किङमा छ|पार्किङ
साथीको बर्थडे पार्टी छ|बर्थडे पार्टी""".split("\n"); pad=np.zeros(4800,np.float32); ok=n=0; near=0
import difflib
for t in S:
    l,ws=t.split("|")
    for s in (15,3,9):
        h=spoken.written(np.concatenate([pad,spoken.say(l,s),pad]).astype(np.float32)); hw=[plain(x) for x in h.split()]
        for w in ws.split():
            n+=1; p=plain(w); hit=any(x.startswith(p) for x in hw); close=hit or any(english.key(x)[:max(3,len(english.key(p))-1)]==english.key(p)[:max(3,len(english.key(p))-1)] or difflib.SequenceMatcher(None,x[:len(p)+1],p).ratio()>.7 for x in hw); ok+=hit; near+=close
        if s==15: print(l,"|",h)
print("English words written right",ok,"of",n,"; right or close",near)
