shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D map_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform int surface_kind=0;
uniform vec4 dye:source_color=vec4(1.);
uniform float reaction=0.;
uniform vec2 gaze=vec2(0.0);
varying vec3 local;
varying vec3 normal_local;
void vertex(){
    if(surface_kind==1){
        vec3 pivot=vec3(sign(VERTEX.x)*.02873,.11041,-.08173);
        vec3 p=VERTEX-pivot;
        vec2 a=gaze*.079;
        p.xz=mat2(vec2(cos(a.x),sin(a.x)),vec2(-sin(a.x),cos(a.x)))*p.xz;
        p.yz=mat2(vec2(cos(a.y),sin(a.y)),vec2(-sin(a.y),cos(a.y)))*p.yz;
        VERTEX=p+pivot;
    }
    local=VERTEX*1000.0;
    normal_local=NORMAL;
}
float hash21(vec2 p){
    vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
    q+=dot(q,q.yzx+33.33);
    return fract((q.x+q.y)*q.z);
}
float value_noise(vec2 p){
    vec2 a=floor(p), b=fract(p);
    b=b*b*(3.-2.*b);
    return mix(mix(hash21(a),hash21(a+vec2(1,0)),b.x),
               mix(hash21(a+vec2(0,1)),hash21(a+vec2(1,1)),b.x),b.y);
}
float bell(float x,float w){ return exp(-x*x/(w*w)); }
void fragment(){
    vec3 c=dye.rgb;
    vec3 n=NORMAL;
    float spec=.19;
    float rough=.65;
    vec2 st=local.xy+vec2(.41,.17)*local.z;
    float mm=length(fwidth(local));
    float near_fade=1.-smoothstep(.3,1.85,mm);
    if(surface_kind==0 || surface_kind==4){
        c=texture(map_tex,UV).rgb*vec3(1.01,1.0,.98);
        vec2 p=vec2(local.x+sign(local.x)*(.64*local.z+60.),local.y+.04*local.z);
        p.x=mix(local.x,p.x,smoothstep(23.,66.,abs(local.x)));
        float mottling=value_noise(p*.14)+.53*value_noise(p*.5)+.26*value_noise(p*1.2)-.89;
        float pores=(value_noise(p*3.4)-.5)*near_fade;
        float grime=value_noise(p*.047)+.4*value_noise(p*.23)+.23*value_noise(p*.95);
        float dirt=smoothstep(1.02,1.44,grime);
        c*=1.+.045*mottling+.039*pores;
        c*=1.-vec3(.035,.043,.041)*dirt;
        c.r+=.022*mottling;
        n=normalize(n+vec3(pores,near_fade*(value_noise(p*3.4+7.)-.5),0.)*.048);
        rough=.56+.078*mottling+.09*pores;
        spec=.21;
        if(surface_kind==0){
            float mask=smoothstep(40.,72.,-local.z);
            float cheek=bell(abs(local.x)-32.,21.)*bell(local.y-89.,10.)*mask;
            c*=1.-vec3(.12,.16,.18)*smoothstep(.78,.96,value_noise(p*1.03))*cheek;
            c*=1.-bell(local.y-168.,17.)*.17-bell(local.y-17.,19.)*.23;
            float socket=bell(abs(local.x)-27.,16.)*bell(local.y-110.,9.)*mask;
            c*=1.-socket*.2;
            float beard=bell(local.y-37.,26.)*mask*(1.-bell(local.x,20.)*bell(local.y-50.,7.));
            c*=1.-vec3(.095,.066,.041)*beard*(.68+1.4*pores);
            c*=1.-.14*bell(local.y-102.,4.)*bell(abs(local.x)-29.,15.)*mask;
            float crease=bell(abs(local.x)-21.+(local.y-60.)*.52,1.6)*bell(local.y-63.,12.);
            c*=1.-reaction*.17*crease*mask;
            c*=1.-.21*bell(local.y-164.,16.)*mask;
            c*=1.-.53*bell(local.y-48.,3.1)*bell(local.x,17.)*mask*smoothstep(-101.,-94.,local.z);
            rough-=.068*bell(local.x,13.)*bell(local.y-87.,16.)*mask;
        }
    }else if(surface_kind==1){
        vec4 sample_eye=texture(map_tex,UV);
        if(sample_eye.a<.48)discard;
        c=mix(vec3(dot(sample_eye.rgb,vec3(.25,.6,.15))),sample_eye.rgb,.58);
        vec2 q=vec2(local.x-sign(local.x)*28.73,local.y-110.41)-gaze;
        float r=length(q-vec2(-1.65,1.15));
        c*=1.02-.32*smoothstep(.5,5.3,q.y+.021*q.x*q.x)-.24*smoothstep(7.,13.,abs(q.x));
        EMISSION=vec3(.66,.78,.89)*(1.-smoothstep(.36,1.12,r))*(1.-smoothstep(1.4,3.2,length(VERTEX)));
        spec=.28;rough=.31;
    }else if(surface_kind==2){
        float fiber=UV.x*173.+.41*sin(13.*UV.y+UV.x*20.);
        float fade=1.-smoothstep(.35,2.4,fwidth(fiber));
        float strand=value_noise(vec2(fiber,UV.y*2.));
        float band=bell(UV.y-.43,.2);
        c*=.61+.56*value_noise(vec2(fiber*.27,UV.y*3.))+.54*(strand-.5)*fade;
        c=max(c*vec3(1.03,1.07,1.10),vec3(.018,.007,.004))*(.94+.46*(strand-.5));
        n=normalize(n+vec3(.17*(strand-.5)*fade,.05*(strand-.5),0.));
        rough=.56+.2*(strand-.5)-band*.09;
        spec=.16;
    }else{
        vec2 p=vec2(local.x+.46*local.z,local.y+.34*local.z);
        float grain=value_noise(p*.85)-.5;
        float weave=sin(p.x*3.2+p.y*1.9)*sin(p.y*3.4-p.x*1.7);
        float wool=value_noise(p*.16)+.6*value_noise(p*.041)-.8;
        float fade=1.-smoothstep(.24,1.35,mm);
        c*=.88+.061*wool+fade*(.23*grain+.071*weave);
        if(surface_kind==3){
            float seam=bell(abs(local.x)-155.,6.)*bell(local.y-290.,115.);
            c*=1.-.18*seam;
            c*=1.-.22*bell(local.x,78.)*bell(local.y-421.,30.);
        }
        n=normalize(n+vec3(grain,wool*.6,0.)*.13*fade);
        rough=.83;spec=.105;
    }
    NORMAL=n;
    ALBEDO=max(c,vec3(.001));
    ROUGHNESS=rough;
    SPECULAR=spec;
}






