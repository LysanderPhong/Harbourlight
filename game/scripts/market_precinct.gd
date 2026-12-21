extends "res://scripts/suburb_partner/yul.gd"

# The active storefronts, signage and door leaves come from Architecture.
func shop(b,i):
 var tone=[JADE,RED,"71392a","21475b"][i%4]
 for side in [-1,1]:
  b.box(side*2.81,2.25,1.23,.14,4.8,.35,"c9b69a",false,"stone")
  b.post(side*2.69,3.3,3.53,.05)
 for j in 14:
  var x=(j-6.5)*.407
  var cloth=tone if j%2 else CREAM
  b.box(x,3.48,2.54,.408,.119,2.49,cloth)
  b.box(x,3.36,3.76,.408,.27,.115,cloth)
 b.box(0,3.35,2.41,3.98,.05,.08,"ffdfac",false,"lit")
 b.box(0,4.89,.88,5.74,.23,1.76,"a8a093",false,"stone")
 b.box(-1.5,5.46,.57,1.32,.78,.89,"e0d8be")
 for j in 9:b.box(-1.5,5.19+j*.067,1.026,1.14,.035,.055,INK,false,"metal",0,63)
 if i%2==0:b.light(0,2.8,2.75,4.1,1.5)
