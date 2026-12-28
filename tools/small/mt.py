"""A small translator, IndicTrans2 with 212 million numbers a direction (prajdabre/rotary-indictrans2-en-indic-dist-200M and -indic-en-, MIT), written out plainly: load, translate, learn.
Put each model's files in a folder: FOLDER/en (English to Nepali) and FOLDER/ne (Nepali to English), FOLDER from the variable MT, else /tmp/it2. Needs torch and sentencepiece."""
import json, math, os, sys, time, torch, torch.nn as nn, torch.nn.functional as F
import sentencepiece as spm
H=8; D=512; HD=64; R=32
def rot(T,dev=None):
    f=1/(50000**(torch.arange(0,R,2,device=dev).float()/R)); t=torch.arange(T,device=dev).float()[:,None]*f; t=t.repeat_interleave(2,-1); return t.cos(),t.sin()
def turn(x,cs,off=0):
    c,s=cs[0][off:off+x.shape[-2]],cs[1][off:off+x.shape[-2]]; a,b=x[...,:R],x[...,R:]; h=torch.stack((-a[...,1::2],a[...,::2]),-1).flatten(-2); return torch.cat((a*c+h*s,b),-1)
class Att(nn.Module):
    def __init__(s): super().__init__(); s.k_proj,s.v_proj,s.q_proj,s.out_proj=(nn.Linear(D,D) for _ in range(4))
    def forward(s,x,mem=None,mask=None,cs=None,causal=False,past=None):
        sp=lambda y:y.view(y.shape[0],-1,H,HD).transpose(1,2); q=sp(s.q_proj(x))
        if mem is not None and past is not None: k,v=past
        else:
            m=x if mem is None else mem; k,v=sp(s.k_proj(m)),sp(s.v_proj(m))
            if mem is None and past is not None: k,v=torch.cat((past[0],k),2),torch.cat((past[1],v),2)
        kk=k; 
        if cs is not None: q=turn(q,cs,k.shape[2]-q.shape[2]); kk=turn(k,cs)
        o=F.scaled_dot_product_attention(q,kk,v,attn_mask=mask,is_causal=causal and q.shape[2]>1); return s.out_proj(o.transpose(1,2).flatten(2)),(k,v)
class Layer(nn.Module):
    def __init__(s,dec):
        super().__init__(); s.self_attn=Att(); s.self_attn_layer_norm=nn.LayerNorm(D); s.fc1=nn.Linear(D,2048); s.fc2=nn.Linear(2048,D); s.final_layer_norm=nn.LayerNorm(D)
        if dec: s.encoder_attn=Att(); s.encoder_attn_layer_norm=nn.LayerNorm(D)
        s.dec=dec
    def forward(s,x,cs,mask=None,mem=None,mm=None,past=None):
        a,p1=s.self_attn(s.self_attn_layer_norm(x),mask=mask,cs=cs,causal=s.dec,past=past and past[0]); x=x+a; p2=None
        if s.dec: a,p2=s.encoder_attn(s.encoder_attn_layer_norm(x),mem=mem,mask=mm,past=past and past[1]); x=x+a
        return x+s.fc2(F.gelu(s.fc1(s.final_layer_norm(x)))),(p1,p2)
class Stack(nn.Module):
    def __init__(s,V,dec): super().__init__(); s.embed_tokens=nn.Embedding(V,D); s.layers=nn.ModuleList(Layer(dec) for _ in range(18)); s.layer_norm=nn.LayerNorm(D); s.layernorm_embedding=nn.LayerNorm(D)
    def forward(s,ids,cs,past=None,**k):
        x=s.layernorm_embedding(s.embed_tokens(ids)*math.sqrt(D)); new=[]
        for i,l in enumerate(s.layers): x,p=l(x,cs,past=past and past[i],**k); new.append(p)
        return s.layer_norm(x),new
class MT(nn.Module):
    def __init__(s,d,src,tgt):
        super().__init__(); w=torch.load(d+"/pytorch_model.bin",map_location="cpu",weights_only=True); s.encoder=Stack(len(w["model.encoder.embed_tokens.weight"]),False); s.decoder=Stack(len(w["model.decoder.embed_tokens.weight"]),True)
        miss=s.load_state_dict({k[6:]:v for k,v in w.items() if k.startswith("model.")},strict=False); assert not miss.missing_keys,miss.missing_keys[:5]; s.other=miss.unexpected_keys
        s.a,s.b=(spm.SentencePieceProcessor(model_file=f"{d}/model.{x}") for x in ("SRC","TGT")); s.sv,s.tv=(json.load(open(f"{d}/dict.{x}.json")) for x in ("SRC","TGT")); s.back={v:k for k,v in s.tv.items()}; s.tags=[src,tgt]; s.cs=rot(512)
    def ids(s,t): return [s.sv.get(x,s.sv["<unk>"]) for x in s.tags+s.a.EncodeAsPieces(t)]+[2]
    def out(s,t): return [s.tv.get(x,s.tv["<unk>"]) for x in s.b.EncodeAsPieces(t)]+[2]
    def text(s,i): return "".join(s.back[x] for x in i if x>3).replace("▁"," ").strip()
    @torch.inference_mode()
    def say(s,t,beams=4,n=1,ban=(),most=60):
        mem,_=s.encoder(torch.tensor([s.ids(t)]),s.cs); live=[(0.,[2],None)]; done=[]
        for _ in range(most):
            past=None if live[0][2] is None else [tuple((torch.cat([l[2][i][j][0] for l in live]),torch.cat([l[2][i][j][1] for l in live])) for j in (0,1)) for i in range(18)]
            x,new=s.decoder(torch.tensor([[l[1][-1]] for l in live]),s.cs,past=past,mem=mem.expand(len(live),-1,-1)); p=F.log_softmax(x[:,-1]@s.decoder.embed_tokens.weight.T,-1)
            sc=p+torch.tensor([l[0] for l in live])[:,None]; v,i=sc.flatten().topk(2*beams+3); nxt=[]
            for a,b in zip(v.tolist(),i.tolist()):
                r,c=divmod(b,p.shape[1]); seq=live[r][1]+[c]
                if any(seq[-n:]==seq[-2*n:-n]==seq[-3*n:-2*n] for n in (1,2,3) if len(seq)>3*n): continue   # बिस्तारै बिस्तारै is fine, three times is stuck
                if c==2: done.append((a/len(seq),seq))
                elif len(nxt)<beams: nxt.append((a,seq,[tuple((q[0][r:r+1],q[1][r:r+1]) for q in lay) for lay in new]))
            live=nxt
            if len(done)>=beams and max(d[0] for d in done)>live[0][0]/len(live[0][1]): break
        done.sort(reverse=True); return [s.text(x) for _,x in done[:n]] or [s.text(live[0][1])]
AT = os.environ.get("MT", "/tmp/it2")
def ne(d=AT + "/en"): return MT(d,"eng_Latn","npi_Deva").eval()
def en(d=AT + "/ne"): return MT(d,"npi_Deva","eng_Latn").eval()
if __name__=="__main__":
    torch.set_num_threads(4); m=ne(); print(m.other)
    for t in ["Someone stole your bicycle? Where did you leave it?","I'll make tea, sit down.","How was the office today?","You must be tired. Eat first, then tell me."]:
        a=time.time(); print(t,"->",m.say(t),round(time.time()-a,2))
    m=en()
    for t in ["मेरो साइकल कसैले चोर्‍यो","भान्छामा मुसा देखेँ","मलाई साडी लगाउन आउँदैन, सिकाउनुस् न"]: a=time.time(); print(t,"->",m.say(t),round(time.time()-a,2))
