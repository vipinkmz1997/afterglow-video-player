#version 440
layout(location=0) in vec2 qt_TexCoord0; layout(location=0) out vec4 o;
layout(std140,binding=0) uniform buf{ mat4 qt_Matrix; float qt_Opacity; vec2 size; float progress; float hover; float hoverOn; float expand; float ab0; float ab1; };
layout(binding=1) uniform sampler2D src;
float box(vec2 p,vec2 b,float r){ vec2 q=abs(p)-b+r; return length(max(q,0.))+min(max(q.x,q.y),0.)-r; }
void main(){ vec2 uv=qt_TexCoord0; float d=box((uv-.5)*size,size*.5,min(size.y*.5,8.)); float a=clamp(.5-d,0.,1.);
  vec3 c=texture(src,uv).rgb; float l=dot(c,vec3(.2126,.7152,.0722));
  vec3 v=mix(vec3(l),c,1.45); v=v*1.25+.13;                      // played: vivid, lifted so dark films stay visible
  vec3 q=mix(vec3(l),c,.75)*.42+.15;                               // to come: muted
  float x=uv.x*size.x, px=progress*size.x;
  float pl=clamp(px-x+.5,0.,1.); c=mix(q,v,pl);
  float hv=hoverOn*clamp(hover*size.x-x,0.,1.)*(1.-pl); c+=hv*.16;
  if(ab1>ab0){ float in_=step(ab0,uv.x)*step(uv.x,ab1); c*=mix(.45,1.,in_); }
  c+=pl*exp(-(px-x)/26.)*.34;                                      // glow gathering at the playhead
  float al=mix(.90,1.,pl);
  o=vec4(c,1.)*a*al*qt_Opacity; }
