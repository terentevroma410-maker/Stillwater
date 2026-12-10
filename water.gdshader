shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 water_color : source_color = vec4(0.0156863, 0.0392157, 0.0705882, 1.0);
uniform float wave_height = 0.045;
uniform float wave_frequency = 0.075;
uniform float wave_speed = 0.35;

void vertex() {
    float a = sin((VERTEX.x + TIME * wave_speed) * wave_frequency) * 0.55;
    float b = cos((VERTEX.z - TIME * wave_speed * 0.8) * wave_frequency * 1.3) * 0.45;
    VERTEX.y += (a + b) * wave_height;
}

void fragment() {
    float ripple = sin(UV.x * 92.0 + TIME * 0.7) * cos(UV.y * 78.0 - TIME * 0.5);
    ALBEDO = water_color.rgb + vec3(0.012, 0.022, 0.03) * max(ripple, 0.0);
    METALLIC = 0.58;
    ROUGHNESS = 0.12;
    SPECULAR = 0.8;
}