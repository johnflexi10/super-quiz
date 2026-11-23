class_name StageController
extends Node3D

enum CameraMode {
	SPLASH,
	MENU,
	CHAR_SELECT,
	SHOP,
	LOBBY,
	QUESTION,
	REVEAL,
	SCOREBOARD,
	PODIUM_HERO,
	PODIUM,
	PROFILE,
	RANKING,
	HISTORY,
	SETTINGS,
}

const CHARACTER_RIG_SCENE := preload("res://scenes/characters/CharacterRig.tscn")
const PEDESTAL_MODEL := preload("res://assets/models/lobby_pedestal.glb")
const QUIZ_DESK_HOST := preload("res://assets/models/quiz_desk_host.glb")
const QUIZ_DESK_PLAYER := preload("res://assets/models/quiz_desk_player.glb")

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var camera: Camera3D = $Camera3D
@onready var key_light: DirectionalLight3D = $KeyLight
@onready var spot_left: SpotLight3D = $SpotLeft
@onready var spot_right: SpotLight3D = $SpotRight
@onready var stage_arena: Node3D = $StageArena
@onready var trophy_left: Node3D = $TrophyLeft
@onready var trophy_right: Node3D = $TrophyRight
@onready var logo_holder: Node3D = $LogoHolder
@onready var menu_hero_slot: Node3D = $MenuHeroSlot
@onready var lobby_slots_root: Node3D = $LobbySlots
@onready var podium_group: Node3D = $PodiumGroup
@onready var confetti_particles: GPUParticles3D = $ConfettiParticles

var _cam_mode: int = CameraMode.MENU
var _cam_target_pos: Vector3 = Vector3(0.0, 2.35, 6.2)
var _cam_target_look: Vector3 = Vector3(0.0, 1.3, -1.0)
var _cam_current_look: Vector3 = Vector3(0.0, 1.3, -1.0)
var _time_acc: float = 0.0
var _beam_speed_mult: float = 1.0

var _menu_hero_rig: CharacterController = null
var _hero_pedestal_model: Node3D = null
var _presenter_rig: CharacterController = null
var _presenter_label: Label3D = null
var _presenter_pedestal: Node3D = null
var _presenter_pedestal_model: Node3D = null
var _presenter_desk: Node3D = null
var _lobby_rigs: Array[CharacterController] = []
var _lobby_labels: Array[Label3D] = []
var _lobby_pedestals: Array[Node3D] = []
var _lobby_pedestal_models: Array[Node3D] = []
var _lobby_desks: Array[Node3D] = []
var _lobby_desk_lights: Array[OmniLight3D] = []
var _lobby_desk_bursts: Array[GPUParticles3D] = []
var _lobby_desk_states: Array[String] = []
var _active_player_count: int = 0
var _podium_rigs: Array[CharacterController] = []
var _podium_rank_labels: Array[Label3D] = []
var _podium_info_labels: Array[Label3D] = []
var _moving_beams: Array[Dictionary] = []
var _stage_sparkles: GPUParticles3D = null
var _arena_materials: Dictionary = {}
var _arch_nodes: Array[Node3D] = []
var _jumbotron_root: Node3D = null
var _jumbotron_screen_mat: StandardMaterial3D = null
var _jumbotron_frame_mat: StandardMaterial3D = null
var _jumbotron_emblem: Node3D = null
var _jumbotron_badge_mat: StandardMaterial3D = null
var _jumbotron_title_lbl: Label3D = null
var _jumbotron_sub_lbl: Label3D = null
var _jumbotron_light: OmniLight3D = null
var _jumbotron_bars_root: Node3D = null
var _jumbotron_bars: Array[MeshInstance3D] = []
var _jumbotron_bar_lbls: Array[Label3D] = []
var _jumbotron_tween: Tween = null
var _jumbotron_token: int = 0
var _light_cue_token: int = 0

const CAM_PRESETS := {
	CameraMode.SPLASH: { "pos": Vector3(0.0, 2.25, 7.6), "look": Vector3(0.0, 1.55, -0.6) },
	CameraMode.MENU: { "pos": Vector3(0.35, 1.95, 5.4), "look": Vector3(0.25, 1.35, -0.8) },
	CameraMode.CHAR_SELECT: { "pos": Vector3(-0.82, 1.63, 3.86), "look": Vector3(-0.76, 1.18, 0.20) },
	CameraMode.SHOP: { "pos": Vector3(-1.44, 1.66, 3.82), "look": Vector3(-0.68, 1.15, 0.14) },
	CameraMode.LOBBY: { "pos": Vector3(-0.05, 2.38, 7.65), "look": Vector3(-0.05, 1.12, 0.15) },
	CameraMode.QUESTION: { "pos": Vector3(-0.04, 2.04, 7.25), "look": Vector3(-0.04, 1.44, 0.10) },
	CameraMode.REVEAL: { "pos": Vector3(-0.04, 1.90, 6.55), "look": Vector3(-0.04, 1.30, 0.12) },
	CameraMode.SCOREBOARD: { "pos": Vector3(0.0, 3.15, 7.95), "look": Vector3(0.0, 1.22, -0.35) },
	CameraMode.PODIUM_HERO: { "pos": Vector3(0.0, 2.25, 6.3), "look": Vector3(0.0, 1.45, -0.2) },
	CameraMode.PODIUM: { "pos": Vector3(1.18, 2.38, 7.2), "look": Vector3(1.18, 1.42, -0.3) },
	CameraMode.PROFILE: { "pos": Vector3(2.35, 1.88, 4.95), "look": Vector3(0.85, 1.24, 0.25) },
	CameraMode.RANKING: { "pos": Vector3(2.80, 2.10, 5.15), "look": Vector3(1.55, 1.32, -1.25) },
	CameraMode.HISTORY: { "pos": Vector3(-2.55, 3.35, 6.35), "look": Vector3(0.0, 1.38, -0.85) },
	CameraMode.SETTINGS: { "pos": Vector3(-3.05, 2.48, 5.75), "look": Vector3(0.0, 1.48, -1.05) },
}

func _ready() -> void:
	_setup_arena_material_overrides()
	_setup_slots()
	_setup_moving_beams()
	_setup_confetti()
	_setup_stage_sparkles()
	_setup_lifeline_jumbotron()
	SettingsManager.graphics_changed.connect(_apply_graphics_quality)
	GameState.profile_updated.connect(_refresh_menu_hero)
	AudioManager.host_spoke.connect(_on_host_spoke)
	_apply_graphics_quality(SettingsManager.graphics_quality)
	set_camera_mode(CameraMode.SPLASH, true)
	_refresh_menu_hero()

func _setup_slots() -> void:
	# Menu / CharSelect hero character + showroom pedestal
	_hero_pedestal_model = PEDESTAL_MODEL.instantiate() as Node3D
	_hero_pedestal_model.position = Vector3(-1.38, 0.27, 0.20)
	_hero_pedestal_model.scale = Vector3(1.12, 1.15, 1.12)
	_hero_pedestal_model.visible = false
	menu_hero_slot.add_child(_hero_pedestal_model)
	_tint_mesh_emissive(_hero_pedestal_model, "PedestalRing", Color(1.0, 0.82, 0.20), Color(1.0, 0.74, 0.10), 1.45)

	_menu_hero_rig = CHARACTER_RIG_SCENE.instantiate() as CharacterController
	menu_hero_slot.add_child(_menu_hero_rig)
	_menu_hero_rig.position = Vector3(-1.38, 0.432, 0.20)
	_menu_hero_rig.rotation_degrees = Vector3(0.0, 18.0, 0.0)

	# Dedicated TV Show Presenter ("Léo") with dedicated golden host pedestal
	_presenter_pedestal = Node3D.new()
	_presenter_pedestal.name = "PresenterSlot"
	_presenter_pedestal.position = Vector3(-3.10, 0.27, 0.65)
	_presenter_pedestal.rotation_degrees = Vector3(0.0, 24.0, 0.0)
	add_child(_presenter_pedestal)

	_presenter_pedestal_model = PEDESTAL_MODEL.instantiate() as Node3D
	_presenter_pedestal_model.scale = Vector3(1.06, 1.12, 1.06)
	_presenter_pedestal.add_child(_presenter_pedestal_model)
	_tint_mesh_emissive(_presenter_pedestal_model, "PedestalRing", Color(1.0, 0.80, 0.16), Color(1.0, 0.72, 0.08), 1.40)

	_presenter_desk = QUIZ_DESK_HOST.instantiate() as Node3D
	_presenter_desk.visible = false
	_presenter_pedestal.add_child(_presenter_desk)

	_presenter_rig = CHARACTER_RIG_SCENE.instantiate() as CharacterController
	_presenter_rig.position = Vector3(0.0, 0.16, 0.0)
	_presenter_pedestal.add_child(_presenter_rig)
	_presenter_rig.apply_loadout({
		"character_id": "char_leo",
		"outfit_id": "outfit_gold_vip",
		"hair_id": "hair_default",
		"hat_id": "none",
		"glasses_id": "none",
	}, true)

	_presenter_label = Label3D.new()
	_presenter_label.visible = false
	_presenter_pedestal.add_child(_presenter_label)
	_presenter_pedestal.visible = false

	# 8 player lobby / match pedestals & quiz desks arranged in a clean TV-show arc
	for i in range(8):
		var slot := Node3D.new()
		slot.name = "PlayerSlot_%d" % i
		lobby_slots_root.add_child(slot)

		var ped := PEDESTAL_MODEL.instantiate() as Node3D
		slot.add_child(ped)
		_lobby_pedestals.append(slot)
		_lobby_pedestal_models.append(ped)

		var desk := QUIZ_DESK_PLAYER.instantiate() as Node3D
		desk.visible = false
		slot.add_child(desk)
		_lobby_desks.append(desk)
		_lobby_desk_states.append("default")

		var dlight := OmniLight3D.new()
		dlight.position = Vector3(0.0, 0.52, 0.56)
		dlight.omni_range = 1.65
		dlight.light_energy = 0.0
		dlight.light_color = Color(0.18, 0.85, 1.0)
		dlight.shadow_enabled = false
		desk.add_child(dlight)
		_lobby_desk_lights.append(dlight)

		var dburst := _create_desk_spark_burst()
		dburst.position = Vector3(0.0, 0.88, 0.22)
		desk.add_child(dburst)
		_lobby_desk_bursts.append(dburst)

		var rig := CHARACTER_RIG_SCENE.instantiate() as CharacterController
		rig.position = Vector3(0.0, 0.14, 0.0)
		slot.add_child(rig)
		_lobby_rigs.append(rig)

		var lbl := Label3D.new()
		lbl.visible = false
		slot.add_child(lbl)
		_lobby_labels.append(lbl)
		slot.visible = false

	# 3 Podium character slots matching podium_3d.glb (floor plate +0.08 + heights 1.35, 0.95, 0.70)
	var podium_offsets := [
		Vector3(0.0, 1.43, 0.0),
		Vector3(-1.75, 1.03, 0.0),
		Vector3(1.75, 0.78, 0.0),
	]
	var rank_positions := [
		Vector3(0.0, 1.02, 0.95),
		Vector3(-1.75, 0.77, 0.85),
		Vector3(1.75, 0.59, 0.81),
	]
	var info_positions := [
		Vector3(0.0, 0.47, 0.92),
		Vector3(-1.75, 0.35, 0.82),
		Vector3(1.75, 0.28, 0.78),
	]
	var rank_sizes := [44, 36, 30]
	var info_sizes := [32, 27, 22]
	for idx in range(3):
		var rig := CHARACTER_RIG_SCENE.instantiate() as CharacterController
		rig.position = podium_offsets[idx]
		podium_group.add_child(rig)
		_podium_rigs.append(rig)

		var r_lbl := Label3D.new()
		r_lbl.position = rank_positions[idx]
		r_lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		r_lbl.font_size = rank_sizes[idx]
		r_lbl.outline_size = 10
		r_lbl.modulate = Color(1.0, 0.94, 0.55, 1.0) if idx == 0 else Color.WHITE
		r_lbl.outline_modulate = Color(0.02, 0.04, 0.16, 1.0)
		podium_group.add_child(r_lbl)
		_podium_rank_labels.append(r_lbl)

		var i_lbl := Label3D.new()
		i_lbl.position = info_positions[idx]
		i_lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		i_lbl.font_size = info_sizes[idx]
		i_lbl.line_spacing = 2.0
		i_lbl.outline_size = 10
		i_lbl.modulate = Color(1.0, 0.99, 0.95, 1.0)
		i_lbl.outline_modulate = Color(0.03, 0.06, 0.22, 1.0)
		podium_group.add_child(i_lbl)
		_podium_info_labels.append(i_lbl)

func _setup_moving_beams() -> void:
	var beam_specs := [
		{ "pos": Vector3(-4.2, 6.3, -2.6), "col": Color(0.16, 0.72, 1.0, 1.0), "phase": 0.0, "target": Vector3(-1.4, 0.5, 0.4) },
		{ "pos": Vector3(-1.8, 6.5, -3.2), "col": Color(0.70, 0.22, 1.0, 1.0), "phase": 1.6, "target": Vector3(0.0, 0.8, 0.2) },
		{ "pos": Vector3(1.8, 6.5, -3.2), "col": Color(1.0, 0.74, 0.16, 1.0), "phase": 3.1, "target": Vector3(0.4, 0.8, 0.3) },
		{ "pos": Vector3(4.2, 6.3, -2.6), "col": Color(0.16, 0.72, 1.0, 1.0), "phase": 4.7, "target": Vector3(1.4, 0.5, 0.4) },
	]
	for i in range(beam_specs.size()):
		var spec: Dictionary = beam_specs[i]
		var pivot := Node3D.new()
		pivot.name = "MovingBeam_%d" % i
		pivot.position = spec["pos"]
		add_child(pivot)

		var spot := SpotLight3D.new()
		spot.light_color = spec["col"]
		spot.light_energy = 4.2
		spot.spot_range = 16.0
		spot.spot_angle = 20.0
		spot.spot_attenuation = 1.2
		pivot.add_child(spot)

		# Volumetric soft-edge light beam cone (pointing along -Z of pivot)
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.08
		cyl.bottom_radius = 1.45
		cyl.height = 9.0
		cyl.radial_segments = 24
		cyl.cap_top = false
		cyl.cap_bottom = false

		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;
uniform vec4 beam_color : source_color = vec4(0.2, 0.7, 1.0, 1.0);
void fragment() {
	float v_fade = smoothstep(0.0, 0.25, UV.y) * pow(1.0 - UV.y, 1.6);
	float edge = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.8);
	ALBEDO = beam_color.rgb;
	ALPHA = beam_color.a * v_fade * edge * 0.28;
}
"""
		var bmat := ShaderMaterial.new()
		bmat.shader = sh
		bmat.set_shader_parameter("beam_color", spec["col"])
		cyl.material = bmat

		var mesh_inst := MeshInstance3D.new()
		mesh_inst.mesh = cyl
		mesh_inst.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		mesh_inst.position = Vector3(0.0, 0.0, -4.5)
		mesh_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(mesh_inst)

		_moving_beams.append({
			"pivot": pivot,
			"spot": spot,
			"cone": mesh_inst,
			"mat": bmat,
			"phase": float(spec["phase"]),
			"lock_target": spec["target"],
			"current_target": spec["target"],
		})

func _setup_confetti() -> void:
	if confetti_particles == null:
		return
	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(4.5, 0.2, 2.0)
	mat.direction = Vector3(0.0, -1.0, 0.0)
	mat.spread = 35.0
	mat.initial_velocity_min = 1.5
	mat.initial_velocity_max = 3.8
	mat.gravity = Vector3(0.0, -3.2, 0.0)
	mat.angular_velocity_min = -180.0
	mat.angular_velocity_max = 180.0
	mat.scale_min = 0.08
	mat.scale_max = 0.16
	mat.color = Color(1.0, 0.82, 0.15, 1.0)
	confetti_particles.process_material = mat

	var quad := QuadMesh.new()
	quad.size = Vector2(0.18, 0.10)
	var qmat := StandardMaterial3D.new()
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	qmat.albedo_color = Color(1.0, 0.85, 0.2, 1.0)
	qmat.emission_enabled = true
	qmat.emission = Color(1.0, 0.78, 0.18, 1.0)
	qmat.emission_energy_multiplier = 1.6
	quad.material = qmat
	confetti_particles.draw_pass_1 = quad
	confetti_particles.emitting = false

func _setup_stage_sparkles() -> void:
	_stage_sparkles = GPUParticles3D.new()
	_stage_sparkles.name = "StageSparkles"
	_stage_sparkles.position = Vector3(0.0, 2.2, -0.5)
	_stage_sparkles.amount = 36
	_stage_sparkles.lifetime = 4.5
	_stage_sparkles.preprocess = 2.0

	var mat := ParticleProcessMaterial.new()
	mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	mat.emission_box_extents = Vector3(5.8, 2.6, 2.8)
	mat.direction = Vector3(0.0, 1.0, 0.0)
	mat.spread = 28.0
	mat.initial_velocity_min = 0.12
	mat.initial_velocity_max = 0.38
	mat.gravity = Vector3(0.0, 0.04, 0.0)
	mat.scale_min = 0.04
	mat.scale_max = 0.10
	mat.color = Color(0.55, 0.85, 1.0, 0.72)
	_stage_sparkles.process_material = mat

	var tex_sz := 32
	var b_img := Image.create(tex_sz, tex_sz, false, Image.FORMAT_RGBA8)
	var half_b := (tex_sz - 1) * 0.5
	for y in range(tex_sz):
		for x in range(tex_sz):
			var d := Vector2(float(x) - half_b, float(y) - half_b).length() / half_b
			var a := clampf(pow(1.0 - minf(d, 1.0), 2.2), 0.0, 1.0)
			b_img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	var b_tex := ImageTexture.create_from_image(b_img)

	var quad := QuadMesh.new()
	quad.size = Vector2(0.14, 0.14)
	var qmat := StandardMaterial3D.new()
	qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qmat.albedo_texture = b_tex
	qmat.albedo_color = Color(0.75, 0.90, 1.0, 0.72)
	qmat.emission_enabled = true
	qmat.emission = Color(0.45, 0.78, 1.0, 1.0)
	qmat.emission_texture = b_tex
	qmat.emission_energy_multiplier = 1.45
	quad.material = qmat
	_stage_sparkles.draw_pass_1 = quad
	_stage_sparkles.emitting = true
	add_child(_stage_sparkles)

func _process(delta: float) -> void:
	_time_acc += delta
	if logo_holder != null and logo_holder.visible:
		logo_holder.position.y = 2.25 + sin(_time_acc * 1.45) * 0.045
	# Smooth camera interpolation + subtle stage sway
	var sway := Vector3(sin(_time_acc * 0.45) * 0.08, cos(_time_acc * 0.6) * 0.03, 0.0)
	camera.position = camera.position.lerp(_cam_target_pos + sway, clampf(delta * 4.0, 0.0, 1.0))
	_cam_current_look = _cam_current_look.lerp(_cam_target_look, clampf(delta * 4.5, 0.0, 1.0))
	camera.look_at(_cam_current_look, Vector3.UP)

	# Sweep-and-pause TV studio moving-head spotlights ("movimenta e depois para")
	_update_stage_beams(delta)

func _update_stage_beams(delta: float) -> void:
	# 8.0s cycle: 0..4.0s sweeping across stage, 4.0..8.0s paused/locked onto focal point
	var cycle := fmod(_time_acc * _beam_speed_mult, 8.0)
	var is_paused := (cycle >= 4.0)
	for b in _moving_beams:
		var pivot: Node3D = b["pivot"]
		var lock_t: Vector3 = b["lock_target"]
		if _cam_mode == CameraMode.MENU:
			lock_t = Vector3(1.65, 1.0, 0.8) # Lock on Menu Hero
		elif _cam_mode in [CameraMode.CHAR_SELECT, CameraMode.SHOP]:
			lock_t = Vector3(-1.38, 1.1, 0.2) # Lock on Dressing/Boutique Hero
		elif _cam_mode == CameraMode.PODIUM or _cam_mode == CameraMode.PODIUM_HERO:
			lock_t = Vector3(0.0, 1.4, 0.3) # Lock on Podium Winner

		var desired: Vector3 = lock_t
		if not is_paused:
			var ph := float(b["phase"]) + _time_acc * 1.45 * _beam_speed_mult
			desired = Vector3(sin(ph) * 4.2, 0.4 + cos(ph * 0.7) * 0.6, 0.5 + cos(ph * 1.2) * 1.8)

		var cur: Vector3 = b["current_target"]
		var spd := (2.4 if is_paused else 3.8) * _beam_speed_mult
		cur = cur.lerp(desired, clampf(delta * spd, 0.0, 1.0))
		b["current_target"] = cur
		pivot.look_at(cur, Vector3.UP)
		var sp: SpotLight3D = b["spot"]
		var cone: MeshInstance3D = b["cone"]
		if sp != null:
			sp.light_energy = 5.4 if is_paused else 3.4
		if cone != null:
			cone.scale = Vector3(0.85, 1.0, 0.85) if is_paused else Vector3(1.05, 1.0, 1.05)

	if spot_left != null:
		spot_left.rotation_degrees.y = -18.0 if is_paused else (-18.0 + sin(_time_acc * 1.1 * _beam_speed_mult) * 16.0)
	if spot_right != null:
		spot_right.rotation_degrees.y = 18.0 if is_paused else (18.0 - sin(_time_acc * 1.1 * _beam_speed_mult) * 16.0)

func _setup_arena_material_overrides() -> void:
	if stage_arena == null:
		return
	_arena_materials.clear()
	_arch_nodes.clear()
	_collect_arena_meshes(stage_arena)

func _collect_arena_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.name.begins_with("MarqueeArch") or mi.name.begins_with("ArchBulb"):
			_arch_nodes.append(mi)
		if mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var base_mat := mi.mesh.surface_get_material(0) as StandardMaterial3D
			if base_mat != null:
				var mname := base_mat.resource_name
				if not _arena_materials.has(mname):
					_arena_materials[mname] = base_mat.duplicate() as StandardMaterial3D
				mi.set_surface_override_material(0, _arena_materials[mname])
	for child in node.get_children():
		_collect_arena_meshes(child)

func _apply_stage_theme(mode: int) -> void:
	# Dynamic 3D stage palette per screen & game mode so every area of the game has its own distinct 3D atmosphere!
	var sky_top := Color(0.03, 0.07, 0.28)
	var sky_hor := Color(0.20, 0.09, 0.44)
	var floor_dark := Color(0.025, 0.05, 0.18)
	var floor_mid := Color(0.04, 0.09, 0.30)
	var wall_dark := Color(0.02, 0.03, 0.12)
	var neon_a := Color(0.05, 0.72, 1.0)      # Primary LED towers & outer ring
	var neon_b := Color(0.74, 0.14, 1.0)      # Secondary LED towers & base ring
	var neon_gold := Color(1.0, 0.72, 0.10)   # Trim & inner ring
	var bulb_col := Color(1.0, 0.82, 0.24)
	var show_trophies := true
	var show_arch := true
	_beam_speed_mult = 1.0

	match mode:
		CameraMode.SPLASH:
			# Grand Showtime Opening: Warm Magenta, Royal Gold & Deep Velvet Purple
			sky_top = Color(0.14, 0.03, 0.28)
			sky_hor = Color(0.45, 0.10, 0.38)
			floor_dark = Color(0.07, 0.02, 0.15)
			floor_mid = Color(0.14, 0.04, 0.26)
			neon_a = Color(1.0, 0.78, 0.14)
			neon_b = Color(1.0, 0.20, 0.68)
			neon_gold = Color(1.0, 0.86, 0.28)
		CameraMode.MENU:
			# Classic TV Show Studio: Royal Navy, Electric Cyan & Gold
			sky_top = Color(0.03, 0.07, 0.28)
			sky_hor = Color(0.16, 0.10, 0.44)
			floor_dark = Color(0.025, 0.05, 0.18)
			floor_mid = Color(0.04, 0.10, 0.32)
			neon_a = Color(0.06, 0.76, 1.0)
			neon_b = Color(0.56, 0.20, 1.0)
			neon_gold = Color(1.0, 0.74, 0.12)
		CameraMode.CHAR_SELECT:
			# Dressing Room / Camarim Fashion Studio: Mint-Turquoise, Coral-Rose & Deep Teal (clean background without trophies/arch)
			sky_top = Color(0.02, 0.16, 0.24)
			sky_hor = Color(0.06, 0.34, 0.42)
			floor_dark = Color(0.02, 0.10, 0.16)
			floor_mid = Color(0.04, 0.18, 0.26)
			wall_dark = Color(0.02, 0.08, 0.14)
			neon_a = Color(0.12, 0.95, 0.82)
			neon_b = Color(1.0, 0.38, 0.64)
			neon_gold = Color(0.32, 0.96, 0.88)
			show_trophies = false
			show_arch = false
		CameraMode.SHOP:
			# VIP Luxury Boutique: Imperial Purple, Pure Gold & Ruby Velvet
			sky_top = Color(0.16, 0.04, 0.24)
			sky_hor = Color(0.38, 0.14, 0.42)
			floor_dark = Color(0.10, 0.03, 0.16)
			floor_mid = Color(0.18, 0.06, 0.28)
			wall_dark = Color(0.08, 0.02, 0.12)
			neon_a = Color(1.0, 0.78, 0.12)
			neon_b = Color(0.84, 0.24, 1.0)
			neon_gold = Color(1.0, 0.86, 0.24)
			show_trophies = false
			show_arch = true
		CameraMode.LOBBY:
			# Multiplayer Cyber-Arena Warmup: Neon Emerald Green & Electric Cyan
			sky_top = Color(0.02, 0.14, 0.18)
			sky_hor = Color(0.05, 0.32, 0.28)
			floor_dark = Color(0.02, 0.09, 0.12)
			floor_mid = Color(0.03, 0.16, 0.20)
			wall_dark = Color(0.01, 0.06, 0.09)
			neon_a = Color(0.12, 0.96, 0.56)
			neon_b = Color(0.08, 0.78, 1.0)
			neon_gold = Color(0.28, 1.0, 0.68)
		CameraMode.QUESTION:
			# Dynamically adapts to the active Game Mode!
			match GameState.current_mode:
				"survival":
					# High-Tension Survival Arena: Crimson Red, Fire Orange & Volcanic Dark Floor
					sky_top = Color(0.22, 0.02, 0.05)
					sky_hor = Color(0.48, 0.08, 0.06)
					floor_dark = Color(0.14, 0.02, 0.04)
					floor_mid = Color(0.24, 0.04, 0.06)
					wall_dark = Color(0.10, 0.01, 0.02)
					neon_a = Color(1.0, 0.18, 0.22)
					neon_b = Color(1.0, 0.54, 0.08)
					neon_gold = Color(1.0, 0.38, 0.10)
					bulb_col = Color(1.0, 0.45, 0.14)
					_beam_speed_mult = 1.35
				"duo":
					# 1v1 Versus Duo Arena: Hot Magenta vs Electric Cyan
					sky_top = Color(0.18, 0.02, 0.20)
					sky_hor = Color(0.42, 0.06, 0.34)
					floor_dark = Color(0.09, 0.02, 0.14)
					floor_mid = Color(0.18, 0.04, 0.26)
					wall_dark = Color(0.06, 0.01, 0.10)
					neon_a = Color(1.0, 0.22, 0.68)
					neon_b = Color(0.12, 0.88, 1.0)
					neon_gold = Color(1.0, 0.45, 0.82)
					bulb_col = Color(1.0, 0.56, 0.88)
					_beam_speed_mult = 1.60
				"blitz":
					# High-Voltage Blitz Arena: Laser Violet, Neon Lime & Hyper-Speed Spotlights
					sky_top = Color(0.12, 0.02, 0.28)
					sky_hor = Color(0.32, 0.06, 0.52)
					floor_dark = Color(0.06, 0.02, 0.16)
					floor_mid = Color(0.12, 0.04, 0.28)
					wall_dark = Color(0.05, 0.01, 0.12)
					neon_a = Color(0.45, 1.0, 0.16)
					neon_b = Color(0.88, 0.16, 1.0)
					neon_gold = Color(0.20, 0.96, 1.0)
					bulb_col = Color(0.55, 1.0, 0.25)
					_beam_speed_mult = 2.10
				_:
					# Classic Game Show Arena: Cobalt Blue, Solar Gold & Royal Indigo
					sky_top = Color(0.02, 0.08, 0.30)
					sky_hor = Color(0.10, 0.22, 0.52)
					floor_dark = Color(0.02, 0.06, 0.20)
					floor_mid = Color(0.04, 0.12, 0.36)
					neon_a = Color(0.10, 0.68, 1.0)
					neon_b = Color(1.0, 0.72, 0.12)
					neon_gold = Color(1.0, 0.82, 0.20)
		CameraMode.REVEAL:
			# Verdict Spotlight: Emerald Victory & Golden Amber
			sky_top = Color(0.02, 0.16, 0.14)
			sky_hor = Color(0.08, 0.34, 0.24)
			floor_dark = Color(0.02, 0.10, 0.10)
			floor_mid = Color(0.04, 0.18, 0.16)
			neon_a = Color(0.16, 0.96, 0.48)
			neon_b = Color(1.0, 0.78, 0.14)
			neon_gold = Color(1.0, 0.86, 0.24)
		CameraMode.SCOREBOARD:
			# Elevated Jumbotron Standings: Deep Indigo, Royal Gold & Cyan
			sky_top = Color(0.05, 0.05, 0.24)
			sky_hor = Color(0.18, 0.14, 0.46)
			floor_dark = Color(0.04, 0.04, 0.16)
			floor_mid = Color(0.08, 0.08, 0.28)
			neon_a = Color(1.0, 0.78, 0.16)
			neon_b = Color(0.22, 0.72, 1.0)
			neon_gold = Color(1.0, 0.84, 0.28)
		CameraMode.PODIUM_HERO, CameraMode.PODIUM:
			# Grand Champions Gala: Pure Imperial Gold, Warm Champagne & Royal Crimson
			sky_top = Color(0.18, 0.08, 0.04)
			sky_hor = Color(0.46, 0.24, 0.08)
			floor_dark = Color(0.12, 0.06, 0.03)
			floor_mid = Color(0.24, 0.13, 0.05)
			wall_dark = Color(0.10, 0.04, 0.02)
			neon_a = Color(1.0, 0.82, 0.18)
			neon_b = Color(1.0, 0.56, 0.12)
			neon_gold = Color(1.0, 0.90, 0.36)
			bulb_col = Color(1.0, 0.92, 0.48)
		CameraMode.PROFILE:
			# Player Lounge: Deep Sapphire & Aqua Emerald
			sky_top = Color(0.02, 0.12, 0.26)
			sky_hor = Color(0.06, 0.28, 0.44)
			floor_dark = Color(0.02, 0.08, 0.18)
			floor_mid = Color(0.04, 0.15, 0.30)
			neon_a = Color(0.14, 0.88, 0.96)
			neon_b = Color(0.18, 0.92, 0.58)
		CameraMode.RANKING:
			# Hall of Fame: Golden Trophy & Bronze Championship
			sky_top = Color(0.16, 0.10, 0.03)
			sky_hor = Color(0.40, 0.24, 0.06)
			floor_dark = Color(0.10, 0.06, 0.02)
			floor_mid = Color(0.20, 0.12, 0.04)
			neon_a = Color(1.0, 0.80, 0.16)
			neon_b = Color(0.96, 0.52, 0.14)
			neon_gold = Color(1.0, 0.88, 0.32)
		CameraMode.HISTORY:
			# Chronicle Dome: Deep Violet & Sunset Amber
			sky_top = Color(0.10, 0.04, 0.24)
			sky_hor = Color(0.28, 0.12, 0.44)
			floor_dark = Color(0.06, 0.03, 0.15)
			floor_mid = Color(0.12, 0.06, 0.26)
			neon_a = Color(0.72, 0.36, 1.0)
			neon_b = Color(1.0, 0.64, 0.22)
		CameraMode.SETTINGS:
			# Studio Control Room: Steel Slate & Silver Cyan
			sky_top = Color(0.04, 0.08, 0.14)
			sky_hor = Color(0.12, 0.20, 0.30)
			floor_dark = Color(0.03, 0.06, 0.10)
			floor_mid = Color(0.06, 0.11, 0.18)
			neon_a = Color(0.38, 0.82, 1.0)
			neon_b = Color(0.62, 0.74, 0.88)

	if trophy_left != null:
		trophy_left.visible = show_trophies
	if trophy_right != null:
		trophy_right.visible = show_trophies or (mode == CameraMode.RANKING)
	for an in _arch_nodes:
		if an != null:
			an.visible = show_arch

	if world_env != null and world_env.environment != null and world_env.environment.sky != null:
		var smat := world_env.environment.sky.sky_material as ProceduralSkyMaterial
		if smat != null:
			smat.sky_top_color = sky_top
			smat.sky_horizon_color = sky_hor
			smat.ground_bottom_color = floor_dark.darkened(0.35)
			smat.ground_horizon_color = sky_hor.darkened(0.20)

	if _arena_materials.has("Stage_FloorDark"):
		(_arena_materials["Stage_FloorDark"] as StandardMaterial3D).albedo_color = floor_dark
	if _arena_materials.has("Stage_FloorNavy"):
		(_arena_materials["Stage_FloorNavy"] as StandardMaterial3D).albedo_color = floor_mid
	if _arena_materials.has("Stage_WallDark"):
		(_arena_materials["Stage_WallDark"] as StandardMaterial3D).albedo_color = wall_dark
	if _arena_materials.has("Stage_NeonCyan"):
		var mc := _arena_materials["Stage_NeonCyan"] as StandardMaterial3D
		mc.albedo_color = neon_a
		mc.emission = neon_a
	if _arena_materials.has("Stage_NeonPurple"):
		var mp := _arena_materials["Stage_NeonPurple"] as StandardMaterial3D
		mp.albedo_color = neon_b
		mp.emission = neon_b
	if _arena_materials.has("Stage_NeonGold"):
		var mg := _arena_materials["Stage_NeonGold"] as StandardMaterial3D
		mg.albedo_color = neon_gold
		mg.emission = neon_gold
	if _arena_materials.has("Stage_MarqueeBulb"):
		var mb := _arena_materials["Stage_MarqueeBulb"] as StandardMaterial3D
		mb.albedo_color = bulb_col
		mb.emission = bulb_col

	if spot_left != null:
		spot_left.light_color = neon_a
	if spot_right != null:
		spot_right.light_color = neon_b
	for i in range(_moving_beams.size()):
		var bcol := neon_a if (i % 2 == 0) else (neon_gold if i == 2 else neon_b)
		var sp: SpotLight3D = _moving_beams[i]["spot"]
		var cone: MeshInstance3D = _moving_beams[i]["cone"]
		if sp != null:
			sp.light_color = bcol
		if cone != null and cone.mesh != null:
			var sm := cone.mesh.material as ShaderMaterial
			if sm != null:
				sm.set_shader_parameter("beam_color", bcol)

func set_camera_mode(mode: int, instant: bool = false) -> void:
	_cam_mode = mode
	var preset: Dictionary = CAM_PRESETS.get(mode, CAM_PRESETS[CameraMode.MENU])
	_cam_target_pos = preset["pos"]
	_cam_target_look = preset["look"]

	_apply_stage_theme(mode)

	# Toggle stage element visibility per mode
	var show_logo := mode in [CameraMode.MENU, CameraMode.HISTORY, CameraMode.SETTINGS]
	var show_hero := mode in [CameraMode.MENU, CameraMode.CHAR_SELECT, CameraMode.SHOP, CameraMode.PROFILE]
	var show_lobby := mode in [CameraMode.SPLASH, CameraMode.LOBBY, CameraMode.QUESTION, CameraMode.REVEAL, CameraMode.SCOREBOARD]
	var show_podium := mode in [CameraMode.PODIUM_HERO, CameraMode.PODIUM]
	var show_presenter := mode in [CameraMode.LOBBY, CameraMode.QUESTION, CameraMode.REVEAL, CameraMode.SCOREBOARD, CameraMode.PODIUM_HERO, CameraMode.PODIUM]

	logo_holder.visible = show_logo
	menu_hero_slot.visible = show_hero
	lobby_slots_root.visible = show_lobby
	podium_group.visible = show_podium
	var use_desks := is_desks_active()
	if mode != CameraMode.QUESTION:
		hide_lifeline_jumbotron(true)
	if _presenter_pedestal != null:
		_presenter_pedestal.visible = show_presenter
	if _presenter_pedestal_model != null:
		_presenter_pedestal_model.visible = not use_desks
	if _presenter_desk != null:
		_presenter_desk.visible = use_desks
	if _presenter_rig != null:
		_presenter_rig.position = Vector3(0.0, 0.0, -0.22) if use_desks else Vector3(0.0, 0.16, 0.0)

	for i in range(_lobby_rigs.size()):
		if i < _lobby_pedestal_models.size():
			_lobby_pedestal_models[i].visible = not use_desks
		if i < _lobby_desks.size():
			_lobby_desks[i].visible = use_desks
		_lobby_rigs[i].position = Vector3(0.0, 0.0, -0.22) if use_desks else Vector3(0.0, 0.14, 0.0)

	if mode == CameraMode.SPLASH:
		_setup_splash_showcase()
	else:
		var slot_count := _active_player_count if _active_player_count > 0 else GameState.lobby_players.size()
		_position_presenter(slot_count)
		_layout_lobby_slots(slot_count)

	if mode in [CameraMode.MENU, CameraMode.PROFILE]:
		if _hero_pedestal_model != null:
			_hero_pedestal_model.visible = (mode == CameraMode.PROFILE)
			if mode == CameraMode.PROFILE:
				_hero_pedestal_model.position = Vector3(1.65, 0.27, 0.8)
				_tint_mesh_emissive(_hero_pedestal_model, "PedestalRing", Color(0.14, 0.90, 0.96), Color(0.10, 0.84, 0.92), 1.45)
		_menu_hero_rig.position = Vector3(1.65, 0.432 if mode == CameraMode.PROFILE else 0.27, 0.8)
		_menu_hero_rig.rotation_degrees = Vector3(0.0, -24.0, 0.0)
		_menu_hero_rig.apply_loadout(GameState.get_equipped(), mode == CameraMode.MENU)
		_menu_hero_rig.play_animation("Confident", true)
	elif mode == CameraMode.CHAR_SELECT:
		if _hero_pedestal_model != null:
			_hero_pedestal_model.visible = true
			_hero_pedestal_model.position = Vector3(-1.38, 0.27, 0.20)
			_tint_mesh_emissive(_hero_pedestal_model, "PedestalRing", Color(0.16, 0.96, 0.84), Color(0.12, 0.92, 0.78), 1.48)
		_menu_hero_rig.position = Vector3(-1.38, 0.432, 0.20)
		_menu_hero_rig.rotation_degrees = Vector3(0.0, 14.0, 0.0)
		_menu_hero_rig.apply_loadout(GameState.get_equipped(), false)
		_menu_hero_rig.play_animation("Idle", true)
	elif mode == CameraMode.SHOP:
		if _hero_pedestal_model != null:
			_hero_pedestal_model.visible = true
			_hero_pedestal_model.position = Vector3(-1.38, 0.27, 0.20)
			_tint_mesh_emissive(_hero_pedestal_model, "PedestalRing", Color(1.0, 0.82, 0.16), Color(1.0, 0.74, 0.10), 1.55)
		_menu_hero_rig.position = Vector3(-1.38, 0.432, 0.20)
		_menu_hero_rig.rotation_degrees = Vector3(0.0, -18.0, 0.0)
		_menu_hero_rig.apply_loadout(GameState.get_equipped(), false)
		_menu_hero_rig.play_animation("Confident", true)

	if instant:
		camera.position = _cam_target_pos
		_cam_current_look = _cam_target_look
		camera.look_at(_cam_current_look, Vector3.UP)

func _refresh_menu_hero() -> void:
	if _menu_hero_rig != null:
		_menu_hero_rig.apply_loadout(GameState.get_equipped(), _cam_mode == CameraMode.MENU)

func play_hero_animation(anim_name: String) -> void:
	if _menu_hero_rig != null:
		_menu_hero_rig.play_animation(anim_name)

func rotate_hero(delta_deg: float) -> void:
	if _menu_hero_rig != null:
		_menu_hero_rig.rotation_degrees.y = wrapf(_menu_hero_rig.rotation_degrees.y + delta_deg, -180.0, 180.0)
	if _hero_pedestal_model != null:
		_hero_pedestal_model.rotation_degrees.y = wrapf(_hero_pedestal_model.rotation_degrees.y + delta_deg, -180.0, 180.0)

func reset_hero_rotation(deg: float = 14.0) -> void:
	if _menu_hero_rig != null:
		_menu_hero_rig.rotation_degrees.y = deg
	if _hero_pedestal_model != null:
		_hero_pedestal_model.rotation_degrees.y = 0.0

func is_hero_showing_back() -> bool:
	if _menu_hero_rig == null:
		return false
	var y_ang := wrapf(_menu_hero_rig.rotation_degrees.y, -180.0, 180.0)
	return absf(y_ang) > 95.0

func toggle_hero_back_view(instant: bool = false) -> bool:
	if _menu_hero_rig == null:
		return false
	var showing_back := not is_hero_showing_back()
	var target_y := -166.0 if showing_back else 14.0
	var target_ped_y := -180.0 if showing_back else 0.0
	if instant:
		_menu_hero_rig.rotation_degrees.y = target_y
		if _hero_pedestal_model != null:
			_hero_pedestal_model.rotation_degrees.y = target_ped_y
	else:
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_menu_hero_rig, "rotation_degrees:y", target_y, 0.34)
		if _hero_pedestal_model != null:
			tw.tween_property(_hero_pedestal_model, "rotation_degrees:y", target_ped_y, 0.34)
	return showing_back

func _setup_splash_showcase() -> void:
	var showcase := [
		{ "pos": Vector3(-3.65, 0.27, 0.78), "rot": 22.0, "anim": "Celebrate", "eq": {"character_id": "char_leo", "outfit_id": "outfit_neon_purple", "hair_id": "hair_default", "hat_id": "none", "glasses_id": "none"}, "mic": true },
		{ "pos": Vector3(-2.20, 0.27, 0.16), "rot": 12.0, "anim": "Idle", "eq": {"character_id": "char_luna", "outfit_id": "outfit_default", "hair_id": "hair_default", "hat_id": "none", "glasses_id": "none"}, "mic": false },
		{ "pos": Vector3(2.20, 0.27, 0.16), "rot": -12.0, "anim": "Idle", "eq": {"character_id": "char_rafa", "outfit_id": "outfit_neon_purple", "hair_id": "hair_default", "hat_id": "none", "glasses_id": "glasses_shades"}, "mic": false },
		{ "pos": Vector3(3.65, 0.27, 0.78), "rot": -22.0, "anim": "Celebrate", "eq": {"character_id": "char_mika", "outfit_id": "outfit_royal_blue", "hair_id": "hair_default", "hat_id": "none", "glasses_id": "none"}, "mic": false },
	]
	for i in range(8):
		var slot := _lobby_pedestals[i]
		if i < showcase.size():
			var s: Dictionary = showcase[i]
			slot.visible = true
			slot.position = s["pos"]
			slot.rotation_degrees = Vector3(0.0, float(s["rot"]), 0.0)
			_lobby_rigs[i].apply_loadout(s["eq"], bool(s["mic"]))
			_lobby_rigs[i].play_animation(String(s["anim"]), true)
			_lobby_labels[i].visible = false
		else:
			slot.visible = false
	trigger_confetti(true)

func is_desks_active() -> bool:
	return _cam_mode in [CameraMode.QUESTION, CameraMode.REVEAL, CameraMode.SCOREBOARD]

func _position_presenter(player_count: int) -> void:
	if _presenter_pedestal == null:
		return
	var use_desks := is_desks_active()
	match _cam_mode:
		CameraMode.PODIUM_HERO, CameraMode.PODIUM:
			_presenter_pedestal.position = Vector3(-3.20, 0.27, 0.72)
			_presenter_pedestal.rotation_degrees = Vector3(0.0, 28.0, 0.0)
			if _presenter_desk != null:
				_presenter_desk.scale = Vector3.ONE
		_:
			var host_x := -2.72
			var desk_s := 1.0
			if use_desks:
				if player_count >= 7:
					host_x = -4.35
					desk_s = 0.86
				elif player_count >= 5:
					host_x = -3.60
					desk_s = 0.92
				else:
					host_x = -2.72
				_presenter_pedestal.position = Vector3(host_x, 0.27, 0.25)
				_presenter_pedestal.rotation_degrees = Vector3(0.0, 10.0 if player_count >= 7 else 12.0, 0.0)
			else:
				if player_count >= 7:
					host_x = -4.40
				elif player_count >= 5:
					host_x = -3.70
				else:
					host_x = -3.10
				_presenter_pedestal.position = Vector3(host_x, 0.27, 0.60)
				_presenter_pedestal.rotation_degrees = Vector3(0.0, 18.0 if player_count >= 7 else 24.0, 0.0)
			if _presenter_desk != null:
				_presenter_desk.scale = Vector3(desk_s, desk_s, desk_s)

func _layout_lobby_slots(count: int) -> void:
	if count <= 0:
		return
	var use_desks := is_desks_active()
	var center_x := 0.68
	var spacing := 1.34 if use_desks else 1.38
	var desk_s := 1.0
	if count >= 7:
		center_x = 0.62
		spacing = 1.06 if use_desks else 1.08
		desk_s = 0.84
	elif count >= 5:
		center_x = 0.62
		spacing = 1.18 if use_desks else 1.20
		desk_s = 0.92
	var start_x := center_x - 0.5 * float(max(count - 1, 0)) * spacing
	for i in range(mini(count, _lobby_pedestals.size())):
		var slot := _lobby_pedestals[i]
		var x := start_x + float(i) * spacing
		var arc_z := absf(x - center_x) * (0.04 if use_desks else 0.10)
		var rot_y := -(x - center_x) * (2.6 if count >= 7 else (3.5 if use_desks else 4.5))
		slot.position = Vector3(x, 0.27, arc_z)
		slot.rotation_degrees = Vector3(0.0, rot_y, 0.0)
		if i < _lobby_desks.size() and _lobby_desks[i] != null:
			_lobby_desks[i].scale = Vector3(desk_s, desk_s, desk_s)
	_apply_player_count_camera_pullback(count)

func _apply_player_count_camera_pullback(count: int) -> void:
	if not (_cam_mode in [CameraMode.LOBBY, CameraMode.QUESTION, CameraMode.REVEAL]):
		return
	var preset: Dictionary = CAM_PRESETS.get(_cam_mode, CAM_PRESETS[CameraMode.QUESTION])
	var base_pos: Vector3 = preset["pos"]
	var base_look: Vector3 = preset["look"]
	var extra_x := 0.0
	var extra_z := 0.0
	var extra_y := 0.0
	if _cam_mode == CameraMode.LOBBY:
		# Shift camera slightly right so characters frame cleanly to the left of the right-side Ready list
		extra_x = 1.15 if count >= 7 else 0.72
		extra_z = 3.15 if count >= 7 else (1.55 if count >= 5 else 0.45)
		extra_y = 0.22 if count >= 7 else 0.08
	else:
		if count >= 7:
			extra_z = 2.45
			extra_y = 0.22
		elif count >= 5:
			extra_z = 1.15
			extra_y = 0.10
	_cam_target_pos = base_pos + Vector3(extra_x, extra_y, extra_z)
	_cam_target_look = base_look + Vector3(extra_x, 0.0, 0.0)

func _on_host_spoke(_speaker: String, _text: String, anim: String, _duration: float) -> void:
	var host_anim := "Present" if anim == "Celebrate" else anim
	if _cam_mode == CameraMode.MENU and _menu_hero_rig != null and menu_hero_slot.visible:
		_menu_hero_rig.play_animation(host_anim)
	elif _presenter_rig != null and _presenter_pedestal != null and _presenter_pedestal.visible:
		_presenter_rig.play_animation(host_anim)

func get_camera_mode() -> int:
	return _cam_mode

func update_stage_players(players: Array) -> void:
	var count := mini(players.size(), 8)
	_active_player_count = count
	_position_presenter(count)
	_layout_lobby_slots(count)
	for i in range(8):
		var slot := _lobby_pedestals[i]
		if i < count:
			var p: Dictionary = players[i]
			slot.visible = true
			var loadout: Dictionary = p.get("equipped", {})
			_lobby_rigs[i].apply_loadout(loadout, false)
			_lobby_labels[i].visible = false
		else:
			slot.visible = false

func _tint_mesh_emissive(root_node: Node3D, target_substr: String, albedo: Color, emission: Color, strength: float) -> void:
	if root_node == null:
		return
	var mi := _find_mesh_named(root_node, target_substr)
	if mi == null or mi.mesh == null:
		return
	var base_mat := mi.mesh.surface_get_material(0) as StandardMaterial3D
	if base_mat == null:
		return
	var ov := mi.get_surface_override_material(0) as StandardMaterial3D
	if ov == null:
		ov = base_mat.duplicate() as StandardMaterial3D
		mi.set_surface_override_material(0, ov)
	ov.albedo_color = albedo
	ov.emission_enabled = true
	ov.emission = emission
	ov.emission_energy_multiplier = strength

func _clear_mesh_override(root_node: Node3D, target_substr: String) -> void:
	if root_node == null:
		return
	var mi := _find_mesh_named(root_node, target_substr)
	if mi != null:
		mi.set_surface_override_material(0, null)

func _find_mesh_named(node: Node, target_substr: String) -> MeshInstance3D:
	if node is MeshInstance3D and node.name.contains(target_substr):
		return node as MeshInstance3D
	for child in node.get_children():
		var found := _find_mesh_named(child, target_substr)
		if found != null:
			return found
	return null

func _create_desk_spark_burst() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 24
	p.lifetime = 0.72
	p.one_shot = true
	p.explosiveness = 0.88
	p.emitting = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(0.32, 0.04, 0.14)
	pm.direction = Vector3(0.0, 1.0, 0.18)
	pm.spread = 36.0
	pm.initial_velocity_min = 1.35
	pm.initial_velocity_max = 2.65
	pm.gravity = Vector3(0.0, -3.4, 0.0)
	pm.scale_min = 0.55
	pm.scale_max = 1.15
	pm.color = Color(1.0, 0.88, 0.26, 1.0)
	p.process_material = pm

	var q := QuadMesh.new()
	q.size = Vector2(0.065, 0.065)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(1.0, 0.94, 0.45, 0.96)
	sm.emission_enabled = true
	sm.emission = Color(0.28, 1.0, 0.62)
	sm.emission_energy_multiplier = 2.2
	q.material = sm
	p.draw_pass_1 = q
	return p

func set_pedestal_ring_state(slot_idx: int, state: String) -> void:
	if slot_idx < 0 or slot_idx >= _lobby_pedestal_models.size():
		return
	var prev_state := _lobby_desk_states[slot_idx] if slot_idx < _lobby_desk_states.size() else "default"
	if slot_idx < _lobby_desk_states.size():
		_lobby_desk_states[slot_idx] = state
	var state_changed := (state != prev_state)

	var ped_model := _lobby_pedestal_models[slot_idx]
	var desk_model := _lobby_desks[slot_idx] if slot_idx < _lobby_desks.size() else null
	var dlight := _lobby_desk_lights[slot_idx] if slot_idx < _lobby_desk_lights.size() else null
	var dburst := _lobby_desk_bursts[slot_idx] if slot_idx < _lobby_desk_bursts.size() else null

	match state:
		"correct":
			_tint_mesh_emissive(ped_model, "PedestalRing", Color(0.14, 0.96, 0.45), Color(0.12, 0.95, 0.42), 1.65)
			_tint_mesh_emissive(desk_model, "DeskScreenRim", Color(0.14, 0.98, 0.48), Color(0.14, 0.98, 0.46), 2.10)
			if dlight != null:
				dlight.light_color = Color(0.16, 1.0, 0.52)
				if state_changed and is_inside_tree():
					dlight.light_energy = 2.6
					var ltw := create_tween()
					ltw.tween_property(dlight, "light_energy", 1.15, 0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
				else:
					dlight.light_energy = 1.15
			if state_changed and desk_model != null and desk_model.visible and is_inside_tree():
				desk_model.position.x = 0.0
				var dtw := create_tween()
				dtw.tween_property(desk_model, "scale", Vector3(1.06, 1.07, 1.06), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				dtw.tween_property(desk_model, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_SINE)
				if dburst != null:
					dburst.restart()
					dburst.emitting = true
		"wrong":
			_tint_mesh_emissive(ped_model, "PedestalRing", Color(1.0, 0.22, 0.30), Color(0.95, 0.16, 0.24), 1.55)
			_tint_mesh_emissive(desk_model, "DeskScreenRim", Color(1.0, 0.22, 0.30), Color(1.0, 0.16, 0.24), 2.05)
			if dlight != null:
				dlight.light_color = Color(1.0, 0.20, 0.28)
				if state_changed and is_inside_tree():
					dlight.light_energy = 2.4
					var ltw := create_tween()
					ltw.tween_property(dlight, "light_energy", 0.35, 0.12)
					ltw.tween_property(dlight, "light_energy", 2.0, 0.10)
					ltw.tween_property(dlight, "light_energy", 0.95, 0.24)
				else:
					dlight.light_energy = 0.95
			if state_changed and desk_model != null and desk_model.visible and is_inside_tree():
				var stw := create_tween()
				stw.tween_property(desk_model, "position:x", -0.036, 0.055)
				stw.tween_property(desk_model, "position:x", 0.036, 0.055)
				stw.tween_property(desk_model, "position:x", -0.022, 0.05)
				stw.tween_property(desk_model, "position:x", 0.0, 0.05)
		"skipped":
			_tint_mesh_emissive(ped_model, "PedestalRing", Color(0.68, 0.32, 1.0), Color(0.66, 0.28, 1.0), 1.40)
			_tint_mesh_emissive(desk_model, "DeskScreenRim", Color(0.72, 0.38, 1.0), Color(0.70, 0.32, 1.0), 1.75)
			if dlight != null:
				dlight.light_color = Color(0.74, 0.38, 1.0)
				dlight.light_energy = 0.95
		"answered":
			_tint_mesh_emissive(ped_model, "PedestalRing", Color(1.0, 0.82, 0.18), Color(1.0, 0.74, 0.10), 1.38)
			_tint_mesh_emissive(desk_model, "DeskScreenRim", Color(0.18, 0.96, 0.66), Color(0.16, 0.96, 0.62), 1.85)
			if dlight != null:
				dlight.light_color = Color(0.18, 0.96, 0.72)
				if state_changed and is_inside_tree():
					dlight.light_energy = 2.0
					var ltw := create_tween()
					ltw.tween_property(dlight, "light_energy", 0.85, 0.32).set_trans(Tween.TRANS_SINE)
				else:
					dlight.light_energy = 0.85
			if state_changed and desk_model != null and desk_model.visible and is_inside_tree():
				var dtw := create_tween()
				dtw.tween_property(desk_model, "scale", Vector3(1.045, 1.045, 1.045), 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				dtw.tween_property(desk_model, "scale", Vector3.ONE, 0.14).set_trans(Tween.TRANS_SINE)
		"local":
			_tint_mesh_emissive(ped_model, "PedestalRing", Color(1.0, 0.82, 0.18), Color(1.0, 0.74, 0.10), 1.35)
			_tint_mesh_emissive(desk_model, "DeskScreenRim", Color(1.0, 0.82, 0.24), Color(1.0, 0.76, 0.18), 1.60)
			if dlight != null:
				dlight.light_color = Color(1.0, 0.82, 0.24)
				dlight.light_energy = 0.75
		_:
			_clear_mesh_override(ped_model, "PedestalRing")
			if is_desks_active():
				var mode_rim := Color(0.16, 0.78, 1.0)
				if GameState.current_mode == "survival":
					mode_rim = Color(1.0, 0.42, 0.18)
				elif GameState.current_mode == "duo":
					mode_rim = Color(1.0, 0.28, 0.72)
				elif GameState.current_mode == "blitz":
					mode_rim = Color(0.32, 0.98, 0.56)
				_tint_mesh_emissive(desk_model, "DeskScreenRim", mode_rim, mode_rim, 1.25)
				if dlight != null:
					dlight.light_color = mode_rim
					dlight.light_energy = 0.48
			else:
				_clear_mesh_override(desk_model, "DeskScreenRim")
				if dlight != null:
					dlight.light_energy = 0.0

func reset_pedestal_rings() -> void:
	for i in range(_lobby_pedestal_models.size()):
		set_pedestal_ring_state(i, "default")

func get_podium_screen_rect(is_host: bool, slot_idx: int) -> Rect2:
	if camera == null:
		return Rect2()
	var slot: Node3D = null
	if is_host:
		slot = _presenter_pedestal
	elif slot_idx >= 0 and slot_idx < _lobby_pedestals.size():
		slot = _lobby_pedestals[slot_idx]
	if slot == null or not slot.visible:
		return Rect2()
	var half_w := 0.38 if is_host else 0.35
	var y_bot := 0.20
	var y_top := 0.66 if is_host else 0.64
	var z_front := 0.435
	var xf := slot.global_transform
	var corners_local := [
		Vector3(-half_w, y_top, z_front),
		Vector3(half_w, y_top, z_front),
		Vector3(-half_w, y_bot, z_front),
		Vector3(half_w, y_bot, z_front),
	]
	var min_x := INF
	var max_x := -INF
	var min_y := INF
	var max_y := -INF
	for lc in corners_local:
		var wp: Vector3 = xf * lc
		if camera.is_position_behind(wp):
			return Rect2()
		var sp := camera.unproject_position(wp)
		min_x = minf(min_x, sp.x)
		max_x = maxf(max_x, sp.x)
		min_y = minf(min_y, sp.y)
		max_y = maxf(max_y, sp.y)
	if max_x <= min_x or max_y <= min_y:
		return Rect2()
	return Rect2(min_x, min_y, max_x - min_x, max_y - min_y)

func get_pedestal_screen_pos(slot_idx: int, world_offset: Vector3 = Vector3(0.0, 0.02, 0.56)) -> Vector2:
	if camera == null or slot_idx < 0 or slot_idx >= _lobby_pedestals.size():
		return Vector2(-1000.0, -1000.0)
	var slot := _lobby_pedestals[slot_idx]
	if not slot.visible:
		return Vector2(-1000.0, -1000.0)
	var world_p := slot.global_position + world_offset
	if camera.is_position_behind(world_p):
		return Vector2(-1000.0, -1000.0)
	return camera.unproject_position(world_p)

func get_presenter_screen_pos(world_offset: Vector3 = Vector3(0.0, 0.02, 0.56)) -> Vector2:
	if camera == null or _presenter_pedestal == null or not _presenter_pedestal.visible:
		return Vector2(-1000.0, -1000.0)
	var world_p := _presenter_pedestal.global_position + world_offset
	if camera.is_position_behind(world_p):
		return Vector2(-1000.0, -1000.0)
	return camera.unproject_position(world_p)

func get_presenter_head_screen_pos() -> Vector2:
	return get_presenter_screen_pos(Vector3(0.0, 1.92, 0.0))

func play_player_reaction(players: Array, user_id: String, anim_name: String) -> void:
	for i in range(mini(players.size(), 8)):
		if String(players[i].get("user_id", "")) == user_id:
			_lobby_rigs[i].play_animation(anim_name)
			return

func play_reveal_reactions(results: Array) -> void:
	for i in range(mini(results.size(), 8)):
		var r: Dictionary = results[i]
		var anim := ("Excited" if (i % 2 == 0) else "Celebrate") if bool(r.get("correct", false)) else ("Sad" if (i % 2 == 0) else "Confused")
		if int(r.get("lives", 3)) <= 0:
			anim = "Defeat"
		_lobby_rigs[i].play_animation(anim)

func setup_podium(standings: Array) -> void:
	for i in range(3):
		if i < standings.size():
			var p: Dictionary = standings[i]
			_podium_rigs[i].visible = true
			_podium_rank_labels[i].visible = true
			_podium_info_labels[i].visible = true
			_podium_rigs[i].apply_loadout(p.get("equipped", {}), false)
			_podium_rigs[i].attach_podium_award(i + 1)
			_podium_rigs[i].play_animation("WinPodium" if i == 0 else "Celebrate", true)
			_podium_rank_labels[i].text = str(i + 1)
			_podium_info_labels[i].text = "%s\n%d pts" % [String(p.get("username", "Jogador")), int(p.get("score", 0))]
		else:
			_podium_rigs[i].visible = false
			_podium_rank_labels[i].visible = false
			_podium_info_labels[i].visible = false
	trigger_confetti(true)

func trigger_confetti(active: bool) -> void:
	if confetti_particles != null:
		confetti_particles.emitting = active

func trigger_stage_light_cue(cue: String) -> void:
	# Dynamic TV-show lighting cues for match_start, correct, wrong, lifelines & countdown tension
	if not is_inside_tree():
		return
	_light_cue_token += 1
	var my_tok := _light_cue_token

	var col_a := Color(0.18, 0.86, 1.0)
	var col_b := Color(1.0, 0.82, 0.22)
	var peak_energy := 8.8
	var speed_mult := 2.4
	var hold_sec := 1.4
	var double_blink := false

	match cue:
		"match_start":
			col_a = Color(1.0, 0.84, 0.20)
			col_b = Color(0.14, 0.86, 1.0)
			peak_energy = 9.2
			speed_mult = 3.2
			hold_sec = 1.45
		"correct":
			col_a = Color(0.14, 0.98, 0.48)
			col_b = Color(1.0, 0.84, 0.20)
			peak_energy = 10.5
			speed_mult = 2.8
			hold_sec = 1.85
		"wrong":
			col_a = Color(1.0, 0.16, 0.24)
			col_b = Color(0.92, 0.08, 0.18)
			peak_energy = 10.2
			speed_mult = 0.45
			hold_sec = 1.35
			double_blink = true
		"lifeline_5050":
			col_a = Color(1.0, 0.82, 0.16)
			col_b = Color(0.16, 0.62, 1.0)
			peak_energy = 9.8
			speed_mult = 2.6
			hold_sec = 2.2
		"lifeline_audience":
			col_a = Color(0.20, 0.88, 1.0)
			col_b = Color(0.76, 0.30, 1.0)
			peak_energy = 9.4
			speed_mult = 2.2
			hold_sec = 2.8
		"lifeline_skip":
			col_a = Color(0.78, 0.32, 1.0)
			col_b = Color(0.42, 0.86, 1.0)
			peak_energy = 9.5
			speed_mult = 3.0
			hold_sec = 1.8
		"countdown":
			col_a = Color(1.0, 0.36, 0.12)
			col_b = Color(1.0, 0.14, 0.22)
			peak_energy = 8.4
			speed_mult = 2.6
			hold_sec = 0.9
			double_blink = true
		_:
			return

	_beam_speed_mult = speed_mult

	# Apply cue colors & energy flare to all 4 moving beams + volumetric cones
	for i in range(_moving_beams.size()):
		var b: Dictionary = _moving_beams[i]
		var sp := b["spot"] as SpotLight3D
		var bmat := b.get("mat") as ShaderMaterial
		var c := col_a if (i % 2 == 0) else col_b
		if sp != null:
			sp.light_color = c
			if double_blink:
				sp.light_energy = peak_energy
				var tw := create_tween()
				tw.tween_property(sp, "light_energy", 1.8, 0.14)
				tw.tween_property(sp, "light_energy", peak_energy * 0.92, 0.12)
				tw.tween_property(sp, "light_energy", 4.6, 0.45).set_trans(Tween.TRANS_SINE)
			else:
				sp.light_energy = peak_energy
				var tw := create_tween()
				tw.tween_property(sp, "light_energy", 5.4, hold_sec * 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if bmat != null:
			bmat.set_shader_parameter("beam_color", Color(c.r, c.g, c.b, 1.0))

	# Pulse main left/right stage spotlights
	if spot_left != null:
		spot_left.light_color = col_a
		spot_left.light_energy = peak_energy * 0.55
		var tl := create_tween()
		tl.tween_property(spot_left, "light_energy", 3.6, hold_sec * 0.8)
	if spot_right != null:
		spot_right.light_color = col_b
		spot_right.light_energy = peak_energy * 0.55
		var tr := create_tween()
		tr.tween_property(spot_right, "light_energy", 3.6, hold_sec * 0.8)

	# Pulse LED towers / neon strips in arena
	for mname in _arena_materials.keys():
		var m := _arena_materials[mname] as StandardMaterial3D
		if m == null or not m.emission_enabled:
			continue
		if mname.contains("Cyan") or mname.contains("NeonBlue") or mname.contains("RingOuter"):
			m.emission = col_a
			m.emission_energy_multiplier = 2.8
		elif mname.contains("Purple") or mname.contains("Magenta") or mname.contains("RingBase"):
			m.emission = col_b
			m.emission_energy_multiplier = 2.6

	await get_tree().create_timer(hold_sec).timeout
	if is_inside_tree() and my_tok == _light_cue_token:
		_apply_stage_theme(_cam_mode)
		for b in _moving_beams:
			var sp := b["spot"] as SpotLight3D
			if sp != null:
				sp.light_energy = 4.2

func _setup_lifeline_jumbotron() -> void:
	# 3D LED Stage Backdrop Telão behind the players, shown exclusively during Lifeline animations (50:50, Público, Pular)
	_jumbotron_root = Node3D.new()
	_jumbotron_root.name = "LifelineJumbotron"
	_jumbotron_root.position = Vector3(0.0, 2.58, -2.55)
	_jumbotron_root.visible = false
	add_child(_jumbotron_root)

	# Outer glowing LED frame
	var frame_mesh := BoxMesh.new()
	frame_mesh.size = Vector3(5.65, 2.08, 0.14)
	_jumbotron_frame_mat = StandardMaterial3D.new()
	_jumbotron_frame_mat.albedo_color = Color(1.0, 0.80, 0.18)
	_jumbotron_frame_mat.emission_enabled = true
	_jumbotron_frame_mat.emission = Color(1.0, 0.78, 0.16)
	_jumbotron_frame_mat.emission_energy_multiplier = 2.2
	_jumbotron_frame_mat.roughness = 0.25
	frame_mesh.material = _jumbotron_frame_mat
	var frame_mi := MeshInstance3D.new()
	frame_mi.mesh = frame_mesh
	_jumbotron_root.add_child(frame_mi)

	# Inner dark LED glass panel
	var screen_mesh := BoxMesh.new()
	screen_mesh.size = Vector3(5.40, 1.84, 0.16)
	_jumbotron_screen_mat = StandardMaterial3D.new()
	_jumbotron_screen_mat.albedo_color = Color(0.03, 0.08, 0.24)
	_jumbotron_screen_mat.emission_enabled = true
	_jumbotron_screen_mat.emission = Color(0.04, 0.12, 0.34)
	_jumbotron_screen_mat.emission_energy_multiplier = 0.55
	_jumbotron_screen_mat.roughness = 0.22
	screen_mesh.material = _jumbotron_screen_mat
	var screen_mi := MeshInstance3D.new()
	screen_mi.mesh = screen_mesh
	screen_mi.position = Vector3(0.0, 0.0, 0.02)
	_jumbotron_root.add_child(screen_mi)

	# Center 3D Spinning Emblem (rotates on its own Y axis!)
	_jumbotron_emblem = Node3D.new()
	_jumbotron_emblem.name = "SpinningEmblem"
	_jumbotron_emblem.position = Vector3(0.0, 0.12, 0.22)
	_jumbotron_root.add_child(_jumbotron_emblem)

	var disc := CylinderMesh.new()
	disc.top_radius = 0.64
	disc.bottom_radius = 0.64
	disc.height = 0.09
	disc.radial_segments = 32
	_jumbotron_badge_mat = StandardMaterial3D.new()
	_jumbotron_badge_mat.albedo_color = Color(1.0, 0.78, 0.12)
	_jumbotron_badge_mat.metallic = 0.55
	_jumbotron_badge_mat.roughness = 0.22
	_jumbotron_badge_mat.emission_enabled = true
	_jumbotron_badge_mat.emission = Color(1.0, 0.72, 0.10)
	_jumbotron_badge_mat.emission_energy_multiplier = 1.65
	disc.material = _jumbotron_badge_mat
	var disc_mi := MeshInstance3D.new()
	disc_mi.mesh = disc
	disc_mi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_jumbotron_emblem.add_child(disc_mi)

	_jumbotron_title_lbl = Label3D.new()
	_jumbotron_title_lbl.text = "50:50"
	_jumbotron_title_lbl.font_size = 128
	_jumbotron_title_lbl.pixel_size = 0.0042
	_jumbotron_title_lbl.outline_size = 18
	_jumbotron_title_lbl.outline_modulate = Color(0.04, 0.06, 0.18, 1.0)
	_jumbotron_title_lbl.modulate = Color.WHITE
	_jumbotron_title_lbl.double_sided = true
	_jumbotron_title_lbl.position = Vector3(0.0, 0.0, 0.075)
	_jumbotron_emblem.add_child(_jumbotron_title_lbl)

	# Back face of spinning emblem so 360° spin looks crisp from both sides
	var back_lbl := Label3D.new()
	back_lbl.name = "BackLabel"
	back_lbl.text = "50:50"
	back_lbl.font_size = 128
	back_lbl.pixel_size = 0.0042
	back_lbl.outline_size = 18
	back_lbl.outline_modulate = Color(0.04, 0.06, 0.18, 1.0)
	back_lbl.modulate = Color.WHITE
	back_lbl.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	back_lbl.position = Vector3(0.0, 0.0, -0.075)
	_jumbotron_emblem.add_child(back_lbl)

	_jumbotron_sub_lbl = Label3D.new()
	_jumbotron_sub_lbl.text = "2 ERRADAS ELIMINADAS!"
	_jumbotron_sub_lbl.font_size = 64
	_jumbotron_sub_lbl.pixel_size = 0.0038
	_jumbotron_sub_lbl.outline_size = 12
	_jumbotron_sub_lbl.outline_modulate = Color(0.02, 0.04, 0.14, 1.0)
	_jumbotron_sub_lbl.modulate = Color(1.0, 0.94, 0.55)
	_jumbotron_sub_lbl.position = Vector3(0.0, -0.68, 0.14)
	_jumbotron_root.add_child(_jumbotron_sub_lbl)

	# 4 3D LED Vote Bars on the Jumbotron for "Público" lifeline
	_jumbotron_bars_root = Node3D.new()
	_jumbotron_bars_root.position = Vector3(0.0, -0.52, 0.15)
	_jumbotron_bars_root.visible = false
	_jumbotron_root.add_child(_jumbotron_bars_root)
	var bar_cols := [Color(1.0, 0.78, 0.16), Color(0.18, 0.62, 1.0), Color(0.72, 0.30, 1.0), Color(0.18, 0.92, 0.45)]
	var letters := ["A", "B", "C", "D"]
	for i in range(4):
		var bx := -1.65 + float(i) * 1.10
		var bm := BoxMesh.new()
		bm.size = Vector3(0.46, 1.0, 0.12)
		var bmat := StandardMaterial3D.new()
		bmat.albedo_color = bar_cols[i]
		bmat.emission_enabled = true
		bmat.emission = bar_cols[i]
		bmat.emission_energy_multiplier = 1.6
		bm.material = bmat
		var bmi := MeshInstance3D.new()
		bmi.mesh = bm
		bmi.position = Vector3(bx, 0.0, 0.0)
		_jumbotron_bars_root.add_child(bmi)
		_jumbotron_bars.append(bmi)

		var blbl := Label3D.new()
		blbl.text = "%s: 0%%" % letters[i]
		blbl.font_size = 56
		blbl.pixel_size = 0.0038
		blbl.outline_size = 10
		blbl.outline_modulate = Color(0.02, 0.04, 0.14, 1.0)
		blbl.position = Vector3(bx, -0.18, 0.09)
		_jumbotron_bars_root.add_child(blbl)
		_jumbotron_bar_lbls.append(blbl)

	_jumbotron_light = OmniLight3D.new()
	_jumbotron_light.position = Vector3(0.0, 0.0, 1.15)
	_jumbotron_light.omni_range = 6.5
	_jumbotron_light.light_energy = 0.0
	_jumbotron_light.shadow_enabled = false
	_jumbotron_root.add_child(_jumbotron_light)

func hide_lifeline_jumbotron(instant: bool = false) -> void:
	if _jumbotron_root == null:
		return
	_jumbotron_token += 1
	if _jumbotron_tween != null and _jumbotron_tween.is_valid():
		_jumbotron_tween.kill()
	if instant or not _jumbotron_root.visible or not is_inside_tree():
		_jumbotron_root.visible = false
		if _jumbotron_light != null:
			_jumbotron_light.light_energy = 0.0
		return
	_jumbotron_tween = create_tween().set_parallel(true)
	_jumbotron_tween.tween_property(_jumbotron_root, "scale", Vector3(1.0, 0.02, 1.0), 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	if _jumbotron_light != null:
		_jumbotron_tween.tween_property(_jumbotron_light, "light_energy", 0.0, 0.26)
	_jumbotron_tween.chain().tween_callback(func():
		if _jumbotron_root != null:
			_jumbotron_root.visible = false
			_jumbotron_root.scale = Vector3.ONE
	)

func play_lifeline_jumbotron(ltype: String, extra: Dictionary = {}) -> void:
	if _jumbotron_root == null or not is_inside_tree():
		return
	_jumbotron_token += 1
	var my_tok := _jumbotron_token
	if _jumbotron_tween != null and _jumbotron_tween.is_valid():
		_jumbotron_tween.kill()

	var back_lbl := _jumbotron_emblem.get_node_or_null("BackLabel") as Label3D
	_jumbotron_root.visible = true
	_jumbotron_root.scale = Vector3(1.0, 0.04, 1.0)
	_jumbotron_emblem.rotation_degrees = Vector3.ZERO
	_jumbotron_emblem.scale = Vector3.ONE
	_jumbotron_emblem.visible = true
	_jumbotron_bars_root.visible = false
	_jumbotron_sub_lbl.visible = true

	var hold_sec := 2.4
	match ltype:
		"5050":
			_jumbotron_frame_mat.albedo_color = Color(1.0, 0.82, 0.16)
			_jumbotron_frame_mat.emission = Color(1.0, 0.78, 0.14)
			_jumbotron_screen_mat.albedo_color = Color(0.04, 0.10, 0.30)
			_jumbotron_screen_mat.emission = Color(0.08, 0.24, 0.62)
			_jumbotron_badge_mat.albedo_color = Color(1.0, 0.78, 0.12)
			_jumbotron_badge_mat.emission = Color(1.0, 0.72, 0.10)
			_jumbotron_title_lbl.text = "50:50"
			if back_lbl != null:
				back_lbl.text = "50:50"
			_jumbotron_sub_lbl.text = "2 ERRADAS ELIMINADAS!"
			_jumbotron_sub_lbl.modulate = Color(1.0, 0.94, 0.45)
			_jumbotron_light.light_color = Color(1.0, 0.84, 0.24)
			hold_sec = 2.3
		"audience":
			_jumbotron_frame_mat.albedo_color = Color(0.24, 0.88, 1.0)
			_jumbotron_frame_mat.emission = Color(0.20, 0.84, 1.0)
			_jumbotron_screen_mat.albedo_color = Color(0.07, 0.05, 0.26)
			_jumbotron_screen_mat.emission = Color(0.18, 0.10, 0.48)
			_jumbotron_emblem.visible = false
			_jumbotron_bars_root.visible = true
			_jumbotron_sub_lbl.visible = false
			_jumbotron_light.light_color = Color(0.38, 0.76, 1.0)
			var votes: Array = extra.get("votes", [25, 25, 25, 25])
			var max_v := 1
			for v in votes:
				max_v = maxi(max_v, int(v))
			var letters := ["A", "B", "C", "D"]
			for i in range(4):
				var pct := int(votes[i]) if i < votes.size() else 0
				var bar := _jumbotron_bars[i]
				var lbl := _jumbotron_bar_lbls[i]
				var target_h := maxf(0.12, (float(pct) / 100.0) * 1.25)
				bar.scale = Vector3(1.0, 0.02, 1.0)
				bar.position.y = 0.01
				lbl.text = "%s: 0%%" % letters[i]
				var is_top := (pct == max_v and pct > 0)
				lbl.modulate = Color(1.0, 0.92, 0.30) if is_top else Color.WHITE
				var btw := create_tween().set_parallel(true)
				btw.tween_property(bar, "scale:y", target_h, 0.75).set_delay(0.18 + float(i) * 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				btw.tween_property(bar, "position:y", target_h * 0.5, 0.75).set_delay(0.18 + float(i) * 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				btw.tween_method(func(val: float):
					if is_instance_valid(lbl):
						lbl.text = "%s: %d%%" % [letters[i], roundi(val)]
				, 0.0, float(pct), 0.72).set_delay(0.18 + float(i) * 0.08).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			hold_sec = 3.0
		"skip":
			_jumbotron_frame_mat.albedo_color = Color(0.76, 0.36, 1.0)
			_jumbotron_frame_mat.emission = Color(0.74, 0.32, 1.0)
			_jumbotron_screen_mat.albedo_color = Color(0.12, 0.04, 0.28)
			_jumbotron_screen_mat.emission = Color(0.32, 0.10, 0.58)
			_jumbotron_badge_mat.albedo_color = Color(0.72, 0.30, 1.0)
			_jumbotron_badge_mat.emission = Color(0.68, 0.28, 1.0)
			_jumbotron_title_lbl.text = "PULOU!"
			if back_lbl != null:
				back_lbl.text = "PULOU!"
			_jumbotron_sub_lbl.text = "INDO PARA A PRÓXIMA PERGUNTA..."
			_jumbotron_sub_lbl.modulate = Color(0.90, 0.76, 1.0)
			_jumbotron_light.light_color = Color(0.76, 0.38, 1.0)
			hold_sec = 2.0

	# Unfold Jumbotron + Spin Emblem on its own Y axis (720° for 50:50, 360° for skip) + Return to normal!
	_jumbotron_tween = create_tween().set_parallel(true)
	_jumbotron_tween.tween_property(_jumbotron_root, "scale", Vector3.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_jumbotron_tween.tween_property(_jumbotron_light, "light_energy", 2.4, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _jumbotron_emblem.visible:
		var spin_deg := 720.0 if ltype == "5050" else 360.0
		_jumbotron_tween.tween_property(_jumbotron_emblem, "rotation_degrees:y", spin_deg, 1.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_jumbotron_tween.tween_property(_jumbotron_emblem, "scale", Vector3(1.16, 1.16, 1.16), 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_jumbotron_tween.chain().tween_property(_jumbotron_emblem, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_SINE)

	# Auto-retract back to normal background after hold_sec
	await get_tree().create_timer(hold_sec).timeout
	if is_inside_tree() and my_tok == _jumbotron_token:
		hide_lifeline_jumbotron(false)

func _apply_graphics_quality(quality: int) -> void:
	if world_env != null and world_env.environment != null:
		world_env.environment.glow_enabled = (quality >= SettingsManager.GraphicsQuality.MEDIUM)
	if key_light != null:
		key_light.shadow_enabled = (quality >= SettingsManager.GraphicsQuality.MEDIUM)
	if spot_left != null:
		spot_left.visible = (quality >= SettingsManager.GraphicsQuality.MEDIUM)
	if spot_right != null:
		spot_right.visible = (quality >= SettingsManager.GraphicsQuality.MEDIUM)
	for b in _moving_beams:
		var cone: MeshInstance3D = b["cone"]
		var sp: SpotLight3D = b["spot"]
		cone.visible = (quality >= SettingsManager.GraphicsQuality.MEDIUM)
		sp.visible = (quality >= SettingsManager.GraphicsQuality.MEDIUM)
	if confetti_particles != null:
		match quality:
			SettingsManager.GraphicsQuality.LOW:
				confetti_particles.amount = 24
			SettingsManager.GraphicsQuality.MEDIUM:
				confetti_particles.amount = 55
			_:
				confetti_particles.amount = 110
	if _stage_sparkles != null:
		_stage_sparkles.emitting = (quality >= SettingsManager.GraphicsQuality.MEDIUM)
		_stage_sparkles.amount = 18 if quality == SettingsManager.GraphicsQuality.MEDIUM else 36
