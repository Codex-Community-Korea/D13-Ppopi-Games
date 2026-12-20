shader_type spatial;
varying vec3 local;
uniform vec2 stride=vec2(0.);
void vertex(){
 local=VERTEX;
 // Only the coat moves. Both ends of the thigh stay rigidly on the joint axis.
 float a=mix(stride.x,stride.y,smoothstep(-.044,.044,VERTEX.x));
 float front=smoothstep(-.11,.01,-VERTEX.z*sign(a));
 float h=max(0.,.035-VERTEX.y)*front;
 float extension=smoothstep(.36,1.42,abs(a))*front;
 VERTEX.x*=1.+extension*.22*smoothstep(.06,.24,h);
 VERTEX.z-=h*sin(a)*1.22;
 VERTEX.y+=h*(1.-cos(a))*.94 + .095*extension*smoothstep(.025,.105,h);
}
void fragment(){
 vec3 q=local*630.;
 float fleck=fract(sin(dot(floor(q),vec3(13.1,49.7,27.9)))*3451.);
 float weave=sin(q.x+q.z+q.y)*sin(q.y-q.x);
 ALBEDO=pow(COLOR.rgb,vec3(.73))*(1.08+.21*(fleck-.5)+.055*weave);
    if(!OUTPUT_IS_SRGB) ALBEDO=pow(ALBEDO,vec3(2.2));
 ROUGHNESS=.86;
 SPECULAR=.23;
}
