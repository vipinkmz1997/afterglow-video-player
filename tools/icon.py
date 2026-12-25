from PIL import Image, ImageDraw, ImageFilter
import numpy as np
S=1024; st=[(0,(24,24,66)),(.38,(92,38,100)),(.60,(214,72,74)),(.72,(255,158,92)),(.725,(120,42,84)),(1,(28,20,58))]
a=np.zeros((S,S,3),np.uint8)
for y in range(S):
    f=y/S
    for (p,c),(q,d) in zip(st,st[1:]):
        if p<=f<=q: a[y]=[c[i]+(d[i]-c[i])*(f-p)/(q-p) for i in range(3)]; break
im=Image.fromarray(a).convert('RGBA')
sun=Image.new('L',(S,S),0); d=ImageDraw.Draw(sun); tri=[(372,262),(372,738),(772,500)]
d.polygon(tri,fill=255); sun=sun.filter(ImageFilter.GaussianBlur(26)).point(lambda v:max(0,min(255,(v-108)*9))).filter(ImageFilter.GaussianBlur(1.5))
glow=sun.filter(ImageFilter.GaussianBlur(90)).point(lambda v:int(v*.75)); im.paste((255,140,84,255),(0,0),glow)
im.paste((255,246,226,255),(0,0),sun)
m=Image.new('L',(S,S),0); ImageDraw.Draw(m).rounded_rectangle((40,40,S-40,S-40),226,fill=255); im.putalpha(m)
im.resize((256,256),3).save('app/icons/app.png'); im.save('build/app.ico',sizes=[(x,x) for x in (16,20,24,32,40,48,64,128,256)]); im.resize((512,512),3).save('/tmp/icon.png')
