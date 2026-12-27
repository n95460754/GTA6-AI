shader_type spatial;
// Emissive trim: signs glow softly by day and strongly at night. base = share of light kept by day.
global uniform float night;
uniform float base = 0.35;
uniform float power = 3.2;
void fragment() { ALBEDO = COLOR.rgb * 0.5; ROUGHNESS = 0.4; EMISSION = COLOR.rgb * mix(base, power, night); }
