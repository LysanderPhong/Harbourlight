shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
instance uniform float bay_range=134.;
void vertex(){
 // Return the relief into its parent wall before the display cell unloads.
 float d=length(MAIN_CAM_INV_VIEW_MATRIX[3].xyz-MODEL_MATRIX[3].xyz);
 float retreat=smoothstep(.66*bay_range,bay_range,d);
 VERTEX.z-=.932*retreat/max(.001,length(MODEL_MATRIX[2].xyz));
}
void fragment(){
 ALBEDO=COLOR.rgb;
 ROUGHNESS=.732-.548*COLOR.a;
 METALLIC=.279*COLOR.a;
 SPECULAR=.147+.322*COLOR.a;
 if(COLOR.a>.945)EMISSION=COLOR.rgb*1.43;
}
