"""Teaches the small translator how things are said at home: python3 tools/small/tune.py 3 (rounds) [real lines from usual.py]. Learns from design/talk/phrases.txt and bank.txt, keeps 40 lines back to measure with, and saves home.pt beside the models."""
import sys,re,random,time,torch; import pathlib; sys.path.insert(0,str(pathlib.Path(__file__).parent)); import mt, torch.nn.functional as F
torch.set_num_threads(3); random.seed(1); R=str(pathlib.Path(__file__).resolve().parents[2]/"design/talk")+"/"
P=[tuple(x.strip() for x in l.split("|")) for f in ("phrases.txt","bank.txt") for l in open(R+f,encoding="utf-8") if l.strip() and l[0]!="#"]
P=[p for p in P if len(p)==2]; random.shuffle(P); held,P=P[:40],P[40:]; P += [(r["en"], r["ne"]) for r in map(__import__("json").loads, open(sys.argv[2], encoding="utf-8"))] if len(sys.argv) > 2 else []; sys.path.append(str(pathlib.Path(__file__).resolve().parents[1]/"talk")); import called; P=[p for p in P if not called.fault(p[1], p[0])]    # nobody is called श्रीमती शर्मा or भतिजा at home, so it isn't learned either
print(len(P),"pairs",len(held),"held back")
m=mt.ne(); pre=lambda s:re.sub(r"([।?!,])",r" \1",s)
def batch(b):
    s=[m.ids(a) for a,_ in b]; t=[m.out(pre(n)) for _,n in b]; S=max(map(len,s)); T=max(map(len,t))
    x=torch.full((len(b),S),1); k=torch.zeros(len(b),1,1,S,dtype=torch.bool); y=torch.full((len(b),T),-100); d=torch.full((len(b),T),1)
    for i,(p,q) in enumerate(zip(s,t)): x[i,S-len(p):]=torch.tensor(p); k[i,:,:,S-len(p):]=True; y[i,:len(q)]=torch.tensor(q); d[i,:len(q)]=torch.tensor([2]+q[:-1])
    mem,_=m.encoder(x,m.cs,mask=k); h,_=m.decoder(d,m.cs,mem=mem,mm=k); sel=y!=-100; return F.cross_entropy(h[sel]@m.decoder.embed_tokens.weight.T,y[sel],label_smoothing=.1)
m.eval()
for n,p in m.named_parameters(): p.requires_grad_("embed_tokens" not in n)
o=torch.optim.AdamW([p for p in m.parameters() if p.requires_grad],lr=6e-5,weight_decay=.01); E=int(sys.argv[1]); a=time.time(); B=12; N=E*(len(P)//B+1); i=0
for e in range(E):
    random.shuffle(P); P2=sorted(range(len(P)),key=lambda j:len(P[j][1])//12+random.random()); bs=[P2[j:j+B] for j in range(0,len(P2),B)]; random.shuffle(bs); tot=0
    for b in bs:
        for g in o.param_groups: g["lr"]=6e-5*min(1,(i+1)/20)*(1-i/N)
        l=batch([P[j] for j in b]); l.backward(); torch.nn.utils.clip_grad_norm_(m.parameters(),1.); o.step(); o.zero_grad(); tot+=l.item(); i+=1
    with torch.no_grad(): v=batch(held).item()
    print("epoch",e,round(tot/len(bs),3),"held",round(v,3),round(time.time()-a),"s",flush=True); torch.save(m.state_dict(),mt.AT+"/home.pt")
