shader_type canvas_item;
uniform float intensity:hint_range(0.0, 1.0, 0.1) = 0.5;
uniform float speed:hint_range(0.0, 10.0, 0.1) = 2.0;

void fragment() {
    if (texture(TEXTURE, UV).a == 1.0)
    COLOR *= vec4(intensity * abs(sin(TIME * speed)) + 0.5,intensity *  abs(sin(TIME * speed)) + 0.5,intensity *  abs(sin(TIME * speed)) + 0.5, 1.0);
}