shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment(){
	vec2 p = floor(UV * vec2(26.,42.))/vec2(26.,42.);
	float h=1.-p.y;
	float k=TIME*7.-h*6.;
	float x=p.x-.5+.09*sin(k)*h+.045*sin(2.1*k)*h;
	float edge=abs(x)*2.3 + pow(h,1.35) + sin(p.x*19.+k)*.14 + .12*cos(p.x*33.-k*1.3);
	edge+=max(0.,.18-h)*2.;
	if(edge>.87) discard;
	ALBEDO = edge<.38 ? vec3(6.,3.1,.7) : (edge<.66 ? vec3(4.,.81,.025) : vec3(2.5,.16,.012));
	ALPHA=smoothstep(0.,.13,h);
}
