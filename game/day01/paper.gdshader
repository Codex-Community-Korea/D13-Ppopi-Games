shader_type spatial;
render_mode cull_disabled;
uniform sampler2D press : source_color, filter_linear;
uniform float curl;
uniform float offset;
uniform float gust;
varying float relief;

float shape(vec2 uv) {
	float crease = (.00087 - .0014 * abs(uv.x-.5))*exp(-abs(uv.y-.51)*54.);
	float lift = pow(uv.x,5.)*pow(1.-uv.y,4.);
	float ripple = sin(uv.x*9.+uv.y*2.+offset)*.00067 + sin(uv.x*3.14)*.00079;
	return lift*(.003+gust*.016)+crease+ripple;
}
void vertex(){
	float h=shape(UV);
	VERTEX.y+=h+curl*.0027*pow(1.-UV.x,5.);
	relief=clamp(1.-(shape(UV+vec2(.016,.012))-h)*260.,.69,1.2);
}
float scatter(vec2 p){
	return fract(52.982*fract(dot(p,vec2(.06711,.005837))));
}
void fragment(){
	vec3 paper=texture(press,UV).rgb;
	vec2 edge=min(UV,1.-UV);
	float rim = smoothstep(0.,.12,min(edge.x,edge.y));
	float tooth=scatter(floor(UV*vec2(1100.,1500.)));
	vec3 shade=mix(vec3(.86,.79,.69),vec3(1.),.37+.63*rim);
	ALBEDO=paper*shade*(.94+.108*tooth)*relief;
	ROUGHNESS=.96;
	SPECULAR=.08;
}
