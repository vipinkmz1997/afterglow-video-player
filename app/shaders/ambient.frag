#version 440
layout(location=0) in vec2 qt_TexCoord0; layout(location=0) out vec4 o;
layout(std140,binding=0) uniform buf{ mat4 qt_Matrix; float qt_Opacity; float gain; float sat; };
layout(binding=1) uniform sampler2D src;
float h(vec2 p){ p=fract(p*vec2(123.34,456.21)); p+=dot(p,p+45.32); return fract(p.x*p.y); }
void main(){ vec3 c=texture(src,qt_TexCoord0).rgb; float l=dot(c,vec3(.2126,.7152,.0722)); c=max(mix(vec3(l),c,sat),0.)*gain;
  c+=(h(gl_FragCoord.xy*.01)-.5)/200.; o=vec4(c,1.)*qt_Opacity; }
