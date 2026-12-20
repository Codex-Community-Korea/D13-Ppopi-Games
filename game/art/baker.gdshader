shader_type spatial;
uniform float stride=0.;
varying vec3 p;
void vertex(){p=VERTEX; VERTEX.z-=max(0.,.04-p.y)*max(0.,stride*clamp(-p.x*7.,-1.,1.))*smoothstep(-.02,.16,-p.z);}
float grain(vec3 v){
 vec3 t=fract(v*.1031);
 t+=dot(t,t.yzx+33.33);
 return fract((t.x+t.y)*t.z);
}
float dust(vec3 v){
 vec3 i=floor(v),f=smoothstep(vec3(0.),vec3(1.),fract(v));
 vec3 a=vec3(1,0,0),b=a.zxy,c=a.yzx;
 return mix(mix(mix(grain(i),grain(i+a),f.x),mix(grain(i+b),grain(i+b+a),f.x),f.y),mix(mix(grain(i+c),grain(i+c+a),f.x),mix(grain(i+b+c),grain(i+b+c+a),f.x),f.y),f.z);
}
void fragment(){
 float g=grain(floor(p*820.));
 float q=dust(p*17.)*.5+dust(p*48.)*.3+dust(p*135.)*.2;
 vec3 dye=pow(COLOR.rgb,vec3(.69));
 float chalk=smoothstep(.57,.85,q+.11*(g-.5));
 ALBEDO=mix(dye*(.78+.085*g+.19*q),vec3(.93,.89,.81),chalk*.23);
    if(!OUTPUT_IS_SRGB) ALBEDO=pow(ALBEDO,vec3(2.2));
 ROUGHNESS=.89;
}
