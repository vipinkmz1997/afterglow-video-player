#version 440
layout(location=0) in vec2 qt_TexCoord0; layout(location=0) out vec4 o;
layout(std140,binding=0) uniform buf{ mat4 qt_Matrix; float qt_Opacity; vec2 size; vec2 srcSize; float radius; float zoom; float shade; };
layout(binding=1) uniform sampler2D src;
float box(vec2 p,vec2 b,float r){ vec2 q=abs(p)-b+r; return length(max(q,0.))+min(max(q.x,q.y),0.)-r; }
void main(){ vec2 uv=qt_TexCoord0-.5; float a=clamp(.5-box(uv*size,size*.5,radius),0.,1.);
  float ar=(size.x/max(size.y,1.))/(max(srcSize.x,1.)/max(srcSize.y,1.)); vec2 k=ar>1.?vec2(1.,1./ar):vec2(ar,1.);
  vec4 c=texture(src,uv*k/zoom+.5); c.rgb*=1.-shade*smoothstep(.3,1.,qt_TexCoord0.y);
  o=vec4(c.rgb,1.)*a*c.a*qt_Opacity; }
