shader_type canvas_item;
render_mode unshaded;

uniform sampler2D image : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float amount;
uniform float sun;
uniform float halation;
uniform float exposure;

void fragment() {
	// Leave the text layer untouched. The filtered colour recedes as the
	// letterbox opens and the real player's camera takes over.
	vec3 original=textureLod(image,SCREEN_UV,0.).rgb;
	vec3 soft=textureLod(image,SCREEN_UV,3.2).rgb;
	vec3 air=textureLod(image,SCREEN_UV,5.4).rgb;
	float y=dot(original,vec3(.24,.65,.11));
	float glow=smoothstep(.48,.95,dot(soft,vec3(.35,.51,.14)));
	vec3 color = mix(original,vec3(y),.05);
	color = mix(color,color*color*(3.-2.*color),.28);
	color += (vec3(.012,.025,.033)-vec3(.01,.0,.0)*sun)*pow(1.-y,2.);
	color += vec3(.035,.006,-.034)*sun*smoothstep(.15,.83,y);
	color += (1.-color)*halation*(.19*soft*glow+.22*air*air)*vec3(1.,.89,.73);
	COLOR=vec4(mix(original,color*exposure,amount),1.);
}
