import cv2,sys,glob,json,os
fc=cv2.CascadeClassifier(cv2.data.haarcascades+'haarcascade_frontalface_alt2.xml'); fp=cv2.CascadeClassifier(cv2.data.haarcascades+'haarcascade_profileface.xml')
out=json.load(open('faces.json')) if os.path.exists('faces.json') else {}
for f in sys.argv[1:]:
    g=cv2.cvtColor(cv2.imread(f),cv2.COLOR_BGR2GRAY); n=os.path.basename(f)[:-4]; r=[]
    for c in (fc,fp):
        r=c.detectMultiScale(g,1.05,4,minSize=(90,90)); 
        if len(r): break
    r=sorted([list(map(int,x)) for x in r],key=lambda b:-b[2]); print(n,r[:3])
    if r: out[n]=r[0]
json.dump(out,open('faces.json','w'))
