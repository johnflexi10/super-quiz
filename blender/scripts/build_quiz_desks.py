import sys
import os
import math
import bpy
import bmesh

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

from common_blender import (
    reset_scene,
    link_obj,
    make_pbr_material,
    set_smooth,
    export_glb,
    save_blend,
)

PROJECT_ROOT = os.path.abspath(os.path.join(SCRIPT_DIR, "..", ".."))
MODELS_OUT = os.path.join(PROJECT_ROOT, "godot_project", "assets", "models")
BLEND_OUT = os.path.join(PROJECT_ROOT, "blender", "source")


def add_beveled_box(name, loc, scale, mat, bevel_width=0.035, bevel_segs=4, parent=None):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    bev = obj.modifiers.new(name="Bevel", type='BEVEL')
    bev.width = bevel_width
    bev.segments = bevel_segs
    bev.limit_method = 'NONE'
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier="Bevel")
    obj.data.materials.append(mat)
    set_smooth(obj)
    if parent is not None:
        obj.parent = parent
    bpy.ops.object.select_all(action='DESELECT')
    return obj


def add_rounded_rect_frame(name, center_loc, width, height, rim_thick, rim_depth, corner_r, mat, parent=None):
    """Builds a smooth continuous rounded-rectangle LED bezel ring facing -Y (Godot +Z)."""
    bm = bmesh.new()
    segs_per_corner = 6
    hw = width * 0.5
    hh = height * 0.5
    cr = min(corner_r, hw * 0.45, hh * 0.45)

    inner_pts = []
    outer_pts = []
    # 4 corners: top-right, bottom-right, bottom-left, top-left
    corners = [
        (hw - cr, hh - cr, 0.0),
        (hw - cr, -hh + cr, -math.pi * 0.5),
        (-hw + cr, -hh + cr, -math.pi),
        (-hw + cr, hh - cr, -math.pi * 1.5),
    ]
    for cx, cz, start_ang in corners:
        for s in range(segs_per_corner + 1):
            t = s / float(segs_per_corner)
            ang = start_ang - t * (math.pi * 0.5)
            nx = math.cos(ang)
            nz = math.sin(ang)
            inner_pts.append((cx + nx * cr, cz + nz * cr))
            outer_pts.append((cx + nx * (cr + rim_thick), cz + nz * (cr + rim_thick)))

    n = len(inner_pts)
    y_front = center_loc[1] - rim_depth * 0.5
    y_back = center_loc[1] + rim_depth * 0.5

    in_f = [bm.verts.new((center_loc[0] + p[0], y_front, center_loc[2] + p[1])) for p in inner_pts]
    out_f = [bm.verts.new((center_loc[0] + p[0], y_front, center_loc[2] + p[1])) for p in outer_pts]
    in_b = [bm.verts.new((center_loc[0] + p[0], y_back, center_loc[2] + p[1])) for p in inner_pts]
    out_b = [bm.verts.new((center_loc[0] + p[0], y_back, center_loc[2] + p[1])) for p in outer_pts]

    for i in range(n):
        ni = (i + 1) % n
        # Front face (facing -Y)
        bm.faces.new((in_f[i], in_f[ni], out_f[ni], out_f[i]))
        # Back face
        bm.faces.new((out_b[i], out_b[ni], in_b[ni], in_b[i]))
        # Outer rim wall
        bm.faces.new((out_f[i], out_f[ni], out_b[ni], out_b[i]))
        # Inner rim wall
        bm.faces.new((in_b[i], in_b[ni], in_f[ni], in_f[i]))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    link_obj(obj)
    obj.data.materials.append(mat)
    set_smooth(obj)
    if parent is not None:
        obj.parent = parent
    return obj


def build_desk(is_host: bool):
    reset_scene()
    tag = "HostDesk" if is_host else "PlayerDesk"
    root = bpy.data.objects.new(f"{tag}Root", None)
    link_obj(root)

    if is_host:
        mat_body = make_pbr_material(
            "HostDesk_BodyGold",
            base_color=(0.86, 0.64, 0.16, 1.0),
            metallic=0.58,
            roughness=0.28,
            coat_weight=0.60,
        )
        mat_trim = make_pbr_material(
            "HostDesk_TrimGold",
            base_color=(0.98, 0.80, 0.28, 1.0),
            metallic=0.72,
            roughness=0.20,
            coat_weight=0.80,
        )
        mat_screen = make_pbr_material(
            "HostDesk_ScreenDark",
            base_color=(0.03, 0.05, 0.14, 1.0),
            metallic=0.12,
            roughness=0.18,
            coat_weight=0.85,
        )
        mat_rim = make_pbr_material(
            "HostDesk_LedRim",
            base_color=(1.0, 0.84, 0.24, 1.0),
            emission_color=(1.0, 0.80, 0.22, 1.0),
            emission_strength=1.45,
        )
        body_w, body_h, body_d = 0.98, 0.74, 0.44
        scr_w, scr_h, scr_z = 0.80, 0.48, 0.43
        fname = "quiz_desk_host"
    else:
        mat_body = make_pbr_material(
            "PlayerDesk_BodyBlue",
            base_color=(0.14, 0.34, 0.78, 1.0),
            metallic=0.48,
            roughness=0.26,
            coat_weight=0.75,
        )
        mat_trim = make_pbr_material(
            "PlayerDesk_TrimSilver",
            base_color=(0.76, 0.80, 0.88, 1.0),
            metallic=0.72,
            roughness=0.24,
            coat_weight=0.75,
        )
        mat_screen = make_pbr_material(
            "PlayerDesk_ScreenDark",
            base_color=(0.02, 0.06, 0.22, 1.0),
            metallic=0.12,
            roughness=0.18,
            coat_weight=0.85,
        )
        mat_rim = make_pbr_material(
            "PlayerDesk_LedRim",
            base_color=(0.24, 0.84, 1.0, 1.0),
            emission_color=(0.20, 0.82, 1.0, 1.0),
            emission_strength=1.45,
        )
        body_w, body_h, body_d = 0.92, 0.72, 0.44
        scr_w, scr_h, scr_z = 0.74, 0.46, 0.42
        fname = "quiz_desk_player"

    center_y = -0.18  # Back stops at +0.04 (Godot Z=-0.04), front at -0.40 (Godot Z=+0.40)

    # Bottom stepped plinth base
    add_beveled_box(
        "DeskBase",
        loc=(0.0, center_y, 0.055),
        scale=(body_w + 0.12, body_d + 0.09, 0.11),
        mat=mat_trim,
        bevel_width=0.025,
        bevel_segs=3,
        parent=root,
    )

    # Main vertical podium body
    add_beveled_box(
        "DeskBody",
        loc=(0.0, center_y, 0.06 + body_h * 0.5),
        scale=(body_w, body_d, body_h),
        mat=mat_body,
        bevel_width=0.036,
        bevel_segs=4,
        parent=root,
    )

    # Side accent ribs (arcade TV game show detailing)
    for side in (-1, 1):
        add_beveled_box(
            f"DeskSideAccent_{side}",
            loc=(side * (body_w * 0.5 - 0.01), center_y - 0.02, 0.06 + body_h * 0.5),
            scale=(0.045, body_d * 0.72, body_h * 0.84),
            mat=mat_trim,
            bevel_width=0.014,
            bevel_segs=2,
            parent=root,
        )

    # Top sleek beveled counter top
    top_z = 0.06 + body_h + 0.035
    add_beveled_box(
        "DeskTopCounter",
        loc=(0.0, center_y - 0.01, top_z),
        scale=(body_w + 0.14, body_d + 0.10, 0.075),
        mat=mat_trim,
        bevel_width=0.026,
        bevel_segs=3,
        parent=root,
    )

    # Front inlaid dark screen backing (-Y in Blender = +Z facing camera in Godot)
    front_y = center_y - body_d * 0.5
    add_beveled_box(
        "DeskScreenPanel",
        loc=(0.0, front_y - 0.012, scr_z),
        scale=(scr_w, 0.035, scr_h),
        mat=mat_screen,
        bevel_width=0.012,
        bevel_segs=2,
        parent=root,
    )

    # Glowing LED perimeter bezel named "DeskScreenRim" so StageController can tint it dynamically
    add_rounded_rect_frame(
        "DeskScreenRim",
        center_loc=(0.0, front_y - 0.028, scr_z),
        width=scr_w - 0.01,
        height=scr_h - 0.01,
        rim_thick=0.024,
        rim_depth=0.026,
        corner_r=0.045,
        mat=mat_rim,
        parent=root,
    )

    save_blend(os.path.join(BLEND_OUT, f"{fname}.blend"))
    export_glb(os.path.join(MODELS_OUT, f"{fname}.glb"))


if __name__ == "__main__":
    build_desk(True)
    build_desk(False)
    print("DONE build_quiz_desks")
