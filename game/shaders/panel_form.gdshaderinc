// Local-space deformation keeps bezels, sidelights, trim and enamel together.
// Slots zero through three hold the existing paint, plate and lamp settings.
instance uniform vec4 impression_a : instance_index(4)=vec4(0.);
instance uniform vec4 strike_a : instance_index(5)=vec4(0.);
instance uniform vec4 impression_b : instance_index(6)=vec4(0.);
instance uniform vec4 strike_b : instance_index(7)=vec4(0.);

void press_sheet(vec4 pad,vec4 stroke,vec3 original,inout vec3 point,inout vec3 normal){
 if(pad.w<.02 || stroke.w<=.0)return;
 vec3 q=original-pad.xyz;
 vec3 scale=vec3(1.,1.29,1.);
 vec3 dv=q*scale;
 float inv=1./(pad.w*pad.w);
 float r=dot(dv,dv)*inv;
 if(r>1.)return;
 vec3 tangent=vec3(stroke.z,0.,-stroke.x);
 float fall=1.-r;
 float f2=fall*fall;
 float u=dot(q,tangent);
 float wave=sin(u*16.3+q.y*21.16);
 float arc=cos(u*16.3+q.y*21.16);
 float crease=sin(q.y*29.-u*4.18);
 float pleat=cos(q.y*29.-u*4.18);
 float shape=.915+.074*wave+.043*crease;
 // Inverse transpose of a rank-one deformation gradient. A bent panel
 // must slide its reflection even when no paint has been rubbed away.
 vec3 g=-4.*fall*(dv*scale)*inv*shape;
 g+=f2*(.074*arc*(tangent*16.3+vec3(.0,21.16,.0))+
          .043*pleat*(vec3(.0,29.,.0)-tangent*4.18));
 vec3 inward=stroke.xyz*stroke.w;
 normal=normalize(normal-g*(dot(inward,normal)/max(.47,1.+dot(g,inward))));
 point+=inward*(f2*shape);
 point.y+=stroke.w*fall*r*(.296+wave*.129);
}

instance uniform vec4 profile_id : instance_index(8)=vec4(1.,.0,.0,.0);
void form_panels(inout vec3 point,inout vec3 normal){
 if(profile_id.x>.01 && profile_id.x!=1.){
  float b=smoothstep(.823,1.436,point.y);
  point.y=.81+(point.y-.81)*mix(1.,profile_id.x,b);
  point.z+=b*(profile_id.y-profile_id.w*max(.0,point.z-.34));
  point.x*=1.-b*profile_id.z;
 }
 vec3 original=point;
 if(impression_a.w>.02)press_sheet(impression_a,strike_a,original,point,normal);
 if(impression_b.w>.02)press_sheet(impression_b,strike_b,original,point,normal);
}

