shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

// A bound book. Both halves at rest have a curved gutter. When the page
// is lifted its printed front and back travel together, over the new spread.
uniform sampler2D paper:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform int opening=0;
uniform bool moving=false;
uniform float phase=0.;
varying float edge;
varying float turn;
varying float bend;
void vertex(){
 float u=UV.x;
 float side=UV2.x;
 edge=side;
 float t=phase;
 float curve=smoothstep(.0,1.,t);
 // Bound along -Z, the seated reader faces +Z in the room.
 float angle=PI*curve+sin(curve*PI)*(.672*(.62-u)+.206*(UV.y-.5));
 float fold=(.0014+.0117*(1.-exp(-u*11.))-.0063*u*u);
 VERTEX.y+=fold;
 if(side>1.5){
  VERTEX.x+=.216*u*(1.-cos(angle));
  VERTEX.y+=max(.0,.216*u*sin(angle))+.001;
  VERTEX.z+=.009*sin(PI*curve)*u*u;
 }
 turn=angle;
 bend=fold;
}
void fragment(){
 bool leaf=edge>1.5;
 if(leaf&&!moving)discard;
 int next=(opening+1)%3;
 bool face_back=turn>1.57079633;
 int ix=opening;
 bool right=edge>.0;
 if(moving&&right){
  if(leaf){
   ix=face_back?next:opening;
   right=!face_back;
  }else ix=next;
 }
 float local=UV.x;
 vec2 q=vec2(.5+(right?.5:-.5)*local,.0025+.995*UV.y);
 vec3 tone=texture(paper,vec2(q.x,(float(ix)+q.y)/3.)).rgb;
 float shade=.517+.483*smoothstep(.0,.153,local);
 float grain=fract(sin(dot(floor(q*vec2(2004.,1080.)),vec2(21.2131,81.237)))*44258.21);
 float shadow=1.;
 if(moving && !leaf){
  float t=cos(phase*PI)*(right?1.:-1.);
  shadow-=.19*smoothstep(-.32,.12,t)*(1.-smoothstep(.0,.18+t,local));
 }
 float lit=(leaf?.78+.24*abs(cos(turn)):1.)*shade*shadow*(.934+.059*grain+.123*bend);
 ALBEDO=tone*lit*vec3(.867,.815,.762);
}

