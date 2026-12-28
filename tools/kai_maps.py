"""Rebuild the five seamless terminal detail maps with NumPy and Pillow."""
from pathlib import Path
import numpy as np
from PIL import Image
from math import pi
target=Path(__file__).resolve().parents[1] / 'game/shaders/kai'
target.mkdir(exist_ok=True)
rng=np.random.default_rng(672)
def init(n):
 global s,u,v,x,y
 s=n
 y,x=np.mgrid[0:s,0:s]
 u=x*(2*pi/s);v=y*(2*pi/s)
def noise(wx=1.,wy=1.):
 x=np.fft.fftfreq(s)
 f=np.exp(-((x[None,:]*wx)**2+(x[:,None]*wy)**2)*6)
 f[0,0]=0
 a=np.fft.ifft2(f*np.fft.fft2(rng.normal(size=f.shape))).real
 return a/a.std()
def bake(name,h,r,bump,a):
 du=(np.roll(h,1,axis=1)-np.roll(h,-1,axis=1))*.5
 dv=(np.roll(h,1,axis=0)-np.roll(h,-1,axis=0))*.5
 k=bump/np.sqrt((du**2+dv**2).mean())
 d=0.5*k/np.sqrt(1+k*k*(du**2+dv**2))
 t=np.stack([.5+du*d,.5+dv*d,r,a],-1).clip(0,1)
 print(name,t.shape,t.mean(axis=(0,1)).round(4),t.std(axis=(0,1)).round(4))
 Image.fromarray(np.rint(t*255).astype(np.uint8)).save(target/(name+'.png'))
init(256)
lines=noise(92,0.58)*.68+noise(25,.74)*.32
scuffs=noise(7.,5.)*.6+noise(1.,1.)*.3
oxide=np.clip(noise(34,24)*.16+scuffs*.06,0,.65)
bake('brushed',lines+scuffs*.09,.31+.039*lines+.036*scuffs+.22*oxide,.045,.91-oxide*.45)
warp=.085*noise(7,7)
a0=np.sin(32*u+warp)
b0=np.sin(32*v+warp)
knit=(a0*b0)*.46-.63*(a0*a0+b0*b0)+.16*noise(.73,.73)
bake('linen',knit,.81-.064*knit+.022*noise(2,2),.19,.63+.33*knit+noise(3,4)*.04)
pits=noise(2,2)*.61+noise(.91,.91)*.25+noise(6,5)*.24
bake('enamel',pits,.43+.044*pits+.029*noise(14.,14.),.026,.65+.042*pits)
init(512)
t=.55*np.sin(3*u+v)+.52*noise(80.,38.)+.09*noise(30,11)
fibre=np.sin(v*46+t*2.)*.22+noise(64,1.2)*.43+noise(14,1.)*.23
pores=np.maximum(.0,-noise(12,1.23)-1.16)
bake('veneer',fibre-pores,.43-.025*fibre+.06*pores+.023*noise(58.,11.),.056,.69+.086*fibre-.155*pores+.045*noise(81.,9.))
# Light and dark aggregate polygons cast into the same binder.
chip=np.zeros((s,s))
edge=chip.copy()
for i in range(4400):
 cx,cy=rng.integers(s,size=2)
 r=rng.uniform(1.4,6.7)
 j=int(np.ceil(r*1.3))
 dy,dx=np.mgrid[-j:j+1,-j:j+1]
 k=np.hypot(dx,dy)/r+.17*np.sin(np.arctan2(dy,dx)*rng.integers(3,6)+cx)
 mask=(k<.91)
 yy=(cy+dy[mask])%s
 xx=(cx+dx[mask])%s
 chip[yy,xx]=rng.uniform(-.88,1.)
 edge[yy,xx]=1.
grain=noise(2.,2.)*.24+noise(1.,1.)*.17
bake('aggregate',grain+.53*edge+.36*chip,.345+.038*noise(34,35)+.033*grain-.058*chip-.039*edge,.033,.61+.214*chip+.049*grain+.022*noise(21.,21.))
