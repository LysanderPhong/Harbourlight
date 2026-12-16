shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
 vec3 color=pow(max(vec3(.002),COLOR.rgb),vec3(2.2));
 float edge=pow(1.-abs(dot(normalize(NORMAL),normalize(VIEW))),3.);
 float dye=dot(color,vec3(.7,.6,.2));
 float thread=clamp(1.-fwidth(UV.y)*61.,0.,1.);
 float rib=.94+.06*thread*cos(567.*UV.y+3.*sin(343.*UV.x));
 float flower=cos(116.*p.x+sin(51.*p.y)*2.)*cos(97.*p.y+sin(51.*p.z));
 float brocade=smoothstep(.35,.53,flower)*max(0.,1.-dye*2.)*(1.-smoothstep(.016,.047,fwidth(p.y)));
 ALBEDO=color*rib*(1.+.56*brocade)+.014;
 ROUGHNESS=.41+.04*flower;
 METALLIC=.093+.34*dye;
 RIM=.27;
 RIM_TINT=.84;
 EMISSION=color*(.117+.41*edge)+vec3(.032,.024,.015)*brocade;
}
