# pack.py out.js name=pic[:pose alias] ... : pictures + mouth + eyes + depth into one js file
import sys,json,os,base64,io,cv2,numpy as np
from PIL import Image
import torch
from transformers import AutoImageProcessor, AutoModelForDepthEstimation
B=json.load(open('boxes.json')) if os.path.exists('boxes.json') else {}; FO=json.load(open('focus.json')) if os.path.exists('focus.json') else {}; os.makedirs('dep',exist_ok=True); net=None
def depth(n,im):
    global net; f=f'dep/{n}.png'
    if not os.path.exists(f) or os.path.getmtime(f)<os.path.getmtime(f'pictures/{n}.jpg'):
        if net is None: net=(AutoImageProcessor.from_pretrained('da'),AutoModelForDepthEstimation.from_pretrained('da'))
        with torch.inference_mode(): d=net[1](**net[0](images=im,return_tensors='pt')).predicted_depth[0].numpy()
        d=(d-d.min())/(np.ptp(d)+1e-6); d=cv2.GaussianBlur(d,(0,0),4); Image.fromarray((d*255).astype('uint8')).save(f)
    return Image.open(f)
def align(e,o,hole):
    a=cv2.cvtColor(o,cv2.COLOR_RGB2GRAY); b=cv2.cvtColor(e,cv2.COLOR_RGB2GRAY); M=np.eye(2,3,dtype='float32'); m=np.full(a.shape,255,'uint8'); x0,y0,x1,y1=hole; m[y0:y1,x0:x1]=0
    try: _,M=cv2.findTransformECC(a,b,M,cv2.MOTION_AFFINE,(3,60,1e-5),m,5)
    except cv2.error as x: print('no align',x.err)
    return cv2.warpAffine(e,M,(a.shape[1],a.shape[0]),flags=cv2.INTER_CUBIC|cv2.WARP_INVERSE_MAP,borderMode=cv2.BORDER_REPLICATE)
out=[]
for a in sys.argv[2:]:
    n,_,al=a.partition('='); al=al or n; im=Image.open(f'pictures/{n}.jpg').convert('RGB'); W,H=im.size; S=144; sheet=Image.new('RGB',(W,H+S)); sheet.paste(im,(0,0)); f=dict(w=W,h=H,H=H+S); px=0
    if n in B and any(os.path.exists(f'faces/{n}-{k}.jpg') for k in 'me'):
        x0,y0,s=B[n]; o=np.array(Image.open(f'faces/{n}.jpg').convert('RGB'))
        for k,(rx,ry,rw,rh) in dict(m=(.24,.50,.52,.38),e=(.14,.22,.72,.28)).items():
            p=f'faces/{n}-{k}.jpg'
            if not os.path.exists(p): continue
            q=[int(rx*512),int(ry*512),int((rx+rw)*512),int((ry+rh)*512)]; e=align(np.array(Image.open(p).convert('RGB')),o,q).astype('float32')
            ring=np.zeros((512,512),bool); ring[q[1]:q[3],q[0]:q[2]]=1; ring[q[1]+22:q[3]-22,q[0]+22:q[2]-22]=0; e+=(o[ring].astype('float32').mean(0)-e[ring].mean(0)); e=Image.fromarray(e.clip(0,255).astype('uint8')).resize((s,s),Image.LANCZOS)
            X,Y,w,h=int(x0+rx*s),int(y0+ry*s),int(rw*s),min(S,int(rh*s)); sheet.paste(e.crop((X-x0,Y-y0,X-x0+w,Y-y0+h)),(px,H)); f[k]=[X,Y,w,h,px,H]; px+=w+6
        f['c']=[round((x0+s*.5)/W,3),round((y0+s*.45)/H,3)]
    if n in FO: f['c']=FO[n]
    dw=min(120,W-px-2); sheet.paste(depth(n,im).resize((dw,S),Image.BICUBIC).convert('RGB'),(px,H)); f['d']=[px+1,H+1,dw-2,S-2]
    b=io.BytesIO(); sheet.save(b,'JPEG',quality=80,optimize=True,subsampling=0 if 0 else 2); f['s']=base64.b64encode(b.getvalue()).decode(); out.append(f'FILMS[{json.dumps(al)}]={json.dumps(f,separators=(",",":"))};'); print(al,len(b.getvalue())//1024,'KB')
open(sys.argv[1],'w').write('// Pictures made for this app with FLUX.2 klein 4B (Apache 2.0). Nobody in them exists.\nwindow.FILMS=window.FILMS||{};\n'+'\n'.join(out)+'\n')
