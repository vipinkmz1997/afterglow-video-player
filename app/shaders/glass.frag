#version 440
layout(location=0) in vec2 qt_TexCoord0; layout(location=0) out vec4 o;
layout(std140,binding=0) uniform buf{ mat4 qt_Matrix; float qt_Opacity; vec4 region; vec2 size; float radius; float dim; };
layout(binding=1) uniform sampler2D src;
float h(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
float box(vec2 p,vec2 b,float r){ vec2 q=abs(p)-b+r; return length(max(q,0.))+min(max(q.x,q.y),0.)-r; }
void main(){ vec2 px=(qt_TexCoord0-.5)*size; float d=box(px,size*.5,radius); float a=clamp(.5-d,0.,1.);
  vec3 c=texture(src,region.xy+qt_TexCoord0*region.zw).rgb; float l=dot(c,vec3(.2126,.7152,.0722));
  c=mix(vec3(l),c,1.35); c=c*dim+vec3(.045,.042,.062);
  c=min(c,vec3(.30)); 
  float e=smoothstep(-1.5,-.3,d); c+=e*(.10+.10*(1.-qt_TexCoord0.y));
  c+=(h(gl_FragCoord.xy*.01)-.5)/180.; o=vec4(c,1.)*a*qt_Opacity; }
