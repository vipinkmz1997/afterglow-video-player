import numpy as np, wave
sr=48000; D=40; t=np.arange(sr*D)/sr; rng=np.random.default_rng(3); L=np.zeros(sr*D); R=np.zeros(sr*D)
f=lambda m:440*2**((m-69)/12)
ch=[[38,50,57,60,65,69],[34,50,53,58,62,69],[41,48,57,60,64,72],[36,48,55,62,64,71],[38,50,57,62,66,69]]
for i,c in enumerate(ch):
    s=i*8-1.5; e=np.clip((t-s)/3,0,1)*np.clip((s+11-t)/3.5,0,1); e=e*e*(3-2*e)
    for j,m in enumerate(c):
        for det,pan in((-.13,.25),(.0,.5),(.14,.75)):
            w=2*np.pi*f(m+det*.6)*t+rng.random()*6; x=(np.sin(w)+.28*np.sin(2*w)+.09*np.sin(3*w))*e*(.055 if j else .11)*(1+.2*np.sin(t*.7+j))
            L+=x*(1-pan); R+=x*pan
for k in range(38):
    s=2+k*.96+rng.random()*.2; c=ch[min(4,int((s+1)//8))]; m=c[rng.integers(2,6)]+12*rng.integers(1,3); a=int(s*sr); n=min(sr*3,sr*D-a)
    if n<=0: continue
    q=np.arange(n)/sr; x=np.sin(2*np.pi*f(m)*q+1.2*np.exp(-q*5)*np.sin(4*np.pi*f(m)*q))*np.exp(-q*1.7)*np.clip(q*200,0,1)*.075; p=rng.random()*.6+.2
    for d,g in((0,1),(.36,.4),(.72,.2)):
        o=a+int(d*sr); z=min(n,sr*D-o)
        if z>0: L[o:o+z]+=x[:z]*g*(1-p); R[o:o+z]+=x[:z]*g*p; p=1-p
no=rng.standard_normal(sr*D); no=np.convolve(no,np.hanning(260)/130,'same'); sw=.012*(1+.8*np.sin(2*np.pi*t/7)); L+=no*sw; R+=np.roll(no,900)*sw
g=np.clip(t/1.5,0,1)*np.clip((D-t)/2.5,0,1); S=np.stack([L*g,R*g],1); S*=.62/abs(S).max()
w=wave.open('build/demo/a.wav','wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(sr); w.writeframes((S*32767).astype('<i2').tobytes())
