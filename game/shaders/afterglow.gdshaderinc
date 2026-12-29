// A shared linear radiance for the sky, harbour and glazing. Cloud detail
// comes from the photographed sky. The warm band only reaches the west.
vec3 blue_panorama(vec3 src,float height,float west){
 float y=dot(src,vec3(.23,.68,.09));
 float rim=exp2(-height*7.35);
 vec3 light=mix(vec3(.011,.042,.119),vec3(.25,.397,.528),rim);
 vec3 cloud=mix(vec3(.074,.202,.459),vec3(.481,.693,.893),rim);
 return light+cloud*(y*.82)+vec3(.414,.199,.048)*west*rim*rim*(.38+.59*y);
}
