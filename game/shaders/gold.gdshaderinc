// The same sun and cloud mass are sampled by the sky, architectural glass,
// coastal water and the scattering pass. Angles are in world space.
uniform sampler2D mountain_sky : filter_linear, repeat_enable;
uniform sampler2D marine_sky : filter_linear, repeat_enable;
uniform sampler2D bank_light:filter_linear,repeat_disable;
global uniform vec4 marine_drift;
uniform float amber=.0;
uniform vec3 solar=vec3(-.941372,.227841,.248611);
float photopic(vec3 energy){return dot(energy,vec3(.241,.666,.093));}
vec2 skydome(vec3 direction) {
 vec2 f=normalize(solar.xz);
 vec2 t=vec2(-f.y,f.x);
 float side=atan(dot(direction.xz,t),dot(direction.xz,f));
 float h=asin(clamp(direction.y,-.9985,.9985));
 return vec2(.63772+side*.15915494,.5-.3127*h);
}
vec3 golden_sky(vec3 ray,float veil) {
 vec3 d=normalize(vec3(ray.x,max(.0,ray.y),ray.z));
 vec2 uv=skydome(d);
 float h=clamp(d.y,.0,1.);
 float sunward=max(.0,dot(d,solar));
 float a=max(.0,1.-sunward);
 float zen=1.-smoothstep(.085,.641,h);
 float horizon=exp2(-h*6.4);
 float aureole=exp2(-a*6.91);
 // A high bank hanging off the ridge below the cirrus layer.
 vec3 dome=min(textureLod(mountain_sky,uv,.0).rgb,vec3(24.));
 vec3 billow=min(textureLod(marine_sky,vec2(uv.x+.1257+.102*marine_drift.x,.502-(.5-uv.y)*.924+.207*marine_drift.y),.0).rgb,vec3(12.));
 float y=photopic(dome);
 float neutral=photopic(billow);
 float cover=smoothstep(.047,.306,billow.r-.599*billow.b+.066);
 float hem=1.-smoothstep(.19,.287,h);
 float cumulus=cover*hem*smoothstep(.013,.099,h);
 float shine=pow(max(.0001,neutral),.886);
 float shoulder=clamp((y-.05)*1.379,.0,1.);
 vec3 ivory=mix(vec3(.827,.984,1.036),vec3(1.237,1.059,.774),.117+.883*aureole);
 // Diffuse skylight is cooler than transmitted light; whiten near the star.
 vec3 sky=mix(dome,vec3(y),.583)*ivory;
 vec3 air=mix(vec3(.163,.327,.383),vec3(.558,.559,.472),aureole);
 sky=sky*.736+air*(.279+.252*zen)+horizon*vec3(.151,.157,.143);
 vec3 silver=vec3(.224,.237,.238)+vec3(.548,.533,.474)*shine;
 silver*=mix(vec3(.723,.799,.89),vec3(1.26,1.047,.822),.21+.79*aureole);
 sky=mix(sky,silver,cumulus*(.824-.333*aureole));
 float outer=aureole*(.159+.173*zen);
 float glow=outer+exp2(-a*31.)*.737+exp2(-a*103.)*1.404;
 vec3 faint=vec3(1.,.86,.665)*glow;
 sky+=faint*(.637+.314*shoulder);
 sky+=vec3(1.,.936,.816)*smoothstep(.99828,.999972,sunward)*1.652;
 sky+=vec3(1.,.964,.856)*(1.-smoothstep(.0000102,.000021,a))*9.1;
 sky=mix(sky,vec3(.64,.731,.873)*(.338+min(1.,y)*.383),.844*veil);
 vec3 tone=vec3(1.,.981,.921);
 vec3 blue=vec3(.578,.801,.857);
 float mellow=smoothstep(.074,.675,aureole);
 sky*=mix(blue,tone,mellow);
 sky*=.74+.26*mellow;
 sky=mix(sky,vec3(.411,.539,.604),.286*(1.-mellow)*zen);
 sky=mix(sky,sky*vec3(.73,.754,.736),.733*mellow+.231);
 // Sun, ambient irradiance and transmission integrals of the low bank.
 // The tangent of altitude is measured against the local horizon.
 float r=sqrt(max(.0001,1.-d.y*d.y));
 float u=atan(-d.x,d.z);
 // A low bank of cloud passes the fixed sun. The analytic solar disk,
 // the direction of the light, and the shadow map do not move with it.
 vec2 coords=vec2((u+.33-marine_drift.x)/1.715,1.-(d.y/r-marine_drift.y)/.368);
 if(min(coords.x,coords.y)>.0&&max(coords.x,coords.y)<1.){
  vec4 over=textureLod(bank_light,coords,.0);
  float alpha=over.r;
  float key=over.g*over.g;
  float rim=over.b*over.b;
  float bounce=over.a*over.a;
  float peak=exp2(-a*4.13);
  float inward=exp2(-a*27.21);
  float breeze=1.-veil*.85;
  float fade=smoothstep(.012,.196,coords.x)*(1.-smoothstep(.78,.947,coords.x));
  fade*=smoothstep(.001,.132,coords.y)*(1.-smoothstep(.773,.993,coords.y));
  float wrap=smoothstep(.042,.228,d.y);
  vec3 hill_shade=mix(vec3(.097,.135,.142),vec3(.164,.152,.119),peak);
  vec3 ambient_sky=vec3(.194,.202,.205)*(.51+.513*wrap)*bounce;
  vec3 subsurface=vec3(.523,.411,.191)*rim*(.548+.651*peak);
  vec3 scattered=vec3(1.,.832,.51)*key*(.811+1.064*peak+1.619*inward);
  vec3 cloud=hill_shade*alpha+ambient_sky+subsurface*breeze+scattered*breeze;
  cloud+=alpha*(vec3(.075,.082,.079)*(.656+peak)+vec3(.077,.058,.024)*wrap*peak);
  cloud+=alpha*(vec3(.136,.107,.068)*peak+vec3(.834,.72,.462)*inward);
  cloud=mix(cloud,vec3(.511,.55,.669)*alpha,.741*veil);
  sky=sky*(1.-fade*alpha)+cloud*fade;
 }
 // Progressive colour separation across the dome. The reflected sky
 // seen in a pane is evaluated along that pane's own view vector.
 float tint=(1.-veil*.86);
 vec3 sunwash=mix(vec3(.767,.952,1.123),vec3(1.122,.924,.746),smoothstep(.075,.912,aureole));
 sky*=mix(vec3(1.),sunwash,tint);
 float aureole_phase=exp2(-a*18.6);
 sky+=vec3(.241,.102,.021)*aureole_phase*tint;
 // A shallow marine layer hides the panorama seam and warms towards the sun.
 // Use the same angular response in the water and the facade captures.
 float mist=exp2(-h*16.8)*(1.-veil*.77);
 vec3 haze=mix(vec3(.415,.529,.614),vec3(.947,.662,.396),smoothstep(.04,.88,aureole));
 sky=mix(sky,haze,.57*mist*(1.-exp2(-a*48.)));
 float bank_edge=cover*(1.-cover)*hem*smoothstep(.018,.128,h);
 sky+=vec3(.139,.093,.052)*bank_edge*(.16+.84*aureole)*(1.-veil);
 return min(sky,vec3(12.));
}
