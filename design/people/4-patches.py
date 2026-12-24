# crops each face and writes jobs for an open mouth and closed eyes
import json,sys,os
from PIL import Image
F=json.load(open('faces.json')); J=[]; B=json.load(open('boxes.json')) if os.path.exists('boxes.json') else {}
os.makedirs('faces',exist_ok=True)
for n in sys.argv[1:]:
    x,y,w,h=F[n]; im=Image.open(f'pictures/{n}.jpg').convert('RGB'); s=round(w*1.5); cx=x+w/2; cy=y+h*.56; x0=int(max(0,min(im.width-s,cx-s/2))); y0=int(max(0,min(im.height-s,cy-s/2)))
    B[n]=[x0,y0,s]; im.crop((x0,y0,x0+s,y0+s)).resize((512,512),Image.LANCZOS).save(f'faces/{n}.jpg')
    for k,t in (('m',"The same photo of the same person, same framing, same light, same eyes. Only the mouth changes: the person is speaking, the mouth is open in the middle of a word."),('e',"The same photo of the same person, same framing, same light, same mouth. Only the eyes change: both eyes are closed in a blink.")):
        J.append(dict(out=f'faces/{n}-{k}.jpg',refs=[f'faces/{n}.jpg'],seed=5,w=512,h=512,prompt=t))
json.dump(B,open('boxes.json','w')); json.dump(J,open('patches.json','w')); print(len(J))
