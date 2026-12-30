# python 6-recut.py f-tea mouthX mouthY eyesX eyesY [eyesW eyesH]: for a tilted head. Puts the mouth and the eyes of one finished picture back around their real middle
# (in the picture's own pixels) and writes the app's jpg and film.json. 5-pack.py takes them from fixed places in the face crop, which only fits an upright head.
import sys,json,cv2,numpy as np
from PIL import Image
n=sys.argv[1]; mx,my,ex,ey=map(int,sys.argv[2:6]); ew,eh=map(int,sys.argv[6:8]) if len(sys.argv)>7 else (210,110)
R='../../App/Resources/Film/'; I=json.load(open(R+'film.json')); f=I[n]; W,H=f['size'][0],f['size'][1]; old=Image.open(R+n+'.jpg').convert('RGB'); x0,y0,s=json.load(open('boxes.json'))[n]
o=np.array(Image.open(f'faces/{n}.jpg').convert('RGB')); sheet=Image.new('RGB',old.size); sheet.paste(Image.open(f'pictures/{n}.jpg').convert('RGB'),(0,0)); px=0
for k,name,cx,cy,w,h in (('m','mouth',mx,my,f['mouth'][2],f['mouth'][3]),('e','eyes',ex,ey,ew,eh)):
    X,Y=cx-w//2,cy-h//2; q=[int((v)*512/s) for v in (X-x0,Y-y0,X-x0+w,Y-y0+h)]; q=[max(0,min(512,v)) for v in q]
    e=np.array(Image.open(f'faces/{n}-{k}.jpg').convert('RGB')); a,b=(cv2.cvtColor(i,cv2.COLOR_RGB2GRAY) for i in (o,e)); M=np.eye(2,3,dtype='float32'); m=np.full(a.shape,255,'uint8'); m[q[1]:q[3],q[0]:q[2]]=0
    _,M=cv2.findTransformECC(a,b,M,cv2.MOTION_AFFINE,(3,60,1e-5),m,5); e=cv2.warpAffine(e,M,(512,512),flags=cv2.INTER_CUBIC|cv2.WARP_INVERSE_MAP,borderMode=cv2.BORDER_REPLICATE).astype('float32')
    ring=np.zeros((512,512),bool); ring[q[1]:q[3],q[0]:q[2]]=1; ring[q[1]+22:q[3]-22,q[0]+22:q[2]-22]=0; e+=o[ring].astype('float32').mean(0)-e[ring].mean(0)
    # what lies outside the face crop comes from the picture itself
    whole=sheet.crop((0,0,W,H)); whole.paste(Image.fromarray(e.clip(0,255).astype('uint8')).resize((s,s),Image.LANCZOS),(x0,y0)); sheet.paste(whole.crop((X,Y,X+w,Y+h)),(px,H)); f[name]=[X,Y,w,h,px,H]; px+=w+6; print(name,f[name],M.round(3).tolist())
d=f['depth']; sheet.paste(old.crop((d[0]-1,d[1]-1,d[0]+d[2]+1,d[1]+d[3]+1)),(px,H)); f['depth']=[px+1,H+1,d[2],d[3]]; assert px+d[2]+2<=W
sheet.save(R+n+'.jpg','JPEG',quality=80,optimize=True); t=open(R+'film.json').read(); json.dump(I,open(R+'film.json','w'),**({'indent':1} if '\n ' in t else {'separators':(',',':') if ', ' not in t else (', ',': ')}))
