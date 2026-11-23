extends SceneTree

const EXPECTED_CHAR_ANIMS = ["Idle", "Celebrate", "Sad", "Surprise", "Confused", "Defeat", "WinPodium"]
const CHARACTER_GLBS = ["char_leo.glb", "char_luna.glb", "char_rafa.glb", "char_mika.glb"]
const STATIC_GLBS = [
	"logo_super_quiz.glb",
	"trophy.glb",
	"stage_arena.glb",
	"podium_3d.glb",
	"lobby_pedestal.glb",
	"hat_crown.glb",
	"hat_tophat.glb",
	"hat_cap.glb",
	"hat_halo.glb",
	"glasses_shades.glb",
	"glasses_star.glb",
	"glasses_nerd.glb",
	"prop_mic.glb"
]

func _init() -> void:
	var errors: Array[String] = []

	for fname in STATIC_GLBS:
		var path := "res://assets/models/%s" % fname
		var packed := load(path) as PackedScene
		if packed == null:
			errors.append("Failed to load PackedScene: %s" % path)
			continue
		var inst := packed.instantiate()
		var mesh_count := _count_nodes_of_type(inst, "MeshInstance3D")
		if mesh_count == 0:
			errors.append("No MeshInstance3D found in %s" % path)
		if fname == "logo_super_quiz.glb":
			var ap := _find_anim_player(inst)
			if ap == null or not ap.has_animation("LogoFloat"):
				errors.append("logo_super_quiz.glb missing LogoFloat animation")
		print("[OK] %s -> meshes=%d" % [fname, mesh_count])
		inst.free()

	for cname in CHARACTER_GLBS:
		var path := "res://assets/models/%s" % cname
		var packed := load(path) as PackedScene
		if packed == null:
			errors.append("Failed to load character: %s" % path)
			continue
		var inst := packed.instantiate()
		var mesh_count := _count_nodes_of_type(inst, "MeshInstance3D")
		var skel := _find_skeleton(inst)
		var ap := _find_anim_player(inst)
		if mesh_count == 0:
			errors.append("%s has 0 MeshInstance3D" % cname)
		if skel == null:
			errors.append("%s missing Skeleton3D" % cname)
		else:
			for req_bone in ["Head", "HeadTop", "HandR", "Hips"]:
				if skel.find_bone(req_bone) == -1:
					errors.append("%s Skeleton3D missing bone %s" % [cname, req_bone])
		if ap == null:
			errors.append("%s missing AnimationPlayer" % cname)
		else:
			var anim_list := ap.get_animation_list()
			for req_anim in EXPECTED_CHAR_ANIMS:
				if not ap.has_animation(req_anim):
					errors.append("%s missing animation %s (has: %s)" % [cname, req_anim, str(anim_list)])
		print("[OK] %s -> meshes=%d, bones=%d, anims=%s" % [
			cname,
			mesh_count,
			skel.get_bone_count() if skel else 0,
			str(ap.get_animation_list()) if ap else "none"
		])
		inst.free()

	if errors.size() > 0:
		for e in errors:
			printerr("[ERROR] ", e)
		quit(1)
	else:
		print("ALL GLB IMPORTS & ANIMATIONS VERIFIED SUCCESSFULLY!")
		quit(0)

func _count_nodes_of_type(node: Node, type_name: String) -> int:
	var c := 1 if node.get_class() == type_name else 0
	for child in node.get_children():
		c += _count_nodes_of_type(child, type_name)
	return c

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for child in node.get_children():
		var res := _find_skeleton(child)
		if res != null:
			return res
	return null

func _find_anim_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var res := _find_anim_player(child)
		if res != null:
			return res
	return null
