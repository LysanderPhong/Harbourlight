extends RefCounted
# Common speed source for the tachometer and cabin engine pitch. The
# physics controller still owns the vehicle velocity and contact force.
const COUPE=[9.46,15.87,23.51,32.72,42.83,55.95]
const SALOON=[8.49,14.13,21.66,29.93,38.19,48.4]
const COMMERCIAL=[6.81,11.45,16.47,23.37,32.08]
const DECKER=[4.5,8.1,12.32,16.74,23.02]
var idle=.104
var peak=.814
var table=SALOON
var gear=0
var pitch=.798
var speed=.0
var tach=.104
var lockout=.0
var kind=0
var changes=0
var target=.104

func start(slot:int):
 kind=slot
 gear=0
 changes=0
 speed=.0
 idle=[.095,.119,.099,.118,.091,.104,.097,.085,.04][slot]
 peak=[.76,.906,.791,.912,.775,.562,.821,.377,.612][slot]
 table=COUPE if slot in [1,3] else COMMERCIAL if slot==5 else DECKER if slot>=7 else SALOON
 pitch=.733 if slot in [5,7,8] else .792
 lockout=.0
 target=idle
 tach=idle

func step(dt:float,mps:float,input:float,brake:bool):
 var v=absf(mps)
 var gas=0. if brake else absf(input)
 speed=lerpf(speed,v*3.6,1.-exp(-dt*19.3))
 lockout=maxf(.0,lockout-dt)
 if kind==8:
  # Light rail has continuous traction without the car's shift events.
  target=idle+peak*minf(1.,v/18.)
 else:
  var was=gear
  if mps<=.25:gear=0
  elif lockout<=.0:
   if gear+1<table.size() and v>=table[gear]*(.737+.263*gas):gear+=1
   elif gear>0 and v<table[gear-1]*(.452+.194*gas):gear-=1
  if gear!=was:
   changes+=1
   lockout=.344 if gear>was else .239
  var work=clampf(v/table[gear],.0,1.017)
  var coupled=lerpf(idle*.79,peak,work)
  var launch=gas*(.127 if kind<7 else .064)*maxf(.0,1.-work*1.413)
  target=maxf(idle+launch,coupled)
 tach=lerpf(tach,target,1.-exp(-dt*(13.04 if tach<target else 8.44)))
 var normal=(tach-idle)/maxf(.2,peak-idle)
 pitch=clampf((.735 if kind>=7 else .795)+normal*(1.343 if kind>=7 else 1.984),.635,3.2)

