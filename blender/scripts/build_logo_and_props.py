import sys
import os
import math
import bpy
import bmesh
from mathutils import Vector, Euler

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

from common_blender import (
    reset_scene,
    get_or_create_collection,
    link_obj,
    make_pbr_material,
    set_smooth,
    create_mesh_obj,
    export_glb,
    save_blend,
)

PROJECT_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", ".."))
MODELS_OUT = os.path.join(PROJECT_ROOT, "godot_project", "assets", "models")
BLEND_OUT = os.path.join(PROJECT_ROOT, "blender", "source")

FONT_PATH = r"C:\Windows\Fonts\ARLRDBD.TTF"


def load_rounded_font():
    if os.path.exists(FONT_PATH):
        return bpy.data.fonts.load(FONT_PATH)
    return None


def make_text_mesh(name, text_str, size, extrude, bevel, material, location, font=None, align_x='CENTER'):
    curve = bpy.data.curves.new(name=f"{name}_curve", type='FONT')
    curve.body = text_str
    curve.size = size
    curve.extrude = extrude
    curve.bevel_depth = bevel
    curve.bevel_resolution = 3
    curve.align_x = align_x
    curve.align_y = 'CENTER'
    curve.space_character = 1.03
    if font is not None:
        curve.font = font
    obj = bpy.data.objects.new(name, curve)
    link_obj(obj)
    obj.rotation_euler = (math.radians(90), 0.0, 0.0)
    obj.location = location
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.convert(target='MESH')
    mesh_obj = bpy.context.active_object
    mesh_obj.data.materials.append(material)
    set_smooth(mesh_obj)
    bpy.ops.object.select_all(action='DESELECT')
    return mesh_obj


def create_star_mesh(name, outer_r, inner_r, depth, material, location=(0, 0, 0), points=5):
    bm = bmesh.new()
    verts_front = []
    verts_back = []
    for i in range(points * 2):
        angle = math.radians(90.0 + i * (180.0 / points))
        r = outer_r if i % 2 == 0 else inner_r
        x = math.cos(angle) * r
        z = math.sin(angle) * r
        verts_front.append(bm.verts.new((x, -depth * 0.5, z)))
        verts_back.append(bm.verts.new((x, depth * 0.5, z)))
    center_f = bm.verts.new((0.0, -depth * 0.65, 0.0))
    center_b = bm.verts.new((0.0, depth * 0.65, 0.0))
    n = len(verts_front)
    for i in range(n):
        ni = (i + 1) % n
        bm.faces.new((center_f, verts_front[i], verts_front[ni]))
        bm.faces.new((center_b, verts_back[ni], verts_back[i]))
        bm.faces.new((verts_front[i], verts_back[i], verts_back[ni], verts_front[ni]))
    obj = create_mesh_obj(name, bm, material, smooth=False)
    obj.location = location
    return obj


def build_crown_parts(prefix, scale=1.0, parent=None, location=(0, 0, 0)):
    mat_gold = make_pbr_material(
        f"{prefix}_Gold",
        base_color=(1.0, 0.76, 0.08, 1.0),
        metallic=0.92,
        roughness=0.18,
        emission_color=(1.0, 0.65, 0.05, 1.0),
        emission_strength=0.18,
        coat_weight=0.5,
    )
    mat_ruby = make_pbr_material(
        f"{prefix}_Ruby",
        base_color=(0.95, 0.08, 0.25, 1.0),
        metallic=0.2,
        roughness=0.1,
        emission_color=(1.0, 0.1, 0.3, 1.0),
        emission_strength=0.9,
    )
    mat_sapphire = make_pbr_material(
        f"{prefix}_Sapphire",
        base_color=(0.08, 0.55, 1.0, 1.0),
        metallic=0.2,
        roughness=0.1,
        emission_color=(0.1, 0.65, 1.0, 1.0),
        emission_strength=0.9,
    )

    root = bpy.data.objects.new(f"{prefix}_CrownRoot", None)
    link_obj(root)
    root.location = location
    root.scale = (scale, scale, scale)
    if parent:
        root.parent = parent

    # Base band
    bpy.ops.mesh.primitive_cylinder_add(vertices=28, radius=0.34, depth=0.11, location=(0, 0, 0.055))
    band = bpy.context.active_object
    band.name = f"{prefix}_CrownBand"
    band.data.materials.append(mat_gold)
    set_smooth(band)
    band.parent = root

    # Rim torus
    bpy.ops.mesh.primitive_torus_add(major_segments=28, minor_segments=12, major_radius=0.34, minor_radius=0.03, location=(0, 0, 0.015))
    rim = bpy.context.active_object
    rim.name = f"{prefix}_CrownRim"
    rim.data.materials.append(mat_gold)
    set_smooth(rim)
    rim.parent = root

    # 5 Crown prongs + tip spheres + gems
    num_prongs = 5
    for i in range(num_prongs):
        ang = math.radians(i * (360.0 / num_prongs))
        px = math.sin(ang) * 0.30
        py = -math.cos(ang) * 0.30
        h = 0.26 if i == 0 else 0.21
        bpy.ops.mesh.primitive_cone_add(vertices=12, radius1=0.085, radius2=0.025, depth=h, location=(px, py, 0.10 + h * 0.45))
        prong = bpy.context.active_object
        prong.name = f"{prefix}_CrownProng_{i}"
        prong.rotation_euler = (-math.cos(ang) * 0.22, -math.sin(ang) * 0.22, 0.0)
        prong.data.materials.append(mat_gold)
        set_smooth(prong)
        prong.parent = root

        tip_x = math.sin(ang) * 0.34
        tip_y = -math.cos(ang) * 0.34
        bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=10, radius=0.045, location=(tip_x, tip_y, 0.10 + h * 0.92))
        tip = bpy.context.active_object
        tip.name = f"{prefix}_CrownTip_{i}"
        tip.data.materials.append(mat_gold)
        set_smooth(tip)
        tip.parent = root

        # Gem on band
        bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.036, location=(math.sin(ang) * 0.345, -math.cos(ang) * 0.345, 0.06))
        gem = bpy.context.active_object
        gem.name = f"{prefix}_CrownGem_{i}"
        gem.scale = (1.0, 0.55, 1.2)
        gem.data.materials.append(mat_ruby if i % 2 == 0 else mat_sapphire)
        set_smooth(gem)
        gem.parent = root

    bpy.ops.object.select_all(action='DESELECT')
    return root


def build_logo():
    reset_scene()
    font = load_rounded_font()

    mat_white = make_pbr_material(
        "Logo_White",
        base_color=(0.98, 0.99, 1.0, 1.0),
        metallic=0.1,
        roughness=0.22,
        emission_color=(0.9, 0.95, 1.0, 1.0),
        emission_strength=0.15,
        coat_weight=0.7,
    )
    mat_gold_text = make_pbr_material(
        "Logo_GoldText",
        base_color=(1.0, 0.74, 0.04, 1.0),
        metallic=0.65,
        roughness=0.18,
        emission_color=(1.0, 0.62, 0.02, 1.0),
        emission_strength=0.20,
        coat_weight=0.9,
    )
    mat_blue_badge = make_pbr_material(
        "Logo_BlueBadge",
        base_color=(0.03, 0.11, 0.46, 1.0),
        metallic=0.35,
        roughness=0.16,
        emission_color=(0.03, 0.12, 0.52, 1.0),
        emission_strength=0.10,
        coat_weight=0.9,
    )
    mat_neon_cyan = make_pbr_material(
        "Logo_NeonCyan",
        base_color=(0.10, 0.72, 1.0, 1.0),
        metallic=0.2,
        roughness=0.14,
        emission_color=(0.10, 0.74, 1.0, 1.0),
        emission_strength=0.88,
    )
    mat_star_gold = make_pbr_material(
        "Logo_StarGold",
        base_color=(1.0, 0.82, 0.1, 1.0),
        metallic=0.75,
        roughness=0.18,
        emission_color=(1.0, 0.72, 0.05, 1.0),
        emission_strength=0.7,
    )
    mat_dark_backing = make_pbr_material(
        "Logo_DarkOutline",
        base_color=(0.03, 0.05, 0.18, 1.0),
        metallic=0.4,
        roughness=0.35,
    )

    root = bpy.data.objects.new("LogoRoot", None)
    link_obj(root)

    # Rounded shield badge behind logo
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.22, 0.0))
    badge = bpy.context.active_object
    badge.name = "LogoShield"
    badge.scale = (3.1, 0.22, 1.65)
    bpy.ops.object.transform_apply(scale=True)
    bev = badge.modifiers.new(name="Bevel", type='BEVEL')
    bev.width = 0.18
    bev.segments = 4
    bpy.ops.object.modifier_apply(modifier="Bevel")
    badge.data.materials.append(mat_blue_badge)
    set_smooth(badge)
    badge.parent = root

    # Neon rim frame
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, 0.26, 0.0))
    rim = bpy.context.active_object
    rim.name = "LogoShieldRim"
    rim.scale = (3.26, 0.14, 1.80)
    bpy.ops.object.transform_apply(scale=True)
    bev2 = rim.modifiers.new(name="Bevel", type='BEVEL')
    bev2.width = 0.20
    bev2.segments = 4
    bpy.ops.object.modifier_apply(modifier="Bevel")
    rim.data.materials.append(mat_neon_cyan)
    set_smooth(rim)
    rim.parent = root

    # SUPER text (white, top)
    t_super = make_text_mesh("Text_SUPER", "SUPER", 0.72, 0.10, 0.028, mat_white, (0.0, -0.02, 0.34), font=font)
    t_super.parent = root

    # Dark outline behind SUPER
    t_super_bg = make_text_mesh("Text_SUPER_Outline", "SUPER", 0.74, 0.08, 0.045, mat_dark_backing, (0.0, 0.05, 0.32), font=font)
    t_super_bg.parent = root

    # QUIZ text (gold, bottom larger)
    t_quiz = make_text_mesh("Text_QUIZ", "QUIZ", 1.02, 0.14, 0.036, mat_gold_text, (0.0, -0.06, -0.36), font=font)
    t_quiz.parent = root

    # Dark outline behind QUIZ
    t_quiz_bg = make_text_mesh("Text_QUIZ_Outline", "QUIZ", 1.05, 0.10, 0.055, mat_dark_backing, (0.0, 0.03, -0.39), font=font)
    t_quiz_bg.parent = root

    # Two golden stars
    star_l = create_star_mesh("Star_Left", 0.30, 0.13, 0.10, mat_star_gold, location=(-1.54, -0.06, -0.04))
    star_l.rotation_euler = (0.0, math.radians(-12), 0.0)
    star_l.parent = root

    star_r = create_star_mesh("Star_Right", 0.30, 0.13, 0.10, mat_star_gold, location=(1.54, -0.06, -0.04))
    star_r.rotation_euler = (0.0, math.radians(12), 0.0)
    star_r.parent = root

    # Crown on top of SUPER
    crown = build_crown_parts("Logo", scale=1.05, parent=root, location=(0.0, -0.02, 0.76))
    crown.rotation_euler = (math.radians(8), math.radians(-6), 0.0)

    # Idle animation for LogoRoot
    scene = bpy.context.scene
    scene.frame_start = 1
    scene.frame_end = 96
    scene.render.fps = 24
    root.animation_data_create()
    action = bpy.data.actions.new(name="LogoFloat")
    root.animation_data.action = action
    for f, z_off, rot_z in [(1, 0.0, -0.03), (25, 0.06, 0.0), (49, 0.0, 0.03), (73, -0.05, 0.0), (96, 0.0, -0.03)]:
        root.location = (0.0, 0.0, z_off)
        root.rotation_euler = (0.0, 0.0, rot_z)
        root.keyframe_insert(data_path="location", frame=f)
        root.keyframe_insert(data_path="rotation_euler", frame=f)
    track = root.animation_data.nla_tracks.new()
    track.name = "LogoFloat"
    strip = track.strips.new("LogoFloat", 1, action)
    strip.name = "LogoFloat"
    root.animation_data.action = None

    save_blend(os.path.join(BLEND_OUT, "logo_super_quiz.blend"))
    export_glb(os.path.join(MODELS_OUT, "logo_super_quiz.glb"))


def build_trophy():
    reset_scene()
    mat_gold = make_pbr_material(
        "Trophy_Gold",
        base_color=(1.0, 0.78, 0.10, 1.0),
        metallic=0.92,
        roughness=0.16,
        emission_color=(1.0, 0.65, 0.05, 1.0),
        emission_strength=0.22,
        coat_weight=0.6,
    )
    mat_base = make_pbr_material(
        "Trophy_BaseDark",
        base_color=(0.08, 0.12, 0.35, 1.0),
        metallic=0.5,
        roughness=0.25,
    )
    root = bpy.data.objects.new("TrophyRoot", None)
    link_obj(root)

    # Pedestal base
    bpy.ops.mesh.primitive_cylinder_add(vertices=28, radius=0.24, depth=0.12, location=(0, 0, 0.06))
    b1 = bpy.context.active_object
    b1.data.materials.append(mat_base)
    set_smooth(b1)
    b1.parent = root

    bpy.ops.mesh.primitive_cylinder_add(vertices=28, radius=0.18, depth=0.07, location=(0, 0, 0.15))
    b2 = bpy.context.active_object
    b2.data.materials.append(mat_gold)
    set_smooth(b2)
    b2.parent = root

    # Stem
    bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.055, depth=0.24, location=(0, 0, 0.29))
    stem = bpy.context.active_object
    stem.data.materials.append(mat_gold)
    set_smooth(stem)
    stem.parent = root

    # Cup bowl (lathe-like stacked cylinders/cone)
    bpy.ops.mesh.primitive_cone_add(vertices=28, radius1=0.09, radius2=0.26, depth=0.34, location=(0, 0, 0.56))
    cup = bpy.context.active_object
    cup.data.materials.append(mat_gold)
    set_smooth(cup)
    cup.parent = root

    bpy.ops.mesh.primitive_torus_add(major_segments=28, minor_segments=12, major_radius=0.255, minor_radius=0.025, location=(0, 0, 0.725))
    cup_rim = bpy.context.active_object
    cup_rim.data.materials.append(mat_gold)
    set_smooth(cup_rim)
    cup_rim.parent = root

    # Handles (torus halves via scaled tori)
    for side in (-1, 1):
        bpy.ops.mesh.primitive_torus_add(major_segments=20, minor_segments=10, major_radius=0.11, minor_radius=0.022, location=(side * 0.24, 0, 0.58))
        h = bpy.context.active_object
        h.rotation_euler = (math.radians(90), 0, 0)
        h.scale = (0.8, 1.15, 1.0)
        h.data.materials.append(mat_gold)
        set_smooth(h)
        h.parent = root

    # Star emblem on front
    star = create_star_mesh("Trophy_Star", 0.09, 0.04, 0.03, mat_gold, location=(0, -0.20, 0.56))
    star.parent = root

    save_blend(os.path.join(BLEND_OUT, "trophy.blend"))
    export_glb(os.path.join(MODELS_OUT, "trophy.glb"))


def build_accessories():
    # 1. hat_crown.glb
    reset_scene()
    build_crown_parts("Acc", scale=0.56, location=(0, 0, 0.02))
    export_glb(os.path.join(MODELS_OUT, "hat_crown.glb"))

    # 2. hat_tophat.glb
    reset_scene()
    mat_black = make_pbr_material("TopHat_Black", base_color=(0.06, 0.06, 0.10, 1.0), metallic=0.15, roughness=0.32, coat_weight=0.45)
    mat_gold = make_pbr_material("TopHat_Gold", base_color=(1.0, 0.78, 0.10, 1.0), metallic=0.88, roughness=0.18, emission_color=(1.0, 0.68, 0.06, 1.0), emission_strength=0.22)
    bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=0.31, depth=0.024, location=(0, 0, 0.02))
    brim = bpy.context.active_object
    brim.data.materials.append(mat_black)
    set_smooth(brim)
    bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=0.20, depth=0.25, location=(0, 0, 0.15))
    cyl = bpy.context.active_object
    cyl.data.materials.append(mat_black)
    set_smooth(cyl)
    bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=0.206, depth=0.052, location=(0, 0, 0.062))
    ribbon = bpy.context.active_object
    ribbon.data.materials.append(mat_gold)
    set_smooth(ribbon)
    export_glb(os.path.join(MODELS_OUT, "hat_tophat.glb"))

    # 3. hat_cap.glb (Hemispherical upper cap dome so bottom doesn't clip into forehead + wide curved visor + top button!)
    reset_scene()
    mat_blue = make_pbr_material("Cap_Blue", base_color=(0.06, 0.46, 0.98, 1.0), roughness=0.40, coat_weight=0.25)
    mat_yellow = make_pbr_material("Cap_Yellow", base_color=(1.0, 0.80, 0.08, 1.0), roughness=0.30, emission_color=(1.0, 0.72, 0.05, 1.0), emission_strength=0.20)
    bm_cap = bmesh.new()
    bmesh.ops.create_uvsphere(bm_cap, u_segments=28, v_segments=16, radius=0.268)
    del_verts = [v for v in bm_cap.verts if v.co.z < -0.015]
    bmesh.ops.delete(bm_cap, geom=del_verts, context='VERTS')
    for v in bm_cap.verts:
        v.co.x *= 1.02
        v.co.y = v.co.y * 1.06 + 0.01
        v.co.z = max(0.0, v.co.z * 0.76) + 0.01
    bmesh.ops.recalc_face_normals(bm_cap, faces=bm_cap.faces)
    create_mesh_obj("CapDome", bm_cap, mat_blue, smooth=True)
    bpy.ops.mesh.primitive_torus_add(major_segments=28, minor_segments=8, major_radius=0.266, minor_radius=0.014, location=(0, 0.01, 0.014))
    cap_Band = bpy.context.active_object
    cap_Band.scale = (1.02, 1.06, 1.0)
    cap_Band.data.materials.append(mat_blue)
    set_smooth(cap_Band)
    bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=0.20, depth=0.022, location=(0, -0.21, 0.018))
    visor = bpy.context.active_object
    visor.scale = (1.06, 0.90, 1.0)
    visor.rotation_euler = (math.radians(8), 0, 0)
    visor.data.materials.append(mat_yellow)
    set_smooth(visor)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.022, location=(0, 0.01, 0.215))
    btn_top = bpy.context.active_object
    btn_top.data.materials.append(mat_yellow)
    set_smooth(btn_top)
    export_glb(os.path.join(MODELS_OUT, "hat_cap.glb"))

    # 4. hat_halo.glb
    reset_scene()
    mat_halo = make_pbr_material("Halo_Gold", base_color=(1.0, 0.88, 0.25, 1.0), metallic=0.5, roughness=0.15, emission_color=(1.0, 0.82, 0.18, 1.0), emission_strength=2.4)
    bpy.ops.mesh.primitive_torus_add(major_segments=32, minor_segments=12, major_radius=0.22, minor_radius=0.028, location=(0, 0, 0.14))
    halo = bpy.context.active_object
    halo.data.materials.append(mat_halo)
    set_smooth(halo)
    export_glb(os.path.join(MODELS_OUT, "hat_halo.glb"))

    # 5. glasses_shades.glb (Wide & tall sculpted Wayfarer frames covering 100% of cartoon eyes + outward ear temples!)
    reset_scene()
    mat_frame = make_pbr_material("Shades_Frame", base_color=(0.08, 0.08, 0.12, 1.0), metallic=0.65, roughness=0.20)
    mat_gold_acc = make_pbr_material("Shades_Gold", base_color=(1.0, 0.78, 0.14, 1.0), metallic=0.88, roughness=0.18)
    mat_lens = make_pbr_material("Shades_Lens", base_color=(0.02, 0.03, 0.07, 1.0), metallic=0.92, roughness=0.06, coat_weight=1.0)
    for side in (-1, 1):
        ang_z = side * math.radians(-10)
        # Outer frame rim
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(side * 0.090, -0.014, -0.004))
        rim = bpy.context.active_object
        rim.scale = (0.148, 0.022, 0.118)
        rim.rotation_euler = (0, 0, ang_z)
        rim.data.materials.append(mat_frame)
        set_smooth(rim)
        # Glossy dark lens slightly proud in front of rim
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(side * 0.090, -0.020, -0.004))
        lens = bpy.context.active_object
        lens.scale = (0.132, 0.018, 0.102)
        lens.rotation_euler = (0, 0, ang_z)
        lens.data.materials.append(mat_lens)
        set_smooth(lens)
        # Gold corner stud accent
        bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=8, radius=0.011, location=(side * 0.154, -0.018, 0.038))
        stud = bpy.context.active_object
        stud.data.materials.append(mat_gold_acc)
        # Temple arm angling outward around head temple (x = 0.16 -> 0.225 so it never clips cheeks!)
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(side * 0.194, 0.095, 0.014))
        arm = bpy.context.active_object
        arm.scale = (0.016, 0.21, 0.018)
        arm.rotation_euler = (0, 0, side * math.radians(-15))
        arm.data.materials.append(mat_frame)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, -0.024, 0.022))
    bridge = bpy.context.active_object
    bridge.scale = (0.056, 0.020, 0.016)
    bridge.data.materials.append(mat_gold_acc)
    export_glb(os.path.join(MODELS_OUT, "glasses_shades.glb"))

    # 6. glasses_star.glb (Full-coverage Star Glasses with solid lens backing disc + outward temple arms!)
    reset_scene()
    mat_star = make_pbr_material("StarGlasses_Gold", base_color=(1.0, 0.82, 0.08, 1.0), metallic=0.72, roughness=0.16, emission_color=(1.0, 0.70, 0.05, 1.0), emission_strength=0.45)
    mat_dark = make_pbr_material("StarGlasses_Lens", base_color=(0.24, 0.06, 0.48, 1.0), metallic=0.65, roughness=0.08, coat_weight=1.0)
    for side in (-1, 1):
        create_star_mesh(f"StarRim_{side}", 0.092, 0.050, 0.024, mat_star, location=(side * 0.092, -0.016, 0.0))
        create_star_mesh(f"StarLens_{side}", 0.076, 0.042, 0.028, mat_dark, location=(side * 0.092, -0.020, 0.0))
        # Inner circular lens backing so sclera never peeks between star valleys
        bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.056, depth=0.020, location=(side * 0.092, -0.015, 0.0))
        back_disc = bpy.context.active_object
        back_disc.rotation_euler = (math.radians(90), 0, 0)
        back_disc.data.materials.append(mat_dark)
        set_smooth(back_disc)
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(side * 0.194, 0.095, 0.012))
        arm = bpy.context.active_object
        arm.scale = (0.015, 0.21, 0.016)
        arm.rotation_euler = (0, 0, side * math.radians(-15))
        arm.data.materials.append(mat_star)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, -0.022, 0.008))
    b = bpy.context.active_object
    b.scale = (0.060, 0.018, 0.016)
    b.data.materials.append(mat_star)
    export_glb(os.path.join(MODELS_OUT, "glasses_star.glb"))

    # 7. glasses_nerd.glb (Open round geek frames so expressive eyes stay 100% visible + outward temple arms!)
    reset_scene()
    mat_rim = make_pbr_material("Nerd_Rim", base_color=(0.06, 0.07, 0.11, 1.0), metallic=0.25, roughness=0.22, coat_weight=0.5)
    mat_bridge_gold = make_pbr_material("Nerd_Gold", base_color=(1.0, 0.80, 0.18, 1.0), metallic=0.85, roughness=0.18)
    for side in (-1, 1):
        bpy.ops.mesh.primitive_torus_add(major_segments=28, minor_segments=12, major_radius=0.064, minor_radius=0.011, location=(side * 0.090, -0.018, 0.0))
        t = bpy.context.active_object
        t.rotation_euler = (math.radians(90), 0, side * math.radians(-8))
        t.data.materials.append(mat_rim)
        set_smooth(t)
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(side * 0.192, 0.095, 0.010))
        arm = bpy.context.active_object
        arm.scale = (0.015, 0.21, 0.016)
        arm.rotation_euler = (0, 0, side * math.radians(-15))
        arm.data.materials.append(mat_rim)
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0.0, -0.022, 0.012))
    b = bpy.context.active_object
    b.scale = (0.056, 0.018, 0.015)
    b.data.materials.append(mat_bridge_gold)
    export_glb(os.path.join(MODELS_OUT, "glasses_nerd.glb"))

    # 8. prop_mic.glb
    reset_scene()
    mat_mic_body = make_pbr_material("Mic_Body", base_color=(0.08, 0.09, 0.12, 1.0), metallic=0.6, roughness=0.28)
    mat_mic_head = make_pbr_material("Mic_Head", base_color=(0.45, 0.48, 0.55, 1.0), metallic=0.9, roughness=0.35)
    mat_mic_ring = make_pbr_material("Mic_GoldRing", base_color=(1.0, 0.76, 0.08, 1.0), metallic=0.9, roughness=0.2)
    bpy.ops.mesh.primitive_cylinder_add(vertices=18, radius=0.02, depth=0.18, location=(0, 0, 0.04))
    handle = bpy.context.active_object
    handle.data.materials.append(mat_mic_body)
    set_smooth(handle)
    bpy.ops.mesh.primitive_cylinder_add(vertices=18, radius=0.023, depth=0.018, location=(0, 0, 0.125))
    ring = bpy.context.active_object
    ring.data.materials.append(mat_mic_ring)
    set_smooth(ring)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=12, radius=0.036, location=(0, 0, 0.16))
    head = bpy.context.active_object
    head.data.materials.append(mat_mic_head)
    set_smooth(head)
    export_glb(os.path.join(MODELS_OUT, "prop_mic.glb"))


def build_medals():
    specs = [
        ("medal_silver.glb", "Medal_Silver", (0.84, 0.88, 0.96, 1.0), (0.10, 0.36, 0.92, 1.0)),
        ("medal_bronze.glb", "Medal_Bronze", (0.82, 0.46, 0.18, 1.0), (0.78, 0.14, 0.22, 1.0)),
    ]
    for fname, mat_name, metal_col, ribbon_col in specs:
        reset_scene()
        mat_metal = make_pbr_material(
            mat_name,
            base_color=metal_col,
            metallic=0.90,
            roughness=0.20,
            emission_color=metal_col,
            emission_strength=0.14,
            coat_weight=0.5,
        )
        mat_ribbon = make_pbr_material(f"{mat_name}_Ribbon", base_color=ribbon_col, roughness=0.55)

        # Medal disc (hanging at chest level in front -Y)
        bpy.ops.mesh.primitive_cylinder_add(vertices=28, radius=0.075, depth=0.018, location=(0, -0.01, -0.02))
        disc = bpy.context.active_object
        disc.rotation_euler = (math.radians(90), 0, 0)
        disc.data.materials.append(mat_metal)
        set_smooth(disc)

        bpy.ops.mesh.primitive_torus_add(major_segments=28, minor_segments=10, major_radius=0.075, minor_radius=0.012, location=(0, -0.01, -0.02))
        rim = bpy.context.active_object
        rim.rotation_euler = (math.radians(90), 0, 0)
        rim.data.materials.append(mat_metal)
        set_smooth(rim)

        star = create_star_mesh(f"{mat_name}_Star", 0.045, 0.020, 0.022, mat_metal, location=(0, -0.02, -0.02))
        star.name = f"{mat_name}_Star"

        # V-ribbon straps going up around neck
        for side in (-1, 1):
            bpy.ops.mesh.primitive_cube_add(size=1.0, location=(side * 0.045, 0.02, 0.09))
            strap = bpy.context.active_object
            strap.scale = (0.026, 0.012, 0.16)
            strap.rotation_euler = (math.radians(-18), 0, side * math.radians(-22))
            strap.data.materials.append(mat_ribbon)

        export_glb(os.path.join(MODELS_OUT, fname))


if __name__ == "__main__":
    build_logo()
    build_trophy()
    build_accessories()
    build_medals()
    print("DONE build_logo_and_props")
