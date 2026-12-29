// Keep the panorama's cloud texture, but compress red in the sky and
// its reflections. The last amber light only reaches low western clouds.
vec3 blue_panorama(vec3 src,float height,float west){
 float y=dot(src,vec3(.23,.68,.09));
 float rim=exp2(-height*12.);
 vec3 tint=mix(vec3(.092,.318,.874),vec3(.565,.858,1.123),rim);
 vec3 air=vec3(.005,.021,.066)+y*tint;
 return air+vec3(.37,.119,.009)*west*rim*rim*(.24+.76*y);
}
