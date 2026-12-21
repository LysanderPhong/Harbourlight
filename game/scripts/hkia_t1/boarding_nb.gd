extends RefCounted
# A20N/A21N share the same L1 cross section. The aircraft datum is x=5.16;
# port lining begins at x=3.305. Both equipment states use the same endpoints.
const HALF=1.20
const END=3.36
const CAP="dae1df"
const STEEL="586774"
const BOOT="343d43"
const STRIPE="f7c34c"
const INK="173554"

static func closed(st,node,tf,drop):
 var pitch=-atan(drop/15.5)
 var len0=15.5/cos(pitch)
 for y in [-.12,2.43]:
  st.skin_piece(node,Vector3(0,drop*.5+y,7.75),Vector3(2.65,.2,len0+.1),CAP,pitch)
 for s in [-1.,1.]:
  st.skin_piece(node,Vector3(s*HALF,drop*.5+1.16,7.75),Vector3(.105,2.35,len0),"446375",pitch)
  for i in 6:
   st.skin_piece(node,Vector3(s*1.26,drop*i/5.+1.17,3.1*i),Vector3(.13,2.51,.12),CAP)
 var elbow=Vector3(0,drop,17.)
 st.skin_piece(node,elbow+Vector3(0,1.16,-.07),Vector3(2.66,2.71,3.06),CAP)
 st.skin_piece(node,elbow+Vector3(2.31,1.,0),Vector3(END-1.26,2.28,1.69),BOOT)
 for i in 6:
  st.skin_piece(node,elbow+Vector3(1.46+.34*i,1.,0),Vector3(.064,2.37,1.78),STEEL)
 for z in [3.,12.]:
  var h=tf.origin.y+14.262+drop*z/15.5-.2
  st.skin_piece(node,Vector3(0,drop*z/15.5-.2-h*.5,z),Vector3(.46,h,.46),STEEL)

static func bridge(c):
 var d=c.drop
 var tilt=Basis(Vector3.RIGHT,-atan(d/15.5))
 c.runner(0,-.117,2.65,.234*tilt.y.y,STEEL,c.WARNING)
 c.runner(0,-.276,2.6,.119,BOOT,c.METAL)
 c.runner(0,2.43,2.65,.2,CAP,c.PANEL)
 for s in [-1.,1.]:
  c.hull(c.run_at(s*HALF,1.16,7.75),Vector3(.12,3.+absf(d),15.55))
  c.runner(s*HALF,.21,.15,.72,CAP,c.PANEL)
  c.runner(s*HALF,1.41,.072,1.78,"85acb8",c.GLASS)
  c.runner(s*HALF,2.27,.19,.22,CAP,c.PANEL)
  c.runner(s*HALF,.57,.18,.084,STEEL,c.METAL)
  c.runner(s*1.108,.097,.071,.19,BOOT,c.PANEL)
  c.runner(s*1.058,.115,.022,.036,"ffd899",c.BASIC,1.1)
  c.runner(s*.924,.007,.039,.009,STRIPE,c.BASIC,.45)
  c.runner(s*.73,2.304,.18,.063,STEEL,c.PANEL)
  c.runner(s*.73,2.267,.10,.019,"fff3db",c.BASIC,1.32)
  c.rod(c.run_at(s*1.014,.96,0),c.run_at(s*1.014,.96,15.5),.035,STEEL)
  for i in 10:
   var a=.52 if i%2==0 else 2.17
   c.beam(c.run_at(s*1.265,a,i*1.55),c.run_at(s*1.265,2.69-a,(i+1)*1.55),.087,.092,CAP,c.METAL)
  for j in 3:
   var x=s*(.79+.115*j)
   c.rod(c.run_at(x,-.379,0),c.run_at(x,-.379,15.43),.043,BOOT if j!=1 else STEEL)
  for i in 11:
   var z=i*1.55
   c.box(c.run_at(s*HALF,1.17,z),Vector3(.16,2.54,.19 if i%5==0 else .082),CAP,c.METAL)
   c.box(c.run_at(s*1.09,.96,z),Vector3(.17,.044,.046),STEEL,c.METAL)
   if i%5==0:c.box(c.run_at(s*1.287,1.14,z),Vector3(.074,2.58,.22),INK,c.PANEL)
 for z in [0.,3.875,7.75,11.625,15.5]:
  c.part(0,c.run_at(0,.005,z),Vector3(2.21,.012,.144),tilt,STEEL,c.METAL,0.)
  for k in [-1.,0.,1.]:
   c.part(0,c.run_at(0,.013,z+k*.045),Vector3(2.18,.007,.014),tilt,BOOT,c.PANEL,0.)
  c.part(0,c.run_at(0,2.317,z),Vector3(2.3,.035,.093),tilt,STEEL,c.PANEL,0.)
 for z in [3.,12.]:
  var h=c.transform.origin.y+14.262+d*z/15.5-.32
  var base=c.run_at(0,-.32-h,z)
  if z<4.:
   c.post(base+Vector3.UP*h*.5,.37,h,STEEL,c.METAL)
   c.post(base+Vector3.UP*.17,.61,.34,BOOT,c.METAL)
   c.post(base+Vector3.UP*(h-.38),.49,.43,CAP,c.PANEL)
  else:
   c.box(base+Vector3.UP*.71,Vector3(2.27,.41,.97),INK,c.METAL)
   for side in [-1.,1.]:
    var leg=base+Vector3.RIGHT*side*.85
    c.post(leg+Vector3.UP*(.49*h),.152,h*.96,STEEL,c.METAL)
    c.post(leg+Vector3.UP*(.36*h+.39),.224,h*.72-.68,CAP,c.METAL)
    for y in [.77,h*.69,h*.72]:
     c.post(leg+Vector3.UP*y,.244,.083,BOOT,c.METAL)
    for off in [-.54,.54]:
     var axle=leg+Vector3(0,.396,off)
     c.rod(axle-Vector3.RIGHT*.17,axle+Vector3.RIGHT*.17,.396,"202328",c.PANEL)
     c.rod(axle-Vector3.RIGHT*.19,axle+Vector3.RIGHT*.19,.181,STEEL)
    c.box(leg+Vector3(side*.284,.74,0),Vector3(.052,.208,.88),STRIPE,c.PANEL)
    c.beam(leg+Vector3.UP*(h-.75),base+Vector3(0,h,0),.132,.136,CAP,c.METAL)
   for k in 5:
    var q=c.run_at(-.65+k*.119,-.34,z-.9)
    c.rod(q,q+Vector3(0,-.91,.48),.044,BOOT)
    c.rod(q+Vector3(0,-.91,.48),q+Vector3(0,0,1.02),.044,BOOT)
  c.part(0,c.run_at(0,-.34,z),Vector3(2.42,.143,.76),tilt,STEEL,c.METAL,0.)
  c.lamp(c.run_at(0,2.17,z),"fff0d6",1.,5.)
 var t=Vector3(0,d,17.)
 c.box(t+Vector3(0,-.135,-.07),Vector3(2.66,.27,3.06),STEEL,c.WARNING)
 c.box(t+Vector3(0,2.43,-.07),Vector3(2.66,.20,3.06),CAP,c.PANEL)
 c.block(t+Vector3(-1.20,1.15,-.08),Vector3(.16,2.56,3.05),CAP,c.PANEL)
 c.block(t+Vector3(0,1.15,1.32),Vector3(2.61,2.56,.16),CAP,c.PANEL)
 c.post(t+Vector3(0,2.58,-.03),1.39,.14,STEEL,c.METAL)
 c.post(t+Vector3(0,2.695,-.03),1.32,.115,CAP,c.PANEL)
 c.box(t+Vector3(-.12,2.915,0),Vector3(1.24,.362,.864),CAP,c.PANEL)
 for k in 8:c.box(t+Vector3(-.22,3.102,.073*k-.26),Vector3(.836,.025,.044),STEEL,c.METAL)
 for i in 15:
  c.box(t+Vector3(-1.316,1.197,-1.38+.19*i),Vector3(.122,2.472,.061),STEEL,c.METAL)
  c.box(t+Vector3(-.2,1.176,1.42)+Vector3(.178*i-1.,0,0),Vector3(.043,2.48,.073),STEEL,c.METAL)
 c.box(t+Vector3(-.15,1.43,1.54),Vector3(1.932,.91,.125),INK,c.PANEL)
 c.panel(t+Vector3(-.15,1.43,1.62),1.904,c.flight[4],c.flight[1],0.,STRIPE,.66,INK)
 c.post(t+Vector3(-1.01,2.805,.86),.097,.258,STRIPE,c.BASIC,1.52)
 c.panel(t+Vector3(0,1.47,1.18),2.03,"←  "+c.flight[1]+"   "+c.flight[2],"L1   /   "+c.flight[3],PI,STRIPE,.57,INK)
 c.strip(t+Vector3(0,2.30,0),Vector3(1.87,.054,.135),"fff1ce",1.4)
 c.lamp(t+Vector3(0,2.14,0),"fff0db",1.1,3.5)
 c.box(t+Vector3(2.27,-.123,0),Vector3(2.18,.245,1.72),STEEL,c.WARNING)
 c.box(t+Vector3(2.27,2.138,0),Vector3(2.18,.195,1.75),BOOT,c.FABRIC)
 for s in [-1.,1.]:
  c.block(t+Vector3(1.199,1.166,s*1.108),Vector3(.164,2.56,.782),CAP,c.PANEL)
  c.block(t+Vector3(2.27,1.014,s*.798),Vector3(2.18,2.23,.156),BOOT,c.FABRIC)
  for j in 21:
   c.box(t+Vector3(1.265+j*.10,1.032,s*.896),Vector3(.052,2.258,.088),BOOT,c.FABRIC)
   c.box(t+Vector3(1.265+j*.10,1.04,s*.712),Vector3(.044,2.074,.059),"59616a" if j%2 else "48535c",c.FABRIC)
  c.strip(t+Vector3(2.25,.114,s*.666),Vector3(2.12,.027,.038),"ffda7b",.94)
 for x in [1.38,3.24]:
  c.box(t+Vector3(x,.008,0),Vector3(.241,.017,1.372),"a9acaa",c.METAL)
  for i in 5:c.box(t+Vector3(x+.045*(i-2),.018,0),Vector3(.018,.004,1.33),STRIPE if i%4==0 else BOOT)
  c.strip(t+Vector3(x,2.019,0),Vector3(.09,.035,1.25),"fff1da",1.32)
 sill(c)

static func sill(c):
 c.box(c.origin+Vector3(-1.78,-.086,0),Vector3(.49,.164,1.482),STEEL,c.METAL)
 c.box(c.origin+Vector3(-1.73,.009,0),Vector3(.12,.014,1.39),"b1b3af",c.METAL)
 for s in [-1.,1.]:
  c.box(c.origin+Vector3(-1.73+s*.035,.018,0),Vector3(.011,.006,1.37),BOOT,c.PANEL)
