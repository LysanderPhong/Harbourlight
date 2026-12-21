// The original survey carries a flat roof and lobby datum on each lot.
// The negative UV.y return extends below sloping terrain. Preserve vertices,
// entry geometry and the upper glass while revealing the downhill storeys.
instance uniform float hillside_lot=0.;
uniform sampler2D grade_map : filter_nearest, repeat_disable;
uniform vec2 grade_origin=vec2(100000.,100000.);

float slab_altitude(ivec2 at){
 return dot(floor(texelFetch(grade_map,at,0).rg*255.+.5),vec2(.02,5.12));
}

// Same diagonal and centimetre encoding as territory.raw(). The nearest
// grade patch covers the complete 310 m transition, including tile borders.
float paving_height(vec2 local){
 vec2 f=fract(local);
 ivec2 p=ivec2(floor(local));
 float b=slab_altitude(p+ivec2(1,0));
 float c=slab_altitude(p+ivec2(0,1));
 if(f.x+f.y<1.){
  return slab_altitude(p)*(1.-f.x-f.y)+dot(f,vec2(b,c));
 }
 return slab_altitude(p+ivec2(1))*(f.x+f.y-1.)+dot(vec2(1.)-f,vec2(c,b));
}

void suburb_foundation(vec2 uv,vec2 fw,float id,vec3 plaster,vec3 nw,vec3 eye,vec3 streets,float distance0,
                       inout vec3 paint,inout vec3 light,inout float roughness0,inout float metal0){
 vec2 grid=(wpos.xz-grade_origin)/12.;
 if(min(grid.x,grid.y)<1. || max(grid.x,grid.y)>126.)return;
 // Keep the independent airport island, both aprons and the runway ends.
 vec2 island=wpos.xz+vec2(24378.035,2173.425);
 vec2 apron=vec2(dot(island,vec2(-.94495,.327226)),dot(island,vec2(-.327226,-.94495)));
 if(apron.x> -3400. && apron.x<5550. && apron.y> -2810. && apron.y<2880.)return;
 float reach=1.-smoothstep(170.,309.,distance0);
 // Facade quads have U=[0, width]. The interpolated second moment
 // is width * U, so the end pier always fits the surveyed wall.
 float width=clamp(grade_u2/max(uv.x,.0001),.001,500.);
 width=floor(width*32.+.5)/32.;
 float bays=max(1.,floor(width/mix(3.27,4.05,id)+.5));
 float pitch=max(1.35,width/bays);
 float span=mix(2.97,3.49,id);
 float x=mod(uv.x,pitch)-.5*pitch;
 float y=mod(uv.y,span);
 float edge=.5*pitch-abs(x);
 float row=floor(uv.y/span);
 float level_y=wpos.y-y;
 // One surveyed sill per bay. Close a bay if a steep crossfall would
 // cut into the bottom pane. The granite toe follows the paving locally.
 vec2 side=vec2(-nw.z,nw.x)/12.;
 vec2 centre=grid-x*side;
 float ground=max(paving_height(centre+side*(pitch*.47)),paving_height(centre-side*(pitch*.47)));
 float toe=wpos.y-paving_height(grid);
 float sill=max(.69,ground-level_y+.32);
 float head=span-.46;
 float room_height=head-sill;
 float available=smoothstep(.49,.74,room_height)*smoothstep(1.39,1.67,width);
 float v=y-sill;
 float side_gap=edge-.265;
 float rim=min(v,head-y);
 vec2 bay=vec2(floor(uv.x/pitch),row);
 float unique=hash12(bay+floor(id*329.));
 float grain=textureLod(cement,uv*vec2(.162,.278),clamp(log2(max(fw.x,fw.y)*274.),.0,6.)).g;
 float damp=1.-smoothstep(.01,.47,toe);
 float dt=max(fw.x,fw.y);
 float close_up=1.-smoothstep(.029,.157,dt);
 vec3 stone=mix(vec3(.436,.397,.299),vec3(.29,.344,.334),id*.94);
 stone=mix(stone,plaster,.16)*(.78+.77*grain);
 float rowline=rolled_width(uv.y/span*6.,.022,fw.y*12./span);
 float joint=rolled_width(uv.x/pitch*3.+floor(y*6./span)*.5,.016,fw.x*6./pitch);
 stone*=1.-.21*max(rowline,joint)*close_up;
 float slab=1.-smoothstep(.26-fw.y,.26+fw.y,span-y);
 float leak=band(span-y-.289,.032,fw.y);
 vec3 finish=mix(stone,stone*1.24,slab)*(1.-leak*.49);
 vec3 bronze=mix(vec3(.31,.222,.126),vec3(.196,.258,.248),smoothstep(.28,.75,id));
 float pier=1.-smoothstep(.114-fw.x,.114+fw.x,edge);
 finish=mix(finish,bronze,pier*.72);
 // A narrow transom under the high side of the building and a full
 // back-painted window at the low side. There is no false door opening.
 float opening=smoothstep(-fw.x,fw.x,side_gap)*smoothstep(-fw.y,fw.y,rim)*available;
 float bevel=smoothstep(-.108-fw.x,-.108+fw.x,side_gap)*smoothstep(-.094-fw.y,-.094+fw.y,rim)*available;
 float lip=band(v+.094,.028,fw.y)*smoothstep(-.15,-.08,side_gap)*available;
 vec3 surround=mix(bronze*.48,bronze*1.4,step(.0,x)*.37+.62*step(v,.0));
 finish=mix(finish,surround,bevel)+lip*.065;
 float low=1.-smoothstep(.69,.94,room_height);
 float screen=max(low,step(.843,unique));
 float tilt=dot(eye,vec3(-nw.z,.0,nw.x));
 float inset=min(1.,max(.0,min(side_gap+.13*tilt,rim))/.165);
 float reflection=smoothstep(-.44,.42,reflect(-eye,nw).y);
 vec3 tint=mix(vec3(.051,.128,.145),vec3(.106,.201,.252),id);
 vec3 sky=mix(vec3(.21,.205,.162),vec3(.217,.321,.393),reflection);
 float facing=clamp(dot(eye,nw),0.,1.);
 vec3 inside=mix(tint,sky,.17+.36*pow(1.-facing,3.));
 // Continue the upper glazing's actual scene reflection into the lower
 // bays. Use the existing optical query once, and keep daytime light
 // entirely in the shaded finish. Service grilles never reveal a room.
 vec3 reflected=clamp(streets,vec3(.0),vec3(.61));
 inside=inside*.69+reflected*.89;
 if(opening>.02 && screen<.5 && distance0<112. && facing>.1){
  vec2 rear_ray=vec2(-tilt,-eye.y)/max(.17,facing);
  vec2 inner_uv=vec2(x+.5*pitch,clamp(v,.01,max(.015,room_height-.01)));
  vec3 backing=suite(inner_uv,vec2(pitch,room_height),rear_ray,1.,room_height,3.42,unique,id,vec3(.92,.854,.75),false,true);
  float veil=1.-smoothstep(.48,.54,unique);
  float curtainline=band(v-.73*room_height,.035,fw.y);
  float shade=step(.73*room_height,v)*veil;
  vec3 blind=mix(vec3(.152,.172,.166),vec3(.279,.295,.272),rolled_width(v/.073,.62,fw.y*27.4));
  vec3 lining=mix(min(backing,vec3(.41)),blind,shade);
  inside+=lining*(1.-smoothstep(64.,112.,distance0))*.58;
  inside*=1.-.34*curtainline*veil;
 }
 float divs=pitch>3.38?3.:2.;
 float panes=rolled_width(x/(pitch-.53)*divs+.5*divs,.041,fw.x*2.*divs/(pitch-.53));
 float rail=band(head-y-.37,.03,fw.y);
 float frame=max(rail,panes);
 float louvers=rolled_width((v+.19*eye.y)/.124,.53,fw.y*16.13);
 vec3 vent=mix(bronze*.34,bronze*1.05,louvers);
 inside=mix(inside,vent,screen);
 inside=mix(inside,bronze*.67,frame)*(.57+.43*inset);
 finish=mix(finish,inside,opening);
 finish*=1.-.285*damp;
 float toe_bead=band(toe-.153,.016,dt)*(1.-opening);
 finish=mix(finish,bronze*.66,toe_bead);
 float clear_pane=opening*(1.-screen)*(1.-frame);
 vec3 backlight=vec3(.39,.237,.115)*step(.485,unique)*clear_pane*night*inset;
 float weight=reach*(1.-smoothstep(-.085,.0,uv.y));
 paint=mix(paint,finish,weight);
 light=mix(light,backlight,weight);
 roughness0=mix(roughness0,.71-.35*clear_pane-.13*bevel,weight);
 metal0=mix(metal0,.035+.16*bevel,weight);
}
