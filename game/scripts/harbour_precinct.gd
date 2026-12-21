extends "res://scripts/suburb_partner/street.gd"

func path(a,c,w=3.8,color="c4bda9",accent="b58849"):
 if origin.x> -23000.:
  super.path(a,c,w,color,accent)
  return
 var mid=(a+c)*.5
 at(mid.x,mid.y,(c-a).angle_to(Vector2.DOWN))
 var length=a.distance_to(c)
 strip(0,0,w,length,"dddcd6",.009,"tile")
 for edge in [-1.,1.]:
  strip(edge*(w*.5-.15),0,.21,length,"706f6a",.014,"stone")
  strip(edge*(w*.5-.29),0,.035,length,"b9ad95",.017,"metal")
 for j in int(length/1.6):
  strip(0,-length*.5+j*1.6+.08,w-.61,.016,"766f68",.019)

func garden(x,z,yaw,type="plane0",size=.86):
 if origin.x> -23000.:
  super.garden(x,z,yaw,type,size)
  return
 at(x,z,yaw)
 box(0,.07,0,3.24,.7,1.74,"a9a398",true,"stone")
 box(0,.425,0,3.28,.067,1.78,"756f64",false,"metal")
 box(0,.47,0,3.08,.055,1.59,"493c30")
 for s in [-1.,1.]:
  for n in 3:box(0,.49,s*(.67+.085*n),3.36,.093,.075,"c39764",false,"wood")
  box(0,.36,s*.88,3.06,.018,.018,"f8d89d",false,"lit")
 if type!="":
  prop(type,0,.35,0,size,x)
  block(Transform3D(frame.basis,frame.origin+UP*1.85),Vector3(.32,3.2,.32))
 for n in 7:
  var u=(n-3)*.405
  prop("shrub",u,.45,.27*sin(x+n*2.3),.49+.126*cos(n*5.+z),n*1.78)
 strip(0,0,3.39,1.95,"58524a",.011,"contact")

func retail(x,z,angle,width,count,main,variant):
 var step=width/count
 at(x,z,angle)
 var start=frame
 for j in count:
  var offset=-width*.5+(j+.5)*step
  frame=start.translated_local(Vector3(offset,0,0))
  frame.origin.y=ground(frame.origin)
  var id=(j+variant)%4
  var open=main and absf(offset)<8.4
  var tone=["584c40","363d40","564739","414749"][id]
  if not open:
   box(0,4.99,.73,step,.54,.48,tone,false,"metal")
   box(0,5.26,.91,step,.04,.08,"ffe4b4",false,"lit")
   for side in [-1.,1.]:
    box(side*(step*.5-.12),2.3,.68,.23,5.7,.63,"b5aa98",false,"stone")
  box(0,6.04,.23,step,1.44,.36,"353d40",false,"metal")
  for rib in 8:box(0,5.44+rib*.17,.474,step,.066,.16,"a09d91",false,"metal")
  box(0,6.89,1.64,step,.22,3.54,"79695b",false,"metal")
  box(0,6.76,1.65,step,.093,3.35,"eed9b6",false,"stone")
  box(0,6.71,3.26,step,.046,.07,"ffe3ae",false,"lit")
  for k in 5:
   var u=(k-2)*step*.2
   box(u,6.68,1.69,.07,.11,3.41,tone,false,"metal")
   box(u,11.95,.26,.091,10.02,.49,"b1a89c",false,"metal")
  for k in 2:
   bar(Vector3((k-.5)*step,8.7,.34),Vector3((k-.5)*step,7.,3.27),.042,"827769")
  for level in [7.15,11.98,16.8]:
   box(0,level,.27,step,.18,.43,"c3b8a8",false,"metal")
 frame=start
 if main:
  box(0,9.,.58,19.7,3.26,.46,"27363a",false,"metal")
  words(0,9.34,.846,"C I T Y G A T E",1.29,"fff3d4",0.,190)
  words(0,8.12,.846,"東  薈  城     /     O U T L E T S",.57,"f2c88b",0.,190)
  for s in [-1.,1.]:box(0,9.+s*1.55,.848,19.5,.04,.042,"ffd38c",false,"lit")

func beds():
 # Retain the existing palm trunks and ground contacts, cover the proxy hedges.
 for row in city.zones.get("-131,3",{}).get("palm",[]):
  var x=row[0]-origin.x
  var z=row[1]-origin.y
  if absf(x)>85. or absf(z)>89.:continue
  at(x,z,.23 if x< -24. else 1.52)
  for k in 9:
   var u=(k-4)*.302
   var v=.33*cos(2.78*k+x)
   prop("shrub",u,.27,v,.71+.121*cos(k+x),k*2.7)
  for k in 6:
   prop("shrub",(k-2.5)*.41,.35,.42*sin(2.8*k+z),.63,k*.92)

func canopy(x,z,yaw,n,accent,h=3.45):
 if origin.x> -23000.:
  super.canopy(x,z,yaw,n,accent,h)
  return
 shelter(x,z,yaw,n*4.+.52)

func shelter(x,z,heading,length):
 at(x,z,heading)
 box(0,3.69,.0,length,.22,3.95,"4c5251",false,"metal")
 box(0,3.52,.0,length,.12,3.79,"a07b5b",false,"wood")
 for j in 13:
  box(0,3.4,(j-6)*.28,length,.111,.067,"b99469",false,"wood",0.,115)
 for s in [-1.,1.]:
  box(0,3.51,s*1.94,length,.36,.095,"d5d1c6",false,"metal")
  box(0,3.35,s*1.76,length,.046,.05,"ffdfac",false,"lit")
 for i in 5:
  var u=(i-2)*(length-.48)*.25
  bar(Vector3(u,2.36,-1.46),Vector3(u,3.48,1.64),.05,"afb2b2")
  box(u,3.37,0,.12,.17,3.8,"524e47",false,"metal")
  box(u,1.68,-1.46,.19,3.46,.19,"565d60",true,"metal")
  box(u,.37,-1.46,.29,.76,.29,"babab6",false,"stone")

func finish():
 if origin.x< -23000.:
  beds()
  retail(17.41,70.94,-2.354415,48.18,6,true,0)
  retail(48.15,30.75,-2.4055936,51.21,6,false,1)
  retail(-58.5,-4.51,.638696,62.86,8,true,3)
 super.finish()
