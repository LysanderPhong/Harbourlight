// Flex minor twigs against the surveyed surface after a trunk breaks.
// World-space offsets avoid driving a large canopy through a hillside.
instance uniform vec4 fallen : instance_index(0)=vec4(0.);
vec3 branch_fold(vec3 vertex,mat4 model){
 if(fallen.y<.5)return vertex;
 vec3 p=(model*vec4(vertex,1.)).xyz;
 float distance_to_grade=dot(fallen.xyz,p)+fallen.w;
 vec3 local_up=vec3(model[0].y,model[1].y,model[2].y);
 vec3 stretch=vec3(dot(model[0].xyz,model[0].xyz),dot(model[1].xyz,model[1].xyz),dot(model[2].xyz,model[2].xyz));
 local_up/=max(stretch,vec3(.01));
 float give=distance_to_grade<.0?-distance_to_grade+.021+.063*(1.-exp(distance_to_grade)):.021*exp(-5.*distance_to_grade);
 return vertex+local_up*give;
}
