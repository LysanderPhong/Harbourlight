shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform float service_time=0.;
uniform float night=.0;
varying flat float cycle;
varying flat float channel;
varying flat float housing;
void vertex(){
 cycle=mod(service_time+34.*INSTANCE_CUSTOM.r,34.);
 channel=UV2.x;
 housing=UV2.y;
}
float stroke(vec2 p,vec2 a,vec2 b){
 vec2 ap=p-a;
 vec2 ab=b-a;
 return length(ap-ab*clamp(dot(ap,ab)/max(.00001,dot(ab,ab)),.0,1.));
}
float pedestrian(vec2 q,bool walk){
 float stride=walk?1.:.0;
 float head=length(q-vec2(.118*stride,-.619))-.144;
 float body=stroke(q,vec2(stride*.08,-.345),vec2(-stride*.058,.146))-.149;
 float hand=1.;
 float leg=1.;
 for(int i=0;i<2;i++){
  float s=i==0?-1.:1.;
  vec2 elbow=vec2(s*mix(.231,.325,stride),-.135);
  vec2 wrist=elbow+vec2(mix(.012*s,s*.146,stride),mix(.311,.021-s*.113,stride));
  hand=min(hand,stroke(q,vec2(stride*.044+.115*s,-.314),elbow));
  hand=min(hand,stroke(q,elbow,wrist));
  vec2 knee=vec2(s*(.112+stride*.126),.368);
  vec2 foot=knee+vec2(s*.14*stride,.319);
  leg=min(leg,stroke(q,vec2(-.034*stride+s*.063,.086),knee));
  leg=min(leg,stroke(q,knee,foot));
  leg=min(leg,stroke(q,foot,foot+vec2(.063,.0)));
 }
 return min(min(body,head),min(hand-.064,leg-.084));
}
void fragment(){
 bool car=channel<2.5;
 bool button=channel>4.5;
 bool walk=channel>3.5&&channel<4.5;
 bool red=channel<.5||(channel>2.5&&channel<3.5);
 bool amber=channel>.5&&channel<1.5;
 bool passage=cycle>=16.82&&cycle<31.4;
 bool blinking=cycle>=26.67&&fract((cycle-26.67)*1.79)>.516;
 bool on=car?(red?cycle>=15.75:amber?(cycle>=13.&&cycle<15.75)||cycle>=32.25:cycle<13.):(walk?passage&&!blinking:!passage);
 vec2 p=UV*2.-1.;
 float radius=length(p);
 if(housing<.5&&radius>1.)discard;
 float size=clamp(length(fwidth(p)),.006,.328);
 float shape=1.;
 if(!car&&!button){
  shape=1.-smoothstep(-size*.41,size*.41,pedestrian(p,walk));
  shape=mix(shape,.352,smoothstep(.184,.328,size));
 }
 float aperture=1.-smoothstep(.87,1.026,radius);
 vec2 dots=fract(p*13.25)-.5;
 float led=mix(1.-smoothstep(.173,.48,length(dots)),.603,smoothstep(.011,.097,size));
 vec3 filter_color=red?vec3(1.,.011,.004):amber?vec3(1.,.274,.003):vec3(.003,1.,.218);
 if(button)filter_color=vec3(.817,.064,.008);
 float active_light=on?1.:.0;
 float focus=clamp(dot(normalize(VIEW),NORMAL),.0,1.);
 float flare=aperture*active_light*mix(.765,1.,focus);
 ALBEDO=vec3(.0127,.0178,.022)*(.411+led*.82)+filter_color*shape*.035;
 EMISSION=filter_color*(.526*led+.742)*shape*flare*mix(2.765,1.95,night);
 ROUGHNESS=.217;
 SPECULAR=.44;
 METALLIC=.142;
}
