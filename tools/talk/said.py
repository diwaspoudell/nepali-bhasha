"""How words are said, word by word: python3 tools/talk/said.py lexicon.tsv  ->  design/talk/said.json

The source is Google's Nepali word list for speech, written by people (language-resources, ne/data/lexicon.tsv, CC BY 4.0). Which written consonants have no vowel after them
is worked out by laying its sounds beside the letters. What's kept: endings of words that settle whether the last vowel is said, and the words that the rules in sounds.py still get wrong."""
import collections, itertools, json, pathlib, re, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent)); import sounds as S

ON={"k":"k","kʰ":"kh","ɡ":"g","ɡʰ":"gh","ŋ":"ng","c":"ts","cʰ":"tsh","ɟ":"jh","ɟʰ":"jhh","ʈ":"tt","ʈʰ":"tth","ɖ":"dd","ɖʰ":"ddh","t":"t","tʰ":"th","d":"d","dʰ":"dh","n":"n","p":"p","pʰ":"ph","b":"b","bʰ":"bh","m":"m","j":"y","ɾ":"r","l":"l","w":"w","s":"s","h":"h","":""}
VO={"ə":["ax"],"aː":["aa"],"ɪ":["i"],"iː":["i"],"ʊ":["u"],"uː":["u"],"ɾɪ":["r","i"],"eː":["e"],"ɛː":["ax","i"],"oː":["o"],"ɔː":["ax","u"]}
def norm(x):
    out=[]
    for p in x.replace(" . "," ").split():
        m=re.match(r"^(ax|aa|[eiou])(j|w)?(n)?$",p)
        if m: out.append(m[1]); out+= {"j":["i"],"w":["u"]}.get(m[2],[])
        else: out.append(p)
    return out
def dist(a,b):
    d=list(range(len(b)+1))
    for i,x in enumerate(a,1):
        p,d[0]=d[0],i
        for j,y in enumerate(b,1):
            c=0 if x==y else .4 if {x,y}<={"w","b","u","o"} or {x,y}<={"y","i","e"} or {x,y}=={"nn","n"} or {x,y}=={"ng","n"} else 1.5 if "ax" in (x,y) else 1
            p,d[j]=d[j],min(d[j]+1,d[j-1]+1,p+c)
    return d[-1]
def mask(w,x):
    s=S.syllables(S.plain(w)); f=[i for i in range(len(s)) if s[i][1]=="ə" and s[i][0]]; t=norm(x); best=[]
    if len(f)>9 or not s: return None
    for k in range(len(f)+1):
        for off in itertools.combinations(f,k):
            q=[]
            for i,(o,v,n) in enumerate(s):
                if o: q.append(ON[o])
                if v and i not in off: q+=VO[v]
            best.append((round(dist(q,t),2),off))
    best.sort(); 
    if len(best)>1 and best[0][0]==best[1][0]: return None
    return best[0] if best[0][0]<=1.6 else None


def al(a,b):
    """Which sound of b stands where each sound of a stands."""
    n,m=len(a),len(b); D=[[0]*(m+1) for _ in range(n+1)]
    for i in range(n+1): D[i][0]=i
    for j in range(m+1): D[0][j]=j
    c=lambda x,y:0 if x==y else .3 if {x,y}<={"w","b","u","o"} or {x,y}<={"y","i","e"} else 1
    for i in range(1,n+1):
        for j in range(1,m+1): D[i][j]=min(D[i-1][j]+1,D[i][j-1]+1,D[i-1][j-1]+c(a[i-1],b[j-1]))
    i,j=n,m; r=[None]*n
    while i and j:
        if D[i][j]==D[i-1][j-1]+c(a[i-1],b[j-1]): i-=1;j-=1; r[i]=b[j]
        elif D[i][j]==D[i-1][j]+1: i-=1
        else: j-=1
    return r


def bs(w, m, x):
    """Which व the source writes as b."""
    s = S.syllables(S.plain(w)); a, at = [], []
    for i, (o, v, n) in enumerate(s):
        if o: a.append(ON[o]); at.append(i if o == "w" else None)
        if v and i not in m: a += VO[v]; at += [None] * len(VO[v])
    return {i for i, y in zip(at, al(a, norm(x))) if i is not None and y == "b"}


def lex(path):
    d = {}
    for l in open(path, encoding="utf-8"):
        l = l.rstrip("\n").split("\t")
        if len(l) == 2 and re.fullmatch(r"[\u0901-\u0963\u0970-\u097f\u200d]+", l[0]): d.setdefault(l[0], l[1])
    return d


def masks(path): return {w: set(m[1]) for w, x in lex(path).items() if (m := mask(w, x))}


def ends(M, least=6, sure=.8):
    """The last letters of a word, one to four of them, and whether its last vowel is said: only where most words agree."""
    c = collections.defaultdict(lambda: [0, 0])
    for w, m in M.items():
        n = S.plain(w); s = S.syllables(n)
        if len(s) > 1 and s[-1][1] == "ə" and s[-1][0] and not s[-1][2]:
            for k in range(1, 5): c[n[-k:]][len(s) - 1 in m] += 1
    ok = {k: v[0] > v[1] for k, v in c.items() if len(k) == 1 or sum(v) >= least and max(v) / sum(v) >= sure}
    return {k: v for k, v in sorted(ok.items()) if len(k) == 1 or v != next(ok[k[-j:]] for j in range(len(k) - 1, 0, -1) if k[-j:] in ok)}   # not what the shorter ending says already


if __name__ == "__main__":
    M, L0 = masks(sys.argv[1]), lex(sys.argv[1]);
    for w, m in list(M.items()):   # तरकारी isn't in the source, but तरकारीमा is
        for e in ("मा", "को", "ले", "लाई", "का", "बाट"):
            t = w[:-len(e)]
            if w.endswith(e) and len(t) > 2 and t not in M and re.search("[ािीुूेैोौँ]$", t): M[t], L0[t] = m, re.sub(r" \. [^.]*$", "", L0[w])
    E = ends(M); E["ेन"] = True; S.SAID = {"words": {}, "ends": E, "b": {}}; bad, b, L = {}, {}, L0
    for w, m in M.items():
        n = S.plain(w)
        if n not in S.KEEP and n != "दिन" and S.silent(n) != m: bad[n] = "".join(map(str, sorted(m)))
        if "व" in n and (y := bs(w, m, L[w])) != S.asb(n): b[n] = "".join(map(str, sorted(y)))
    S.SAID["b"] = dict(sorted(b.items())); S.SAID["words"] = dict(sorted(bad.items())); S.DATA.write_text(json.dumps({"from": "Google language-resources, ne/data/lexicon.tsv, CC BY 4.0, changed: only which written consonants have no vowel, and which व are said b", **S.SAID}, ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8")
    print(len(M), "words in the source,", len(S.SAID["ends"]), "endings,", len(bad), "words kept because the rules get them wrong, and", len(b), "for how व is said")
