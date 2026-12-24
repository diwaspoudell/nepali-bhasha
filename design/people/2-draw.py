import torch, json, sys, os, hashlib, time
from PIL import Image
from diffusers import Flux2KleinPipeline
jobs=[j for j in json.load(open(sys.argv[1])) if not os.path.exists(j['out'])]
if jobs:
    p=Flux2KleinPipeline.from_pretrained('m',text_encoder=None,tokenizer=None,torch_dtype=torch.bfloat16); p.vae.to(torch.float32) if 0 else None; p.set_progress_bar_config(disable=False)
    for j in jobs:
        t=time.time(); e=torch.load('emb/'+hashlib.md5(j['prompt'].encode()).hexdigest()+'.pt'); refs=[Image.open(r).convert('RGB') for r in j.get('refs',[])]
        with torch.inference_mode(): im=p(prompt_embeds=e,image=refs or None,height=j['h'],width=j['w'],num_inference_steps=j.get('steps',4),guidance_scale=1.0,generator=torch.Generator().manual_seed(j.get('seed',1))).images[0]
        im.save(j['out'],quality=95); print(j['out'],round(time.time()-t),flush=True)
