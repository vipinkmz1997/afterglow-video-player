#version 440
layout(location=0) in vec2 qt_TexCoord0; layout(location=0) out vec4 o;
layout(std140,binding=0) uniform buf{ mat4 qt_Matrix; float qt_Opacity; vec2 dir; };
layout(binding=1) uniform sampler2D src;
void main(){ vec3 c=vec3(0); float s=0.;
  for(int i=-9;i<=9;i++){ float w=exp(-float(i*i)/38.); c+=w*texture(src,clamp(qt_TexCoord0+dir*float(i),0.,1.)).rgb; s+=w; }
  o=vec4(c/s,1.)*qt_Opacity; }
