#!/usr/bin/env python3
"""Procedural Tern OS wallpapers (original)."""
import numpy as np, sys, os
from PIL import Image
OUT=sys.argv[1]; W,H=2560,1600
rng=np.random.default_rng(7)
def hx(h): return np.array([int(h[i:i+2],16) for i in (1,3,5)],float)/255
yy,xx=np.mgrid[0:H,0:W].astype(np.float32); u=xx/W; v=yy/H
def mix(a,b,t): return a*(1-t[...,None])+b*t[...,None]
def ramp(cols,t):
    t=np.clip(t,0,1)*(len(cols)-1); i=np.minimum(t.astype(int),len(cols)-2); f=(t-i); f=f*f*(3-2*f)
    c=np.array([hx(x) for x in cols]); return c[i]*(1-f[...,None])+c[i+1]*f[...,None]
def save(img,name):
    img=np.clip(img+rng.normal(0,.0035,img.shape[:2])[...,None],0,1)
    d=f'{OUT}/{name}/contents/images'; os.makedirs(d,exist_ok=True)
    im=Image.fromarray((img*255+.5).astype('uint8')); im.save(f'{d}/{W}x{H}.jpg',quality=92,subsampling=0)
    im.resize((500,312),Image.LANCZOS).save(f'{OUT}/{name}/contents/screenshot.jpg',quality=88)
    open(f'{OUT}/{name}/metadata.json','w').write('{"KPlugin":{"Id":"%s","Name":"%s","License":"CC0-1.0","Authors":[{"Name":"Tern OS"}]}}'%(name,name.replace('Tern','Tern ')))
def silk(sky,bands,light=.5,edge=.30,shade=.35):
    """overlapping satin ribbons sweeping across the frame"""
    img=ramp(sky,v*.8+u*.2)
    for (y0,amp,freq,ph,tilt,cols,width) in bands:
        c=y0+tilt*(u-.5)+amp*np.sin(u*freq*2*np.pi+ph)+amp*.42*np.sin(u*freq*4.3+ph*1.7)
        d=(v-c)/width                 # 0 at the crest, grows downward
        inside=np.clip(d*width*H/1.4+.5,0,1)
        # drop shadow just above the crest
        sh=np.exp(-np.clip(-d,0,None)*9)*(1-inside)*shade*.55
        img=img*(1-sh[...,None])
        t=np.clip(d,0,1.0)
        col=ramp(cols,t**.8*.85+.15*u)
        fold=.5+.5*np.sin(d*5.2+u*3.1+ph); fold=fold**2
        col=col*(1-.16*shade*fold[...,None])+light*.16*(fold[...,None]*0+1)*np.exp(-t*7)[...,None]
        rim=np.exp(-np.clip(d,0,None)*70)*edge
        col=col+(1-col)*rim[...,None]
        img=img*(1-inside[...,None])+col*inside[...,None]
    return img
B=lambda *a:a
day=silk(['#dfeaff','#cfe0ff','#ffe3d6'],[
 B(.30,.10,.62,.4,-.30,['#bcd3ff','#8fb0ff','#7f8dff'],.55),
 B(.46,.12,.55,1.5,.22,['#c9b0ff','#9a78ff','#6f5bff'],.5),
 B(.60,.10,.72,3.2,-.22,['#ffb3a0','#ff7f6e','#f0588f'],.45),
 B(.74,.09,.60,4.6,.16,['#7fe0ff','#36b2ff','#2d6bff'],.42),
 B(.90,.06,.8,.9,-.14,['#5a7bff','#4348e0','#3527a8'],.4)])
night=silk(['#070b1c','#0d1330','#1c1440'],[
 B(.30,.10,.62,.4,-.30,['#1d2c63','#141f4c','#0d1433'],.55),
 B(.46,.12,.55,1.5,.22,['#4a2fa8','#2d1d78','#1a1148'],.5),
 B(.60,.10,.72,3.2,-.22,['#c4476f','#7f2a63','#3a1546'],.42),
 B(.74,.09,.60,4.6,.16,['#1f7fd0','#164a9c','#0e2358'],.42),
 B(.90,.06,.8,.9,-.14,['#2c2f96','#191b5c','#0a0c2a'],.4)],light=.25,edge=.22,shade=.6)
save(day,'TernDay'); save(night,'TernNight')
def ridge(seed,base,amp,rough=1.9,n=9):
    r=np.random.default_rng(seed); x=np.linspace(0,1,W); y=np.zeros(W)
    for o in range(n): y+=np.interp(x,np.linspace(0,1,3*2**o//2+3),r.uniform(-1,1,3*2**o//2+3))*(1/rough**o) if o>3 else np.sin(x*2*np.pi*(.6*2**o)+r.uniform(0,6.3))*r.uniform(.5,1)/rough**o
    return base+amp*y
def landscape(sky,sun,layers,stars=False,name=''):
    img=ramp(sky,v/.72)
    sx,sy,sr,sc,glow=sun; r=np.hypot((u-sx)*W/H,v-sy)
    if stars:
        n=1100; X=rng.integers(0,W,n); Y=(rng.beta(1,1.8,n)*H*.6).astype(int); b=rng.power(.35,n)
        for a,bb,c in zip(X,Y,b): img[bb:bb+(2 if c>.75 else 1),a:a+(2 if c>.75 else 1)]+=c*.75
    img+=(np.exp(-r/.22)*glow)[...,None]*hx(sc)
    img=mix(img,hx(sc)*.35+.65,np.clip((sr-r)*H/2+.5,0,1))
    N=len(layers)
    for i,(seed,base,amp,c1,c2) in enumerate(layers):
        y=ridge(seed,base,amp)[None,:]; m=np.clip((v-y)*H/1.3+.5,0,1); t=np.clip((v-y)/.34,0,1)
        col=ramp([c1,c2],t)
        img=mix(img,np.zeros(3),m*0)*(1-m[...,None])+col*m[...,None]
    save(img,name)
landscape(['#5a4fcf','#c46bd0','#ff9a86','#ffd9a0'],(.66,.50,.052,'#ffe0a8',.55),[(3,.60,.055,'#e58aa6','#f7b8a0'),(5,.67,.06,'#b2629f','#dd8aa3'),(8,.755,.065,'#6f4192','#a95f9c'),(12,.86,.055,'#3a2468','#5b3580'),(21,.96,.04,'#1c1240','#291a55')],name='TernDusk')
landscape(['#050a20','#0d1c48','#1f4a86','#4f9ab8'],(.27,.20,.035,'#e8f2ff',.30),[(4,.62,.055,'#2f6f98','#4f9ab8'),(6,.69,.06,'#1e4d7c','#2f6f98'),(9,.77,.065,'#12325c','#1e4d7c'),(14,.87,.055,'#0a1e3e','#12325c'),(25,.965,.04,'#050f24','#0a1e3e')],stars=True,name='TernMidnight')
def aurora():
    img=ramp(['#f6f8ff','#eaf0ff','#f7efff'],v)
    for cx,cy,s,c,a in ((.15,.2,.42,'#8fd3ff',.75),(.85,.15,.40,'#c7a6ff',.8),(.75,.85,.45,'#ffb1a0',.8),(.2,.9,.42,'#9be8d0',.7),(.5,.5,.28,'#ffffff',.6)):
        img=mix(img,hx(c),a*np.exp(-(((u-cx)*1.3)**2+(v-cy)**2)/(2*(s*.62)**2)))
    save(img,'TernMist')
aurora()

def flow():
    """deep blue light ribbons, a nod to early-2000s desktops (original)"""
    img=ramp(['#0b3f9e','#2f7fe0','#9fd2ff','#3a86e4','#0c3c94'],v*.72+.18*np.sin(u*2.6+.6)+.10)
    for k in range(26):
        a=k/25; c=.20+.62*a+.15*np.sin(u*(2.2+a*1.5)+a*4.2)-.26*(u-.5)*(1-a*1.4); w=.010+.030*abs(np.sin(k*2.1)); d=(v-c)
        g=np.exp(-(d/w)**2)*(.10+.16*abs(np.sin(k*1.3)))+np.exp(-np.clip(d,0,None)*26)*(d>0)*.035
        img=img+(1-img)*g[...,None]
    save(img,'TernFlow')
flow()
