shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D map_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform int surface_kind=5;
void fragment(){
    float a=texture(map_tex,UV).a;
    ALPHA=a*(surface_kind==5?.75:.48);
    ALBEDO=mix(vec3(.38,.23,.15),vec3(.108,.054,.035),a);
    if(!OUTPUT_IS_SRGB) ALBEDO=pow(ALBEDO,vec3(2.2));
    ROUGHNESS=.86;
    SPECULAR=.09;
}
