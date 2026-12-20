shader_type spatial;
render_mode diffuse_lambert;
varying vec3 world_point;
varying vec3 face;
varying vec3 paint;

float fleck(vec2 p){
	vec3 v=fract(vec3(p.xyx)*vec3(.107,.115,.137));
	v+=dot(v,v.yzx+31.57);
	return fract((v.x+v.y)*v.z);
}
float value(vec2 p){
	vec2 cell=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(fleck(cell),fleck(cell+vec2(1,0)),f.x),mix(fleck(cell+vec2(0,1)),fleck(cell+1.),f.x),f.y);
}
void vertex(){
	world_point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	paint=COLOR.rgb;
}
void fragment(){
	vec2 q=abs(face.y)>.65?world_point.xz:(abs(face.x)>.65?world_point.zy:world_point.xy);
	float nearby=1.-smoothstep(.9,4.,length(VERTEX));
	float brush=value(q*vec2(4.5,26.))-.5;
	float boards=value(q*vec2(39.,726.)+brush*1.97)-.5;
	float scuff=value(q*vec2(1.9,3.2))-.5;
	vec3 tint=paint*(.985+.09*brush+.14*scuff+.15*nearby*boards);
	ALBEDO=OUTPUT_IS_SRGB?tint:pow(tint,vec3(2.2));
	ROUGHNESS=.85;
	SPECULAR=.23;
}
