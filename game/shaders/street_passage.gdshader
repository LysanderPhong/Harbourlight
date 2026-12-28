shader_type spatial;
render_mode cull_disabled;
varying vec3 position_m;
void vertex() {
 position_m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
 vec3 p = position_m;
 if (!FRONT_FACING) { NORMAL = -NORMAL; }
 float along = p.x + p.z;
 float joint = abs(fract(along * 0.425) - 0.5);
 float row = abs(fract(p.y * 1.25) - 0.5);
 float edge = min(joint,row);
 float blur = max(fwidth(along)*0.45,0.002);
 float seam = smoothstep(0.002,0.006+blur,edge);
 vec3 paint = vec3(0.24,0.266,0.275) * mix(0.66,1.0,seam);
 if (UV.x<0.5) {
  float rib = abs(fract((p.x+p.z)*0.68)-0.5);
  paint = vec3(0.135,0.155,0.166) * mix(0.55,1.0,smoothstep(0.005,0.03+blur,rib));
 } else if (UV.x<1.5) {
  paint = vec3(0.074,0.096,0.115);
 } else if (UV.x<2.5) {
  paint = vec3(0.58,0.315,0.067);
 } else if (UV.x>3.5) {
  paint = vec3(0.7,0.79,0.8);
  EMISSION = vec3(1.28,1.07,0.79);
 }
 ROUGHNESS = 0.78;
 ALBEDO = paint;
}
