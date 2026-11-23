shader_type canvas_item;
render_mode blend_mix;

uniform bool selected = false;
uniform vec4 outline_color : source_color = vec4(0.25, 1.0, 0.85, 1.0);
uniform float thickness = 2.0;
uniform float pulse_speed = 2.2;

void fragment() {
    vec4 base = texture(TEXTURE, UV);
    if (!selected) {
        COLOR = base;
    } else {
        vec2 px = TEXTURE_PIXEL_SIZE * thickness;
        float near_alpha = 0.0;
        near_alpha = max(near_alpha, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
        near_alpha = max(near_alpha, texture(TEXTURE, UV + vec2(-px.x, 0.0)).a);
        near_alpha = max(near_alpha, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
        near_alpha = max(near_alpha, texture(TEXTURE, UV + vec2(0.0, -px.y)).a);
        near_alpha = max(near_alpha, texture(TEXTURE, UV + vec2(px.x, px.y)).a);
        near_alpha = max(near_alpha, texture(TEXTURE, UV + vec2(-px.x, px.y)).a);
        near_alpha = max(near_alpha, texture(TEXTURE, UV + vec2(px.x, -px.y)).a);
        near_alpha = max(near_alpha, texture(TEXTURE, UV + vec2(-px.x, -px.y)).a);
        float rim = (1.0 - step(0.1, base.a)) * step(0.1, near_alpha);
        float pulse = 0.70 + 0.30 * sin(TIME * pulse_speed);
        vec4 glow = vec4(outline_color.rgb, rim * outline_color.a * pulse);
        COLOR = vec4(mix(glow.rgb, base.rgb, base.a), max(base.a, glow.a));
    }
}