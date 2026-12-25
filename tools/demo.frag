#version 330
out vec4 o; uniform float T; uniform vec2 R; uniform float D;
float h(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ float a=.5,s=0.; for(int i=0;i<4;i++){ s+=a*n(p); p=p*2.03+vec2(17.1,9.2); a*=.5; } return s; }
vec3 A(int k,int j){ // palettes: horizon, low, mid, zenith
 vec3 P[20]=vec3[20](vec3(1.,.62,.30),vec3(.93,.33,.24),vec3(.46,.15,.36),vec3(.06,.06,.20),
  vec3(.55,.20,.38),vec3(.28,.13,.38),vec3(.10,.09,.28),vec3(.02,.03,.11),
  vec3(.06,.22,.30),vec3(.04,.13,.25),vec3(.025,.06,.17),vec3(.01,.02,.07),
  vec3(1.,.62,.55),vec3(.80,.42,.56),vec3(.36,.32,.62),vec3(.10,.15,.38),
  vec3(1.,.86,.62),vec3(.72,.80,.86),vec3(.32,.58,.82),vec3(.10,.30,.62)); return P[k*4+j]; }
float ph; int k; float kf; float night,aur;
vec3 C(int j){ return mix(A(k,j),A(min(k+1,4),j),kf); }
vec3 sky(vec2 p,bool hi){ float y=max(p.y,0.); vec3 c=mix(C(0),C(1),smoothstep(0.,.16,y)); c=mix(c,C(2),smoothstep(.10,.42,y)); c=mix(c,C(3),smoothstep(.32,.95,y));
 float sy= ph<2.? .10-ph*.22 : -.42+(ph-2.)*.32; vec2 s=vec2(ph<2.?.32:-.38,sy); vec3 sc= ph<2.?vec3(1.,.50,.22):vec3(1.,.74,.48);
 float d=length((p-s)*vec2(.7,1.)); c+=sc*exp(-d*4.6)*.8*smoothstep(-.30,.02,sy); float r=length((p-s)*vec2(1.,.64)); c=mix(c,max(c,vec3(1.,.95,.80)*1.25),smoothstep(.053,.050,r)*smoothstep(-.1,0.,sy));
 vec2 m=vec2(-.35,.62-.05*(ph-1.5)); float mr=length((p-m)*vec2(1.,.64)); c+=vec3(.55,.68,.95)*exp(-mr*7.)*.35*night; c=mix(c,vec3(.93,.95,1.)*(.86+.14*n(p*40.)),smoothstep(.037,.035,mr)*night);
 if(hi){ vec2 g=p*170.; vec2 ig=floor(g); float s1=h(ig); vec2 q=fract(g)-.5; c+=vec3(.85,.9,1.)*step(.972,s1)*smoothstep(.34,.0,length(q))*night*(.5+.5*sin(T*(1.+s1*3.)+s1*900.))*smoothstep(.08,.35,p.y); }
 if(aur>0.){ for(int i=0;i<3;i++){ float f=float(i); float b=.30+.10*f+.10*sin(p.x*1.7+T*.22+f*2.1)+.07*n(vec2(p.x*2.6+f*7.,T*.16)); float z=p.y-b; float v=smoothstep(0.,.02,z)*exp(-z*(5.2-f))*(.55+.45*n(vec2(p.x*26.+f*9.,T*.7))); c+=mix(vec3(.10,.95,.55),vec3(.45,.25,.95),clamp(z*2.8,0.,1.))*v*aur*.62; } }
 float ps=1./(p.y+.22); float cl=smoothstep(.50,.86,fbm(vec2(p.x*ps*.9+T*.02,ps*2.4)))*smoothstep(0.,.12,p.y)*(1.-.75*night); c=mix(c,mix(C(0)*1.05,C(1),smoothstep(.05,.5,p.y)),cl*.6);
 return c; }
float ridge(float x,float f,float a,float sd){ return a*(fbm(vec2(x*f+sd,sd))-.22)+a*.22*abs(fract(x*f*1.7+sd+fbm(vec2(x*f*2.,sd))*.6)-.5); }
void main(){ vec2 uv=gl_FragCoord.xy/R; float cut=smoothstep(0.,1.4,T)*smoothstep(0.,1.6,D-T);
 ph=smoothstep(0.,1.,T/D)*.35*4.+T/D*.65*4.; ph=min(ph,3.999); k=int(ph); kf=smoothstep(0.,1.,fract(ph)); night=smoothstep(.9,1.7,ph)*smoothstep(3.,2.4,ph); aur=smoothstep(1.35,1.95,ph)*smoothstep(2.75,2.25,ph);
 float hz=.36; vec2 p=vec2((uv.x-.5)*R.x/R.y,(uv.y-hz)/(1.-hz)); float cam=T*.012; vec3 c;
 float yy=p.y; float z=0.; float w=0.; bool wat=yy<0.;
 if(wat){ z=-yy*(1.-hz)/hz; float d=1./(z+.05); w=n(vec2(p.x*d*1.2+T*.12,d*6.5+T*.6))*.6+n(vec2(p.x*d*2.9-T*.2,d*14.-T*.9))*.4; p.x+=(w-.5)*.16*(z+.12); p.y=abs(z*.56+(w-.5)*.17*sqrt(z)); }
 c=sky(p,!wat);
 float d1=smoothstep(.003,-.003,p.y-ridge(p.x+cam*.5,.9,.34,3.7)-.02), d2=smoothstep(.003,-.003,p.y-ridge(p.x+cam,1.5,.20,8.1)-.005), d3=smoothstep(.003,-.003,p.y-ridge(p.x+cam*2.,2.4,.10,14.3)+.008);
 c=mix(c,mix(C(1),C(2),.55)*.80,d1); c=mix(c,mix(C(2),C(3),.4)*.62,d2); c=mix(c,C(3)*.42,d3);
 c+=C(0)*exp(-p.y*16.)*.16*(1.-d3);
 if(wat){ c*=mix(.80,.34,smoothstep(0.,1.,z)); float sy=ph<2.?.10-ph*.22:-.42+(ph-2.)*.32; float sx=ph<2.?.32:-.38; float col=exp(-pow(((uv.x-.5)*R.x/R.y-sx)/(.04+z*.2),2.)); c+=(ph<2.?vec3(1.,.5,.22):vec3(1.,.75,.5))*col*smoothstep(.48,.86,w)*(1.-.6*z)*smoothstep(-.12,.06,sy);
  float mc=exp(-pow(((uv.x-.5)*R.x/R.y+.35)/(.03+z*.13),2.)); c+=vec3(.6,.72,.95)*mc*smoothstep(.52,.9,w)*night*.7; }
 c*=1.-.28*dot(uv-.5,uv-.5)*2.; c=c/(1.+max(c-.8,0.)*.5); c+=(h(gl_FragCoord.xy*.013+T)-.5)/120.; o=vec4(c*cut,1.); }
