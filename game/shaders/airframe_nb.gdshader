shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// ============================================================================
//  airframe_nb.gdshader - production narrowbody skin for the A320neo family.
//  Material key: "aero_nb".  Model ids (UV2.y): 4 = A320neo, 5 = A321neo.
//
//  The mesh format, feature ids and UV conventions are identical to
//  airframe.gdshader so the legacy widebody shader is untouched:
//    UV2.x = feature (1 fuselage, 2 fairing/pylon, 3 wing, 4 tailplane,
//                     5 metal, 6 fin, 7 fan cowl, 8 nav light, 9 duct,
//                     10 spinner, 11 fan blade, 12 gear strut/rim, 13 tyre)
//    fuselage UV=(a, z): a in [-pi,pi] from crown, z = station in metres.
//    fin UV=(chord, rise): rise 0 at tip / 1 at root; chord 0 LE -> 1 TE.
//    wing UV=(chord, span): chord 0 LE -> 1 TE, span 0 root -> 1 tip.
//
//  Instance uniforms are the same names as the widebody fleet, so flights.gd
//  and stands.gd need no per-plane changes:
//    carrier (paint() code), registration, gear, power, aloft, presence,
//    docking, pheasant.  Global uniforms: night, warmth, fleet_fins,
//    operating_logos, noise_map, sunset, emblems, wordmarks (+ optional
//    nb_regs / nb_reg_text for narrowbody registrations).
//
//  Livery: every carrier is resolved to its OPERATORS slot (carrier >= 20 is
//  20 + index; the curated legacy ids 0..11 map through `op_for_line`), then
//  read from the game's runtime `fleet_fins` atlas exactly like
//  airframe.gdshader's fleet_color():
//    tile origin = slot*256 + (3,3); +8 = stripe.rgb; +16 = scheme alpha/255;
//    +24 = full-tail-art flag alpha.  The title is the 384x96 wordmark tile
//    of `operating_logos` at the same slot (8x8 grid).
//
//  Geometry is measured from the Airbus A320/A321 AC side drawings (see
//  work/R2/research/nb_integration.md): door / overwing-exit / window /
//  cockpit stations below are blueprint stations, NOT the earlier estimates.
// ============================================================================

uniform sampler2D emblems : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D wordmarks : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D noise_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D sunset : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D fleet_fins : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D operating_logos : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D nb_regs : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float nb_reg_text = 0.;
uniform float night = 0.;
uniform float warmth = 0.;
instance uniform float pheasant = 0.;
instance uniform float docking = 0.;
instance uniform float carrier = 0.;
instance uniform float registration = 0.;
instance uniform float gear = 1.;
instance uniform float power = 0.;
instance uniform float aloft = 0.;
instance uniform float presence=1.;
#include "festival.gdshaderinc"
#include "res://shaders/kai_paint.gdshaderinc"
#include "windscreen_neo.gdshaderinc"

varying vec3 body;
varying vec3 whole;
varying vec3 wn;
varying vec3 local_n;
varying flat float in_cabin;
varying flat int feature;
varying flat int model;

float sat(float f){return clamp(f,.0,1.);}
float edge(float r,float a){return 1.-smoothstep(-a,a,r);}
float band(float d,float c,float w){return edge(abs(d)-c,w);}
float rectangle(vec2 p,vec2 r,float k){
	vec2 d=abs(p)-r+k;
	return min(.0,max(d.x,d.y))+length(max(d,vec2(.0)))-k;
}
float tile(float x,float s){return mod(x+s*.5,s)-s*.5;}
float hash(float x){return fract(sin(mod(x*12.9841,6.283))*1195.91);}
vec3 paint_on(vec3 color,vec4 paint){return mix(color,paint.rgb,paint.a);}

// Curated carriers keep their legacy paint() codes (0..11).  Resolve them to
// the OPERATORS index so the same runtime atlas tiles serve every carrier.
int op_for_line(int line){
	int op=15;
	if(line==0)op=15;        // CX
	else if(line==1)op=29;   // JL
	else if(line==2)op=10;   // BA
	else if(line==3)op=13;   // CA
	else if(line==4)op=38;   // MU
	else if(line==5)op=47;   // QF
	else if(line==6)op=9;    // AY
	else if(line==7)op=15;   // CX (special / alternative)
	else if(line==8)op=14;   // CI
	else if(line==9)op=30;   // JX
	else if(line==10)op=51;  // SQ
	else if(line==11)op=39;  // NH
	return op;
}

// True where the fleet_fins tile is a monochrome icon/wordmark that must be
// recoloured white on the painted fin (legacy fleet_color list + NH/JX which
// used dedicated art in the widebody shader).
bool white_crest(int op,bool fin){
	if(fin)return false;
	if(op==39||op==30)return true;
	return op==0||op==1||op==2||op==8||op==20||op==27||op==32||op==42||op==58||op==59||op==62||op==28||op==7||op==23||op==35||op==49||op==37||op==56||op==3||op==22||op==26||op==61;
}

#include "res://shaders/gear_linkage.gdshaderinc"
void vertex(){
	body=VERTEX;
 in_cabin=0.;
 if(docking>.5){
  vec3 cam=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
  if(abs(cam.x)<2.19 && cam.y>3.18 && cam.y<5.94 && cam.z>3.46)in_cabin=1.;
 }
	feature=int(UV2.x+.5);
	model=int(UV2.y+.5);
	// --- gear retract: features 12/13 fold into the belly fairing -----------
	surfaces(VERTEX,NORMAL,UV,feature,model);
 if(feature==12 || feature==13)fold_gear(VERTEX,NORMAL,model,gear);
	// --- wing flex: A320neo family bends over the outer 14 m ----------------
	float span=abs(body.x);
 bool wick=feature==2 && UV.x< -1.5;
 bool wing_part=feature==3 || feature==8 || (feature==2 && span>5.4 && body.z>(model==4?16.1:20.4));
 bool engine_part=feature==5 || feature==7 || (feature>=9 && feature<=11) || (feature==2 && !wing_part && span>3.5 && span<6.2 && body.z>10. && body.z<22.);
 float raise=smoothstep(4.2,17.9,span);
 if(wing_part)VERTEX.y+=(aloft+drive.z+sign(body.x)*drive.w*.034)*raise*raise*1.45;
 if(wick)high_lift_panel(VERTEX,NORMAL,vec2(1.,UV.y),model,high_lift);
 if(wing_part && feature==2 && !wick)follow_track(VERTEX,model,high_lift);
 if(feature==3)high_lift_panel(VERTEX,NORMAL,UV,model,high_lift);
 if(feature==11||feature==10){
		float off_x=4.85*sign(VERTEX.x);
		float off_y=1.50;
		float a=power>.0 && drive.x>.0?drive.x:TIME*30.*power;
		vec2 ctr=vec2(off_x,off_y);
		VERTEX.xy=ctr+mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*(VERTEX.xy-ctr);
	}
	// Rotate the fan about its local axle before translating the full assembly.
 if(engine_part){
  // Retain the nacelle datum. Broaden the existing fairing about its spar
  // and blend the upper joint into the wing, also on the two coarser LODs.
  float mount_z=body.z-(model==4?12.96:17.46);
  bool pylon=feature==2 && abs(span-4.85)<.21 && mount_z>-.03 && mount_z<4.02 && body.y>2.18 && body.y<3.25;
  float join=pylon?smoothstep(2.55,3.1,body.y):0.;
  if(pylon){
   VERTEX.x+=sign(body.x)*(span-4.85)*(.47+.43*join);
   VERTEX.y+=.124*join-.046*(1.-join);
   VERTEX.z-=.38*(1.-smoothstep(.33,1.71,mount_z));
  }
  float root=smoothstep(4.2,17.9,4.85);
  VERTEX.y+=drive.y*(1.-join)+(aloft+drive.z+sign(body.x)*drive.w*.034)*root*root*1.45;
 }
 local_n=NORMAL;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	whole=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

// Fleet-colour fuselage schemes, re-proportioned for the 3.95 m single aisle.
// The design language follows airframe.gdshader's fleet_color() (same scheme
// numbers from the fleet_fins header), but ribbon/wave heights are moved to
// the lower fuselage so the A320neo window row at b ~ 0.52..0.86 stays clean.
vec3 nb_body(vec3 rgb,int scheme,float t,float b,float z,float aa,float sweep,vec3 paint,vec3 stripe,vec3 white,int oparg){
	float h=b;
	float low=b-.04-.28*cos(t*6.2832)-2.4*smoothstep(.62,1.,t);
	if(scheme==1||scheme==11||scheme==13||scheme==23){
		float ribbon=scheme==11?b-.12-.09*sin(t*6.):low+.11;
		vec3 base=scheme==11?stripe:paint;
		rgb=mix(rgb,base,band(ribbon,.23,aa));
		rgb=mix(rgb,scheme==11?paint:stripe,band(ribbon+.38,.078,aa));
		if(scheme==23)rgb=mix(rgb,paint,smoothstep(.62,.82,sweep));
		if(scheme==13)rgb=mix(rgb,vec3(.78,.012,.025),band(ribbon-.34,.06,aa));
	}
	if(scheme==2||scheme==16||scheme==20){
		float a0=t-.027*h+.033*sin(h*1.18);
		rgb=mix(rgb,stripe,smoothstep(.60,.73,a0));
		rgb=mix(rgb,paint,smoothstep(.70,.82,a0));
		if(scheme==20)rgb=mix(rgb,paint,.64*(1.-smoothstep(-1.5,-1.0,h)));
	}
	if(scheme==3||scheme==5||scheme==25){
		float border=low+.06;
		rgb=mix(rgb,scheme==25?vec3(.55,.57,.6):paint,1.-smoothstep(-aa,aa,border));
		if(scheme!=5)rgb=mix(rgb,stripe,band(border-.13,.08,aa));
	}
	if(scheme==4||scheme==19||scheme==7)rgb=mix(rgb,paint,smoothstep(.79,.80,sweep));
	if(scheme==8||scheme==26||scheme==24){
		float sw=b+.55-.32*cos(t*6.2832)-3.2*smoothstep(.60,1.,t);
		rgb=mix(white,paint,smoothstep(-.80,-.62,sw));
		if(scheme==26)rgb=mix(rgb,stripe,smoothstep(.64,.78,t-.04*h));
		if(scheme==24)rgb=mix(white,paint,smoothstep(.34,.35,t+.04*h));
	}
	if(scheme==9)rgb=mix(rgb,stripe,band(h+.40-.22*t,.055,aa));
	if(scheme==10||scheme==27){
		float wv=b+.22-.28*cos(t*6.2832)-1.2*smoothstep(.72,1.,t);
		rgb=mix(paint,scheme==27?vec3(.75,.74,.59):white,smoothstep(-.1,.04,wv));
		if(scheme==27)rgb=mix(paint,white,1.-smoothstep(-.12,.05,wv));
		rgb=mix(rgb,stripe,band(wv,.09,aa));
	}
	if(scheme==12)rgb=mix(rgb,vec3(.73,.018,.021),smoothstep(.80,.85,sweep));
	if(scheme==14||scheme==15){
		float facet=fract(t*17.+floor(h*1.04)*.53);
		rgb=mix(rgb,mix(paint,stripe,.25+.55*step(.61,facet)),smoothstep(.61,.88,sweep));
	}
	if(scheme==17||scheme==18){
		rgb=mix(white,paint,smoothstep(-.50,-.42,h));
		rgb=mix(rgb,stripe,band(h+.39,.07,aa));
	}
	if(scheme==21)rgb=mix(white,paint,smoothstep(-.92,-.82,h));
	if(scheme==22){
		float wv=h+.22-.30*cos(t*6.2832);
		rgb=mix(vec3(.012,.054,.21),vec3(.63,.67,.71),smoothstep(-.2,.0,wv));
		rgb=mix(rgb,vec3(.92,.134,.011),band(wv,.095,aa));
	}
	// GPT's 64-carrier redesign uses schemes above 31 too. Reproduce the
	// four patterns that matter for the A320neo/A321neo display carriers;
	// without these the old >31 reset painted HX/LH tails teal instead of
	// their red / navy fin colours.
	if(scheme==29){
		float d29=t-.038*h;
		rgb=mix(rgb,paint,smoothstep(.748,.755,d29));
		rgb=mix(rgb,stripe,band(d29-.742,.008,aa*.12));
	}
	if(scheme==30){
		float belly30=h+1.25-2.6*smoothstep(.66,.96,t);
		rgb=mix(rgb,paint,1.-smoothstep(-aa,aa,belly30));
		float w30=h+.85-.75*sin(clamp((t-.58)/.34,0.,1.)*3.14159);
		float mask30=smoothstep(.58,.62,t)*(1.-smoothstep(.88,.94,t));
		rgb=mix(rgb,stripe,mask30*band(w30,.32,aa));
	}
	if(scheme==38){
		rgb=mix(rgb,paint,smoothstep(.781,.787,t-.037*h));
	}
	if(scheme==42 && oparg==28){
		float silk=h+1.56-3.2*smoothstep(.51,.91,t);
		float breadth=smoothstep(.43,.79,t);
		rgb=mix(rgb,paint,breadth*(1.-smoothstep(-aa,aa,silk)));
		rgb=mix(rgb,stripe,band(silk,.11+.19*breadth,aa)*breadth);
	}
	return rgb;
}

void fragment(){
 if(gear<.015 && (feature==12 || feature==13)) discard;
	// presence stipple (same ordered pattern as the legacy shader)
	if(presence<.9999){
		float sample_id=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715))));
		if(sample_id>presence)discard;
	}
	int md=model;
	bool a320=md==4;
	float full=a320?37.57:44.51;
	float deck=a320?3.855:3.890;
	// blueprint door stations: a320 L1, OW1, OW2, aft ; a321 D1..D4
	vec4 doors=a320?vec4(5.04,14.50,15.35,29.59):vec4(5.00,13.69,24.44,36.01);
	float win_y=a320?4.545:4.505;
	float win_anchor=a320?7.74:6.14;
	float pitch=.5334;
	float tail_rear=a320?36.75:43.68;
	float tail_ext=a320?7.65:7.48;
	float sill=a320?3.40:3.44;
	float floor_y=sill;

	int part=feature;
	int c0=int(carrier+.5);
	int op=c0-20;
	if(op<0)op=op_for_line(c0);
	vec3 n=normalize(wn);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-whole);
	if(dot(n,eye)<0.)n*=-1.;
	vec3 ray=reflect(-eye,n);
	vec2 uv=vec2(atan(ray.x,ray.z)*.15915494+.5,acos(clamp(ray.y,-1.,1.))*.31830988);
	vec3 landscape=textureLod(sunset,uv,2.3).rgb;
	float fres=pow(1.-sat(dot(eye,n)),3.);
	float aa=clamp(.298*length(fwidth(whole)),.002,.103);
	float z=body.z;
	float x=abs(body.x);
	float y=body.y;
	// --- runtime fleet_fins header (op = OPERATORS index) -------------------
	vec2 tile0=vec2(float(op-(op/8)*8),float(op/8));
	ivec2 origin=ivec2(int(tile0.x)*256+3,int(tile0.y)*256+3);
	vec3 paint=texelFetch(fleet_fins,origin,0).rgb;
	vec3 stripe=texelFetch(fleet_fins,origin+ivec2(8,0),0).rgb;
	int scheme=int(255.*texelFetch(fleet_fins,origin+ivec2(16,0),0).a+.5);
	bool fin=texelFetch(fleet_fins,origin+ivec2(24,0),0).a>.5;
	vec4 tail_meta=texelFetch(fleet_fins,origin+ivec2(48,0),0);
	if(scheme>42){scheme=0;paint=vec3(.004,.33,.36);stripe=vec3(.86,.87,.88);fin=false;}
	if(max(paint.r,max(paint.g,paint.b))<.02&&scheme!=0&&scheme!=6&&scheme!=12){paint=vec3(.004,.33,.36);stripe=vec3(.86,.87,.88);}

	vec3 white=vec3(.855,.872,.892);
	vec3 rgb=pow(COLOR.rgb,vec3(2.2));
	vec3 lamps=vec3(.0);
	float window=.0;
	float glint=.0;
	float darken=0.;
	float lettering=0.;
	float spec=.27;
	float metal=.131;
	float cc=.14;
	float grain=texture(noise_map,vec2(z*.19,(y+x)*.31)).y;

	// --- docking: open the L1 doorway + the forward open-window holes -------
	if(docking>1.5 && part==1)discard; // passenger camera sees through the interior window apertures
 if(docking>.5){
  // Interior panels and the passenger service units have their own finish.
  if(part==1 && in_cabin>.5 && y>sill+1.246 && z>doors.x-.76 && z<doors.w+3.7)discard;
		if(body.x<0.&&abs(z-doors.x)<.485&&y>sill&&y<sill+2.02)discard;
	}

	if(part==1){
		float side=sign(body.x);
		float a=abs(UV.x);
		float b=y-deck;
		float t=z/full;
		float sweep=t-.025*b;
		rgb=white;
		// soft grey belly, as on the painted A320neo family
		rgb=mix(rgb,vec3(.60,.63,.65),smoothstep(-.72,-1.48,b)*.62);
		rgb=nb_body(rgb,scheme,t,b,z,aa,sweep,paint,stripe,white,op);
  if(op==1){
   float wave=-1.08+.48*sin((t-.12)*8.)+1.98*smoothstep(.582,.927,t)+.43*(1.-smoothstep(.08,.18,t));
   rgb=mix(white,vec3(1.,.68,.003),1.-smoothstep(wave-aa,wave+aa,b));
   rgb=stencil(rgb,vec2((t-.615)/.395,.5-(b-.051)/4.09),8.);
  }
  rgb*=.89;

		// longitudinal panel breaks and the nose swage line
		float seam=band(tile(z-doors.x,.635),.006,aa)*sat(.012/aa);
		darken+=seam*.055*smoothstep(3.5,6.3,z);
		darken+=.125*band(z-(.55+.29*(y-3.35)),.005,aa)*step(z,2.6)*step(3.34,y);
		// door frame ring around the crown / radome join
		darken+=.30*band(z-1.24-.075*(y-3.55),.009,aa)*step(3.2,y)*step(y,4.25);

		// ---- passenger doors + overwing exits (blueprint stations) ---------
		if(a320){
			// L1: z 4.55..5.52, y 3.40..5.39 ; aft: z 29.12..30.06, y 3.59..5.55
			float m1=abs(z-doors.x);
			float d1=rectangle(vec2(m1,b-(4.395-deck)),vec2(.485,.995),.10);
			darken+=.60*band(d1,.012,aa)+.25*band(d1-.028,.007,aa)+.12*edge(d1-.050,aa);
			float w1=rectangle(vec2(m1,b-(4.50-deck)),vec2(.088,.125),.080);
			darken+=.44*edge(w1-.022,aa);
			darken+=.50*edge(rectangle(vec2(m1-.36,b-(4.62-deck)),vec2(.050,.022),.012),aa);
			darken+=.40*edge(rectangle(vec2(m1+.33,b-(4.30-deck)),vec2(.045,.060),.018),aa);
			window=max(window,edge(w1,aa));
			float m4=abs(z-doors.w);
			float d4=rectangle(vec2(m4,b-(4.565-deck)),vec2(.470,.980),.10);
			darken+=.60*band(d4,.012,aa)+.25*band(d4-.028,.007,aa)+.12*edge(d4-.050,aa);
			float w4=rectangle(vec2(m4,b-(4.58-deck)),vec2(.088,.125),.080);
			darken+=.44*edge(w4-.022,aa);
			darken+=.50*edge(rectangle(vec2(m4-.35,b-(4.80-deck)),vec2(.050,.022),.012),aa);
			darken+=.40*edge(rectangle(vec2(m4+.32,b-(4.48-deck)),vec2(.045,.060),.018),aa);
			window=max(window,edge(w4,aa));
			// two overwing exits: z 14.20..14.78 & 15.06..15.63, y 3.73..4.96
			float ow1=min(abs(z-doors.y),abs(z-doors.z));
			float ex=rectangle(vec2(ow1,b-(4.345-deck)),vec2(.290,.615),.090);
			darken+=.54*band(ex,.012,aa)+.22*band(ex-.032,.007,aa)+.12*edge(ex-.052,aa);
			float exw=rectangle(vec2(ow1,b-(4.43-deck)),vec2(.084,.118),.070);
			darken+=.40*edge(exw-.020,aa);
			darken+=.46*edge(rectangle(vec2(ow1,b-(3.88-deck)),vec2(.160,.040),.018),aa);
			darken+=.36*edge(rectangle(vec2(ow1+.17,b-(4.20-deck)),vec2(.032,.044),.012),aa);
			window=max(window,edge(exw,aa));
		}else{
			// A321neo: D1 4.51..5.49, D2 13.23..14.14, D3 23.99..24.88, D4 35.54..36.48
			for(int k=0;k<4;k++){
				float st=k==0?doors.x:k==1?doors.y:k==2?doors.z:doors.w;
				float cy=k==0?4.445:k==1?4.485:k==2?4.475:4.590;
				float hw=k==0?.490:k==1?.455:k==2?.445:.470;
				float hh=k==0?1.000:k==1?.965:k==2?.975:1.000;
				float m=abs(z-st);
				float d=rectangle(vec2(m,b-(cy-deck)),vec2(hw,hh),.10);
				darken+=.60*band(d,.012,aa)+.25*band(d-.028,.007,aa)+.12*edge(d-.050,aa);
				float w=rectangle(vec2(m,b-(win_y-.03-deck)),vec2(.088,.125),.080);
				darken+=.44*edge(w-.022,aa);
				darken+=.50*edge(rectangle(vec2(m-(hw-.14),b-(cy+.20-deck)),vec2(.050,.022),.012),aa);
				darken+=.40*edge(rectangle(vec2(m+(hw-.15),b-(cy-.22-deck)),vec2(.045,.060),.018),aa);
				window=max(window,edge(w,aa));
			}
		}

		// ---- cabin windows: one row, pitch .5334, aligned to the interior ---
		float wc=win_anchor+floor((z-win_anchor)/pitch+.5)*pitch;
		float join=abs(z-wc);
		float row=step(win_anchor-.06,wc)*step(wc,doors.w-1.55);
		float gap=min(abs(wc-doors.x),abs(wc-doors.w));
		gap=min(gap,abs(wc-doors.y));
		gap=min(gap,abs(wc-doors.z));
		row*=step(.72,gap);
		if(a320)row*=1.-step(14.10,wc)*(1.-step(15.90,wc));
		else row*=1.-step(23.85,wc)*(1.-step(26.15,wc));
		float ty=b-(win_y-deck);
		float wr=rectangle(vec2(join,ty),vec2(.110,.170),.090);
		float win=edge(wr,aa)*row;
		// docking: remove the forward open-window holes so the cabin reveal sees out
		if(in_cabin>.5 && row>.5 && wr<.0)discard;
		float seat=hash(wc*3.31+registration*13.363);
		float blind=step(.75,seat)*smoothstep(-.075,.015,ty-.115+.25*seat);
		win*=1.-.78*blind;
		darken+=.36*edge(wr-.020,aa)*row;
		darken+=.11*edge(wr,aa)*row;
		window=max(window,win);
		lamps+=vec3(1.,.727,.414)*((.36+.64*night)*1.19)*win*(.34+seat*.72);

  // Recessed painted frames, gasket and an opening onto the physical flight deck.
  if(z<3.82){
   vec2 pane=neo_panes(body,a,model);
   if(pane.x<-.016 && pane.y>.0)discard;
   float frame=edge(pane.x-.055,aa);
   float rubber=1.-smoothstep(-aa,aa,max(pane.x-.005,-pane.y-.014));
   vec3 frame_col=mix(vec3(.405,.444,.46),vec3(.058,.073,.082),rubber);
   frame_col=mix(frame_col,vec3(.034,.046,.052),band(pane.x-.043,.007,aa));
   rgb=mix(rgb,frame_col,frame);
  }

		// ---- cargo doors on the lower starboard side ------------------------
		if(body.x>.0){
			float cf=a320?8.40:9.60;
			float ca=a320?26.20:32.60;
			float cargo=rectangle(vec2(b+1.10,z-((z<(full*.5))?cf:ca)),vec2(.38,.90),.09);
			darken+=.44*band(cargo,.012,aa)+.22*band(cargo-.034,.006,aa);
		}

		// anti-glare panel forward of the windscreen
		darken+=.22*smoothstep(4.35,4.95,y)*(1.-smoothstep(1.15,2.35,z));

		// ---- large carrier title from operating_logos -----------------------
		// 384x96 wordmark tile mapped over a 4:1 box on the upper forward fuselage.
		float tlen=op==28?10.14:op==25?10.28:op==58?9.87:11.67;
		float tht=tlen/(op==28?8.8:op==25?11.0:op==58?7.02:5.70);
		float tzc=doors.x+.95+tlen*.5;
		float cyb=op==1?.716:op==58?1.312:1.366;
		float rad=1.99;
		float arc=rad*atan(b,max(x,.006));
		float carc=rad*asin(clamp(cyb/rad,-.979,.979));
		float th=tht*1.065;
		vec2 tq=vec2(.5+side*(tzc-z)/tlen,.5-(arc-carc)/th);
		vec4 badge=texture(operating_logos,(tile0+clamp(tq,.012,.988))/8.);
		if(op==1)badge.rgb=vec3(.006,.165,.504);
  if(scheme==8||scheme==26||scheme==27||op==32)badge.rgb=white;
		if(min(tq.x,tq.y)>.012&&max(tq.x,tq.y)<.988)rgb=mix(rgb,badge.rgb,badge.a);

		// ---- optional narrowbody registration / type tag --------------------
		if(nb_reg_text>.5){
			vec2 rq=vec2(.5+side*(doors.w+2.0-z)/2.05,.5-(b+.10)/.49);
			vec4 reg=texture(nb_regs,vec2((rq.x+float(op-((op/4)*4)))/4.,(float(op/4)+rq.y)/2.));
			if(min(rq.x,rq.y)>.0&&max(rq.x,rq.y)<1.)rgb=mix(rgb,reg.rgb,reg.a);
		}

		// ---- global form shading -------------------------------------------
		rgb=festival(rgb,z,full,arc,rad,side);
  if(edition>=21.)rgb=kai_body(z,b,arc,side,full,true);
  float facing=sat(.5+.5*local_n.y);
		darken+=.105*(1.-facing)*sat(1.-abs(z/full-.46)*8.);
		darken+=.126*sat(-local_n.y)+.082*sat(-local_n.y)*band(z-full*.5,9.,10.);
		// nose/cockpit shading: keep the windscreen frame dark on the crown
		darken+=.16*smoothstep(4.6,5.4,y)*step(z,2.4);
		rgb*=1.-min(.861,darken);
		// windows: sky/ground reflection, glaze and highlight
		float cockpit=step(z,3.36)*window;
  lamps+=cockpit*vec3(.054,.082,.096);
		vec3 glaze=vec3(.012,.018,.026)+landscape*(.157+.474*cockpit);
		float highlight=.23*band(n.y-.423,.06,.133)+.745*pow(max(.0,dot(normalize(vec3(-.088,.447,-.88)),ray)),46.);
		glaze+=cockpit*(.024+highlight)*vec3(.357,.529,.637);
		rgb=mix(rgb,glaze,window);
		spec=mix(.223,.088,window);
		metal=mix(.108,.62,window);
		glint=.046+.55*window;
		cc=.25+.71*window;
	}else if(part==6){
		// ---- vertical fin: fleet tail art over the measured fin plane -------
		float rise=UV.y;          // 0 tip -> 1 root
		float chord=1.-UV.x;      // 0 LE -> 1 TE
		// Port of the calibrated widebody mapping. GPT's 64-carrier tail
		// layers use per-carrier box/rotation metadata in the atlas header;
		// the old generic planar crop magnified or cut those overlays on the
		// shorter 5.9 m A320/A321 fin.
		float y_min=a320?5.93:5.98;
		float y_max=a320?11.78:11.84;
		float fin_h=y_max-y_min;
		float y_norm=clamp((y_max-body.y)/fin_h,0.,1.);
		float z_tip=a320?36.00:42.86;
		float z_root=a320?32.25:39.28;
		float z_mid=mix(z_tip,z_root,y_norm);
		bool custom_tail=tail_meta.a>.5;
		float t_mode=custom_tail?tail_meta.r:0.;
		bool no_mirror=custom_tail&&tail_meta.g>.5;
		float t_scale=custom_tail?mix(.55,1.25,tail_meta.b):.85;
		float x_dir=no_mirror?(-sign(body.x)):1.;
		vec2 q;
		if(t_mode>.75){
			float chord_est=mix(.46,.86,y_norm)*fin_h;
			q=vec2(.5+x_dir*(body.z-z_mid)/(chord_est/t_scale),y_norm);
		}else if(t_mode>.25){
			float box_h=fin_h*.92/t_scale;
			q=vec2(.5+x_dir*(body.z-z_mid)/box_h,.5+(y_norm-.5)*(fin_h/box_h));
		}else{
			float y_frac=op==38?.44:op==25?.50:op==57?.39:.455;
			float z_c=mix(z_tip,z_root,1.-y_frac);
			float y_c=y_min+y_frac*fin_h;
			float box_s=fin_h*(op==25?.687:.72)/t_scale;
			if(op!=38&&op!=25&&op!=18){
				z_c-=.13;
				if(op==57)z_c-=.42;
				if(op==33||op==31||op==53||op==5||op==32||op==21||op==28||op==27||op==24||op==0||op==36||op==54||op==61)box_s*=.82;
				if(op==3||op==62||op==58||op==8||op==55||op==59)box_s*=.78;
				if(op==58){box_s*=1.31;z_c+=.16;}
    if(op==28){box_s*=1.16;z_c+=.10;}
    if(op==33||op==53||op==31)z_c+=.10;
				if(op==1||op==49||op==12||op==16||op==4||op==30||op==58||op==0||op==53||op==5||op==61)box_s*=.83;
				if(op==31||op==33)box_s*=.91;
				if(op==53)z_c-=.24;
			}
			if(op==62||op==55||op==37||op==8||op==3||op==59){
				vec2 local=vec2(body.z-z_c,y_c-body.y)/box_s;
				q=vec2(.5)+vec2(x_dir*(.664*local.x-.748*local.y),.748*local.x+.664*local.y);
			}else if(op==25&&body.x>0.){
				vec2 v=vec2(-(body.z-z_c)/box_s,(y_c-body.y)/box_s);
				q=vec2(.5)+vec2(v.x*(-.2756)+v.y*(.9613),-v.x*(.9613)+v.y*(-.2756));
			}else{
				q=vec2(.5+x_dir*(body.z-z_c)/box_s,.5+(y_c-body.y)/box_s);
			}
		}
		rgb=paint;
		if(scheme==6)rgb=mix(mix(vec3(.79,.01,.02),white,step(.19,chord)),stripe,step(.34,chord));
		if(scheme==12)rgb=mix(mix(vec3(.006),white,step(.29,chord)),stripe,step(.6,chord));
		if(scheme==14)rgb=mix(paint,stripe,.23+.63*fract(floor(rise*5.)*.32+floor(chord*4.)*.21));
		if(scheme==7||scheme==9||scheme==26)rgb=mix(rgb,stripe,band(chord-.86,.042,.01));
		if(scheme==22)rgb=mix(mix(stripe,white,step(.34,rise)),paint,step(.68,rise));
		vec2 qt=vec2(.02+clamp(q.x,0.,1.)*.96,.035+clamp(q.y,0.,1.)*.945);
		vec4 crest=texture(fleet_fins,(tile0+qt)/8.);
		if(white_crest(op,fin))crest.rgb=white;
		if(min(q.x,q.y)>.0&&max(q.x,q.y)<1.&&scheme!=6&&scheme!=12)rgb=mix(rgb,crest.rgb,crest.a);
		if(edition>22.)rgb=kai_fin(vec2(.47+(z_mid-z)/4.35+.27*(y_norm-.5),y_norm));
  // rudder hinge, leading-edge de-ice strip and the root fairing shadow
		darken+=.40*band(UV.x-(.834-.145*(1.-rise)),.0022,aa*.30);
		darken+=.18*band(UV.x-.042,.006,aa*.25);
		darken+=.22*band(UV.x-.955,.012,aa*.5);
		rgb*=1.-darken;
		spec=.251;cc=.492;
	 if(op==1){
   float u=UV.x;
   float ribbon=UV.y-.13-.74*(1.-u)+.123*pow(1.-u,2.);
   rgb=mix(vec3(1.,.702,.009),white,1.-smoothstep(.052,.064,abs(ribbon)*(1.39-.95*u)));
  }
 }else if(part==3||part==4){
		float tc=UV.x;
		float sp=UV.y;
		float slat=1.-smoothstep(.065,.102,tc);
		float flap=max(smoothstep(.672,.709,tc),1.-smoothstep(.14,.21,tc));
		float strips=flap*band(tile(sp,.147),.0011,aa*.044);
		float e0=max(band(tc-.19,.0025,aa*.14),band(tc-.682,.0031,aa*.14));
		rgb=mix(vec3(.552,.596,.645),vec3(.712,.744,.777),flap);
		rgb*=1.-.66*e0-.44*strips;
		rgb=mix(rgb,vec3(.41,.453,.489),slat);
		metal=mix(.322,.879,slat);
		spec=mix(.327,.203,slat);
		if(part==3){
			// Sweep the colour along the developed bend. A metallic lip protects the leading edge.
   float htip=clamp((body.y-4.39)/2.59,0.,1.);
   float tip=smoothstep(.923,.936,sp);
   float lip=1.-smoothstep(.034,.052,tc);
   float wave=htip-.14*(tc-.5);
   vec3 tipcol=mix(paint,stripe,.87*band(wave-.201,.034,.009));
   if(op==28)tipcol=mix(paint,stripe,smoothstep(.56,.583,wave+.24*tc*tc));
   if(op==1)tipcol=mix(stripe,paint,smoothstep(.23,.248,wave-.18*tc*tc));
   if(edition>22.)tipcol=vec3(.483,.004,.022);
   tipcol=mix(tipcol,vec3(.59,.61,.63),lip);
   rgb=mix(rgb,tipcol,tip);
   metal=mix(metal,.16+.63*lip,tip);
   // pale walkway outline on the wing root (very low contrast)
			float walk=band(tc-.30,.004,aa*.3)*step(.05,sp)*step(sp,.24);
			rgb=mix(rgb,vec3(.34,.36,.38),walk*.35);
		}
	}else if(part==5){
		rgb=mix(pow(COLOR.rgb,vec3(2.2)),vec3(.40,.42,.45),.5);
		metal=.86;spec=.26;cc=.2;glint=.286;
	}else if(part==7){
		// LEAP-1A fan cowl: carrier colour, white ring, dark cut lines
		float axial=UV.y;
		float cw=(fin||scheme==0)?(((op==32||scheme==17||scheme==18||scheme==19||scheme==21)?-.18:.20)):.86;
		rgb=mix(white,paint,clamp(cw,0.,.9));
		if(scheme==11||scheme==6||scheme==12)rgb=mix(rgb,stripe,.55);
		rgb=mix(rgb,stripe,band(axial-1.02,.065,aa)*.92);
		rgb=mix(rgb,white,band(axial-1.22,.020,aa)*.75);
		if(op==15||op==13||op==29||op==51)rgb=mix(rgb,stripe,band(axial-1.02,.065,aa)*.92);
		if(op==1)rgb=.79*white;
  if(op==58)rgb=mix(vec3(.05,.012,.105),paint,.53);
  if(edition>22.)rgb=white;
  darken+=.36*band(axial-2.56,.012,aa)+.30*band(axial-.34,.010,aa);
		rgb*=1.-darken;
		metal=.20;spec=.29;cc=.45;
	}else if(part==8){
		lamps=rgb*3.05;
		rgb*=.46;
	}else if(part==9||part==11){
		rgb*=.647;metal=.49;spec=.314;
	}else if(part==10){
		float spiral=band(sin(UV.x*.5+UV.y*4.336),.091,aa*1.91);
		rgb=mix(vec3(.09,.10,.11),vec3(.88,.90,.92),spiral);
		metal=.55;spec=.30;
	}else if(part==12){
		rgb=mix(pow(COLOR.rgb,vec3(2.2)),vec3(.33,.35,.37),.5);
		metal=.66;spec=.345;cc=.28;
  if(UV.x< -4.){
   float r=UV.y;
   float phase=body.z<14.?nose_leg.y:truck.z;
   float angle=atan(body.y-(body.z<14.?.38:.56),body.z-(body.z<14.?5.07:17.71)+.00001)+phase;
   float spokes=smoothstep(.29,.72,cos(angle*10.))*band(r-.362,.056,.024);
   float bolts=smoothstep(.51,.87,cos(angle*12.))*band(r-.249,.019,.015);
   rgb=vec3(.52,.544,.55)*(.74+.244*band(r-.443,.026,.013)-.66*spokes+.34*bolts-.47*band(r-.143,.027,.022));
   spec=.41;metal=.54;
  }else if(UV.x< -2.){
   rgb=pow(COLOR.rgb,vec3(2.2));
   float h=body.y;
   float z0=body.z-(body.z<14.?5.07:17.71);
   float seam=band(abs(z0)-.248,.009,.009)*band(h-1.876,.37,.029);
   rgb*=1.-.18*seam;
   metal=.27;spec=.371;
  }
	}else if(part==13){
  vec3 axle=vec3(body.z<14.?.25:3.795,body.z<14.?.38:.56,body.z<14.?5.07:17.71);
  vec2 point=(body.yz-axle.yz)/axle.y;
  float r=length(point);
  float shoulder=abs(UV.y);
  float phase=body.z<14.?nose_leg.y:truck.z;
  float speed=body.z<14.?nose_leg.z:truck.w;
  float t=UV.x-phase;
  float aa0=clamp(fwidth(UV.y),.004,.26);
  float grooves=min(abs(shoulder-.51),abs(shoulder-.173));
  float cuts=(1.-smoothstep(.032,.051+aa0,grooves))*(1.-smoothstep(.09,.24,aa0));
  float rib=band(r-.599,.012,.018)+band(r-.844,.011,.021);
  float mark=band(r-.725,.063,.027)*smoothstep(.92,.98,cos(t*31.))*(1.-speed);
  rgb=vec3(.038,.04,.043)*(.87+.13*grain+.36*rib+.85*mark+.49*smoothstep(.83,.99,r)-.76*cuts);
  spec=.645+.247*cuts;metal=.013;cc=.0;
	}else{
		// fairings, pylons, flap-track canoes, aerials
		rgb=vec3(.78,.81,.83);
  float bracket=body.z-(model==4?12.96:17.46);
  if(part==2 && abs(abs(body.x)-4.85)<.21 && bracket>-.03 && bracket<4.02 && body.y>2.18 && body.y<3.25){
   float seam=band(bracket-1.44,.017,.016)+band(body.y-2.644,.013,.012);
   rgb=mix(vec3(.244,.299,.334),vec3(.633,.673,.71),smoothstep(2.32,2.84,body.y));
   rgb*=1.-.39*seam-.24*smoothstep(2.89,3.15,body.y);
  }
		darken+=.08*(1.-sat(.5+.5*local_n.y));
		rgb*=1.-darken;
		metal=.22;spec=.30;
	}

	// Clear lacquer: preserve pigment while the horizon moves over the curved skin.
 if(part==1||part==6||part==7){
  float coated=(edition>.5 && edition<2.5)?0.:1.-window;
  float sheen=pow(max(.0,1.-abs(dot(n,eye))),2.);
  float rim=exp2(-abs(ray.y-.047)*12.);
  float hv=smoothstep(-.20,.23,ray.y);
  vec3 env=landscape*(.046+.141*sheen)+vec3(.042,.053,.067)*rim;
  // Diffuse falloff on the belly and a soft reflected sky edge at grazing angles.
  float wrap=smoothstep(-.72,.54,n.y);
  float sky_edge=ray.y-.53+.086*ray.x-.062*ray.z;
  float width=.106+min(.38,fwidth(ray.y));
  env+=vec3(.075,.085,.107)*exp2(-sky_edge*sky_edge/(width*width))*(.106/width)*(.57+sheen);
  rgb*=1.-coated*(.081+.116*(1.-hv)+.172*(1.-wrap));
  lamps+=coated*env*(1.-.91*night);
  spec=mix(spec,.256+.026*grain-.031*sheen,coated);
  cc=mix(cc,.49,coated);
  metal=mix(metal,.028,coated);
  if(part==6){
   float u=UV.x;
   float v=UV.y;
   float hinge=.688+.146*v;
   float joint=abs(u-hinge);
   float rib=abs(fract(v*8.+.13)-.5);
   float line_width=max(.0012,fwidth(u));
   float strip=1.-smoothstep(.006,.009+line_width,joint);
   float gap=1.-smoothstep(.0005,.002+line_width,joint);
   float lock=strip*(1.-smoothstep(.045,.107,rib));
   float trim=(1.-smoothstep(.008,.022,u))*(1.-smoothstep(.7,.95,v));
   rgb=mix(rgb,vec3(.42,.469,.502),trim*.71);
   rgb*=1.-.19*strip-.39*gap-.12*lock-.19*smoothstep(.877,1.,v);
   rgb*=1.-.16*(1.-smoothstep(.003,.018,rib))*smoothstep(hinge,.93,u);
   rgb+=vec3(.056)*band(u-hinge-.008,.002,line_width);
   spec-=.085*trim;
  }
 }
 if(feature==13)rgb=tyre_finish(UV,body.z);
 ALBEDO=rgb*(.985+.033*grain);
	ROUGHNESS=spec+.021*(grain-.49);
	METALLIC=metal;
	CLEARCOAT_ROUGHNESS=.267;
	CLEARCOAT=cc*(1.-lettering*.8);
	SPECULAR=mix(.41,.12,lettering);
	EMISSION=lamps+landscape*glint*(.817*fres+.044)*(.813+.19*warmth)*(1.-.887*night);
}
