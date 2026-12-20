shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D map_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform int surface_kind=0;
uniform vec3 grief=vec3(0.);
uniform vec2 gaze=vec2(0.0);
varying vec3 local;
varying vec3 normal_local;
void vertex(){
    if(surface_kind==1){
        vec3 pivot=vec3(sign(VERTEX.x)*.02715,.1149,-.074);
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
    vec3 c=COLOR.rgb;
    vec3 n=NORMAL;
    float spec=.19;
    float rough=.65;
    vec2 st=local.xy+vec2(.41,.17)*local.z;
    float mm=length(fwidth(local));
    float near_fade=1.-smoothstep(.3,1.85,mm);
    if(surface_kind==0 || surface_kind==4){
        if(surface_kind==0)c=texture(map_tex,UV).rgb*vec3(1.08,1.07,1.052);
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
            c*=1.-bell(local.y-153.,21.)*.27-bell(local.y-17.,19.)*.23;
            float socket=bell(abs(local.x)-27.,16.)*bell(local.y-115.,9.)*mask;
            c*=1.-socket*.14;
            if(grief.x>0.){
                float x=abs(local.x);
                float h=110.-local.y;
                float flush=socket+.65*cheek+.77*mask*bell(x,13.)*bell(h-26.,11.);
                c*=1.+vec3(.105,-.20,-.19)*grief.x*flush;
                float end=(local.x>0.?grief.y:grief.z)*65.;
                float dx=x-25.-.17*h-1.4*sin(.13*h+sign(local.x));
                float wet=mask*smoothstep(-1.,4.,h)*(1.-smoothstep(end-1.,end+1.,h))*smoothstep(0.,4.,end);
                float line=wet*bell(dx,1.13);
                float drop=wet*bell(dx,1.55)*bell(h-end+1.,2.45);
                float gleam=wet*bell(dx+.45,.38)*(.09+.16*value_noise(local.xy*.27));
                c*=1.-.20*line;
                c+=vec3(.83,.93,1.)*(gleam+.38*drop*bell(dx-.43,.58));
                rough=mix(rough,.13,max(line,drop));
                spec+=.39*line;
            }
            c*=1.-.53*bell(local.y-51.,3.1)*bell(local.x,17.)*mask*smoothstep(-101.,-94.,local.z);
            rough-=.068*bell(local.x,13.)*bell(local.y-87.,16.)*mask;
        }
    }else if(surface_kind==1){
        vec4 sample_eye=texture(map_tex,UV);
        if(sample_eye.a<.48)discard;
        c=mix(vec3(dot(sample_eye.rgb,vec3(.25,.6,.15))),sample_eye.rgb,.58);
        vec2 q=vec2(local.x-sign(local.x)*27.15,local.y-114.9)-gaze;
        float r=length(q-vec2(-1.65,1.15));
        c*=1.02-.32*smoothstep(.5,5.3,q.y+.021*q.x*q.x)-.24*smoothstep(7.,13.,abs(q.x));
        EMISSION=vec3(.66,.78,.89)*(1.-smoothstep(.36,1.12,r))*(1.-smoothstep(1.4,3.2,length(VERTEX)));
        spec=.28;rough=.31;
    }else if(surface_kind==2){
        float v=1.-UV.y;
        float u=UV.x;
        float strand=u+.009*sin(v*8.+u*3.)+.005*sin(v*14.+u*15.);
        float fine=1.-smoothstep(.006,.06,abs(dFdx(u))+abs(dFdy(u)));
        float thread=value_noise(vec2(strand*95.,v*3.6));
        float ribbon=value_noise(vec2(strand*27.,v*2.5));
        float body=value_noise(vec2(strand*9.,v*3.));
        float tone=.44+.7*body+.48*(ribbon-.5)+fine*.81*(thread-.5);
        c*=tone*vec3(.9,.94,.98);
        if(u>=0.){
            float side=abs(fract(u)-.5)*2.;
            float edge=smoothstep(.48,1.,side);
            float tips=smoothstep(.73,1.,v);
            if(thread*.61+ribbon*.39<(.07+.42*edge+.35*tips)*fine)discard;
            c*=1.-.16*edge;
        }
        rough=.57+.22*(ribbon-.5);
        spec=.145;
        n=normalize(n+vec3(.12*(thread-.5)*fine,.04*(body-.5),0.));
    }else{
        vec2 p=UV*357.143;
        float yarn=.5+.5*sin((p.x+p.y)*3.55+.28*sin(p.y*3.));
        float thread=value_noise(p*2.15);
        float wool=value_noise(p*.34)+.5*value_noise(p*.89)-.75;
        float stain=value_noise(p*.026)+.55*value_noise(p*.09)+.3*value_noise(p*.34);
        float mud=smoothstep(1.06,1.52,stain);
        c*=.84+.124*wool+.19*(value_noise(p*.039)-.5)+near_fade*(.15*(yarn-.5)+.29*(thread-.5));
        c=mix(c,vec3(.215,.175,.13),mud*.145);
        n=normalize(n+vec3(wool,thread-.5,0.)*.19*near_fade);
        rough=.87;spec=.12;
    }
    NORMAL=n;
    c=max(c,vec3(.001));
    ALBEDO=OUTPUT_IS_SRGB || surface_kind==0 || surface_kind==1 ? c : pow(c,vec3(2.2));
    ROUGHNESS=rough;
    SPECULAR=spec;
}



