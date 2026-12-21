extends RefCounted
static func make(parent:Node3D,centre:Vector3,room_no:int)->Node3D:
 var root := Node3D.new()
 root.name = "DiningSign_%d" % room_no
 parent.add_child(root)
 root.position = centre
 var gold := StandardMaterial3D.new()
 gold.albedo_color = Color("E2C38D")
 gold.metallic = 0.72
 gold.roughness = 0.26
 var green := StandardMaterial3D.new()
 green.albedo_color = Color("093B30")
 green.roughness = 0.38
 _box(root,Vector3(0.190,0.008,0.058),Vector3(0,0.004,0),gold)
 _box(root,Vector3(0.182,0.004,0.048),Vector3(0,0.010,0),gold)
 _box(root,Vector3(0.178,0.108,0.008),Vector3(0,0.066,0),gold)
 _box(root,Vector3(0.174,0.104,0.002),Vector3(0,0.066,0.005),green)
 _box(root,Vector3(0.166,0.096,0.001),Vector3(0,0.066,0.0065),gold)
 _box(root,Vector3(0.164,0.094,0.001),Vector3(0,0.066,0.0075),green)
 _box(root,Vector3(0.100,0.0008,0.0006),Vector3(0,0.054,0.0083),gold)
 _text(root,str(room_no),0.082,0.00062)
 _text(root,"IN-ROOM DINING",0.036,0.00025)
 return root
static func _box(root:Node3D,size:Vector3,pos:Vector3,mat:Material)->void:
 var mesh := BoxMesh.new()
 mesh.size = size
 mesh.material = mat
 var part := MeshInstance3D.new()
 part.mesh = mesh
 part.layers = 2
 part.position = pos
 root.add_child(part)
static func _text(root:Node3D,s:String,y:float,px:float)->void:
 var label := Label3D.new()
 label.text = s
 label.font_size = 64
 label.pixel_size = px
 label.outline_size = 0
 label.modulate = Color("FFE4AE")
 label.position = Vector3(0,y,0.009)
 label.layers = 2
 root.add_child(label)
