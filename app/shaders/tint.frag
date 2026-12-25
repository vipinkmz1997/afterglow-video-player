#version 440
layout(location=0) in vec2 qt_TexCoord0; layout(location=0) out vec4 o;
layout(std140,binding=0) uniform buf{ mat4 qt_Matrix; float qt_Opacity; vec4 tint; };
layout(binding=1) uniform sampler2D source;
void main(){ o=vec4(tint.rgb,1.)*texture(source,qt_TexCoord0).a*qt_Opacity; }
