shader_type sky;
uniform vec3 high : source_color;
uniform vec3 middle : source_color;
uniform vec3 rim : source_color;
uniform vec3 sun_color : source_color;
uniform vec3 toward;
uniform float sky_clock;
uniform float power;

float hash(vec2 v) {
	vec3 p = fract(v.xyx * vec3(.1064,.101,.135));
	p += dot(p,p.yzx+32.73);
	return fract((p.x+p.z)*p.y);
}
float noise(vec2 p) {
	vec2 a=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(a),hash(a+vec2(1,0)),f.x),mix(hash(a+vec2(0,1)),hash(a+1.),f.x),f.y);
}
void sky(){
	vec3 v=EYEDIR;
	float h=max(.0,v.y);
	float towards=clamp(dot(v,normalize(toward)),0.,1.);
	vec2 p=v.xz*vec2(1.8,5.1)/(.19+max(-.10,v.y))+vec2(74.+sky_clock*.037,17.);
	float cloud=.56*noise(p)+.25*noise(2.3*p)+.12*noise(p*5.)+.07*noise(p*10.1);
	float mask=smoothstep(.17,.83,cloud);
	vec3 base=mix(rim,middle,smoothstep(-.02,.245,h));
	base=mix(base,high,smoothstep(.12,.5,h));
	vec3 lit=base*(1.11-.48*mask)+(.25+.54*power)*sun_color*pow(towards,12.);
	lit+=sun_color*pow(towards,76.)*(.38+power*.62)*(.77-.68*mask);
	lit+=sun_color*power*1.35*smoothstep(.99934,.99947,towards)*(.87-.42*mask);
	lit=mix(lit,middle*.58,smoothstep(.02,.58,-v.y));
	COLOR=lit;
}
