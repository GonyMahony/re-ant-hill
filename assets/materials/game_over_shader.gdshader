shader_type canvas_item;

uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear;

uniform float fade : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec4 col = texture(SCREEN_TEXTURE, SCREEN_UV); //reads screen below

    // Luminance grayscale
    float gray = dot(col.rgb, vec3(0.299, 0.587, 0.114));

    // Mix color → grayscale based on fade
    vec3 result = mix(col.rgb, vec3(gray), fade);

    COLOR = vec4(result, col.a);
}
