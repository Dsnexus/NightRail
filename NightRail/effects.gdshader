shader_type canvas_item;
// The translucent six-cell FX atlas has thin atmospheric haze at its edges.
// Feather only that texture in the compositor. Leave actor alpha unchanged.
void fragment(){
	if(abs(TEXTURE_PIXEL_SIZE.x-1.0/1536.0)<0.0000001 && abs(TEXTURE_PIXEL_SIZE.y-1.0/1024.0)<0.0000001){
		vec2 local=fract(UV*vec2(3.,2.));
		float opacity=texture(TEXTURE,UV).a;
		vec2 distance_to_edge=min(local,vec2(1.0)-local);
		COLOR.a*=smoothstep(0.36,0.77,opacity)*smoothstep(0.0,0.018,min(distance_to_edge.x,distance_to_edge.y));
	}
}
