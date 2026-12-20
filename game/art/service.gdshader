shader_type spatial;
uniform sampler2D skin_map : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 dye : source_color;
uniform bool skin;
uniform bool leather;
uniform bool veteran;
varying vec3 local;
void vertex(){local=VERTEX*1000.;}
float grain(vec3 p){
	p=fract(p*.1031);
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
void fragment(){
	float g=grain(floor(local*1.8));
	float x=abs(local.x), y=local.y;
	if(skin){
		vec3 c=texture(skin_map,UV).rgb*vec3(.99,.92,.88);
		float beard=smoothstep(36.,65.,-local.z)*(1.-smoothstep(38.+.64*x,46.+.69*x,y));
		float cheek=exp(-pow(abs(x-44.)*.05,2.)-pow(abs(y-99.)*.056,2.));
		float socket=exp(-pow(abs(x-32.)*.055,2.)-pow(abs(y-123.)*.08,2.));
		c*=1.-.33*socket;
		c*=mix(vec3(1.),vec3(1.02,.87,.83),cheek);
		if(veteran){
			float crease=abs(y-113.-.014*(x-34.)*(x-34.));
			c*=1.-.28*exp(-crease*crease)*smoothstep(12.,24.,x)*(1.-smoothstep(44.,58.,x));
			c*=1.-.29*exp(-pow(abs(x-18.+.48*(y-82.)),2.))*smoothstep(50.,59.,y)*(1.-smoothstep(82.,91.,y));
		}
		ALBEDO=mix(c,c*vec3(.37,.45,.5),beard*(veteran?.93:.56))*(.92+.16*g);
		ROUGHNESS=.58;
		SPECULAR=.27;
	}else if(leather){
		float scuff=.5+.5*sin(local.y*.33+sin(local.x*.26)+local.z*.12);
		ALBEDO=dye.rgb*(.885+.19*g+.04*scuff);
		ROUGHNESS=.50+.17*g+.025*scuff;
		SPECULAR=.29;
	}else{
		float weave=(1.-smoothstep(.4,1.1,length(fwidth(local))))*sin((local.x+local.z)*4.+local.y*3.)*cos(local.y*5.);
		ALBEDO=dye.rgb*(.89+.17*g+.045*weave+.013*sin(local.y*.21+local.x*.06));
		ROUGHNESS=.86;
		SPECULAR=.18;
	}
}



