// The birds and bats you see (birds.gd): a flat silhouette whose wings beat (or are held out to glide). Each
// bird is one instance of a MultiMesh; its custom data says x: where it is in its wingbeat (0-1), y: how hard
// it beats them (0 gliding .. 1), z: how far its wings are raised while it glides (a gull's V, a swallow's
// flat glide). UV.x runs 0 at the body to 1 at a wingtip, so the wing bends up most towards its tip.
// A MultiMesh with instance colours (the small birds) draws a robin where the colour's alpha is 0: warm
// brown, with an orange breast on the front of the body.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled, shadows_disabled;

uniform vec3 colour : source_color = vec3(0.05, 0.05, 0.06);
uniform float flap_hz = 4.0;
uniform float flap = 0.9;  // how far a wingbeat raises the wingtip, per metre out from the body

varying float v_robin;
varying float v_breast;

void vertex() {
	float w = UV.x;
	v_robin = 1.0 - COLOR.a;
	v_breast = (1.0 - smoothstep(0.05, 0.2, w)) * smoothstep(-0.01, 0.03, -VERTEX.z);
	float beat = sin((TIME * flap_hz + INSTANCE_CUSTOM.x) * 6.2832);
	float lift = beat * flap * INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.z;
	float out_m = abs(VERTEX.x);
	VERTEX.y += out_m * lift * (0.35 + 0.65 * w);
	VERTEX.x *= 1.0 - 0.18 * abs(lift) * w;  // a raised wing reaches less far out
}

void fragment() {
	vec3 robin = mix(vec3(0.27, 0.19, 0.12), vec3(0.86, 0.36, 0.1), v_breast);
	ALBEDO = mix(colour, robin, v_robin);
	ROUGHNESS = 1.0;
}
