import torch, json, sys, os, hashlib
from diffusers import Flux2KleinPipeline
todo=[j for j in json.load(open(sys.argv[1])) if not os.path.exists('emb/'+hashlib.md5(j['prompt'].encode()).hexdigest()+'.pt')]
if todo:
    p=Flux2KleinPipeline.from_pretrained('m',transformer=None,vae=None,torch_dtype=torch.bfloat16)
    with torch.inference_mode():
        for j in todo:
            e,_=p.encode_prompt(prompt=j['prompt'],device='cpu'); torch.save(e.clone(),'emb/'+hashlib.md5(j['prompt'].encode()).hexdigest()+'.pt'); print(e.shape,e.dtype,flush=True)
