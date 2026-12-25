#version 440
layout(location=0) in vec2 qt_TexCoord0; layout(location=0) out vec4 o;
layout(std140,binding=0) uniform buf{ mat4 qt_Matrix; float qt_Opacity; float t; float aspect; float sun; };
float h(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
float fbm(vec2 p){ float a=.5,s=0.; for(int i=0;i<5;i++){ s+=a*n(p); p=p*2.03+vec2(17.1,9.2); a*=.5; } return s; }
vec3 sky(vec2 p){ // p.y: 0 horizon, 1 zenith
  float y=max(p.y,0.);
  vec3 c=mix(vec3(1.0,.62,.30),vec3(.93,.33,.24),smoothstep(0.,.13,y));
  c=mix(c,vec3(.46,.15,.36),smoothstep(.09,.36,y));
  c=mix(c,vec3(.13,.09,.30),smoothstep(.28,.66,y));
  c=mix(c,vec3(.035,.04,.14),smoothstep(.55,1.05,y));
  float dx=p.x-sun*.12;
  float d=length(vec2(dx*.62,y));
  c+=vec3(1.,.46,.18)*exp(-d*5.5)*.75;
  float r=length(vec2(dx,(p.y-.035)*.665)); c=mix(c,vec3(1.,.90,.66),smoothstep(.052,.049,r)); c+=vec3(1.,.6,.3)*exp(-max(r-.05,0.)*18.)*.35;
  return c; }
void main(){
  vec2 uv=qt_TexCoord0; float hz=.665; vec2 p=vec2((uv.x-.5)*aspect,(hz-uv.y)/hz);
  vec3 c;
  if(p.y>0.){
    c=sky(p);
    float persp=1./(p.y+.16);
    float cl=fbm(vec2(p.x*1.1*persp+t*.012,persp*2.3+t*.004));
    cl=smoothstep(.47,.80,cl)*smoothstep(.0,.10,p.y)*smoothstep(1.05,.45,p.y);
    vec3 lit=mix(vec3(1.,.50,.27),vec3(.52,.20,.42),smoothstep(.05,.55,p.y));
    c=mix(c,lit,cl*.62);
    vec2 g=uv*vec2(aspect,1.)*46., ig=floor(g); float s=h(ig+3.7), s2=h(ig*1.7+9.1); vec2 q=fract(g)-vec2(.15+.7*s2,.15+.7*h(ig+21.3));
    c+=vec3(.9,.92,1.)*step(.66,s)*exp(-dot(q,q)*900.)*smoothstep(.42,.95,p.y)*(.25+.75*s2)*(.75+.25*sin(t*(.6+s2)+s*900.));
  } else {
    float z=-p.y*hz/(1.-hz); float d=1./(z+.045);
    float w=n(vec2(p.x*d*1.3+t*.10,d*7.+t*.55))*.6+n(vec2(p.x*d*3.1-t*.16,d*15.-t*.8))*.4;
    vec2 q=vec2(p.x+(w-.5)*.20*(z+.15),z*.55+(w-.5)*.22*sqrt(z));
    c=sky(vec2(q.x,abs(q.y)))*mix(.74,.30,smoothstep(0.,.9,z));
    float col=exp(-pow((p.x-sun*.12)/(.035+z*.17),2.));
    c+=vec3(1.,.55,.25)*col*smoothstep(.46,.86,w)*(1.1-.75*z);
    c=mix(c,vec3(.98,.55,.32),exp(-z*32.)*.45);
  }
  c+=(h(uv*917.+fract(t))-.5)/170.;
  o=vec4(c,1.)*qt_Opacity; }
