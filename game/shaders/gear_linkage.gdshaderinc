// The mesh is in metres, +Z aft. One hinge per truck, in airframe space.
// Keep tyre, rim and strut rigid even at intermediate deployment.
void fold_gear(inout vec3 p, inout vec3 n, int family, float down) {
 bool nose=p.z<14.;
 if(family==5 && !nose) p.z+=4.26; // shared A320 undercarriage to A321 station
 if(down>=.99999) return;
 bool body_truck=(family==7 && abs(p.x)<2.) || ((family==6 || family==8) && abs(p.x)<3.76);
 float u=clamp((1.-down-(nose?.09:0.))/(nose?.91:.96),0.,1.);
 float a=u*1.54;
 float pivot_y;
 if(nose) {
  pivot_y=family==0?2.99:family==1?2.78:family==2?2.43:family==3?2.29:family<=5?2.04:family==6?3.05:family==7?2.89:3.21;
 } else {
  pivot_y=family==0?4.54:family==1?4.38:family<=3?3.75:family<=5?2.78:family==6?4.58:family==7?4.08:5.52;
 }
 if(nose || body_truck) {
  float hub=nose?(family==0?5.05:family==1?6.31:family==2?7.09:family==3?5.83:family<=5?5.16:family==6?8.18:family==7?7.10:5.40):(family==6?33.35:family==7?33.04:36.85);
  float angle=nose?a:-a;
  mat2 rot=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
  vec2 h=vec2(pivot_y,hub);
  p.yz=h+rot*(p.yz-h);
  n.yz=rot*n.yz;
 } else {
  float hub=family==0?5.30:family==1?5.49:family==2?5.34:family==3?4.90:family<=5?3.795:family==6?5.50:family==7?5.34:6.23;
  float angle=-sign(p.x)*a;
  mat2 rot=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
  vec2 h=vec2(sign(p.x)*hub,pivot_y);
  p.xy=h+rot*(p.xy-h);
  n.xy=rot*n.xy;
 }
}
