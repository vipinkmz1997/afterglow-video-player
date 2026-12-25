import sys,time,subprocess,numpy as np
from PySide6.QtGui import *; from PySide6.QtOpenGL import *; from PySide6.QtCore import *
W,H,FPS,D=1920,1080,int(sys.argv[2]),40.0
a,b=(int(x) for x in sys.argv[3:5]) if len(sys.argv)>4 else (0,int(D*FPS))
app=QGuiApplication([]); f=QSurfaceFormat(); f.setVersion(3,3); f.setProfile(QSurfaceFormat.CoreProfile)
c=QOpenGLContext(); c.setFormat(f); assert c.create(); s=QOffscreenSurface(); s.setFormat(c.format()); s.create(); assert c.makeCurrent(s)
P=QOpenGLShaderProgram(); P.addShaderFromSourceCode(QOpenGLShader.Vertex,"#version 330\nvoid main(){ vec2 p=vec2((gl_VertexID<<1)&2,gl_VertexID&2); gl_Position=vec4(p*2.-1.,0,1);}")
if not P.addShaderFromSourceCode(QOpenGLShader.Fragment,open('tools/demo.frag').read()): print(P.log()); sys.exit(1)
assert P.link(); P.bind(); v=QOpenGLVertexArrayObject(); v.create(); v.bind(); fb=QOpenGLFramebufferObject(W,H); fb.bind()
g=c.functions(); g.glViewport(0,0,W,H); P.setUniformValue('R',QVector2D(W,H)); P.setUniformValue1f('D',D)
stills=sys.argv[1]=='stills'
if not stills: ff=subprocess.Popen(['ffmpeg','-v','error','-y','-f','rawvideo','-pix_fmt','bgra','-s',f'{W}x{H}','-r',str(FPS),'-i','-','-c:v','libx264','-preset','veryfast','-crf','19','-pix_fmt','yuv420p','-threads','1',sys.argv[1]],stdin=subprocess.PIPE)
t0=time.time()
for i in ([int(x*FPS) for x in (3,10,17,21,27,31,38)] if stills else range(a,b)):
    P.setUniformValue1f('T',i/FPS); g.glDrawArrays(4,0,3); im=fb.toImage()
    if stills: im.scaled(640,360,Qt.IgnoreAspectRatio,Qt.SmoothTransformation).save(f'/tmp/d{i:05d}.png')
    else: k=im.convertToFormat(QImage.Format_RGB32); ff.stdin.write(k.constBits().tobytes())
print('per frame',(time.time()-t0)/7)
if not stills: ff.stdin.close(); ff.wait()
