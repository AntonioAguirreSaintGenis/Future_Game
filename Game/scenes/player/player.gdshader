shader_type canvas_item;

uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(0.6, 0.2, 0.9, 1.0);
uniform float max_tint : hint_range(0.0, 1.0) = 0.6;

void fragment() {
    vec4 tex = texture(TEXTURE, UV);
    vec3 tinted = mix(tex.rgb, flash_color.rgb, flash_amount * max_tint);
    COLOR = vec4(tinted, tex.a);
}