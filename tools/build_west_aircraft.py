import numpy as np,struct,zlib,os
from pathlib import Path
from collections import defaultdict
from scipy.interpolate import PchipInterpolator
from math import pi,sin,cos
P=Path(__file__).resolve().parents[1]/'game'
(P/'models').mkdir(exist_ok=True)
def save_to(p,m,level):
 d=bytearray(struct.pack('<I',len(m)))
 for k,a in m:
  d+=struct.pack('<I',len(k))+k.encode()+struct.pack('<II',len(a[0]),a[-1].size)
  for x,t in zip(a,['<f4']*4+['u1','<i4']):d+=np.ascontiguousarray(x,dtype=t).tobytes()
 p.write_bytes(b'HK02'+struct.pack('<I',len(d))+zlib.compress(d,level))
 return p.stat().st_size
types={
'b744':(70.67,64.44,19.41,6.5,5.54,6.5,7.75,32.,5.5,0,0,0,0,22.17,[6,16,31,47,55]),
'a343':(63.66,60.30,16.91,5.64,5.041,5.64,6.67,32.05,5.34,0,0,0,0,19.4,[5.87,17.71,36.13,51.31]),
'a388':(72.73,79.75,24.09,7.14,6.48,8.5,4.97,33.58,6.23,0,0,0,0,30.37,[6,16,31,47,54])}
profiles={
'b744':[(0,.01,5.32,5.30),(.18,.63,5.76,4.83),(.74,1.24,6.18,4.28),(1.7,1.87,6.82,3.77),(3.22,2.44,7.58,3.18),(4.06,2.67,7.99,2.91),(4.87,2.84,8.58,2.66),(5.72,2.99,9.26,2.52),(6.4,3.05,9.55,2.38),(9.,3.22,9.94,2.29),(14.,3.25,10.03,2.28),(21,3.25,10.03,2.28),(24.,3.25,9.88,2.28),(28.,3.25,9.09,2.28),(31,3.25,8.87,2.28),(45,3.25,8.87,2.28),(50,3.19,8.87,2.52),(54,2.94,9.04,3.),(58,2.46,9.13,3.92),(62,1.92,9.17,5.11),(66,1.31,9.32,6.02),(68,.83,9.22,6.55),(68.86,.205,8.81,8.36)],
'a343':[(0,.01,4.45,4.43),(.14,.53,4.84,4.11),(.61,1.1,5.26,3.69),(1.81,1.89,5.87,3.08),(2.55,2.2,6.49,2.82),(3.33,2.42,7.06,2.59),(4.9,2.65,7.61,2.32),(7.6,2.79,7.86,2.21),(10,2.82,7.88,2.2),(42,2.82,8.06,2.39),(46,2.78,8.08,2.52),(50,2.49,8.28,3.08),(54,1.95,8.31,4.22),(58,1.25,8.36,5.59),(61,.73,8.31,6.68),(62.73,.21,7.94,7.52)],
'a388':[(0,.01,4.87,4.84),(.16,.72,5.39,4.39),(.77,1.53,6.29,3.94),(1.66,2.,6.93,3.55),(2.85,2.52,7.66,3.22),(4.12,2.97,8.71,2.94),(5.8,3.27,9.66,2.68),(8.1,3.49,10.38,2.46),(11.32,3.57,10.77,2.35),(14.6,3.57,10.83,2.34),(43.,3.57,10.84,2.36),(46,3.54,10.82,2.55),(50,3.31,10.8,3.31),(54,2.85,10.73,4.33),(57,2.48,10.41,5.12),(61,1.92,9.95,6.01),(65,1.26,9.72,6.85),(68,.78,9.55,7.65),(70.31,.21,9.23,8.81)]}
tails={
'b744':[(8.63,52.2,66.37,.86),(9.18,53.16,66.6,.95),(9.33,54.39,66.69,.997),(9.63,55.17,66.82,1.03),(10.02,55.78,66.98,1.05),(11.39,57.4,67.54,1.02),(13,59.28,68.21,.86),(15,61.64,68.99,.66),(17,63.99,69.77,.46),(19.41,66.82,70.67,.24)],
'a343':[(7.75,47.72,59.95,.82),(8.16,49.,60.1,.92),(8.38,49.92,60.19,.96),(8.7,51.32,60.32,.99),(9.05,52.21,60.46,1.),(9.51,53.05,60.64,.96),(10.06,53.84,60.86,.9),(10.7,54.54,61.12,.86),(12,55.78,61.64,.75),(14,57.69,62.44,.56),(16.49,60.07,63.44,.36),(16.72,60.39,63.53,.32),(16.86,60.75,63.59,.29),(16.91,61.03,63.62,.26)],
'a388':[(9.12,51.,65.78,1.12),(10.68,53.19,66.51,1.24),(10.86,54.57,66.59,1.33),(11.1,55.24,66.7,1.35),(11.62,55.96,66.94,1.32),(14,58.26,68.04,1.16),(16,60.19,68.96,.98),(20,64.06,70.8,.71),(23.49,67.43,72.44,.49),(23.82,67.91,72.6,.443),(24.,68.41,72.68,.41),(24.09,69.23,72.73,.38)]}
wings=[
[[2.43,20.13,36.01,3.69,1.63],[5.6,23,36.62,3.93,1.39],[11.68,28.72,38.68,4.47,1.12],[21,37.27,43.82,5.43,.63],[30.74,45.4,49.39,6.13,.29],[31.46,46.42,49.83,6.47,.202],[31.68,47.12,49.96,6.64,.146],[31.79,47.68,50.04,6.96,.122],[32.14,49.28,50.74,7.93,.084],[32.22,49.62,50.86,8.09,.068]],
[[1.83,22.64,33.44,3.49,1.37],[5.31,24.51,33.54,3.99,1.2],[9.37,27.18,34.15,4.5,.92],[11.07,28.27,34.8,4.7,.71],[19.27,33.16,37.83,5.45,.46],[28.65,39.13,41.5,6.36,.2],[29.22,39.64,41.92,6.58,.14],[30.15,42.04,42.67,7.97,.052]],
[[2.36,17.88,40.45,4.29,2.18],[6.23,21.,39.82,4.5,1.9],[9.36,23.97,38.34,4.89,1.52],[14.8,28.48,40.43,5.48,1.24],[25.7,36.57,44.75,6.59,.86],[36.74,44.61,49.63,7.37,.41],[39.29,47.32,50.68,7.51,.21],[39.833,49.19,51.02,7.68,.073]]]
stabilizers=[
[[.52,57.52,66.97,7.37,.94],[3.2,60.13,67.84,7.85,.76],[10.89,67.05,69.89,8.79,.26],[11.085,67.5,69.85,8.83,.14]],
[[.4,55.48,60.7,6.8,.87],[2.1,56.68,61.25,6.96,.62],[9.43,61.61,63.66,7.64,.23],[9.7,61.97,63.65,8.05,.13]],
[[.74,57.98,67.3,7.44,1.17],[3.,59.68,68.23,7.61,1.04],[13.42,67.8,71.83,8.8,.52],[15.185,68.84,72.57,9.02,.22]]]
motors=[[(11.68,23.01,2.84,1.41),(21.,32.16,3.47,1.41)],[(9.37,22.39,2.47,1.22),(19.27,28.96,3.61,1.22)],[(14.8,22.23,3.06,1.96),(25.7,29.94,4.13,1.96)]]

def normal(v):
 return v/np.maximum(1e-8,np.linalg.norm(v,axis=-1,keepdims=True))
def axes(n):
 a=normal(np.asarray(n))
 b=normal(np.cross(a,[1,0,0] if abs(a[0])<.9 else [0,1,0]))
 return b,np.cross(a,b)
def arr(t):return np.asarray(t,dtype=float)
def color(c):return tuple(bytes.fromhex(c.lstrip('#')))+(255,)if isinstance(c,str)else c
def combined(items):
 v,n,uv,uv2,c,f=zip(*items)
 off=np.cumsum([0]+[len(x)for x in v[:-1]])
 return [np.vstack(a) for a in [v,n,uv,uv2,c,[b+k for b,k in zip(f,off)]]]
class Mesh:
 def __init__(self,kind=0):self.geo=defaultdict(list);self.kind=kind
 def surface(self,g,uv=None,tag=0,col='ffffff',out=None,flip=False,material='aero',loop=False):
  g=arr(g)
  h,w,_=g.shape;ix=np.arange(h*w).reshape(h,w)[:-1,:-1].ravel()
  f=(ix[:,None]+[0,w,1,1,w,w+1]).reshape(-1,3)
  # Clockwise winding for Godot
  dx=np.gradient(g,axis=1);dy=np.gradient(g,axis=0)
  if loop:dx[:,0]=dx[:,-1]=(g[:,1]-g[:,-2])*.5
  normal0=normal(np.cross(dx,dy))
  if out is not None:flip=np.sum(normal0*out)<0.
  if flip:f=f[:,::-1];normal0=-normal0
  if uv is None:uv=np.zeros((h,w,2))
  tagv=np.broadcast_to(arr((tag,self.kind)),(h*w,2)).copy()
  C=np.broadcast_to(color(col),(h*w,4)).copy()
  self.geo[material].append([g.reshape(-1,3),normal0.reshape(-1,3),uv.reshape(-1,2),tagv,C,f])
 def quad(self,points,col='ffffff',tag=0,material='aero',tex=None,out=None):
  p=arr(points)[[0,1,3,2]].reshape(2,2,3)
  u=arr(tex)[[0,1,3,2]].reshape(2,2,2) if tex is not None else None
  self.surface(p,u,tag,col,out=out,material=material)
 def box(self,p,s,c,tag=0,frame=np.eye(3),material='aero'):
  fc=arr(frame)*arr(s)[:,None]*.5
  for j in range(3):
   a=fc[j];b=fc[(j+1)%3];d=fc[(j+2)%3]
   for side in (-1,1):
    q=arr(p)+d*side
    self.quad([q-a-b,q+a-b,q+a+b,q-a+b],c,tag,material,out=d*side)
 def tube(self,a,b,r,c,tag=0,n=10,material='aero',cap=True):
  a=arr(a);b=arr(b);X,Y=axes(b-a);t=np.linspace(0,2*pi,n+1)[:,None]
  d=(np.cos(t)*X+np.sin(t)*Y)*r
  self.surface([a+d,b+d],None,tag,c,out=d,loop=True,material=material)
  if cap:
   for o,j in [(a,-1),(b,1)]:self.surface([o+d*.0001,o+d],None,tag,c,out=(b-a)*j,loop=True,material=material)
 def revolve(self,a,b,sections,c,tag,n=40,phase=None,material='aero',flip=False):
  X,Y=axes(b);o=arr(a);b=normal(arr(b))
  t=np.linspace(0.,2*pi,n+1)
  d=np.cos(t[:,None])*X+np.sin(t[:,None])*Y
  v,r=arr(sections).T
  g=o+v[:,None,None]*b+r[:,None,None]*d
  if phase is not None:g+=phase(v[:,None],t[None,:])[:,:,None]*b
  uv=np.stack(np.broadcast_arrays(t[None,:],v[:,None]),2)
  self.surface(g,uv,tag,c,flip=flip,material=material,loop=True)
 def output(self,path0):
  m=[(key,combined(geo)) for key,geo in self.geo.items()if geo]
  number=sum(len(a[-1])for _,a in m)
  for key,a in m:
   for y in a:assert np.isfinite(y).all()
  size=save_to(path0,m,7)
  print(path0.name,number,'triangles',round(size/1.e6,3),'MB')
class Widebody(Mesh):
 def __init__(self,key,lod=0):
  super().__init__(list(types).index(key))
  self.key=key;self.lod=lod
  self.n=[112,44,20][lod]
  self.desc=types[key]
  self.length,self.span,self.h,self.d,self.y,self.H,self.ng,self.mg,self.t,self.ex,self.ez,self.ey,self.er,self.ts,self.doors=self.desc
 def profile(self):
  # Longitudinal stations. Distinct radomes, foreheads and rear pressure shells.
  n=arr(profiles[self.key])
  self.L=n[-1,0]
  self.prof=PchipInterpolator(np.sqrt(n[:,0]),n[:,1:],axis=0)
 def body(self):
  self.profile();N=self.n
  L=self.L
  z=np.unique(np.r_[np.linspace(0,np.sqrt(12.),[72,25,13][self.lod])**2,np.linspace(12,L-21,[24,6,3][self.lod]),np.linspace(L-21,L,[69,27,12][self.lod])])
  a=np.linspace(-pi,pi,N+1)
  width,hi,lo=self.prof(np.sqrt(z)).T
  X=np.sin(a)*width[:,None]
  # Keep the main deck circular. The upper deck tapers across the 747 hump.
  if self.kind==0:
   rise=np.clip((hi-8.87)/1.16,0,1)
   X*=1.-.26*rise[:,None]*np.maximum(0,np.cos(a))**2.5
  if self.kind==2:X*=1.+.086*np.cos(a)**2
  Y=np.cos(a)*((hi-lo)*.5)[:,None]+((hi+lo)*.5)[:,None]
  Z=np.broadcast_to(z[:,None],X.shape)
  g=np.stack([X,Y,Z],axis=-1)
  self.surface(g,np.stack([np.broadcast_to(a,X.shape),Z],axis=-1),1,flip=True,loop=True)
  if self.lod==0:
   visor=Mesh(self.kind)
   # Inset the glazing only where the fuselage is cut away.
   rows=g[z<8.71][:,np.abs(a)<1.52].copy()
   rows[:,:,0]*=.991
   rows[:,:,1]-=.024
   rows[:,:,2]+=.018
   visor.surface(rows,None,14,flip=True)
   visor.output(P/'models'/(self.key+'_glass.hkm'))
  if self.lod<2:
   level=[8.54,5.87,7.09][self.kind]
   rear=[6.31,3.32,3.79][self.kind]
   # Recessed flight deck. Back wall, pedestal, coaming, seats and controls.
   self.box([0,level-.23,rear+1.18],[2.63,1.28,.12],'17283a',15)
   self.box([0,level-.692,rear+.15],[2.33,.088,1.68],'1b2832',15)
   self.box([0,level-.55,rear-.51],[1.78,.27,.27],'141a23',15)
   self.box([0,level-.581,rear],[.317,.264,1.28],'303e46',15)
   for side in (-1,1):
    self.box([.596*side,level-.193,rear+.52],[.521,.843,.158],'425364',15)
    self.box([.596*side,level+.13,rear+.47],[.379,.297,.176],'66737c',15)
    self.box([.45*side,level-.371,rear-.58],[.633,.087,.315],'1f2832',15)
    self.tube([.5*side,level-.585,rear-.22],[.5*side,level-.267,rear-.223],.035,'172027',15)
    self.box([.5*side,level-.265,rear-.225],[.289,.054,.051],'101820',15)
    for ix in range(4):
     self.box([side*(.192+ix*.195),level-.469,rear-.654],[.138,.078,.012],'6aa8ab',15)

  self.revolve([0,(hi[-1]+lo[-1])/2,L],[0,0,1],[(0.,.214),(.112,.208),(.122,.193),(-.088,.19),(-.094,.001)],'30343b',5,20)
  if self.lod<2:
   for x in [-1.,1.]:
    # Pressurised wing root blends smoothly into the lower shell.
    z=np.linspace(self.mg-11.718,self.mg+7.61,N//2)
    a=np.linspace(0.,2*pi,N//2+1)
    t=(z-z[0])/(z[-1]-z[0])
    height=(np.sin(t*pi)**.491)[:,None]
    X=(1.572+height*(1.437*np.cos(a)+.609))*x
    Y=self.y-(2.89 if self.kind==2 else 1.936)+height*(1.224*np.sin(a)-.30)
    Z=np.broadcast_to(z[:,None],X.shape)
    self.surface(np.stack([X,Y,Z],axis=2),None,2,'ced5d8',loop=True,flip=x<0)
   # Dorsal radome and VHF aerials
   for z0,w,d in [(self.length*.679,.176,1.952),(self.length*.182,.121,1.11)]:
    self.ellipsoid([0,self.y+.5*self.H-.029,z0],[d*.328,w,d*.63],'eef1ee',2)
   for z0 in [self.length*.142,self.length*.323,self.length*.705]:
    self.blade([0,self.prof(np.sqrt(z0))[1]-.09,z0],.476,.326,'eceff4')
 def ellipsoid(self,origin,scale,col,tag=2):
  a=np.linspace(-pi,pi,23)
  t=np.linspace(-1.567,1.567,13)[:,None]
  xyz=np.stack(np.broadcast_arrays(np.cos(t)*np.cos(a),np.sin(t),np.cos(t)*np.sin(a)),axis=2)
  self.surface(arr(origin)+xyz*arr(scale),None,tag,col,out=xyz,loop=True)
 def blade(self,p,w,h,col):
  q=arr(p);a,b,c=w*.5,w*.39,w*.81
  for x in [-.031,.031]:
   self.quad(q+arr([[x,0,-a],[x,0,a],[x,h,c],[x,h,b]]),col,2,out=[x,0,0])
 def wing(self,s,tail=False):
  L=self.length
  N=[37,16,8][self.lod]
  # Span, leading and trailing edge, reference height, thickness.

  sections=arr((stabilizers if tail else wings)[self.kind])
  u=np.unique(np.r_[np.linspace(sections[0,0],sections[-1,0],N),sections[:,0],sections[-1,0]-np.linspace(0,2.17,N//3)])
  le,te,y,h=PchipInterpolator(sections[:,0],sections[:,1:],axis=0)(u).T
  theta=np.linspace(-pi,pi,[49,23,13][self.lod])
  a=(1-np.cos(theta))*.5
  thickness=5*(.2969*np.sqrt(a)-.126*a-.3516*a*a+.2843*a**3-.1015*a**4)*np.sign(theta)
  sag=.147*np.sin(pi*a)-.103*(a-.41)
  X=np.broadcast_to(s*u[:,None],(len(u),len(a)))
  Z=le[:,None]+(te-le)[:,None]*a
  Y=y[:,None]+h[:,None]*(thickness+sag)
  if not tail:
   t=u[:,None]/(self.span*.5)
   Y-=.193*(a-.37)*(1.139-1.76*t)*np.clip(9.-9.*t,0.,1.)
   if self.kind in [0,1]:
    # Roll the outboard section of the airfoil into the curved winglet.
    ang=np.arctan(PchipInterpolator(sections[:,0],sections[:,3]).derivative()(u))[:,None]
    X=X-s*h[:,None]*thickness*np.sin(ang)
    Y-=h[:,None]*thickness*(1-np.cos(ang))
  X=np.clip(X,-self.span/2,self.span/2)
  xyz=np.stack([X,Y,Z],axis=2)
  uv=np.stack(np.broadcast_arrays(a[None,:],u[:,None]/sections[-1,0]),axis=2)
  self.surface(xyz,uv,4 if tail else 3,'e1e4e6',flip=s<0)
  self.surface([xyz[-1],xyz[-1]*.0001+xyz[-1].mean(0)*.9999],np.stack([uv[-1]]*2),4 if tail else 3,'cbcdd2',out=[s,0,0])
  if not tail:
   p=xyz[np.argmin(abs(u-(sections[-1,0]-[2.47,3.172,1.28,2.76][self.kind]))),len(a)//2]
   self.ellipsoid(p+[.064*s,.046,-.038],[.177,.089,.123],"22ff7d" if s>0 else "ff160b",8)
   if self.lod<2:
    for offset in np.linspace(6.3,self.span*.5-5.163,5):
     z1,z2,wy,th=PchipInterpolator(sections[:,0],sections[:,1:],axis=0)(offset)
     q=np.array([offset*s,wy-.388*th,z2-.334])
     self.ellipsoid(q,[.279,.271,2.08-.031*offset],'cad2d8',2)
     if self.lod==0:self.tube(q+[0,-.078,-.51],q+[0,.025,1.13],.124,'a2a7ad',5,8)
 def fin(self):
  L=self.length;h=self.h
  # The fin box rises from aft fuselage, including the leading fillet and rudder.
  sections=arr(tails[self.key])
  y=np.unique(np.r_[sections[:,0],np.linspace(sections[0,0],self.h,[34,17,6][self.lod])])
  fore,rear,w=PchipInterpolator(sections[:,0],sections[:,1:],axis=0)(y).T
  a=np.linspace(-pi,pi,[43,21,13][self.lod])
  u=.5-.5*np.cos(a)
  x=.58*np.sin(a)*(1.47-1.31*u)*w[:,None]
  z=fore[:,None]+u*(rear-fore)[:,None]
  g=np.stack(np.broadcast_arrays(x,y[:,None],z),2)
  v=(self.h-y)/(self.h-[8.8,8.15,10.4][self.kind])
  tex=np.stack(np.broadcast_arrays(u,v[:,None]),axis=2)
  self.surface(g,tex,6,flip=True,loop=True)
  self.surface([g[-1],g[-1]*.0001+g[-1].mean(0)*.9999],np.stack([tex[-1]]*2),6,flip=True)
 def engine(self,s):
  origin=arr([s*self.ex,self.ey,self.ez]);r=self.er;bladecount=[38,36,24][self.kind]
  n=[80,34,18][self.lod]
  def cone(stations,col,t,flip=False,phase=None):
   v=arr(stations)*r
   v[:,0]*=[1.15,1.22,1.12][self.kind]
   self.revolve(origin,[0,0,1],v,col,t,n,phase=phase,flip=flip)
  # Rolled inlet, acoustic liner, fan casing, bypass duct, exhaust nozzle, plug.
  cone([(0.149,.826),(.061,.844),(.004,.873),(.002,.909),(.037,.947),(.148,.983),(.269,.998)],'b5b7b9',5)
  fanchel=lambda v,t:np.clip((v/r-1.63)*4.95,0.,1.)*r*(.093+.102*np.cos(18.*t))
  cone([(.269,.998),(.57,1.02),(.974,1.009),(1.286,.993),(1.595,.94),(1.856,.88),(1.994,.853),(2.137,.819)],'e8edef',7,phase=fanchel if self.kind==3 else None)
  cone([(.149,.826),(.451,.818),(.726,.832),(.856,.846)],'34383e',9,True)
  cone([(2.137,.819),(2.121,.783),(1.398,.792),(1.363,.242)],'363637',5,phase=fanchel if self.kind==3 else None)
  cone([(1.634,.641),(2.163,.58),(2.48,.512),(2.873,.434)],'54535a',5)
  cone([(2.869,.434),(2.90,.412),(2.789,.369),(2.591,.355),(2.591,.066)],'1d2023',5)
  cone([(2.5,.238),(2.95,.238),(3.12,.19),(3.32,.088),(3.393,.028)],'817c76',5)
  cone([(.904,.828),(.905,.001)],'10141c',9)
  cone([(.242,.002),(.326,.114),(.535,.163),(.806,.194)],'36393c',10)
  if self.lod<2:
   for j in range(bladecount):
    ang=j*2*pi/bladecount
    a=np.linspace(.15,.831,10 if not self.lod else 4)[:,None]
    f=np.linspace(-1,1,4 if not self.lod else 2)[None,:]
    d=ang+.087+(.831-a)**2*.33-a*.32+f*.126
    x=a*np.cos(d);y=a*np.sin(d);z=.627+.119*f-.211*(a-.444)+.072*f*f
    pts=origin+np.stack([x,y,z],axis=2)*r
    self.surface(pts,None,11,'515760',out=[0,0,-1])

  z1,z2,wy,th=PchipInterpolator(arr(wings[self.kind])[:,0],arr(wings[self.kind])[:,1:],axis=0)(self.ex)
  # Closed strut with a swept leading edge spanning the inlet and spar.
  a=np.linspace(-pi,pi,21 if self.lod==0 else 11)
  over=max(self.ey+r*.92,wy+.04)
  p=arr([[self.ey+.52*r,self.ez+.36*r,z1+.28,.23],[self.ey+.89*r,self.ez+.61*r,z1+1.4,.264],[over,self.ez+1.82*r,z1+1.57,.18],[over+.09,z1-.37,z1+1.33,.055]])
  y,f,b,w=p.T
  g=np.stack(np.broadcast_arrays(s*self.ex+np.sin(a)*w[:,None],y[:,None],f[:,None]+(.5-.5*np.cos(a))*(b-f)[:,None]),2)
  self.surface(g,None,2,'bdc4c8',loop=True,flip=True)
 def gear(self):
  feet=[(0,0,self.ng,.52,1)]
  if self.kind==1:feet.append((1,0,33.04,.627,1))
  for sign in [-1,1]:
   feet.append((1,sign*self.t,self.mg,.657 if self.kind!=1 else .637,2))
   if self.kind==0:feet.append((1,1.92*sign,33.35,.657,2))
   if self.kind==2:feet.append((1,2.63*sign,36.85,.7,3))
  for group,x,z,r,axles in feet:
   steel='979ba3'
   yhigh=self.y-self.H*.39 if not group else self.y-1.22
   radius=.182 if group else .139
   self.tube([x,r,z],[x,yhigh,z],radius,'bbc6ce',12,12)
   side=np.sign(x)
   self.tube([x,r+.32,z],[x,r+1.031,z],radius*1.16,'767f84',12,10)
   if group:
    self.tube([x,r+1.05,z+.19],[x*.639,yhigh-.046,z-.751],.115,steel,12,8)
    self.tube([x,r+1.426,z-.193],[x*.975,yhigh,z-2.017],.14,'a3abb0',12,8)
    self.box([x+side*.334,yhigh-.581,z],[.068,1.673,1.238],'c1c6c3',12)
   else:
    self.tube([0,r+.489,z],[0,yhigh,z+1.33],.084,steel,12,7)
    self.box([.0,yhigh-.306,z-.291],[.83,.673,.07],'eeedeb',12)
   if axles>1:self.tube([x,r,z-.82*(axles-1)],[x,r,z+.82*(axles-1)],.224,'4c4f53',12)
   for a in range(axles):
    q=z+(a-.5*(axles-1))*1.568
    delta=r*.727 if group else r*.58
    self.tube([x-delta,r,q],[x+delta,r,q],.144,steel,12,8)
    for k in (-1,1):
     center=[x+delta*k,r,q]
     n=[32,16,10][self.lod]
     ring=[(-.316,.372),(-.315,.737),(-.267,.93),(-.192,1),(.192,1),(.267,.93),(.315,.737),(.316,.41)]
     self.revolve(center,[k,0.,0.],arr(ring)*r,'212328',13,n)
     self.revolve(center,[k,0.,0.],arr([(.313,.427),(.332,.371),(.311,.31),(.274,.276),(.312,.144),(.346,.094),(.349,.001)])*r,'878887',12,n)
     if self.lod==0:
      for ang in np.arange(0.,pi*2.,pi/5.):
       ct=arr(center)+arr([k*.322,.236*cos(ang),.236*sin(ang)])*r
       self.tube(ct,ct+[.032*k,0,0],.021,'20252a',12,6,cap=True)

 def fence(self,s):
  # A380 AC p.34. Sections in metres from ground, leading and trailing
  # stations. The two swept lobes share one solid root with the wing.
  rows=arr([[6.61,50.78,51.15,.013],[6.89,50.53,51.14,.019],
   [7.19,50.14,51.12,.025],[7.42,49.74,51.10,.034],
   [7.61,49.14,51.08,.042],[7.69,49.10,51.08,.042],
   [7.96,49.66,51.10,.036],[8.07,49.91,51.19,.032],
   [8.64,51.10,51.76,.021],[8.91,51.64,52.01,.012]])
  y,le,te,w=rows.T
  t=np.linspace(-pi,pi,[25,17,11][self.lod])
  a=(1.-np.cos(t))*.5
  x=s*(39.833+w[:,None]*np.sin(t))
  z=le[:,None]+(te-le)[:,None]*a
  g=np.stack([x,np.broadcast_to(y[:,None],z.shape),z],axis=2)
  uv=np.stack([np.broadcast_to(a,x.shape),np.ones_like(x)],axis=2)
  self.surface(g,uv,3,flip=s>0,loop=True)
  for i,d in [(0,-1),(-1,1)]:
   self.surface([g[i],g[i]*.001+g[i].mean(0)*.999],np.stack([uv[i]]*2),3,out=[0,d,0])
 def build(self):
  self.body();self.fin()
  for s in [-1,1]:
   self.wing(s);self.wing(s,True)
   if self.kind==2:self.fence(s)
   for self.ex,self.ez,self.ey,self.er in motors[self.kind]:self.engine(s)
  self.gear()
  self.output(P/'models'/(self.key+'_'+str(self.lod)+'.hkm'))
if __name__=='__main__':
 for key in types:
  for lod in range(3):Widebody(key,lod).build()
