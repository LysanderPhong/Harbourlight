extends "res://scripts/threshold.gd"
# Four independent off-axis views. Only the manager toggles outdoor visibility:
# an off-camera pane must never hide a different side's active scene.
var axis=Basis()
func engage(_on:bool):pass
func mount(e,mat,edge:float,h:float,turn:float):
 build(e,1,mat,[h,-1])
 if not running:return
 axis=Basis(Vector3.UP,turn)
 room_axis=Basis(Vector3.UP,PI-turn)
 var row=e.building_data
 var site=e.city.fronts[e.suites.tag]
 front_axis=Basis(Vector3.UP,site[3]+PI+turn)
 var pivot=Vector3(row[0],centre.y,row[1])
 var reach=0.
 for k in range(0,row[6].size()-1 if row.size()>6 else 0,2):
  var corner=Vector3(row[6][k],centre.y,row[6][k+1])
  reach=maxf(reach,(corner-pivot).dot(front_axis.z))
 if reach<2. or reach>130.:reach=edge
 lateral_scale=clampf(reach/edge,.53,1.06)
 centre=pivot+front_axis.z*(reach+1.52)
 elevated=true
 waterside=false
func draw_if_visible(force:bool):
 if not running:return false
 var p=axis.inverse()*(g.cam.global_position-explore.ORIGIN)
 var facing=axis.inverse()*(-g.cam.global_basis.z)
 if facing.z>.67 or (absf(facing.z)<.27 and (p.x*facing.x>boundary-.34)):return false
 if p.z>1. and absf(p.x)<boundary*.37 and absf(facing.z)<.54:return false
 update(force)
 return true
