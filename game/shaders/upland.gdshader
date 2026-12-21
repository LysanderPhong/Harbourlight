shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
#include "res://shaders/skyfield.gdshaderinc"
#include "res://shaders/sunline.gdshaderinc"
uniform sampler2D variation : filter_linear_mipmap, repeat_enable;
uniform sampler2D broadleaf : filter_linear_mipmap, repeat_disable;
uniform vec4 woodland=vec4(0.);
uniform float amber=0.;
uniform float night=0.;
uniform float showers=.0;
uniform vec3 solar=vec3(-.85,.39,.33);
// Regional woods stream separately from the permanent island groves.
instance uniform float closed_canopy=0.;
instance uniform float grove_horizon=7450.;
varying vec3 world;
varying vec3 slope;
varying vec3 across;
varying vec3 species;
varying vec2 bin;
varying float height;
varying float mature;
varying flat float fringe;
void vertex(){
 vec3 centre=MODEL_MATRIX[3].xyz;
 float d=distance(centre,CAMERA_POSITION_WORLD);

 float id=fract(dot(centre,vec3(.76323,.773,.3124)));
 float h=VERTEX.y;
 slope=normalize(INSTANCE_CUSTOM.xyz);
 float ledge=1.-smoothstep(.72,.904,slope.y+.076*(INSTANCE_CUSTOM.w-.5));
 float crown=smoothstep(.04,.85,h);
 // Lean the base towards the tangent plane. Narrow lower boughs on an
 // exposed ledge, leaving scattered outcrops between clipped crowns.
 // Five sprays describe a stand, not a single hemispherical tree.
 // Keep the inherited roots and patch count. Offset the two upper sprays
 // along the contour and give each a separate height and width.
 float ridge=smoothstep(290.,805.,centre.y);
 float growth=fract(dot(centre.xz,vec2(.1234,.9325)));
 float vigor=.53*growth+.47*INSTANCE_CUSTOM.w;
 float breadth=mix(.69,.464,ridge)*(.777+.397*vigor);
 float stature=mix(.912,.56,ridge)*(.724+.487*vigor);
 // The island has continuous woodland, with almost twice the planting
 // density along each axis. Keep a connected lower layer below its crowns.
 breadth=mix(breadth,.796+.168*vigor,closed_canopy);
 stature=mix(stature,.634+.338*vigor,closed_canopy);
 float spray=step(8.,UV2.x);
 float wing=UV2.x>11.?1.:-1.;
 float lobe=fract(id*7.31+UV2.x*.152);
 vec2 shift=vec2(.329+.135*growth,.279*(id-.5))*wing*spray;
 VERTEX.xz=VERTEX.xz*breadth*(1.-spray*(.142+.158*lobe))+shift;
 VERTEX.xz*=1.-ledge*(.49-.17*crown);
 VERTEX.y*=stature*(1.-.38*ledge)*(1.-spray*(.158+.314*lobe));
 VERTEX.y-=.048*spray;
 VERTEX.x+=.0082*crown*sin(.27*TIME+centre.z*.061+id*6.)*(1.+showers*.67);
 vec3 local=mat3(MODEL_MATRIX)*VERTEX;
 float ground=-dot(local.xz,slope.xz)/max(.62,slope.y);
 float root=mix(1.-smoothstep(-.04,.54,h),.71,spray);
 VERTEX.y+=(clamp(ground*.64,-3.4,3.4)-.31-.38*closed_canopy)*root/max(1.,MODEL_MATRIX[1].y);
 // Thin a grove over a range of distances, without a transparent pass.
 // The same per-tree seed drives all five cards.
 float reach=grove_horizon-390.*id;
 fringe=smoothstep(reach-744.,reach,d);
 // Real meshes occupy near woodland. Let the distant stand emerge
 // behind them over a 48 m overlap, including trees near sector seams.
 float stand=woodland.w>0.?smoothstep(woodland.w-48.,woodland.w-8.,distance(centre,woodland.xyz)):1.;
 VERTEX*=(1.-fringe*fringe)*stand;
 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 across=normalize(mat3(MODEL_MATRIX)*vec3(cos(UV2.y),.0,-sin(UV2.y)));
 species=vec3(id,fract(dot(centre.xz,vec2(.1234,.9325))),INSTANCE_CUSTOM.w);
 float tile=mod(floor(16.*id)+UV2.x,16.);
 bin=vec2(mod(tile,4.),floor(tile*.25));
 height=h;
 mature=smoothstep(370.,1660.,d);
}
void fragment(){
 vec2 coord=.25*(bin+mix(vec2(.022),vec2(.978),UV));
 // The coarsest mip is per clump. A larger footprint must not cross a
 // species boundary when looking nearly parallel to a spray of leaves.
 vec2 dx=dFdx(coord);
 vec2 dy=dFdy(coord);
 float scale=max(length(dx),length(dy));
 float lod=clamp(log2(max(.001,scale*512.))-.486,.0,4.34);
 vec4 field=textureLod(broadleaf,coord,lod);
 // Ragged margins and small crown openings at middle distance.
 float fade_detail=1.-smoothstep(230.,740.,distance(world,CAMERA_POSITION_WORLD));
 float fleck=texture(variation,world.xz*.13+world.y*vec2(.114,.08)).g;
 ALPHA=field.a-(.084+.25*fleck)*fade_detail;
 ALPHA_SCISSOR_THRESHOLD=mix(.422,.278,mature)+.079*smoothstep(3.2,4.3,lod)+.51*fringe;
 vec3 r=normalize(across);
 vec2 projected=field.rg*2.-1.;
 vec3 v=normalize(CAMERA_POSITION_WORLD-world);
 vec3 normal=normalize(mix(slope,vec3(.0,1.,.0),.217)+r*(projected.x*.74)+vec3(.0,projected.y*.351,.0)+v*.26);
 NORMAL=normalize(mat3(VIEW_MATRIX)*normal);
 vec2 belt=vec2(world.x*.88+world.z*.47,world.z*.88-world.x*.47);
 vec3 forest=texture(variation,belt*.0027).rgb;
 vec2 tick=world.xz+world.y*vec2(.514,.235);
 vec3 lobe=texture(variation,tick*.022+species.xy*.16+forest.gb*.057).rgb;
 vec3 tips=texture(variation,tick*.081+lobe.rb*.028).rgb;
 float light=clamp(.136+height*.421+field.b*.353+lobe.g*.249+(tips.g-.5)*.261,.093,1.24);
 float tone=clamp(species.y*.168+.787*forest.r+species.x*.121+.392-.918*species.z+(lobe.b-.48)*.31,.0,1.);
 float exposed=smoothstep(376.,749.,world.y)*(.71+.29*slope.y);
 vec3 leaf=mix(vec3(.019,.052,.043),vec3(.117,.139,.061),tone);
 leaf=mix(leaf,vec3(.134,.131,.065),.51*exposed*(1.-species.z*.68));
 float upper=smoothstep(.03,.86,height+.21*(field.b-.5));
 leaf*=mix(vec3(.624,.715,.773),vec3(1.09,1.084,1.013),upper);
 float micro=(field.b*.886+.464)*(.787+.418*tips.b);
 leaf*=light*(.871+.251*species.x)*micro;
 // Distant foliage takes on reflected sky and grass rather than black borders.
 leaf=mix(leaf,vec3(.082,.113,.051)*(.74+.42*forest.g),.32*exposed);
 float clear=amber>.1?in_light(world+vec3(.0,1.92,.0)):1.;
 float cut=smoothstep(-.25,.74,dot(slope,solar));
 float lit=max(.0,dot(normal,solar));
 float scattering=clear*(.48+.52*cut)*(.156+.844*amber);
 vec3 highlight=vec3(.067,.072,.029)*light*pow(lit,2.54)*scattering*micro*(.47+.78*upper);
 ALBEDO=(leaf*mix(.591,.943,clear)+highlight)*(1.-.134*showers);
 EMISSION=(leaf*(.184+.196*clear)+highlight*.46)*(1.-.897*night);
 ROUGHNESS=.983;
 vec4 field0=skyfield(world+vec3(0.,6.,0.),amber);
 ALBEDO*=mix(.461,1.,field0.x);
 EMISSION*=mix(.59,1.,field0.x);
}
