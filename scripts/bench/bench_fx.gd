class_name BenchFx
extends RefCounted
## (Dec 8, Rauel: "maximize the visuals for this sequel") The extra looks the
## Ultra tier is made of, each one a separate switch, so the bench can time
## every one on its own and all together. The bench build only measures them;
## the Ultra build will put the winning ones behind Settings > Quality.
##
## ssil  Screen-space bounced light, with the ambient occlusion made stronger.
## vol   Volumetric fog: the sun shows up as shafts through the canopy.
## dof   Depth of field that blurs the far distance, so the track reads like a
##       model on a table. (Godot's blur works by distance, not as a flat band
##       like a tilt-shift lens: a true band would be an extra screen pass.)
## ssr   Screen-space reflections (measured; shipped off until the weather job).

const UPGRADES := ["ssil", "vol", "dof", "ssr"]
const NAMES := {
	"ssil": "Bounced light + stronger ambient occlusion",
	"vol": "Volumetric fog and sun shafts",
	"dof": "Far-distance blur (tilt-shift look)",
	"ssr": "Screen-space reflections",
}

## The Environment properties the switches change (the on/off flags that
## Settings decides per quality are left to it).
const ENV_KEYS := [
	"ssao_radius", "ssao_intensity", "ssao_power", "ssao_detail", "ssao_light_affect",
	"ssil_radius", "ssil_intensity", "ssil_sharpness", "ssil_normal_rejection",
	"volumetric_fog_density", "volumetric_fog_albedo", "volumetric_fog_emission",
	"volumetric_fog_anisotropy", "volumetric_fog_length", "volumetric_fog_detail_spread",
	"volumetric_fog_gi_inject", "volumetric_fog_ambient_inject",
	"ssr_enabled", "ssr_max_steps", "ssr_fade_in", "ssr_fade_out", "ssr_depth_tolerance",
]


## Remember an Environment's own values once (it is shared by every copy of
## the track that loads), and give them back before each new step.
static func reset(we: WorldEnvironment, sun: DirectionalLight3D) -> void:
	var env := we.environment if we else null
	if env:
		if not env.has_meta("bench_orig"):
			var d := {}
			for k in ENV_KEYS:
				d[k] = env.get(k)
			env.set_meta("bench_orig", d)
		var orig: Dictionary = env.get_meta("bench_orig")
		for k in orig:
			env.set(k, orig[k])
	if we:
		we.camera_attributes = null
	if sun:
		if not sun.has_meta("bench_orig_vol"):
			sun.set_meta("bench_orig_vol", sun.light_volumetric_fog_energy)
		sun.light_volumetric_fog_energy = float(sun.get_meta("bench_orig_vol"))


## Switch on the listed upgrades (ids from UPGRADES) in this track.
static func apply(we: WorldEnvironment, sun: DirectionalLight3D, ups: Array, far_blur_m: float = 55.0) -> void:
	if we == null or we.environment == null:
		return
	var env := we.environment
	if "ssil" in ups:
		# Full-size bounced light and occlusion, a little wider and stronger.
		RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_ULTRA, false, 0.5, 3, 50.0, 300.0)
		RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_HIGH, false, 0.5, 4, 50.0, 300.0)
		env.ssao_enabled = true
		env.ssao_radius = env.ssao_radius * 1.25
		env.ssao_intensity = env.ssao_intensity * 1.2
		env.ssil_enabled = true
		env.ssil_radius = 5.0
		env.ssil_intensity = 1.0
	if "vol" in ups:
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.006
		env.volumetric_fog_albedo = Color(1.0, 0.97, 0.9)
		env.volumetric_fog_emission = Color(0, 0, 0)
		env.volumetric_fog_anisotropy = 0.7
		env.volumetric_fog_length = 96.0
		env.volumetric_fog_detail_spread = 2.0
		if sun:
			sun.light_volumetric_fog_energy = 1.15
	if "dof" in ups:
		var ca := CameraAttributesPractical.new()
		ca.dof_blur_far_enabled = true
		ca.dof_blur_far_distance = far_blur_m
		ca.dof_blur_far_transition = 90.0
		ca.dof_blur_amount = 0.07
		we.camera_attributes = ca
	if "ssr" in ups:
		env.ssr_enabled = true
		env.ssr_max_steps = 64
		env.ssr_fade_in = 0.15
		env.ssr_fade_out = 2.0
		env.ssr_depth_tolerance = 0.2


## The anti-aliasing choices the bench compares. "default" is what the game
## ships today: the project's own setting, MSAA 4x on every PC quality.
static func apply_aa(vp: Viewport, aa: String) -> void:
	var shipped := int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d", 0))
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	match aa:
		"off":
			vp.msaa_3d = Viewport.MSAA_DISABLED
		"fxaa":
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		"msaa8":
			vp.msaa_3d = Viewport.MSAA_8X
		_:
			vp.msaa_3d = shipped as Viewport.MSAA


static func aa_text(aa: String) -> String:
	match aa:
		"off": return "no anti-aliasing"
		"fxaa": return "FXAA only"
		"msaa8": return "MSAA 8x"
	return "MSAA 4x (as shipped)"
