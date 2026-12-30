class_name SkyEnv
extends Node3D
## Day-night cycle, weather, sun/moon lights, sky shader, fog and post processing.

signal day_rolled(day_number)
signal weather_changed(name)

const DAY_LENGTH := 720.0
const WEATHER := {
	"clear": {"cloud": 0.16, "rain": 0.0, "mist": 0.0, "fog": 0.0013, "label": "Clear"},
	"cloudy": {"cloud": 0.60, "rain": 0.0, "mist": 0.0, "fog": 0.0024, "label": "Cloudy"},
	"rain": {"cloud": 0.88, "rain": 1.0, "mist": 0.25, "fog": 0.0038, "label": "Rain"},
	"storm": {"cloud": 1.0, "rain": 1.0, "mist": 0.35, "fog": 0.0050, "label": "Thunderstorm"},
	"mist": {"cloud": 0.50, "rain": 0.0, "mist": 1.0, "fog": 0.0082, "label": "Mist"},
}

var sun: DirectionalLight3D
var moon: DirectionalLight3D
var env: Environment
var we: WorldEnvironment
var sky_mat: ShaderMaterial
var time_of_day := 0.36
var time_flow := true
var day := 1
var weather := "clear"
var cloud := 0.16
var rain := 0.0
var mist := 0.0
var fog_density := 0.0013
var flash := 0.0
var wind := 0.35
var quality := 2
var night_f := 0.0
var sun_elev := 0.5
var horizon_col := Color(0.6, 0.74, 0.9)


func _ready() -> void:
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("cloud_noise", load("res://assets/textures/cloud_noise.png"))
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL

	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 0.95
	env.glow_bloom = 0.06
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.glow_hdr_threshold = 0.95
	env.glow_hdr_scale = 2.2
	env.set_glow_level(1, 0.0)
	env.set_glow_level(2, 0.6)
	env.set_glow_level(3, 1.0)
	env.set_glow_level(4, 0.8)
	env.set_glow_level(5, 0.4)
	env.ssao_enabled = false
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.8
	env.ssao_power = 1.5
	env.ssao_light_affect = 0.15
	env.fog_enabled = true
	env.fog_sky_affect = 0.35
	env.fog_aerial_perspective = 0.45
	env.fog_sun_scatter = 0.22
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.10
	env.adjustment_contrast = 1.06
	env.adjustment_brightness = 1.0
	we = WorldEnvironment.new()
	we.environment = env
	we.name = "WorldEnvironment"
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 95.0
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_fade_start = 0.85
	sun.shadow_bias = 0.035
	sun.shadow_normal_bias = 1.2
	sun.shadow_blur = 1.7
	sun.light_angular_distance = 1.35
	sun.light_cull_mask = 0xFFFFF
	add_child(sun)

	moon = DirectionalLight3D.new()
	moon.name = "Moon"
	moon.shadow_enabled = false
	moon.light_color = Color(0.55, 0.68, 1.0)
	moon.light_energy = 0.0
	add_child(moon)

	_apply_visuals(0.0)
	set_quality(int(Game.settings["quality"]))


func set_weather(w: String, instant := false) -> void:
	if not WEATHER.has(w):
		return
	weather = w
	if instant:
		cloud = float(WEATHER[w]["cloud"])
		rain = float(WEATHER[w]["rain"])
		mist = float(WEATHER[w]["mist"])
		fog_density = float(WEATHER[w]["fog"])
	weather_changed.emit(w)


func lightning(strength := 1.0) -> void:
	flash = maxf(flash, strength)


func is_night() -> bool:
	return sun_elev < -0.03


func set_time(t: float) -> void:
	time_of_day = fposmod(t, 1.0)


func advance_time(delta: float) -> void:
	if not time_flow:
		return
	time_of_day += delta / DAY_LENGTH
	if time_of_day >= 1.0:
		time_of_day -= 1.0
		day += 1
		day_rolled.emit(day)


func set_quality(q: int) -> void:
	quality = clampi(q, 0, 2)
	var vp := get_viewport()
	if vp != null:
		vp.scaling_3d_scale = [0.72, 0.88, 1.0][quality]
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		vp.msaa_3d = Viewport.MSAA_DISABLED
	env.glow_enabled = quality >= 1
	# SSAO is a Forward+ feature; the Mobile renderer ignores it.
	env.ssao_enabled = false
	sun.shadow_enabled = true
	# Low: 2 cascades (cheap). Medium and High: 4 cascades.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if quality == 0 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = [46.0, 70.0, 100.0][quality]
	var atlas: int = [1024, 2048, 4096][quality]
	RenderingServer.directional_shadow_atlas_set_size(atlas, true)
	if world_ref != null:
		world_ref.set_quality(quality)


var world_ref: World = null


func _process(delta: float) -> void:
	advance_time(delta)
	_apply_visuals(delta)


func _apply_visuals(delta: float) -> void:
	var w: Dictionary = WEATHER[weather]
	# smooth weather values
	var k := clampf(delta * 0.45, 0.0, 1.0)
	cloud = move_toward(cloud, float(w["cloud"]), maxf(delta * 0.06, absf(float(w["cloud"]) - cloud) * k) + 0.0001)
	rain = move_toward(rain, float(w["rain"]), delta * 0.25)
	mist = move_toward(mist, float(w["mist"]), delta * 0.12)
	fog_density = move_toward(fog_density, float(w["fog"]), delta * 0.0006 + 0.00001)
	flash = maxf(0.0, flash - delta * 3.2)

	var ang := (time_of_day - 0.25) * TAU
	var sdir := Vector3(cos(ang) * 0.92, sin(ang), 0.38 + 0.12 * sin(ang)).normalized()
	sun_elev = sdir.y
	var mdir := Vector3(-sdir.x * 0.7, absf(sdir.y) * 0.5 + 0.35, -0.55).normalized()
	if sdir.y > 0.0:
		mdir = Vector3(-sdir.x * 0.5, -sdir.y, -0.6).normalized()
	sun.global_transform = Transform3D(Basis.looking_at(-sdir, Vector3.UP), Vector3.ZERO)
	moon.global_transform = Transform3D(Basis.looking_at(-mdir, Vector3.UP), Vector3.ZERO)

	var day_f := clampf((sun_elev + 0.06) / 0.26, 0.0, 1.0)
	var dusk_f := clampf(1.0 - absf(sun_elev) / 0.24, 0.0, 1.0)
	night_f = 1.0 - clampf((sun_elev + 0.16) / 0.20, 0.0, 1.0)
	var overcast := clampf((cloud - 0.35) / 0.6, 0.0, 1.0)

	var zen: Color = Color(0.09, 0.26, 0.62).lerp(Color(0.012, 0.018, 0.05), night_f).lerp(Color(0.17, 0.20, 0.44), dusk_f * 0.75)
	var hor: Color = Color(0.60, 0.74, 0.90).lerp(Color(0.035, 0.05, 0.10), night_f).lerp(Color(0.98, 0.52, 0.28), dusk_f * 0.85)
	var sun_col: Color = Color(1.0, 0.93, 0.82).lerp(Color(1.0, 0.50, 0.24), dusk_f)
	# desaturate under heavy cloud
	var gz := zen.get_luminance()
	var gh := hor.get_luminance()
	zen = zen.lerp(Color(gz, gz, gz * 1.06), overcast * 0.5)
	hor = hor.lerp(Color(gh, gh, gh * 1.05), overcast * 0.55)
	horizon_col = hor

	sky_mat.set_shader_parameter("zenith_color", zen)
	sky_mat.set_shader_parameter("horizon_color", hor)
	sky_mat.set_shader_parameter("ground_color", Color(0.05, 0.055, 0.06).lerp(Color(0.012, 0.014, 0.02), night_f))
	sky_mat.set_shader_parameter("sun_color", sun_col)
	sky_mat.set_shader_parameter("moon_dir", mdir)
	sky_mat.set_shader_parameter("cloud_cover", cloud)
	sky_mat.set_shader_parameter("star_amount", 1.0 - overcast * 0.7)
	sky_mat.set_shader_parameter("night", night_f)
	sky_mat.set_shader_parameter("flash", flash)

	sun.light_color = sun_col.lerp(Color(0.8, 0.86, 1.0), clampf(flash, 0.0, 1.0) * 0.5)
	sun.light_energy = 1.55 * day_f * (1.0 - 0.60 * overcast) + flash * 2.6
	moon.light_energy = 0.30 * night_f * (1.0 - 0.45 * overcast) + flash * 0.4
	moon.visible = moon.light_energy > 0.01

	env.ambient_light_energy = lerpf(1.05, 0.95, night_f) * (1.0 - 0.18 * overcast) + flash * 1.5
	env.ambient_light_color = Color(1, 1, 1)
	env.fog_light_color = hor.lerp(Color(0.55, 0.60, 0.68), overcast * 0.35)
	env.fog_light_energy = lerpf(1.15, 0.30, night_f) * (1.0 - 0.15 * overcast) + flash * 2.2
	env.fog_density = fog_density * (1.0 + night_f * 0.15)
	env.fog_sky_affect = 0.35 + overcast * 0.2
	env.fog_sun_scatter = 0.22 * day_f * (1.0 - overcast * 0.6)
	env.fog_height = 10.0 + mist * 12.0
	env.fog_height_density = mist * 0.09
	env.tonemap_exposure = 1.0 + night_f * 0.14 + dusk_f * 0.06
	env.adjustment_saturation = 1.10 - overcast * 0.14
	env.adjustment_contrast = 1.06 - overcast * 0.04
	env.glow_intensity = lerpf(0.55, 0.80, night_f)
	env.glow_strength = 0.95
	# water picks up the current sky colour, so dawn and dusk reflect in the lake
	if world_ref != null:
		world_ref.water_mat.set_shader_parameter("sky_tint", hor.lerp(Color(0.22, 0.26, 0.34), night_f * 0.75))
		world_ref.water_mat.set_shader_parameter("sun_glint", day_f)
