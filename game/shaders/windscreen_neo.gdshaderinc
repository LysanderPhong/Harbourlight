// Port and starboard windshield, sliding pane and fixed quarter light.
// Both the pressure shell and a separate laminated glass surface call this.
// x = signed perimeter distance, y = mullion distance, in metres.
vec2 neo_panes(vec3 v,float angle,int model_id){
 float s=abs(v.x);
 float dz=model_id==4?.0:.033;
 float z=v.z;
 float sill=4.136+dz+.111*smoothstep(.0,.81,s)-.084*smoothstep(.80,1.42,s);
 float crown=4.755+dz-.054*smoothstep(.0,.88,s)+.044*smoothstep(.85,1.3,s);
 float along=clamp((v.y-sill)/(crown-sill),.0,1.);
 float aft=3.48-.171*along;
 vec2 dist=vec2(z-aft,abs(v.y-(sill+crown)*.5)-(crown-sill)*.5)+.085;
 float edge0=length(max(dist,vec2(.0)))+min(.0,max(dist.x,dist.y))-.085;
 float bar=min(s-.035,abs((angle-.914)*1.24+.117*along)-.034);
 bar=min(bar,abs(z-2.686+.053*along)-.031);
 return vec2(edge0,bar);
}
