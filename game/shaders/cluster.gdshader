shader_type spatial;
render_mode cull_disabled;
uniform sampler2D sheet : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float night=0.;
uniform float kph=0.;
float lcd(vec2 uv,int number,float px){
 const int draw[10]=int[10](63,6,91,79,102,109,125,7,127,111);
 int bits=draw[clamp(number,0,9)];
 bool top=uv.y<0.;
 bool left=uv.x<0.;
 int x=left?(top?32:16):(top?2:4);
 int y=abs(uv.y)<.46?64:(top?1:8);
 float dx=length(vec2(abs(uv.x)-.491,max(.0,abs(abs(uv.y)-.46)-.307)));
 float dy=length(vec2(max(abs(uv.x)-.342,.0),abs(uv.y)-float(y!=64)*.92));
 float d=min((bits&x)!=0?dx:1.,(bits&y)!=0?dy:1.);
 return 1.-smoothstep(.089-px,.102+px,d);
}
void fragment(){
 float face=step(.5,UV2.x);
 vec2 loc=UV;
 vec3 ink=texture(sheet,vec2(.5*(face+loc.x),loc.y)).rgb;
 vec2 read=(loc-vec2(.5,.8275))*vec2(22.,26.);
 float px=min(.83,max(fwidth(read.x),fwidth(read.y))*.62);
 if(face<.5 && abs(read.x)<3. && abs(read.y)<1.39){
  int k=int(round(min(kph,999.)));
  float j=k>99?-1.54:(k>9?-.77:0.);
  float lit=.0;
  if(k>99){
   lit=lcd(read-vec2(j,0.),k/100,px);
   j+=1.54;
  }
  if(k>9){
   lit=max(lit,lcd(read-vec2(j,0.),k/10%10,px));
   j+=1.54;
  }
  lit=max(lit,lcd(read-vec2(j,0.),k%10,px));
  ink+=vec3(.416,1.,.953)*lit;
 }
 float glint=pow(clamp(1.-abs(dot(VIEW,NORMAL)),0.,1.),3.);
 ALBEDO=ink*.186;
 EMISSION=ink*(.985-night*.328)+vec3(.038,.059,.065)*glint;
 ROUGHNESS=.28;
 SPECULAR=.33;
}
