class_name CharacterController
extends Node3D

@export var auto_idle: bool = true

var _model_root: Node3D = null
var _skeleton: Skeleton3D = null
var _anim_player: AnimationPlayer = null
var _hat_attach: BoneAttachment3D = null
var _glasses_attach: BoneAttachment3D = null
var _hand_attach: BoneAttachment3D = null
var _chest_attach: BoneAttachment3D = null

var _current_char_id: String = ""
var _current_hat: String = "none"
var _current_glasses: String = "none"
var _current_outfit_id: String = "outfit_default"
var _current_hair_id: String = "hair_default"
var _current_skin_id: String = "skin_default"
var _current_eye_id: String = "eye_default"
var _show_mic: bool = false
var _contact_shadow: MeshInstance3D = null

static var _shadow_tex_cache: ImageTexture = null
static var _skin_tex_cache: Dictionary = {}
static var _iris_tex_cache: Dictionary = {}

func _exit_tree() -> void:
	_shadow_tex_cache = null
	_skin_tex_cache.clear()
	_iris_tex_cache.clear()

func _ready() -> void:
	_ensure_contact_shadow()
	apply_loadout(GameState.get_equipped())

func _ensure_contact_shadow() -> void:
	if _contact_shadow != null:
		return
	if _shadow_tex_cache == null:
		var sz := 32
		var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		var half := (sz - 1) * 0.5
		for y in range(sz):
			for x in range(sz):
				var d := Vector2(float(x) - half, float(y) - half).length() / half
				var a := clampf(pow(1.0 - minf(d, 1.0), 1.8) * 0.56, 0.0, 0.56)
				img.set_pixel(x, y, Color(0.02, 0.03, 0.14, a))
		_shadow_tex_cache = ImageTexture.create_from_image(img)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.76, 0.76)
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.albedo_texture = _shadow_tex_cache
	smat.no_depth_test = false
	quad.material = smat
	_contact_shadow = MeshInstance3D.new()
	_contact_shadow.name = "ContactShadow"
	_contact_shadow.mesh = quad
	_contact_shadow.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_contact_shadow.position = Vector3(0.0, 0.012, -0.02)
	_contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_contact_shadow)

func apply_loadout(loadout: Dictionary, show_mic: bool = false) -> void:
	var char_id := String(loadout.get("character_id", "char_leo"))
	if char_id.is_empty():
		char_id = "char_leo"
	_show_mic = show_mic

	if char_id != _current_char_id or _model_root == null:
		_load_character_model(char_id)

	_current_outfit_id = String(loadout.get("outfit_id", "outfit_default"))
	_current_hair_id = String(loadout.get("hair_id", "hair_default"))
	_current_skin_id = String(loadout.get("skin_id", "skin_default"))
	_current_eye_id = String(loadout.get("eye_id", "eye_default"))
	_apply_color_tints()

	var hat_id := String(loadout.get("hat_id", "none"))
	var glasses_id := String(loadout.get("glasses_id", "none"))
	_attach_accessory(_hat_attach, "hats", hat_id, _get_hat_offset(char_id, hat_id))
	_attach_accessory(_glasses_attach, "glasses", glasses_id, _get_glasses_offset(char_id))
	_current_hat = hat_id
	_current_glasses = glasses_id

	if _chest_attach != null:
		for c in _chest_attach.get_children():
			c.queue_free()

	if _hand_attach != null:
		for c in _hand_attach.get_children():
			c.queue_free()
		if _show_mic:
			var mic_scene := load("res://assets/models/prop_mic.glb") as PackedScene
			if mic_scene != null:
				var mic := mic_scene.instantiate()
				mic.rotation_degrees = Vector3(-75, 0, 0)
				_hand_attach.add_child(mic)

func _get_hat_offset(char_id: String, hat_id: String = "") -> Vector3:
	# Snug crown seating on each character's hair volume with zero floating gap
	var base_y := 0.10
	match char_id:
		"char_leo":
			base_y = 0.135
		"char_rafa":
			base_y = 0.132
		"char_mika":
			base_y = 0.112
		"char_luna":
			base_y = 0.065
		_:
			base_y = 0.10
	if hat_id == "hat_halo":
		base_y += 0.035
	elif hat_id == "hat_cap":
		base_y -= 0.032
	elif hat_id == "hat_tophat":
		base_y -= 0.015
	return Vector3(0.0, base_y, 0.01)

func _get_glasses_offset(char_id: String) -> Vector3:
	match char_id:
		"char_luna":
			return Vector3(0.0, 0.224, 0.202)
		"char_rafa":
			return Vector3(0.0, 0.222, 0.208)
		"char_mika":
			return Vector3(0.0, 0.206, 0.202)
		_:
			return Vector3(0.0, 0.214, 0.204)

func attach_podium_award(rank: int) -> void:
	if rank == 1 and _hand_attach != null:
		for c in _hand_attach.get_children():
			c.queue_free()
		var trophy_scene := load("res://assets/models/trophy.glb") as PackedScene
		if trophy_scene != null:
			var tr := trophy_scene.instantiate() as Node3D
			tr.scale = Vector3(0.42, 0.42, 0.42)
			tr.position = Vector3(0.0, 0.04, 0.06)
			tr.rotation_degrees = Vector3(15.0, 0.0, 0.0)
			_hand_attach.add_child(tr)
	elif (rank == 2 or rank == 3) and _chest_attach != null:
		for c in _chest_attach.get_children():
			c.queue_free()
		var medal_path := "res://assets/models/medal_silver.glb" if rank == 2 else "res://assets/models/medal_bronze.glb"
		var medal_scene := load(medal_path) as PackedScene
		if medal_scene != null:
			var med := medal_scene.instantiate() as Node3D
			med.position = Vector3(0.0, 0.05, 0.145)
			med.scale = Vector3(1.15, 1.15, 1.15)
			_chest_attach.add_child(med)

func _load_character_model(char_id: String) -> void:
	if _model_root != null:
		_model_root.queue_free()
		_model_root = null
	_skeleton = null
	_anim_player = null
	_hat_attach = null
	_glasses_attach = null
	_hand_attach = null
	_chest_attach = null

	var item := CatalogData.find_item("characters", char_id)
	var model_path := String(item.get("model", "res://assets/models/char_leo.glb"))
	var packed := load(model_path) as PackedScene
	if packed == null:
		push_error("Could not load character model: %s" % model_path)
		return

	_current_char_id = char_id
	_model_root = packed.instantiate()
	add_child(_model_root)
	_enhance_character_materials()

	_skeleton = _find_skeleton(_model_root)
	_anim_player = _find_anim_player(_model_root)

	if _skeleton != null:
		_hat_attach = BoneAttachment3D.new()
		_hat_attach.name = "HatSocket"
		_hat_attach.bone_name = "HeadTop"
		_skeleton.add_child(_hat_attach)

		_glasses_attach = BoneAttachment3D.new()
		_glasses_attach.name = "GlassesSocket"
		_glasses_attach.bone_name = "Head"
		_skeleton.add_child(_glasses_attach)

		_hand_attach = BoneAttachment3D.new()
		_hand_attach.name = "HandRSocket"
		_hand_attach.bone_name = "HandR"
		_skeleton.add_child(_hand_attach)

		_chest_attach = BoneAttachment3D.new()
		_chest_attach.name = "ChestSocket"
		_chest_attach.bone_name = "Chest"
		_skeleton.add_child(_chest_attach)

	if _anim_player != null:
		if not _anim_player.animation_finished.is_connected(_on_anim_finished):
			_anim_player.animation_finished.connect(_on_anim_finished)
		if auto_idle:
			play_animation("Idle", true)

func _attach_accessory(socket: BoneAttachment3D, category: String, item_id: String, offset: Vector3) -> void:
	if socket == null:
		return
	for c in socket.get_children():
		c.queue_free()
	if item_id.is_empty() or item_id == "none":
		return
	var item := CatalogData.find_item(category, item_id)
	var model_path := String(item.get("model", ""))
	if model_path.is_empty():
		return
	var packed := load(model_path) as PackedScene
	if packed == null:
		return
	var inst := packed.instantiate() as Node3D
	inst.position = offset
	socket.add_child(inst)

func _enhance_character_materials() -> void:
	if _model_root == null:
		return
	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(_model_root, meshes)
	for mi in meshes:
		if mi.mesh == null:
			continue
		for surf_idx in range(mi.mesh.get_surface_count()):
			var mat := mi.mesh.surface_get_material(surf_idx)
			if mat == null or not (mat is StandardMaterial3D):
				continue
			var sm := mat as StandardMaterial3D
			var mname := sm.resource_name
			if mname.ends_with("_Skin") or mname.ends_with("_Eyelid"):
				sm.roughness = 0.64
				sm.rim_enabled = true
				sm.rim = 0.22
				sm.rim_tint = 0.55
			elif mname.ends_with("_Hair"):
				sm.roughness = 0.52
				sm.rim_enabled = true
				sm.rim = 0.24
				sm.rim_tint = 0.35
				sm.clearcoat_enabled = true
				sm.clearcoat = 0.14
				sm.clearcoat_roughness = 0.38
			elif mname.ends_with("_Iris") or mname.ends_with("_Sclera"):
				sm.clearcoat_enabled = true
				sm.clearcoat = 0.92
				sm.clearcoat_roughness = 0.06

const OUTFIT_PALETTES := {
	"outfit_royal_blue": {
		"torso": Color(0.10, 0.32, 0.96),
		"accent": Color(1.00, 0.82, 0.24),
		"shirt": Color(0.95, 0.97, 1.00),
		"pants": Color(0.08, 0.16, 0.42),
		"shoe": Color(0.12, 0.36, 0.96),
		"metallic": 0.12,
	},
	"outfit_neon_purple": {
		"torso": Color(0.58, 0.14, 0.98),
		"accent": Color(0.14, 0.92, 1.00),
		"shirt": Color(0.98, 0.92, 1.00),
		"pants": Color(0.14, 0.10, 0.26),
		"shoe": Color(0.62, 0.18, 0.98),
		"metallic": 0.15,
	},
	"outfit_gold_vip": {
		"torso": Color(1.00, 0.74, 0.12),
		"accent": Color(1.00, 0.96, 0.82),
		"shirt": Color(0.14, 0.10, 0.22),
		"pants": Color(0.11, 0.10, 0.16),
		"shoe": Color(0.98, 0.76, 0.14),
		"metallic": 0.48,
	},
	"outfit_emerald": {
		"torso": Color(0.08, 0.76, 0.44),
		"accent": Color(1.00, 0.86, 0.22),
		"shirt": Color(0.94, 1.00, 0.97),
		"pants": Color(0.08, 0.22, 0.28),
		"shoe": Color(0.10, 0.78, 0.46),
		"metallic": 0.12,
	},
}

func _get_skin_texture(skin_id: String, base_col: Color) -> ImageTexture:
	if _skin_tex_cache.has(skin_id):
		return _skin_tex_cache[skin_id]
	var sz := 96
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var blush := Color(minf(base_col.r * 1.08 + 0.14, 1.0), base_col.g * 0.68, base_col.b * 0.68)
	for y in range(sz):
		var v := float(y) / float(sz - 1)
		for x in range(sz):
			var u := float(x) / float(sz - 1)
			var c := base_col
			# Soft cheek blush on both sides (matches Blender head UV layout)
			for cu in [0.39, 0.61]:
				var dc := Vector2((u - cu) * 1.45, (v - 0.40) * 1.85).length()
				if dc < 0.16:
					var w := pow(1.0 - dc / 0.16, 2.0) * 0.34
					c = c.lerp(blush, w)
			var dn := Vector2((u - 0.50) * 2.2, (v - 0.44) * 2.2).length()
			if dn < 0.10:
				var wn := pow(1.0 - dn / 0.10, 2.0) * 0.18
				c = c.lerp(blush, wn)
			if v < 0.22:
				var ao := pow((0.22 - v) / 0.22, 1.5) * 0.14
				c = Color(c.r * (1.0 - ao), c.g * (1.0 - ao), c.b * (1.0 - ao), 1.0)
			img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	_skin_tex_cache[skin_id] = tex
	return tex

func _get_iris_texture(eye_id: String, iris_col: Color) -> ImageTexture:
	if _iris_tex_cache.has(eye_id):
		return _iris_tex_cache[eye_id]
	var sz := 96
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var dark_ring := iris_col.darkened(0.62)
	var bright_mid := iris_col.lightened(0.24)
	for y in range(sz):
		var ny := (float(y) / float(sz - 1)) * 2.0 - 1.0
		for x in range(sz):
			var nx := (float(x) / float(sz - 1)) * 2.0 - 1.0
			var r := sqrt(nx * nx + ny * ny)
			var c := dark_ring
			if r < 0.38:
				c = Color(0.03, 0.03, 0.05, 1.0) # Crisp pupil
			elif r < 0.88:
				var t := (r - 0.38) / 0.50
				c = bright_mid.lerp(iris_col, t)
				if ny > 0.0:
					c = c.lightened(0.14 * ny)
			else:
				c = dark_ring
			# Dual Pixar specular catchlights
			var d1 := Vector2(nx + 0.28, ny - 0.28).length()
			if d1 < 0.20:
				c = c.lerp(Color.WHITE, pow(1.0 - d1 / 0.20, 2.0))
			var d2 := Vector2(nx - 0.26, ny + 0.26).length()
			if d2 < 0.10:
				c = c.lerp(Color(0.95, 0.99, 1.0), pow(1.0 - d2 / 0.10, 2.0) * 0.85)
			img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	_iris_tex_cache[eye_id] = tex
	return tex

func _apply_color_tints() -> void:
	if _model_root == null:
		return
	var hair_item := CatalogData.find_item("hairs", _current_hair_id)
	var hair_hex := String(hair_item.get("tint", ""))
	var skin_item := CatalogData.find_item("skins", _current_skin_id)
	var skin_hex := String(skin_item.get("tint", ""))
	var has_custom_skin := (_current_skin_id != "skin_default" and not _current_skin_id.is_empty() and not skin_hex.is_empty())
	var skin_col := Color.from_string(skin_hex, Color(0.92, 0.70, 0.56)) if has_custom_skin else Color.WHITE
	var eye_item := CatalogData.find_item("eyes", _current_eye_id)
	var eye_hex := String(eye_item.get("tint", ""))
	var has_custom_eye := (_current_eye_id != "eye_default" and not _current_eye_id.is_empty() and not eye_hex.is_empty())
	var eye_col := Color.from_string(eye_hex, Color(0.32, 0.52, 0.88)) if has_custom_eye else Color.WHITE
	var has_custom_outfit := OUTFIT_PALETTES.has(_current_outfit_id)
	var pal: Dictionary = OUTFIT_PALETTES.get(_current_outfit_id, {})

	var meshes: Array[MeshInstance3D] = []
	_collect_meshes(_model_root, meshes)
	for mi in meshes:
		if mi.mesh == null:
			continue
		for surf_idx in range(mi.mesh.get_surface_count()):
			var mat := mi.mesh.surface_get_material(surf_idx)
			if mat == null or not (mat is StandardMaterial3D):
				continue
			var mname := mat.resource_name
			if mname.ends_with("_Torso"):
				if has_custom_outfit:
					var dup := mat.duplicate() as StandardMaterial3D
					dup.albedo_texture = null
					dup.albedo_color = pal["torso"]
					dup.metallic = float(pal.get("metallic", 0.12))
					dup.roughness = 0.34 if _current_outfit_id == "outfit_gold_vip" else 0.52
					mi.set_surface_override_material(surf_idx, dup)
				else:
					mi.set_surface_override_material(surf_idx, null)
			elif mname.ends_with("_Accent"):
				if has_custom_outfit:
					var dup_a := mat.duplicate() as StandardMaterial3D
					dup_a.albedo_texture = null
					dup_a.albedo_color = pal["accent"]
					mi.set_surface_override_material(surf_idx, dup_a)
				else:
					mi.set_surface_override_material(surf_idx, null)
			elif mname.ends_with("_Shirt"):
				if has_custom_outfit:
					var dup_s := mat.duplicate() as StandardMaterial3D
					dup_s.albedo_texture = null
					dup_s.albedo_color = pal["shirt"]
					mi.set_surface_override_material(surf_idx, dup_s)
				else:
					mi.set_surface_override_material(surf_idx, null)
			elif mname.ends_with("_Pants"):
				if has_custom_outfit:
					var dup_p := mat.duplicate() as StandardMaterial3D
					dup_p.albedo_texture = null
					dup_p.albedo_color = pal["pants"]
					mi.set_surface_override_material(surf_idx, dup_p)
				else:
					mi.set_surface_override_material(surf_idx, null)
			elif mname.ends_with("_Shoe"):
				if has_custom_outfit:
					var dup_sh := mat.duplicate() as StandardMaterial3D
					dup_sh.albedo_texture = null
					dup_sh.albedo_color = pal["shoe"]
					mi.set_surface_override_material(surf_idx, dup_sh)
				else:
					mi.set_surface_override_material(surf_idx, null)
			elif mname.ends_with("_Hair") and _current_hair_id != "hair_default" and not hair_hex.is_empty():
				var dup_h := mat.duplicate() as StandardMaterial3D
				dup_h.albedo_texture = null
				dup_h.albedo_color = Color.from_string(hair_hex, Color.BLACK)
				dup_h.rim_enabled = true
				dup_h.rim = 0.34
				mi.set_surface_override_material(surf_idx, dup_h)
			elif mname.ends_with("_Hair"):
				mi.set_surface_override_material(surf_idx, null)
			elif mname.ends_with("_Skin"):
				if has_custom_skin:
					var dup_sk := mat.duplicate() as StandardMaterial3D
					dup_sk.albedo_color = Color.WHITE
					dup_sk.albedo_texture = _get_skin_texture(_current_skin_id, skin_col)
					dup_sk.roughness = 0.64
					dup_sk.rim_enabled = true
					dup_sk.rim = 0.22
					dup_sk.rim_tint = 0.55
					mi.set_surface_override_material(surf_idx, dup_sk)
				else:
					mi.set_surface_override_material(surf_idx, null)
			elif mname.ends_with("_Eyelid"):
				if has_custom_skin:
					var dup_el := mat.duplicate() as StandardMaterial3D
					dup_el.albedo_texture = null
					dup_el.albedo_color = skin_col.darkened(0.14)
					mi.set_surface_override_material(surf_idx, dup_el)
				else:
					mi.set_surface_override_material(surf_idx, null)
			elif mname.ends_with("_Lip"):
				if has_custom_skin:
					var dup_lp := mat.duplicate() as StandardMaterial3D
					dup_lp.albedo_texture = null
					dup_lp.albedo_color = skin_col.lerp(Color(0.76, 0.24, 0.30), 0.42)
					mi.set_surface_override_material(surf_idx, dup_lp)
				else:
					mi.set_surface_override_material(surf_idx, null)
			elif mname.ends_with("_Iris"):
				if has_custom_eye:
					var dup_ir := mat.duplicate() as StandardMaterial3D
					dup_ir.albedo_color = Color.WHITE
					dup_ir.albedo_texture = _get_iris_texture(_current_eye_id, eye_col)
					dup_ir.clearcoat_enabled = true
					dup_ir.clearcoat = 0.95
					dup_ir.clearcoat_roughness = 0.05
					mi.set_surface_override_material(surf_idx, dup_ir)
				else:
					mi.set_surface_override_material(surf_idx, null)

func play_animation(anim_name: String, loop: bool = false) -> void:
	if _anim_player == null:
		return
	var target := anim_name
	if not _anim_player.has_animation(target):
		target = "Idle"
	if not _anim_player.has_animation(target):
		return
	var anim := _anim_player.get_animation(target)
	if anim != null:
		anim.loop_mode = Animation.LOOP_LINEAR if (loop or target in ["Idle", "WinPodium", "Confident", "Walk"]) else Animation.LOOP_NONE
	_anim_player.play(target, 0.22)
	if target == "Idle" and anim != null and anim.length > 0.5:
		_anim_player.seek(randf() * minf(anim.length * 0.65, 1.4), true)

func _on_anim_finished(anim_name: StringName) -> void:
	if auto_idle and anim_name != &"Idle" and anim_name != &"WinPodium" and anim_name != &"Defeat":
		play_animation("Idle", true)

func get_animation_names() -> PackedStringArray:
	if _anim_player == null:
		return PackedStringArray()
	return _anim_player.get_animation_list()

func _collect_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		out.append(node)
	for child in node.get_children():
		_collect_meshes(child, out)

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for child in node.get_children():
		var s := _find_skeleton(child)
		if s != null:
			return s
	return null

func _find_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var ap := _find_anim_player(child)
		if ap != null:
			return ap
	return null
