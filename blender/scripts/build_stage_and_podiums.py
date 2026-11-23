import sys
import os
import math
import bpy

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


def build_stage():
    reset_scene()

    mat_floor_dark = make_pbr_material(
        "Stage_FloorDark",
        base_color=(0.025, 0.05, 0.18, 1.0),
        metallic=0.55,
        roughness=0.09,
        coat_weight=1.0,
    )
    mat_floor_mid = make_pbr_material(
        "Stage_FloorNavy",
        base_color=(0.04, 0.09, 0.30, 1.0),
        metallic=0.45,
        roughness=0.11,
        coat_weight=0.85,
    )
    mat_wall_dark = make_pbr_material(
        "Stage_WallDark",
        base_color=(0.02, 0.03, 0.12, 1.0),
        metallic=0.35,
        roughness=0.38,
    )
    mat_metal_trim = make_pbr_material(
        "Stage_MetalTrim",
        base_color=(0.20, 0.26, 0.44, 1.0),
        metallic=0.88,
        roughness=0.20,
    )
    mat_neon_gold = make_pbr_material(
        "Stage_NeonGold",
        base_color=(1.0, 0.72, 0.10, 1.0),
        metallic=0.1,
        roughness=0.18,
        emission_color=(1.0, 0.68, 0.06, 1.0),
        emission_strength=0.92,
    )
    mat_neon_cyan = make_pbr_material(
        "Stage_NeonCyan",
        base_color=(0.05, 0.72, 1.0, 1.0),
        metallic=0.1,
        roughness=0.18,
        emission_color=(0.04, 0.68, 1.0, 1.0),
        emission_strength=0.82,
    )
    mat_neon_purple = make_pbr_material(
        "Stage_NeonPurple",
        base_color=(0.74, 0.14, 1.0, 1.0),
        metallic=0.1,
        roughness=0.18,
        emission_color=(0.76, 0.14, 1.0, 1.0),
        emission_strength=0.80,
    )
    mat_bulb_warm = make_pbr_material(
        "Stage_MarqueeBulb",
        base_color=(1.0, 0.82, 0.24, 1.0),
        roughness=0.14,
        emission_color=(1.0, 0.74, 0.12, 1.0),
        emission_strength=1.05,
    )

    root = bpy.data.objects.new("StageRoot", None)
    link_obj(root)

    # Outer floor disc
    bpy.ops.mesh.primitive_cylinder_add(vertices=64, radius=13.0, depth=0.30, location=(0, 0, -0.15))
    outer_floor = bpy.context.active_object
    outer_floor.name = "OuterFloor"
    outer_floor.data.materials.append(mat_floor_dark)
    set_smooth(outer_floor)
    outer_floor.parent = root

    # Raised center circular stage platform
    bpy.ops.mesh.primitive_cylinder_add(vertices=64, radius=6.8, depth=0.26, location=(0, 0.0, 0.13))
    center_stage = bpy.context.active_object
    center_stage.name = "CenterStage"
    center_stage.data.materials.append(mat_floor_mid)
    set_smooth(center_stage)
    center_stage.parent = root

    # Inner dark glossy medallion
    bpy.ops.mesh.primitive_cylinder_add(vertices=64, radius=4.8, depth=0.28, location=(0, 0.0, 0.135))
    inner_disc = bpy.context.active_object
    inner_disc.name = "InnerMedallion"
    inner_disc.data.materials.append(mat_floor_dark)
    set_smooth(inner_disc)
    inner_disc.parent = root

    # Glowing rings on stage floor
    for name, r, thickness, z, mat in [
        ("Ring_InnerGold", 4.85, 0.055, 0.275, mat_neon_gold),
        ("Ring_OuterCyan", 6.75, 0.065, 0.26, mat_neon_cyan),
        ("Ring_BasePurple", 6.85, 0.055, 0.04, mat_neon_purple),
        ("Ring_ArenaOuter", 9.6, 0.06, 0.02, mat_neon_gold),
    ]:
        bpy.ops.mesh.primitive_torus_add(major_segments=64, minor_segments=10, major_radius=r, minor_radius=thickness, location=(0, 0, z))
        ring = bpy.context.active_object
        ring.name = name
        ring.data.materials.append(mat)
        set_smooth(ring)
        ring.parent = root

    # Curved backdrop wall behind stage (semi-circle in +Y direction since Godot -Z is forward, Blender +Y is back)
    # Wait: in Blender Y+ is back when exported with export_yup=True (+Y -> -Z in Godot!). Let's verify:
    # Blender (X, Y, Z) -> glTF Y-up (X, Z, -Y). So Blender +Y becomes glTF -Z (behind characters facing -Y -> +Z!).
    num_pillars = 11
    arc_radius = 10.2
    for i in range(num_pillars):
        ang = math.radians(-78.0 + i * (156.0 / (num_pillars - 1)))
        px = math.sin(ang) * arc_radius
        py = math.cos(ang) * arc_radius

        # Pillar housing
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(px, py, 3.2))
        pil = bpy.context.active_object
        pil.name = f"BackdropPillar_{i}"
        pil.scale = (1.1, 0.45, 6.4)
        pil.rotation_euler = (0.0, 0.0, -ang)
        pil.data.materials.append(mat_wall_dark)
        pil.parent = root

        # Glowing neon panel strip facing stage center
        sx = math.sin(ang) * (arc_radius - 0.26)
        sy = math.cos(ang) * (arc_radius - 0.26)
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(sx, sy, 3.2))
        strip = bpy.context.active_object
        strip.name = f"BackdropNeon_{i}"
        strip.scale = (0.58, 0.08, 5.4)
        strip.rotation_euler = (0.0, 0.0, -ang)
        strip.data.materials.append(mat_neon_cyan if i % 2 == 0 else mat_neon_purple)
        strip.parent = root

        # Horizontal gold accent bars on pillar
        for hz in (0.7, 1.35, 5.5):
            bx = math.sin(ang) * (arc_radius - 0.28)
            by = math.cos(ang) * (arc_radius - 0.28)
            bpy.ops.mesh.primitive_cube_add(size=1.0, location=(bx, by, hz))
            hbar = bpy.context.active_object
            hbar.scale = (0.95, 0.12, 0.12)
            hbar.rotation_euler = (0.0, 0.0, -ang)
            hbar.data.materials.append(mat_neon_gold)
            hbar.parent = root

    # Central Grand TV Show Marquee Arch (inspired by image 3)
    arch_y = 8.4
    bpy.ops.mesh.primitive_torus_add(
        major_segments=48, minor_segments=12, major_radius=3.8, minor_radius=0.22, location=(0.0, arch_y, 2.2)
    )
    arch_frame = bpy.context.active_object
    arch_frame.name = "MarqueeArch"
    arch_frame.rotation_euler = (math.radians(90), 0.0, 0.0)
    arch_frame.data.materials.append(mat_metal_trim)
    set_smooth(arch_frame)
    arch_frame.parent = root

    # Marquee bulbs around upper arch
    for i in range(17):
        a = math.radians(15.0 + i * (150.0 / 16.0))
        bx = math.cos(a) * 3.8
        bz = 2.2 + math.sin(a) * 3.8
        bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=8, radius=0.11, location=(bx, arch_y - 0.24, bz))
        bulb = bpy.context.active_object
        bulb.name = f"ArchBulb_{i}"
        bulb.data.materials.append(mat_bulb_warm)
        set_smooth(bulb)
        bulb.parent = root

    # Upper Studio Lighting Truss Ring & Spotlights
    bpy.ops.mesh.primitive_torus_add(major_segments=48, minor_segments=10, major_radius=7.5, minor_radius=0.14, location=(0, 1.2, 6.8))
    truss = bpy.context.active_object
    truss.name = "OverheadTruss"
    truss.data.materials.append(mat_metal_trim)
    set_smooth(truss)
    truss.parent = root

    for i in range(8):
        ang = math.radians(-70 + i * 20)
        sx = math.sin(ang) * 7.5
        sy = 1.2 + math.cos(ang) * 7.5
        bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=0.22, depth=0.45, location=(sx, sy, 6.55))
        can = bpy.context.active_object
        can.name = f"SpotlightCan_{i}"
        can.rotation_euler = (math.radians(40), 0.0, -ang)
        can.data.materials.append(mat_metal_trim)
        set_smooth(can)
        can.parent = root

        # Emissive lens disc
        lx = math.sin(ang) * 7.25
        ly = 1.2 + math.cos(ang) * 7.25
        bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=0.18, depth=0.05, location=(lx, ly, 6.38))
        lens = bpy.context.active_object
        lens.name = f"SpotlightLens_{i}"
        lens.rotation_euler = (math.radians(40), 0.0, -ang)
        lens.data.materials.append(mat_neon_cyan if i % 2 == 0 else mat_bulb_warm)
        set_smooth(lens)
        lens.parent = root

    # Side curved golden step trim risers
    for side in (-1, 1):
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(side * 5.6, 2.5, 0.35))
        step = bpy.context.active_object
        step.name = f"SideRiser_{side}"
        step.scale = (2.4, 3.6, 0.32)
        step.rotation_euler = (0.0, 0.0, side * math.radians(22))
        step.data.materials.append(mat_floor_mid)
        step.parent = root

        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(side * 5.6, 2.5, 0.52))
        trim = bpy.context.active_object
        trim.name = f"SideRiserNeon_{side}"
        trim.scale = (2.42, 3.62, 0.06)
        trim.rotation_euler = (0.0, 0.0, side * math.radians(22))
        trim.data.materials.append(mat_neon_gold)
        trim.parent = root

    save_blend(os.path.join(BLEND_OUT, "stage_arena.blend"))
    export_glb(os.path.join(MODELS_OUT, "stage_arena.glb"))


def build_podium_3d():
    reset_scene()
    mat_floor_plate = make_pbr_material("Podium_FloorPlate", base_color=(0.04, 0.08, 0.28, 1.0), metallic=0.25, roughness=0.42, coat_weight=0.35)
    mat_plate_rim = make_pbr_material("Podium_PlateRim", base_color=(0.18, 0.72, 1.0, 1.0), emission_color=(0.15, 0.68, 1.0, 1.0), emission_strength=1.2)
    mat_gold = make_pbr_material("Podium_Gold", base_color=(0.94, 0.66, 0.08, 1.0), metallic=0.52, roughness=0.36, coat_weight=0.4)
    mat_gold_glow = make_pbr_material("Podium_GoldGlow", base_color=(1.0, 0.85, 0.2, 1.0), emission_color=(1.0, 0.76, 0.08, 1.0), emission_strength=1.25)
    mat_silver = make_pbr_material("Podium_Silver", base_color=(0.38, 0.52, 0.84, 1.0), metallic=0.50, roughness=0.38, coat_weight=0.4)
    mat_silver_glow = make_pbr_material("Podium_SilverGlow", base_color=(0.3, 0.75, 1.0, 1.0), emission_color=(0.22, 0.72, 1.0, 1.0), emission_strength=1.20)
    mat_bronze = make_pbr_material("Podium_Bronze", base_color=(0.74, 0.38, 0.16, 1.0), metallic=0.50, roughness=0.38, coat_weight=0.35)
    mat_bronze_glow = make_pbr_material("Podium_BronzeGlow", base_color=(1.0, 0.55, 0.18, 1.0), emission_color=(1.0, 0.48, 0.12, 1.0), emission_strength=1.15)
    mat_badge_bg = make_pbr_material("Podium_BadgeDark", base_color=(0.04, 0.07, 0.22, 1.0), metallic=0.3, roughness=0.35)

    root = bpy.data.objects.new("PodiumRoot", None)
    link_obj(root)

    # Smooth flat floor plate beneath the 3 podiums ("placa de piso liso")
    bpy.ops.mesh.primitive_cylinder_add(vertices=64, radius=3.15, depth=0.08, location=(0.0, 0.0, 0.04))
    plate = bpy.context.active_object
    plate.name = "PodiumFloorPlate"
    plate.scale = (1.02, 0.65, 1.0)
    bpy.ops.object.transform_apply(scale=True)
    plate.data.materials.append(mat_floor_plate)
    set_smooth(plate)
    plate.parent = root

    bpy.ops.mesh.primitive_torus_add(major_segments=64, minor_segments=10, major_radius=3.15, minor_radius=0.035, location=(0.0, 0.0, 0.08))
    plate_rim = bpy.context.active_object
    plate_rim.name = "PodiumFloorPlateRim"
    plate_rim.scale = (1.02, 0.65, 1.0)
    bpy.ops.object.transform_apply(scale=True)
    plate_rim.data.materials.append(mat_plate_rim)
    set_smooth(plate_rim)
    plate_rim.parent = root

    specs = [
        ("Place_1", 0.0, 1.35, 0.88, 0.21, 1.02, mat_gold, mat_gold_glow),
        ("Place_2", -1.75, 0.95, 0.78, 0.17, 0.77, mat_silver, mat_silver_glow),
        ("Place_3", 1.75, 0.70, 0.74, 0.135, 0.59, mat_bronze, mat_bronze_glow),
    ]
    for name, x, height, rad, plaque_r, plaque_z, mat_body, mat_glow in specs:
        bpy.ops.mesh.primitive_cylinder_add(vertices=48, radius=rad, depth=height, location=(x, 0.0, 0.08 + height * 0.5))
        cyl = bpy.context.active_object
        cyl.name = name
        cyl.data.materials.append(mat_body)
        set_smooth(cyl)
        cyl.parent = root

        # Top glowing rim
        bpy.ops.mesh.primitive_torus_add(major_segments=48, minor_segments=10, major_radius=rad, minor_radius=0.036, location=(x, 0.0, 0.08 + height))
        rim = bpy.context.active_object
        rim.name = f"{name}_TopRim"
        rim.data.materials.append(mat_glow)
        set_smooth(rim)
        rim.parent = root

        # Bottom glowing rim
        bpy.ops.mesh.primitive_torus_add(major_segments=48, minor_segments=10, major_radius=rad + 0.02, minor_radius=0.032, location=(x, 0.0, 0.11))
        brim = bpy.context.active_object
        brim.name = f"{name}_BotRim"
        brim.data.materials.append(mat_glow)
        set_smooth(brim)
        brim.parent = root

        # Front circular rank plaque (-Y in Blender -> +Z front in Godot)
        bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=plaque_r, depth=0.05, location=(x, -rad - 0.01, plaque_z))
        plaque = bpy.context.active_object
        plaque.name = f"{name}_FrontPlaque"
        plaque.rotation_euler = (math.radians(90), 0.0, 0.0)
        plaque.data.materials.append(mat_badge_bg)
        set_smooth(plaque)
        plaque.parent = root

        bpy.ops.mesh.primitive_torus_add(major_segments=32, minor_segments=8, major_radius=plaque_r, minor_radius=0.020, location=(x, -rad - 0.03, plaque_z))
        plaque_rim = bpy.context.active_object
        plaque_rim.name = f"{name}_FrontPlaqueRim"
        plaque_rim.rotation_euler = (math.radians(90), 0.0, 0.0)
        plaque_rim.data.materials.append(mat_glow)
        set_smooth(plaque_rim)
        plaque_rim.parent = root

    save_blend(os.path.join(BLEND_OUT, "podium_3d.blend"))
    export_glb(os.path.join(MODELS_OUT, "podium_3d.glb"))


def build_lobby_pedestal():
    reset_scene()
    mat_base = make_pbr_material("Pedestal_Base", base_color=(0.05, 0.10, 0.34, 1.0), metallic=0.72, roughness=0.16, coat_weight=0.85)
    mat_ring = make_pbr_material("Pedestal_GlowRing", base_color=(0.10, 0.78, 1.0, 1.0), emission_color=(0.08, 0.78, 1.0, 1.0), emission_strength=1.05)
    mat_ring_lower = make_pbr_material("Pedestal_GlowPurple", base_color=(0.72, 0.18, 1.0, 1.0), emission_color=(0.74, 0.18, 1.0, 1.0), emission_strength=0.95)

    root = bpy.data.objects.new("LobbyPedestalRoot", None)
    link_obj(root)

    bpy.ops.mesh.primitive_cylinder_add(vertices=36, radius=0.62, depth=0.14, location=(0, 0, 0.07))
    disc = bpy.context.active_object
    disc.name = "PedestalDisc"
    disc.data.materials.append(mat_base)
    set_smooth(disc)
    disc.parent = root

    bpy.ops.mesh.primitive_torus_add(major_segments=36, minor_segments=10, major_radius=0.61, minor_radius=0.032, location=(0, 0, 0.14))
    ring = bpy.context.active_object
    ring.name = "PedestalRing"
    ring.data.materials.append(mat_ring)
    set_smooth(ring)
    ring.parent = root

    bpy.ops.mesh.primitive_torus_add(major_segments=36, minor_segments=10, major_radius=0.635, minor_radius=0.022, location=(0, 0, 0.04))
    lring = bpy.context.active_object
    lring.name = "PedestalLowerRing"
    lring.data.materials.append(mat_ring_lower)
    set_smooth(lring)
    lring.parent = root

    save_blend(os.path.join(BLEND_OUT, "lobby_pedestal.blend"))
    export_glb(os.path.join(MODELS_OUT, "lobby_pedestal.glb"))


if __name__ == "__main__":
    build_stage()
    build_podium_3d()
    build_lobby_pedestal()
    print("DONE build_stage_and_podiums")
