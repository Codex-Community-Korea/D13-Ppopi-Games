shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;

uniform vec4 tint : source_color;
uniform int shape = 0;
varying float turn;

float noise_at(vec2 v) {
	vec3 p = fract(vec3(v.xyx) * vec3(.1025,.1167,.154));
	p += dot(p, p.zyx+35.37);
	return fract((p.x+p.z)*p.y);
}
float field(vec2 p) {
	vec2 i=floor(p), t=fract(p);
	t = t*t*(3.0-2.0*t);
	return mix(mix(noise_at(i),noise_at(i+vec2(1,0)),t.x),
		mix(noise_at(i+vec2(0,1)),noise_at(i+1.),t.x),t.y);
}
void vertex(){
	vec3 center=MODELVIEW_MATRIX[3].xyz;
	turn = atan(MODEL_MATRIX[0].y,MODEL_MATRIX[0].x);
	vec2 p = vec2(VERTEX.x*length(MODEL_MATRIX[0].xyz), VERTEX.y*length(MODEL_MATRIX[1].xyz));
	vec2 axis=vec2(cos(turn),sin(turn));
	POSITION=PROJECTION_MATRIX*vec4(center+vec3(axis*p.x+vec2(-axis.y,axis.x)*p.y,0.),1.);
}
void fragment(){
	vec2 q=2.*(UV-.5);
	float r=dot(q,q);
	float a=0.;
	vec3 c=tint.rgb;
	if(shape==0){
		a=exp(-5.3*r)*(1.-smoothstep(.62,1.,r));
	} else if(shape==1) {
		vec2 v=q*2.65+turn*4.35;
		float f=field(v)*.6 + field(v*2.25)*.28 + field(v*5.)*.12;
		a=(1.-smoothstep(.03,.81,r+.63*(f-.55)))*(.29+.89*f);
		c*=.81+.32*f;
	} else if(shape==2) {
		float len = 1.-UV.y;
		float width=.045+len*.89;
		float band = 1.-smoothstep(.26,1.,abs(q.x)/width);
		a=band*pow(1.-len,1.44)*smoothstep(0.,.038,len);
	} else if(shape==3) {
		a=1.-smoothstep(.935,1.,r);
	} else if(shape==4) {
		float f=field(6.*q+turn*9.);
		a=(1.-smoothstep(.02,1.,r))*(.16+.84*f);
	}
	ALBEDO=c;
	ALPHA=a*tint.a;
}
