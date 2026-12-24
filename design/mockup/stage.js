// The living picture behind every scene: a small 3D world, lit and then printed as dots in two inks. It runs on the phone's graphics chip.
const Stage = (() => {
  const LIB = `
precision highp float;
uniform vec2 R; uniform float t; uniform vec4 cam; uniform vec3 root; uniform vec3 head; uniform vec3 eL, hL, eR, hR; uniform vec4 look; uniform vec4 car; uniform vec4 misc; uniform float yaw;
#define PI 3.14159
float hash(float n){return fract(sin(n)*43758.5453);} float hash2(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);}
mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(c,-s,s,c);}
float smin(float a,float b,float k){float h=max(k-abs(a-b),0.)/k;return min(a,b)-h*h*k*.25;}
float smax(float a,float b,float k){return -smin(-a,-b,k);}
float ell(vec3 p,vec3 r){float k0=length(p/r),k1=length(p/(r*r));return k0*(k0-1.)/k1;}
float cap(vec3 p,vec3 a,vec3 b,float ra,float rb){vec3 pa=p-a,ba=b-a;float h=clamp(dot(pa,ba)/dot(ba,ba),0.,1.);return length(pa-ba*h)-mix(ra,rb,h);}
float box(vec3 p,vec3 b,float r){vec3 q=abs(p)-b+r;return length(max(q,0.))+min(max(q.x,max(q.y,q.z)),0.)-r;}
float cyl(vec3 p,float r,float h){vec2 d=abs(vec2(length(p.xz),p.y))-vec2(r,h);return min(max(d.x,d.y),0.)+length(max(d,0.));}
vec2 U(vec2 a,vec2 b){return a.x<b.x?a:b;}
`;
  const MAN = `
// a man in a waistcoat and a dhaka topi. look: x cap, y coat tone, z how far the mouth is open, w build
vec3 HL; // where on the head we are, for painting it
float hand(vec3 q,vec3 h,vec3 d,float s){ vec3 a=h+d*.045; float f=cap(q,h+d*.02,h+d*.075,.03,.027); vec3 up=normalize(vec3(s*-.5,.75,-.3)); f=smin(f,cap(q,h+d*.075,h+d*.125+up*.012,.024,.013),.02); f=smin(f,cap(q,h+d*.03,h+d*.07+up*.045,.014,.01),.015); return f; }
vec2 man(vec3 p){
  vec3 q=p-root; if(length(q-vec3(0.,.95,0.))>1.25) return vec2(length(q-vec3(0.,.95,0.))-1.1,0.);
  q.xz*=rot(yaw);
  float br=.006*sin(t*1.7);
  float d=ell(q-vec3(0.,1.24,0.),vec3(.2+look.w,.24,.125+br)); d=smin(d,ell(q-vec3(0.,1.02,0.),vec3(.165+look.w,.2,.12)),.12);
  d=smin(d,min(cap(q,vec3(0.,1.45,.01),vec3(-.17,1.385,0.),.05,.066),cap(q,vec3(0.,1.45,.01),vec3(.17,1.385,0.),.05,.066)),.07);
  vec2 r=vec2(d,2.);
  float legs=min(cap(q,vec3(-.085,.9,0.),vec3(-.1,.05,0.),.095,.06),cap(q,vec3(.085,.9,0.),vec3(.1,.05,.02),.095,.06)); r=U(r,vec2(legs,3.));
  float ar=min(min(cap(q,vec3(-.205,1.385,0.),eL,.057,.047),cap(q,eL,hL,.046,.034)),min(cap(q,vec3(.205,1.385,0.),eR,.057,.047),cap(q,eR,hR,.046,.034))); r=U(vec2(smin(r.x,ar,.03),r.y),vec2(ar,4.));
  vec3 dl=normalize(hL-eL), dr=normalize(hR-eR);
  float ha=min(hand(q,hL,dl,-1.),hand(q,hR,dr,1.)); r=U(r,vec2(ha,5.));
  r=U(r,vec2(cap(q,vec3(0.,1.4,.0),vec3(0.,1.52,-.012),.052,.047),5.));
  vec3 sc=q-vec3(0.,1.475,-.012); sc.y-=.35*sc.z; float sf=length(vec2(length(sc.xz*vec2(1.,.92))-.074,sc.y))-.034+.004*sin(atan(sc.x,sc.z)*9.+sc.y*60.); sf=smin(sf,cap(q,vec3(.035,1.44,-.105),vec3(.06,1.2,-.142),.03,.034)-.003*sin(q.y*90.),.03); if(look.x>1.5||look.x<.5) r=U(r,vec2(sf,9.));
  vec3 h=q-vec3(0.,1.62,-.015); h.xz*=rot(head.x); h.yz*=rot(head.y); h.xy*=rot(head.z); h/=1.12;
  float s=ell(h-vec3(0.,.012,.008),vec3(.076,.1,.092)); s=smin(s,ell(h-vec3(0.,-.058-look.z*.012,-.022),vec3(.054,.05,.06)),.05);
  s=smin(s,cap(h,vec3(-.04,.022,-.074),vec3(.04,.022,-.074),.013,.013),.025);
  s=smax(s,-ell(h-vec3(.033,.001,-.096),vec3(.021,.014,.02)),.018); s=smax(s,-ell(h-vec3(-.033,.001,-.096),vec3(.021,.014,.02)),.018);
  s=smin(s,cap(h,vec3(0.,.012,-.088),vec3(0.,-.026,-.106),.007,.0135),.018);
  s=min(s,min(ell(h-vec3(.079,-.008,.012),vec3(.011,.027,.018)),ell(h-vec3(-.079,-.008,.012),vec3(.011,.027,.018))));
  s=smax(s,-ell(h-vec3(0.,-.063,-.085),vec3(.021,.002+look.z*.013,.02)),.006);
  if(s<r.x){r=vec2(s*1.05,6.);HL=h;}
  if(look.x>.5&&look.x<2.5){ vec3 c=h-vec3(0.,.082,.006); c.xy*=rot(.13); c.yz*=rot(-.1); c.x/=1.+.0*c.y; float k=1.-c.y*1.6; float tp=max(abs(c.y)-.044,ell(vec3(c.x/k,0.,c.z/k),vec3(.083,1.,.098)))-.006; if(tp*1.05<r.x){r=vec2(tp*1.05,7.);HL=c;} }
  else { float hr=smax(ell(h-vec3(0.,.034,.018),vec3(.085,.1,.1)),-(h.y-.03+h.z*-.55-.028),.02); if(hr<r.x){r=vec2(hr,8.);} }
  return r;
}
float manAlbedo(float m,vec3 p){
  vec3 q=p-root; q.xz*=rot(yaw);
  if(m<2.5){ float v=abs(q.x)-.012-max(0.,q.y-1.2)*.3; float shirt=smoothstep(.01,-.01,v)*step(q.z,0.)*step(1.2,q.y); float seam=smoothstep(.006,.002,abs(q.x-.012))*step(q.y,1.2)*step(q.z,0.); float lap=smoothstep(.006,.002,abs(v-.035))*step(1.19,q.y)*step(q.z,0.); return mix(look.y,.5,shirt)*(1.-.6*seam-.5*lap); }
  if(m<3.5) return .09; if(m<4.5) return look.y*(1.+.1*sin(q.y*70.+q.x*30.)); if(m<5.5) return .5; if(m>8.5) return .42+.2*step(.5,fract(q.y*22.+q.x*4.));
  if(m<6.5){ vec3 h=HL; float a=.56; float f=step(h.z,-.03);
    a=mix(a,.1,f*smoothstep(.007,.003,abs(h.y-.026+abs(h.x-.0)*.08*sign(abs(h.x)-.034)))*smoothstep(.054,.048,abs(h.x))*smoothstep(.01,.016,abs(h.x)));
    a=mix(a,.06,f*smoothstep(.0065,.004,length((h.xy-vec2(sign(h.x)*.033,.0015))*vec2(.62,1.)))); 
    a=mix(a,.07,misc.w*f*smoothstep(.01,.006,abs(h.y+.044+h.x*h.x*4.5))*smoothstep(.04,.034,abs(h.x)));
    a=mix(a,.2,f*smoothstep(.004,.002,abs(h.y+.064))*smoothstep(.024,.018,abs(h.x)));
    a=mix(a,.12,smoothstep(.0,.02,h.z-.01+h.y*.1)*smoothstep(-.03,.0,h.y)); return a; }
  if(m<7.5){ vec3 c=HL; float an=atan(c.x,c.z)*7.; float k=step(.5,fract(an+floor(c.y*48.)*.5))*step(.35,fract(c.y*48.)); return .3+.55*k; }
  return .05;
}`;
  const STREET = LIB + MAN + `
vec3 CP;
vec2 taxi(vec3 p){
  vec3 q=p-vec3(car.x,0.,car.y); q.xz*=rot(-.42+misc.z); CP=q; float bb=box(q-vec3(0.,.7,0.),vec3(.8,.85,1.8),0.); if(bb>.3) return vec2(bb+.05,0.);
  float hood=box(q-vec3(0.,.6,0.),vec3(.69,.24,1.66),.13);
  vec3 c=q-vec3(0.,1.07,.35); c.x/=1.-.32*(c.y+.05); float zz=c.z+ (c.y)*-.55*step(c.z,0.)*0.; float cab=max(box(c,vec3(.64,.34,1.06),.12), dot(vec3(0.,.62,-.78),c-vec3(0.,.02,-.86)));
  float d=smin(hood,cab,.05); 
  float arch=length(vec2(q.y-.3,abs(q.z+.0)-1.06))-.33; d=smax(d,-max(arch,.52-abs(q.x)),.02);
  vec2 r=vec2(d,20.);
  vec3 w=q; w.x=abs(w.x)-.6; w.z=abs(w.z)-1.06; w.y-=.28; float wh=max(length(w.yz)-.27,abs(w.x)-.09)-.02; r=U(r,vec2(wh,21.));
  vec3 l=q-vec3(0.,.64,-1.62); l.x=abs(l.x)-.5; float hl=max(length(l.xy*vec2(.85,1.))-.105,abs(l.z)-.05); r=U(r,vec2(hl,22.));
  r=U(r,vec2(box(q-vec3(0.,.42,-1.68),vec3(.7,.045,.05),.03),23.));
  r=U(r,vec2(box(q-vec3(0.,1.47,.2),vec3(.2,.06,.07),.02),24.));
  r=U(r,vec2(box(vec3(abs(q.x)-.76,q.y-.98,q.z+.55),vec3(.055,.05,.035),.02),23.));
  return r;
}
vec2 map(vec3 p){ vec2 r=vec2(p.y,1.); r=U(r,taxi(p)); if(misc.x>.01) r=U(r,man(p)); r=U(r,vec2(cyl(p-vec3(1.18,2.,1.5),.05,2.),30.)); return r; }
float shadow(vec3 o,vec3 l,float mx){ vec3 d=normalize(l-o); float s=1.,q=.04; for(int i=0;i<22;i++){ float h=man(o+d*q).x; s=min(s,9.*h/q); q+=clamp(h,.03,.25); if(s<.02||q>mx)break; } return clamp(s,0.,1.); }
vec3 lampPos(float k){ vec3 l=vec3(k*.5,.64,-1.7); l.xz*=rot(.42-misc.z); return l+vec3(car.x,0.,car.y); }
float back(vec3 d,vec2 u){ // the city behind: houses, lit windows, wires
  float a=atan(d.x,d.z), e=d.y/length(d.xz), v=.03+.05*smoothstep(.75,.0,e);
  for(int k=0;k<3;k++){ float K=float(k); float n=(a+K*.37)*(13.-K*3.), id=floor(n), top=.13+K*.1+.16*hash(id+K*7.); float x=fract(n);
    if(e<top){ v=.075-.02*K; if(top-e<.012) v+=.05; vec2 w=vec2(x*(4.+floor(hash(id+K)*2.)),e*(46.-K*12.)); vec2 c=floor(w), f=fract(w); float h1=hash2(c+id*13.+K*3.); float on=step(.77,h1); float tall=step(.3,hash(id*3.+K)); float fl=.85+.15*sin(t*2.+h1*400.)*step(.96,h1); vec2 fw=abs(f-.5); if(fw.x<mix(.38,.2,tall)&&fw.y<.3&&e>.04) v+=on*(.1+.42*hash2(c+9.+id))*fl*(fw.x<.02?.5:1.); } }
  for(int k=0;k<6;k++){ float K=float(k); float y=.36+K*.055+.06*(a-.1)*(K-2.)+(.42+.13*K)*(a-.2)*(a-.2)+.008*sin(t*.7+K); v=mix(v,.0,smoothstep(.0055,.002,abs(e-y))*.9); }
  return v;
}
float render(vec2 u,out float warm){
  vec3 o=vec3(cam.x,cam.y,cam.z), d=normalize(vec3(u.x,u.y,cam.w)); d.yz*=rot(misc.y); float T=0.; vec2 h=vec2(1.); float m=0.; bool hit=false;
  for(int i=0;i<90;i++){ vec3 p=o+d*T; h=map(p); if(h.x<.0016*T+.0006){hit=true;break;} T+=h.x*.86; if(T>16.)break; }
  float v; warm=0.; float on=car.w; vec3 L1=lampPos(-1.),L2=lampPos(1.);
  if(!hit) v=back(d,u); else {
    vec3 p=o+d*T; m=h.y; vec2 e=vec2(.0012+.0006*T,0.); vec3 kk=CP, hh=HL; vec3 n=normalize(vec3(map(p+e.xyy).x-map(p-e.xyy).x,map(p+e.yxy).x-map(p-e.yxy).x,map(p+e.yyx).x-map(p-e.yyx).x)); CP=kk; HL=hh;
    vec3 key=vec3(1.7,2.5,-1.9), kd=normalize(key-p); float a=.5;
    if(m<1.5){ // wet road
      float wet=.55+.45*noise(p.xz*vec2(2.2,5.)), gl=0.; 
      for(int k=0;k<2;k++){ vec3 l=k==0?L1:L2; vec2 dl=p.xz-l.xz; float ripple=.05*(noise(p.xz*vec2(9.,26.)+vec2(0.,t*.35))-.5); float ang=atan(dl.x,-dl.y), va=atan(o.x-l.x,-(o.z-l.z)); gl+=exp(-abs(ang-va+ripple*3.)*13.)*.9*smoothstep(-.1,.5,-dl.y)*wet; gl+=.55*exp(-abs(ang-(.42-misc.z)*-1.)*2.4)/(1.+dot(dl,dl)*.55)*smoothstep(0.,.4,-dl.y); }
      float s=misc.x>.01?shadow(p+vec3(0.,.02,0.),mix(L1,L2,.5),2.6):1.; v=.03+on*gl*(.25+.75*s)*.62+.12*max(0.,dot(n,kd))*wet*exp(-length(p.xz-vec2(1.3,-.6))*.8);
      v*=.85+.3*noise(p.xz*18.); if(car.z>0.) v+=0.; warm=on*gl*.5;
    } else {
      float s=1.; if(m<10.){ a=manAlbedo(m,p); } else if(m<20.5){ vec3 q=CP; a=.62; vec3 c=q-vec3(0.,1.07,.35); float slope=dot(vec3(0.,.62,-.78),c-vec3(0.,.02,-.86)); float win=step(.83,q.y)*step(q.y,1.3)*step(abs(q.x),.53); if(q.z<-.2&&win>.5&&slope>-.06) a=.07+.12*smoothstep(.2,.0,abs(q.x+q.y*.4-.55)); if(abs(q.x)>.45&&q.y>.86&&q.y<1.27&&abs(fract(q.z*.95+.3)-.5)<.43&&q.z>-.62&&q.z<1.15) a=.06; if(q.z<-1.55&&abs(q.x)<.36&&q.y>.55&&q.y<.72) a=.08+.12*step(.5,fract(q.y*26.)); if(q.z<-1.55&&abs(q.x)<.2&&abs(q.y-.5)<.05) a=.8; if(abs(q.x)>.6&&abs(q.y-.74)<.012) a=.2; }
      else if(m<21.5) a=.07; else if(m<22.5) a=.9; else if(m<23.5) a=.35; else if(m<24.5) a=.9; else a=.12;
      float dk=max(0.,dot(n,kd)), rim=0.;
      for(int k=0;k<2;k++){ vec3 l=(k==0?L1:L2)+vec3(0.,.25,-.05); vec3 r=l-p; rim+=pow(max(0.,dot(n,normalize(r))),1.2)/(.35+dot(r,r)*.9); }
      float sk=1.; if(m<10.){ float q=.03; for(int i=0;i<14;i++){ float hh2=man(p+n*.012+kd*q).x; sk=min(sk,10.*hh2/q); q+=clamp(hh2,.02,.12); if(sk<.05||q>.6)break; } sk=clamp(sk,0.,1.); }
      float fres=pow(1.-max(0.,dot(n,-d)),3.);
      v=a*(.06+.9*dk*sk+.05*n.y)+on*rim*(m<10.?1.05:.12)*(.35+a)+fres*(m<10.?.16:.1);
      if(m>21.5&&m<22.5){ v=.25+on*1.3; warm=on; } if(m>23.5&&m<24.5){ v=.5+.35*on; warm=.8; }
      if(m<10.) v*=misc.x; warm=max(warm,min(1.,on*rim*.7+dk*sk*a*.55));
    }
    v=mix(v,.05,smoothstep(6.,15.,T));
  }
  // light hanging in the wet air
  for(int k=0;k<2;k++){ vec3 l=k==0?L1:L2; vec3 r=l-o; float z=dot(r,d); vec3 c=o+d*z-l; float seen=hit&&T<z-.25?.22:1.; float g=dot(c,c); v+=on*seen*(.05/(g*9.+.05)*.75+.018/(g+.12)); warm=max(warm,on*seen*.03/(g+.03)); }
  float rain=step(.985,hash2(vec2(floor(u.x*46.+u.y*3.),floor(u.y*2.2+t*5.+hash(floor(u.x*46.+u.y*3.))*9.))))*.1*car.z; v+=rain;
  return v;
}`;
  // look: x smile, y how far she bends in, z mouth, w rice in your bowl 0..1.  car: x lamp, y steam, z ladle in hand
  const KITCHEN = LIB + `
vec3 HL; float SM;
vec3 lamp(){ return vec3(-.36+.012*sin(t*.9),1.72,.12); }
vec2 her(vec3 p){
  vec3 q=p-root; if(length(q-vec3(0.,.7,0.))>1.) return vec2(length(q-vec3(0.,.7,0.))-.85,0.);
  q.yz*=rot(-look.y); q.xz*=rot(yaw); float br=.005*sin(t*1.5);
  float d=ell(q-vec3(0.,.72,0.),vec3(.205,.3,.15+br)); d=smin(d,ell(q-vec3(0.,.42,.02),vec3(.27,.22,.2)),.16);
  d=smin(d,min(cap(q,vec3(0.,.99,.01),vec3(-.155,.93,0.),.05,.062),cap(q,vec3(0.,.99,.01),vec3(.155,.93,0.),.05,.062)),.07); vec2 r=vec2(d,2.);
  float ar=min(min(cap(q,vec3(-.18,.92,0.),eL,.056,.046),cap(q,eL,hL,.044,.03)),min(cap(q,vec3(.18,.92,0.),eR,.056,.046),cap(q,eR,hR,.044,.03))); r=U(vec2(smin(r.x,ar,.03),r.y),vec2(ar,4.));
  vec3 dl=normalize(hL-eL), dr=normalize(hR-eR); float ha=min(cap(q,hL+dl*.01,hL+dl*.1,.028,.017),cap(q,hR+dr*.01,hR+dr*.1,.028,.017)); r=U(r,vec2(ha,5.));
  vec3 bl=q-hL+dl*.03, bb=q-hR+dr*.03; float bg=min(abs(length(bl-dl*dot(bl,dl))-.037)+max(0.,abs(dot(bl,dl))-.018),abs(length(bb-dr*dot(bb,dr))-.037)+max(0.,abs(dot(bb,dr))-.018))-.005; r=U(r,vec2(bg,10.));
  // shawl, one end over the shoulder
  float dr1=cap(q,vec3(.1,1.0,.0),vec3(-.13,.62,-.16),.085,.09); dr1=smax(dr1,ell(q-vec3(0.,.72,.0),vec3(.235,.36,.185)),.03)+.004*sin((q.x*1.2+q.y)*85.); r=U(r,vec2(dr1*.9,9.));
  r=U(r,vec2(cap(q,vec3(0.,.98,0.),vec3(0.,1.1,-.01),.046,.042),5.));
  float nk=length(vec2(length((q-vec3(0.,.965,-.03)).xz*vec2(1.,.8))-.075,q.y-.965+.6*(q.z+.03)))-.009+.003*sin(atan(q.x,q.z)*34.); r=U(r,vec2(nk,10.));
  vec3 h=q-vec3(0.,1.2,-.012); h.xz*=rot(head.x); h.yz*=rot(head.y); h.xy*=rot(head.z); h/=1.1;
  float s=ell(h-vec3(0.,.012,.008),vec3(.074,.096,.09)); s=smin(s,ell(h-vec3(0.,-.052-look.z*.01,-.02),vec3(.051,.046,.056)),.05); s=smin(s,min(length(h-vec3(.036,-.03,-.064)),length(h-vec3(-.036,-.03,-.064)))-.018-look.x*.005,.03);
  s=smax(s,-ell(h-vec3(.031,.003,-.094),vec3(.02,.012,.018)),.018); s=smax(s,-ell(h-vec3(-.031,.003,-.094),vec3(.02,.012,.018)),.018);
  s=smin(s,cap(h,vec3(0.,.01,-.086),vec3(0.,-.024,-.1),.006,.0115),.018); s=smax(s,-ell(h-vec3(0.,-.057,-.082),vec3(.018,.002+look.z*.011,.02)),.006);
  if(s<r.x){r=vec2(s*1.05,6.);HL=h;}
  float hr=smax(ell(h-vec3(0.,.03,.018),vec3(.083,.1,.098)),-(h.y-.035-abs(h.x)*-.35+h.z*-.75-.05),.02); hr=smin(hr,ell(h-vec3(0.,.0,.112),vec3(.05,.052,.045)),.02); if(hr<r.x){r=vec2(hr,8.);HL=h;}
  r=U(r,vec2((min(length(h-vec3(.079,-.04,.0)),length(h-vec3(-.079,-.04,.0)))-.012)*1.05,10.));
  if(car.z>.5){ vec3 a=hR+dr*.06, b=a+vec3(-.2,-.1,-.2); r=U(r,vec2(cap(q,a+vec3(.08,.06,.06),b,.008,.008),11.)); vec3 k=q-b-vec3(-.02,-.01,-.02); r=U(r,vec2(max(length(k)-.05,k.y-.012),11.)); if(car.z>1.5) r=U(r,vec2(ell(k-vec3(0.,.018,0.),vec3(.046,.03,.046))+.004*noise(k.xz*90.),12.)); }
  return r;
}
vec2 map(vec3 p){
  vec2 r=vec2(p.y-.5,1.); float tb=box(p-vec3(0.,.47,-.2),vec3(1.1,.03,.5),.02); r=vec2(tb,1.);
  if(misc.x>.01) r=U(r,her(p));
  vec3 q=p-vec3(.02,.5,-.35); // your plate: a brass thali, rice, dal, greens
  float th=max(length(q.xz)-.225,abs(q.y-.012)-.012); th=max(th,-max(length(q.xz)-.21,-(q.y-.01))); r=U(r,vec2(th,11.));
  float a=look.w; if(a>.02) r=U(r,vec2(ell(q-vec3(.03,.0,.03),vec3(.085+.06*a,.03+.13*a,.08+.05*a))+.0035*noise(q.xz*120.+q.y*90.),12.));
  vec3 b=q-vec3(-.125,.012,.045); r=U(r,vec2(max(max(length(b.xz)-.055-b.y*.25,abs(b.y-.025)-.025),-max(length(b.xz)-.048-b.y*.25,-(b.y-.036))),11.));
  b=q-vec3(-.05,.012,-.12); r=U(r,vec2(ell(b,vec3(.055,.018,.04))+.004*noise(q.xz*70.),13.));
  vec3 g=p-vec3(.34,.5,-.36); r=U(r,vec2(max(max(length(g.xz)-.04,abs(g.y-.07)-.07),-max(length(g.xz)-.035,-(g.y-.02))),11.)); // steel cup
  vec3 k=p-vec3(-.46,.5,.02); float pt=smax(ell(k-vec3(0.,.1,0.),vec3(.17,.13,.17)),k.y-.17,.02); pt=min(pt,length(vec2(length(k.xz)-.155,k.y-.175))-.012); r=U(r,vec2(pt,11.)); if(length(k.xz)<.2) r=U(r,vec2(ell(k-vec3(0.,.165,0.),vec3(.14,.035,.14))+.004*noise(k.xz*90.),12.)); // the rice pot
  vec3 l=p-lamp(); float sh=max(abs(length(l.xz)-.05-max(0.,.09-l.y)*.75)-.006,abs(l.y-.04)-.06); r=U(r,vec2(sh*.7,14.)); r=U(r,vec2(max(length(l.xz)-.004,-l.y),15.)); r=U(r,vec2(length(l+vec3(0.,.03,0.))-.032,16.));
  // the wall: shelves of steel
  r=U(r,vec2(1.55-p.z,20.)); 
  for(int i=0;i<2;i++){ float y=1.32+float(i)*.42; r=U(r,vec2(box(p-vec3(-.15,y,1.4),vec3(1.1,.014,.13),.004),21.)); vec3 c=p-vec3(0.,y+.02,1.4); float id=floor(clamp((c.x+1.15)/.25,0.,7.)); c.x-=-1.15+.125+id*.25; float hh=hash(id+float(i)*9.); float R0=.06+.045*hh, H=.05+.11*hash(id*3.+float(i)); if(abs(c.x)<.2) r=U(r,vec2(min(max(length(c.xz)-R0,abs(c.y-H)-H)-.006,length(c-vec3(0.,H*2.,0.))-.05*step(.5,hh))*.9,22.)); }
  return r;
}
float occ(vec3 p,vec3 l,float mx){ vec3 d=normalize(l-p); float s=1.,q=.03; for(int i=0;i<18;i++){ float h=map(p+d*q).x; s=min(s,10.*h/q); q+=clamp(h,.02,.18); if(s<.03||q>mx)break; } return clamp(s,0.,1.); }
float render(vec2 u,out float warm){
  vec3 o=cam.xyz, d=normalize(vec3(u.x,u.y,cam.w)); d.yz*=rot(misc.y); float T=0.; vec2 h=vec2(1.); bool hit=false;
  for(int i=0;i<90;i++){ vec3 p=o+d*T; h=map(p); if(h.x<.0012*T+.0004){hit=true;break;} T+=h.x*.85; if(T>6.)break; }
  float v=.03; warm=0.; vec3 L=lamp()-vec3(0.,.05,0.); float lit=car.x*(.96+.04*noise(vec2(t*3.,1.)));
  if(hit){ vec3 p=o+d*T; float m=h.y; vec3 hh=HL; vec2 e=vec2(.0008+.0006*T,0.); vec3 n=normalize(vec3(map(p+e.xyy).x-map(p-e.xyy).x,map(p+e.yxy).x-map(p-e.yxy).x,map(p+e.yyx).x-map(p-e.yyx).x)); HL=hh;
    vec3 r=L-p; float D=dot(r,r); vec3 ld=r/sqrt(D); vec3 fl=normalize(vec3(.7,.55,-.9)); float dk=max(0.,dot(n,ld)), sh=m>13.5&&m<16.5?1.:occ(p+n*.006,L,sqrt(D)-.12), a=.5, sp=0.; HL=hh;
    if(m<1.5) a=.17+.1*noise(vec2(p.x*3.,p.z*46.)); else if(m<2.5) a=.2+.05*sin(p.y*40.); else if(m<4.5) a=.2; else if(m<5.5) a=.52;
    else if(m<6.5){ vec3 k=HL; float f=step(k.z,-.03); a=.56; a=mix(a,.12,f*smoothstep(.0052,.002,abs(k.y-.027+abs(k.x-sign(k.x)*.03)*.16))*smoothstep(.05,.045,abs(k.x))*smoothstep(.012,.017,abs(k.x)));
      float lid=(1.-look.x*.55); a=mix(a,.06,f*smoothstep(.006,.0035,length((k.xy-vec2(sign(k.x)*.031,.003-look.x*.0012*(1.-pow(abs(abs(k.x)-.031)*90.,2.))))*vec2(.55,1./lid)))); a=mix(a,.22,f*smoothstep(.0055,.0025,abs(k.y+.057-look.x*k.x*k.x*16.))*smoothstep(.024+look.x*.008,.018+look.x*.006,abs(k.x))); a=mix(a,.04,f*smoothstep(.0085,.0055,length(k.xy-vec2(0.,.042)))); a*=1.-.18*f*look.x*smoothstep(.006,.0,abs(length(k.xy-vec2(0.,-.03))-.047))*step(k.y,-.01); }
    else if(m<8.5) { float st=atan(HL.x,HL.y+.02)*(HL.z>.06?20.:34.); a=.1+.09*smoothstep(.2,1.,sin(st*3.+HL.z*40.)); a=mix(a,.03,smoothstep(.003,.001,abs(HL.x))*step(HL.z,.03)); } else if(m<9.5){ a=.36+.22*step(.5,fract((p.x*1.2+p.y)*13.)); } else if(m<10.5){ a=.6; sp=1.2; } else if(m<11.5){ a=.3; sp=1.3; } else if(m<12.5) a=.95; else if(m<13.5) a=.22; else if(m<14.5) a=.25; else if(m<15.5) a=.05; else if(m<16.5) a=1.; else if(m<20.5) a=.17+.05*noise(p.xy*7.); else if(m<21.5) a=.2; else { a=.24; sp=.9; }
    vec3 rf=reflect(d,n); float ks=pow(max(0.,dot(rf,ld)),24.)+.35*pow(max(0.,dot(rf,fl)),10.)+.12*max(0.,rf.y);
    float front=max(0.,dot(n,fl))*(m>4.5&&m<6.5?.85:m<10.?.6:.34); // light from the doorway behind you
    float fc=(m>5.5&&m<6.5)||(m>4.5&&m<5.5)?.5:1.; v=a*(.06+(fc<1.?.1:0.)+lit*dk*sh*.95*fc/(D*1.05+.16)+front*exp(-max(0.,p.z-.6)*2.4))+sp*ks*(.25+.75*sh)*exp(-max(0.,p.z-.4)*.7); v+=pow(1.-max(0.,dot(n,-d)),3.)*(m<10.?.1:.02)*lit; if(m>15.5&&m<16.5) v=1.2*lit; if(m>13.5&&m<14.5) v+=.35*lit*step(length(p.xz-lamp().xz),.12);
    if(m<10.) v*=misc.x; if(m<1.5) v+=.1*lit*exp(-dot(p.xz-vec2(-.2,-.1),p.xz-vec2(-.2,-.1))*2.)*sh;
    warm=clamp(lit*dk*sh/(D+.3)*.75*fc+sp*ks*.6+(m>15.5&&m<16.5?1.:0.),0.,1.);
  }
  { vec3 r=L-o; float z=dot(r,d); vec3 c=o+d*z-L; float g=dot(c,c); v+=lit*(.012/(g+.05)+.004/(g+.006)); warm=max(warm,lit*.05/(g+.06)); }
  // steam off the pot and the rice
  for(int i=0;i<2;i++){ vec3 b=i==0?vec3(-.46,.7,.02):vec3(.04,.58+look.w*.06,-.33); float z=(b.z-o.z)/d.z; vec3 c=o+d*z; if(!hit||z<T+.03){ float y=(c.y-b.y)/(i==0?.75:.45); if(y>0.&&y<1.){ float x=(c.x-b.x)+.07*(noise(vec2(c.y*7.-t*.8,float(i)*5.+t*.15))-.5)*(.4+y*2.); float w=.03+.09*y; float k=exp(-x*x/(w*w))*(1.-y)*smoothstep(0.,.12,y)*noise(vec2(x*16.,c.y*9.-t*1.1)); v+=k*.42*car.y*(i==0?1.:.7*smoothstep(.02,.2,look.w)); } } }
  return v;
}`;
  const SKY = LIB + `
float ridge(float x,float k){ float a=0.,w=.5; x=x*k; for(int i=0;i<5;i++){ a+=w*abs(noise(vec2(x,k*3.))-.5)*2.; x*=2.1; w*=.5; } return a; }
float render(vec2 u,out float warm){ // the seat by the window, coming down over the hills at dusk
  float asp=R.y/R.x; vec2 w=(u-vec2(0.,.06*asp))/vec2(.6,.84); float f=pow(abs(w.x),3.2)+pow(abs(w.y/1.),3.2); warm=0.;
  float cabin=.05+.2*exp(-(f-1.)*1.3)*smoothstep(1.,1.12,f)+.05*smoothstep(.0,.02,abs(abs(u.x)-.93)-.0)*.0; if(f>1.){ float lip=smoothstep(1.35,1.,f); warm=.55*lip; return cabin+.3*lip*max(0.,-w.y*.6+.4+w.x*.2); }
  float y=u.y+.03*sin(t*.12), x=u.x*.6+t*.006; float h=smoothstep(-.2,.75,y); float v=mix(.72,.06,pow(h,.62)); warm=mix(.95,.0,smoothstep(.0,.5,y));
  v+=step(.9965,hash2(floor(vec2(u.x*70.,y*70.))))*step(.35,y)*.5;
  float X=x*1.15+.35; float m1=.02+.5*exp(-pow(abs(X-.18)*2.6,1.15))+.34*exp(-pow(abs(X-.72)*3.4,1.1))+.3*exp(-pow(abs(X+.32)*3.2,1.1))+.1*(ridge(X*1.7+3.1,3.)-.4); if(y<m1){ float g=noise(vec2(X*7.+y*5.,y*4.+2.))-noise(vec2(X*7.+y*5.+.5,y*4.+2.)); float fold=step(.0,sin((X*9.+noise(vec2(y*5.,X*2.))*3.)+y*7.)+g*2.2); float snow=smoothstep(.0,.12,y-.04-.1*noise(vec2(X*16.,y*9.))); v=mix(.17,mix(.3,.92,fold)*(.7+.3*smoothstep(0.,.4,y)),snow); warm=fold*snow*.95; }
  float m2=-.06+.2*ridge(x*1.4+8.,1.3); if(y<m2){ v=.16; warm=.1; }
  float c=0.,k=.5; vec2 p=vec2(x*3.+t*.05,(y+.5)*7.); for(int i=0;i<4;i++){ c+=k*noise(p); p=p*2.03+3.; k*=.5; } float cl=smoothstep(.02,-.32,y+.22*(c-.5)); v=mix(v,.3+.55*c+.18*smoothstep(-.4,.0,y),cl); warm=mix(warm,.75*c,cl);
  float wy=-.36-.13*u.x+.02*sin(t*.4); float wing=smoothstep(.012,.0,abs(y-wy)-.03-.1*max(0.,u.x+.1))*step(-.18,u.x); v=mix(v,.1+.22*smoothstep(-.05,.05,y-wy),wing); warm*=1.-wing*.8;
  float bl=exp(-dot(vec2(u.x+.17,y-wy-.012),vec2(u.x+.17,y-wy-.012))*2600.)*step(.86,fract(t*.55)); v+=bl*1.6; warm+=bl;
  return v*smoothstep(1.,.93,f);
}`;
  const RIDE = LIB + MAN + `
float render(vec2 u,out float warm){ // from the back seat, the city going past
  float asp=R.y/R.x; float v=.03; warm=0.; vec2 q=u-vec2(-.05,.2*asp);
  for(int i=0;i<46;i++){ float k=float(i), z=fract(hash(k)+t*(.05+.03*hash(k+7.))*misc.x), a=hash(k*3.1)*6.283; vec2 dir=vec2(cos(a)*1.25,abs(sin(a))*.95-.14); vec2 c=dir*(.05+z*z*2.); float r=.018+.2*z*z; float d=length(q-c); float ring=smoothstep(r,r*.86,d)*(.45+.4*smoothstep(r*.55,r,d)); float b=(.25+.75*hash(k+3.))*smoothstep(0.,.12,z)*smoothstep(1.,.75,z); v+=ring*b*.85; warm+=ring*b*step(.45,hash(k+11.)); }
  float road=smoothstep(.02,-.3,q.y); v+=road*.12*noise(vec2(q.x/(abs(q.y)+.1)*2.,1./(abs(q.y)+.06)+t*3.));
  float drops=0.; for(int i=0;i<2;i++){ vec2 g=u*(14.+float(i)*9.); g.y+=t*(.05+.1*float(i)); vec2 id=floor(g); vec2 f=fract(g)-.5-.5*(vec2(hash2(id),hash2(id+4.))-.5); drops+=smoothstep(.13*hash2(id+9.),.0,length(f*vec2(1.,.8)))*step(.62,hash2(id+2.)); } v+=drops*.14;
  float dash=-.42*asp+.05*cos(u.x*1.4)+.1; float wind=smoothstep(.0,.02,u.y-dash); v=mix(.02+.03*smoothstep(-.3,0.,u.y-dash),v,wind); if(abs(u.y-dash)<.008) v+=.16;
  float pil=smoothstep(.9,.93,abs(u.x+.03*u.y))+smoothstep(.93*asp,.95*asp,u.y); v=mix(v,.02,clamp(pil,0.,1.));
  // the mirror, and a garland swinging from it
  vec2 m=u-vec2(-.05,.8*asp); float mi=max(abs(m.x)-.24,abs(m.y)-.055)-.03; if(mi<0.){ v=.1+.14*smoothstep(.1,-.1,m.y)+.3*step(-.012,mi); warm=.2; }
  float sw=.22*sin(t*1.6)*misc.x; vec2 g=u-vec2(-.05,.74*asp); g.x-=-g.y*sw*.4; float len=.42*asp; if(g.y<0.&&g.y>-len){ float bead=length(vec2(abs(g.x)-.035*sin(-g.y/len*PI),fract(-g.y*22.)/22.-.022))-.021; if(bead<0.){ v=.55+.4*(-bead/.02); warm=.8; } }
  // him, from behind
  vec2 b=u-vec2(.5,-.12*asp); b.x+=.008*sin(t*1.1); float hd=length((b-vec2(0.,.12))/vec2(.145,.19))-1.; float sh=length(max(abs(b-vec2(.02,-.42))-vec2(.24,.22),0.))-.16; float nk=max(abs(b.x)-.085,abs(b.y+.08)-.1); vec2 cp=b-vec2(0.,.27); cp=rot(.1)*cp; float ct=max(abs(cp.x)-.15+cp.y*.22,abs(cp.y)-.075); float s=min(min(hd*.15,sh),min(nk,ct)); 
  if(s<.0){ float rim=smoothstep(-.035,.0,s); v=.03+.5*rim*(.4+.6*step(b.x,.05)); warm=rim*.7; if(ct<0.){ float pt=step(.5,fract((cp.x+floor(cp.y*40.)*.0125)*20.))*step(.3,fract(cp.y*40.)); v=.1+.3*pt+.3*rim; } }
  return v;
}`;
  const HOUSE = LIB + `
float render(vec2 u,out float warm){ // her house on the hill, one window lit
  float asp=R.y/R.x, y=u.y; warm=0.; float v=.03+.05*smoothstep(1.,-.2,y); v+=step(.994,hash2(floor(u*60.)))*step(.2,y)*(.4+.4*sin(t*2.+hash2(floor(u*60.))*30.));
  float mo=length(u-vec2(-.52,.72*asp))-.12; v=mix(v,.8,smoothstep(.01,-.01,mo)); v+=.05/(abs(mo)*6.+.3);
  float m=.32+.2*abs(noise(vec2(u.x*2.3+4.,2.))-.5)*4.*.5+.05*noise(vec2(u.x*11.,1.)); if(y<m){ v=.1+.22*smoothstep(-.02,.0,y-m+.03); }
  float hl=-.12+.12*sin(u.x*1.9+.6)+.012*noise(vec2(u.x*26.,3.)); if(y<hl){ float tr=fract((hl-y)*5.+.3*sin(u.x*2.)); v=.05+.07*smoothstep(.06,.0,tr); }
  vec2 h=u-vec2(.22,.0); float w=max(abs(h.x)-.24,abs(h.y+.04)-.2); float rf=max(abs(h.x)*.62+h.y-.36,-(h.y-.15)); if(w<0.) v=.1; if(rf<0.) v=.17+.06*step(.5,fract((h.y+abs(h.x)*.62)*26.));
  vec2 wn=h-vec2(-.05,-.0); float wi=max(abs(wn.x)-.062,abs(wn.y)-.075); float fl=misc.x*(.93+.07*noise(vec2(t*3.,1.))); if(wi<0.){ v=(abs(wn.x)<.006||abs(wn.y-.01)<.005?.3:1.)*fl; warm=fl; } v+=fl*.05/(max(wi,0.)*14.+.35); warm+=fl*.35*exp(-max(wi,0.)*6.);
  vec2 sm=u-vec2(.36,.34); float sx=sm.x+.12*sin(sm.y*5.-t*.5)*sm.y; v+=.16*exp(-sx*sx*160./(1.+sm.y*9.))*smoothstep(0.,.06,sm.y)*smoothstep(1.,.2,sm.y)*noise(vec2(sx*9.,sm.y*5.-t*.6));
  float path=abs(u.x-.17-(-.12-y)*-.3-.1*sin(y*5.))-.012-.05*max(0.,-.1-y); if(y<-.2+.0) v+=.1*smoothstep(.02,.0,path);
  return v;
}`;
  const PRINT = `
precision highp float; uniform sampler2D tex; uniform vec2 S; uniform vec2 R; uniform float c; uniform vec3 g0,g1,g2,g3; uniform float fade;
void main(){ vec2 p=gl_FragCoord.xy; mat2 m=mat2(.70711,.70711,-.70711,.70711), im=mat2(.70711,-.70711,.70711,.70711); vec2 q=m*p/c; vec2 i=floor(q)+.5; float best=0.; vec3 col=g0;
  vec4 s=texture2D(tex,(im*(i*c))/S); float v=clamp((s.r-.045)*1.08,0.,1.); vec4 here=texture2D(tex,p/S);
  float r=.72*sqrt(v)*1.02; float d=length(q-i); float aa=1.2/c; float k=smoothstep(r+aa*.5,r-aa*.5,d)*step(.012,v);
  vec3 ink=mix(g1,g2,smoothstep(.12,.62,v)); ink=mix(ink,g3,smoothstep(.3,.95,s.g)*smoothstep(.2,.7,v));
  vec3 base=mix(g0,g1,.16*here.r); gl_FragColor=vec4(mix(base,ink,k)*fade,1.); }`;
  const VS = "attribute vec2 a; void main(){ gl_Position=vec4(a,0.,1.); }";
  const MAINS = "\nvoid main(){ vec2 u=(gl_FragCoord.xy-.5*R)/(.5*R.x); float w; float v=render(u,w); gl_FragColor=vec4(v,w,0.,1.); }";
  const SRC = { street: STREET, kitchen: KITCHEN, sky: SKY, ride: RIDE, house: HOUSE }, INK = { street: ["#16050B", "#B01C38", "#F0506A", "#FFE9C9"], kitchen: ["#04191A", "#1F7A66", "#6FC3A2", "#FFE2A0"], sky: ["#0B1030", "#4A57B8", "#A9A6E8", "#FFD9BE"], ride: ["#16050B", "#B01C38", "#F0506A", "#FFE9C9"], house: ["#04191A", "#1F7A66", "#6FC3A2", "#FFE2A0"] };
  const hex = h => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16) / 255);
  // two-bone arms: where the elbow goes for a hand at h
  const elbow = (sx, h, out) => { const s = [sx, 1.385, 0], v = h.map((x, i) => x - s[i]), L = Math.min(.53, Math.hypot(...v)), a = .28, b = .27, k = (a * a - b * b + L * L) / (2 * L), o = Math.sqrt(Math.max(0, a * a - k * k)), n = v.map(x => x / Math.hypot(...v)); let u = [Math.sign(sx) * out, -.55, .5]; const dp = u.reduce((q, x, i) => q + x * n[i], 0); u = u.map((x, i) => x - dp * n[i]); const m = Math.hypot(...u) || 1; return s.map((x, i) => x + n[i] * k + u[i] / m * o); };
  const POSE = {
    // hands are x, y, z in metres from between his feet; he faces you at -z
    wait: { root: [.3, 0, 0], yaw: .25, head: [.1, .02, 0], hL: [.1, 1.14, -.2], hR: [-.09, 1.18, -.19] }, // arms folded
    open: { root: [.27, 0, -.05], yaw: .12, head: [.02, .02, .04], hL: [-.34, 1.12, -.28], hR: [.3, 1.16, -.26] },
    away: { root: [.33, 0, .04], yaw: .5, head: [.85, .0, 0], hL: [.1, 1.14, -.2], hR: [-.09, 1.18, -.19] },
    shrug: { root: [.29, 0, 0], yaw: .15, head: [.0, -.04, .16], hL: [-.42, 1.28, -.2], hR: [.42, 1.3, -.2] },
    lean: { root: [.2, -.03, -.22], yaw: .05, head: [-.12, .1, .16], hL: [-.26, 1.0, -.1], hR: [.2, 1.5, -.13] }, // a hand to his ear
    call: { root: [.18, 0, -.2], yaw: 0, head: [0, 0, .05], hL: [-.24, 1.02, -.05], hR: [.24, 1.56, -.32] },
    door: { root: [.05, 0, .5], yaw: 2.2, head: [.5, 0, 0], hL: [-.3, 1.1, -.25], hR: [.24, 1.02, -.1] }
  };
  const MA = {
    rest: { root: [.12, 0, .5], yaw: .12, head: [.06, .05, .03], hL: [-.13, .62, -.27], hR: [.16, .62, -.26], look: [.25, .04, 0] },
    ask: { root: [.1, 0, .47], yaw: .08, head: [.04, -.02, .12], hL: [-.2, .66, -.3], hR: [.24, .82, -.3], look: [.35, .08, 0] },
    glad: { root: [.1, 0, .46], yaw: .05, head: [.02, .02, -.1], hL: [-.05, .72, -.25], hR: [.05, .73, -.25], look: [1, .1, 0] },
    serve: { root: [.06, 0, .42], yaw: .1, head: [.1, .2, .06], hL: [-.2, .64, -.28], hR: [.2, .86, -.42], look: [.5, .17, 0], ladle: 2 },
    cool: { root: [.17, 0, .58], yaw: .42, head: [.45, .16, 0], hL: [-.12, .6, -.24], hR: [.13, .61, -.24], look: [-.1, -.03, 0] },
    lean: { root: [.08, 0, .42], yaw: .0, head: [-.2, .0, .2], hL: [-.2, .62, -.28], hR: [.2, 1.17, -.1], look: [.1, .15, 0] }
  };
  const elbowMa = (sx, h) => { const e = elbow(sx, [h[0], h[1] + .465, h[2]], 1.1); return [e[0], e[1] - .465, e[2]]; };
  const state = (scene, o) => { if (!["street", "kitchen"].includes(scene)) return { misc: [1, 0, 0, 0], ...o.u }; if (scene == "street") { const q = POSE[o.pose || "wait"]; return { cam: [.1, 1.5, -2.4, 4.3], root: q.root, yaw: q.yaw, head: q.head, hL: q.hL, hR: q.hR, eL: elbow(-.205, q.hL, 1), eR: elbow(.205, q.hR, 1), look: [2, .13, 0, 0], car: [-.75, 2.2, 1, 1], misc: [1, .085, 0, 1], ...o.u }; }
    const q = MA[o.pose || "rest"]; return { cam: [-.1, 1.13, -1.25, 3.0], root: q.root, yaw: q.yaw, head: q.head, hL: q.hL, hR: q.hR, eL: elbowMa(-.18, q.hL), eR: elbowMa(.18, q.hR), look: [...q.look, .3], car: [1, 1, q.ladle || 0, 0], misc: [1, .155, 0, 0], ...o.u }; };
  function make(cv) {
    const gl = cv.getContext("webgl", { antialias: false, alpha: false, preserveDrawingBuffer: true }); if (!gl) return null; const progs = {};
    const sh = (ty, s) => { const x = gl.createShader(ty); gl.shaderSource(x, s); gl.compileShader(x); if (!gl.getShaderParameter(x, gl.COMPILE_STATUS)) throw Error(gl.getShaderInfoLog(x)); return x; };
    const prog = f => { const p = gl.createProgram(); gl.attachShader(p, sh(gl.VERTEX_SHADER, VS)); gl.attachShader(p, sh(gl.FRAGMENT_SHADER, f)); gl.linkProgram(p); if (!gl.getProgramParameter(p, gl.LINK_STATUS)) throw Error(gl.getProgramInfoLog(p)); const u = {}; for (let i = gl.getProgramParameter(p, gl.ACTIVE_UNIFORMS) - 1; i >= 0; i--) { const n = gl.getActiveUniform(p, i).name; u[n] = gl.getUniformLocation(p, n); } return { p, u }; };
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer()); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW); gl.enableVertexAttribArray(0); gl.vertexAttribPointer(0, 2, gl.FLOAT, false, 0, 0);
    const tex = gl.createTexture(), fb = gl.createFramebuffer(); gl.bindTexture(gl.TEXTURE_2D, tex); for (const [k, v] of [[gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR], [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE]]) gl.texParameteri(gl.TEXTURE_2D, k, v);
    const print = prog(PRINT); let size = "";
    return function draw(scene, s, time, cell, w, h, dpr) { // s: every number the scene needs
      const P = progs[scene] ||= prog(SRC[scene] + MAINS), W = Math.round(w * dpr), H = Math.round(h * dpr), c = cell * dpr, lw = Math.ceil(w / cell * 1.15), lh = Math.ceil(h / cell * 1.15);
      if (size != [W, H, lw, lh] + "") { size = [W, H, lw, lh] + ""; cv.width = W; cv.height = H; gl.bindTexture(gl.TEXTURE_2D, tex); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, lw, lh, 0, gl.RGBA, gl.UNSIGNED_BYTE, null); gl.bindFramebuffer(gl.FRAMEBUFFER, fb); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, tex, 0); }
      const f = (p, n, ...v) => p.u[n] && gl["uniform" + v.length + "f"](p.u[n], ...v);
      gl.bindFramebuffer(gl.FRAMEBUFFER, fb); gl.viewport(0, 0, lw, lh); gl.useProgram(P.p); f(P, "R", lw, lh); f(P, "t", time); for (const [k, v] of Object.entries(s)) f(P, k, ...[].concat(v)); gl.drawArrays(gl.TRIANGLES, 0, 3);
      gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.viewport(0, 0, W, H); gl.useProgram(print.p); f(print, "S", W, H); f(print, "R", W, H); f(print, "c", c); f(print, "fade", s.fade ?? 1); INK[scene].forEach((x, i) => f(print, "g" + i, ...hex(x))); gl.drawArrays(gl.TRIANGLES, 0, 3);
    };
  }
  return { make, state, POSE, MA, elbow, SRC, INK };
})();
