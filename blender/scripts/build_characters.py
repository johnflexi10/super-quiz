import sys
import os
import math
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler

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


# ---------------------------------------------------------------------------
# CHARACTER ARCHETYPES (Faithful to Super Quiz splash_bg_v3 art direction)
# ---------------------------------------------------------------------------
CHARACTER_PRESETS = [
    {
        "id": "char_leo",
        "name": "Léo",
        "height_scale": 1.00,
        "shoulder_scale": 1.00,
        "jaw_width": 1.00,
        "skin": (0.80, 0.52, 0.35, 1.0),
        "blush": (0.90, 0.42, 0.34),
        "lip": (0.64, 0.30, 0.26, 1.0),
        "hair_color": (0.09, 0.06, 0.05, 1.0),      # Rich ebony-black afro curls
        "hair_hi": (0.24, 0.16, 0.12, 1.0),
        "eye_color": (0.68, 0.42, 0.10),            # Warm golden-amber eyes
        "eye_ring": (0.18, 0.08, 0.02),
        "torso_color": (0.10, 0.36, 0.92, 1.0),     # Vibrant Royal Cobalt Blue showman blazer
        "shirt_color": (0.98, 0.78, 0.14, 1.0),     # Golden yellow dress shirt
        "accent_color": (0.12, 0.84, 1.00, 1.0),    # Electric cyan bowtie & pocket square
        "pants_color": (0.11, 0.15, 0.28, 1.0),     # Tailored dark navy trousers
        "shoe_color": (0.94, 0.64, 0.10, 1.0),      # Golden-amber show sneakers
        "sock_color": (0.95, 0.96, 0.99, 1.0),
        "hair_style": "curly",
        "outfit_style": "blazer",
        "eyelash_wing": False,
        "extra": "belt_buckle",
    },
    {
        "id": "char_luna",
        "name": "Luna",
        "height_scale": 0.96,
        "shoulder_scale": 0.88,
        "jaw_width": 0.88,
        "skin": (0.91, 0.66, 0.50, 1.0),
        "blush": (0.98, 0.46, 0.48),
        "lip": (0.84, 0.36, 0.40, 1.0),
        "hair_color": (0.28, 0.14, 0.07, 1.0),
        "hair_hi": (0.50, 0.28, 0.14, 1.0),
        "eye_color": (0.38, 0.20, 0.08),
        "eye_ring": (0.10, 0.05, 0.02),
        "torso_color": (0.46, 0.16, 0.82, 1.0),     # Purple varsity jacket
        "shirt_color": (0.97, 0.98, 1.00, 1.0),     # Crisp white tee
        "accent_color": (0.97, 0.98, 1.00, 1.0),    # White varsity details
        "pants_color": (0.18, 0.48, 0.86, 1.0),     # Blue shorts
        "shoe_color": (0.48, 0.18, 0.84, 1.0),      # Purple & white sneakers
        "sock_color": (0.98, 0.96, 0.99, 1.0),
        "hair_style": "long",
        "outfit_style": "overalls",
        "eyelash_wing": True,
        "extra": "headband_hoops",
    },
    {
        "id": "char_rafa",
        "name": "Rafa7",
        "height_scale": 1.04,
        "shoulder_scale": 1.10,
        "jaw_width": 1.06,
        "skin": (0.88, 0.63, 0.46, 1.0),
        "blush": (0.90, 0.46, 0.38),
        "lip": (0.68, 0.35, 0.30, 1.0),
        "hair_color": (0.54, 0.20, 0.07, 1.0),      # Stylish Copper-Auburn / Chestnut-Red Pompadour
        "hair_hi": (0.82, 0.38, 0.14, 1.0),
        "eye_color": (0.16, 0.62, 0.26),            # Sharp Emerald-Green eyes
        "eye_ring": (0.04, 0.20, 0.08),
        "torso_color": (0.84, 0.12, 0.18, 1.0),     # Vibrant Crimson-Red Street Moto Jacket
        "shirt_color": (0.97, 0.97, 0.99, 1.0),     # Crisp white crew tee
        "accent_color": (1.00, 0.78, 0.14, 1.0),    # Solar Gold racing stripes
        "pants_color": (0.14, 0.20, 0.34, 1.0),     # Dark indigo street denim
        "shoe_color": (0.84, 0.14, 0.20, 1.0),      # Crimson-Red & White street sneakers
        "sock_color": (0.92, 0.94, 0.98, 1.0),
        "hair_style": "pompadour",
        "outfit_style": "moto_jacket",
        "eyelash_wing": False,
        "extra": "goatee",
    },
    {
        "id": "char_mika",
        "name": "Mika",
        "height_scale": 0.96,
        "shoulder_scale": 0.95,
        "jaw_width": 0.94,
        "skin": (0.96, 0.77, 0.65, 1.0),
        "blush": (1.00, 0.52, 0.54),
        "lip": (0.82, 0.40, 0.42, 1.0),
        "hair_color": (0.06, 0.54, 0.88, 1.0),      # Electric Cyan-Blue Spiky Anime Hair
        "hair_hi": (0.26, 0.86, 1.00, 1.0),
        "eye_color": (0.64, 0.22, 0.96),            # Neon Amethyst-Violet eyes
        "eye_ring": (0.20, 0.05, 0.38),
        "torso_color": (0.10, 0.72, 0.46, 1.0),     # Emerald-Green Pro Gamer Hoodie
        "shirt_color": (0.14, 0.92, 0.98, 1.0),     # Electric Cyan hoodie lining & drawstrings
        "accent_color": (0.14, 0.94, 0.98, 1.0),    # Neon Cyan glow accents
        "pants_color": (0.14, 0.16, 0.22, 1.0),     # Tapered dark cyber joggers
        "shoe_color": (0.10, 0.76, 0.48, 1.0),      # Emerald-Green & White high-tops
        "sock_color": (0.95, 0.97, 1.00, 1.0),
        "hair_style": "spiky",
        "outfit_style": "hoodie",
        "eyelash_wing": False,
        "extra": "headphones",
    },
]


# ---------------------------------------------------------------------------
# PROCEDURAL PACKED PBR TEXTURES (Zero external deps; packed directly in GLB)
# ---------------------------------------------------------------------------
def _pack_image(name, width, height, pixels):
    img = bpy.data.images.new(name=name, width=width, height=height, alpha=True)
    img.pixels.foreach_set(pixels)
    img.pack()
    return img


def make_iris_texture(name, iris_rgb, ring_rgb):
    sz = 192
    pixels = [0.0] * (sz * sz * 4)
    half = (sz - 1) * 0.5
    ir, ig, ib = iris_rgb
    rr, rg, rb = ring_rgb

    for y in range(sz):
        ny = (y - half) / half
        for x in range(sz):
            nx = (x - half) / half
            dist = math.hypot(nx, ny)
            ang = math.atan2(ny, nx)
            idx = (y * sz + x) * 4

            if dist > 0.96:
                # Soft sclera transition
                r, g, b = 0.96, 0.97, 1.0
            elif dist > 0.80:
                # Dark limbal outer ring
                t = (dist - 0.80) / 0.16
                r = rr * (1.0 - t * 0.35) + 0.05 * t
                g = rg * (1.0 - t * 0.35) + 0.05 * t
                b = rb * (1.0 - t * 0.35) + 0.08 * t
            elif dist > 0.37:
                # Fibrous iris radial gradient (brighter lower half like Pixar eyes!)
                rad_t = (dist - 0.37) / 0.43
                fiber = 0.5 + 0.5 * math.sin(ang * 26.0 + math.sin(ang * 7.0) * 1.6)
                lower_glow = max(0.0, -ny) * 0.42
                upper_shadow = max(0.0, ny) * 0.34
                bright = 0.82 + 0.24 * fiber + lower_glow - upper_shadow - rad_t * 0.25
                r = min(1.0, max(0.0, ir * bright))
                g = min(1.0, max(0.0, ig * bright))
                b = min(1.0, max(0.0, ib * bright))
            else:
                # Deep glossy pupil
                r, g, b = 0.02, 0.02, 0.035

            # Dual crisp specular catchlights (upper-left primary + lower-right tiny bounce)
            d_hi1 = math.hypot(nx + 0.26, ny - 0.28)
            if d_hi1 < 0.20:
                s = max(0.0, 1.0 - (d_hi1 / 0.20) ** 3)
                r = r * (1.0 - s) + 1.0 * s
                g = g * (1.0 - s) + 1.0 * s
                b = b * (1.0 - s) + 1.0 * s

            d_hi2 = math.hypot(nx - 0.25, ny + 0.26)
            if d_hi2 < 0.095:
                s2 = max(0.0, 1.0 - (d_hi2 / 0.095) ** 3) * 0.85
                r = r * (1.0 - s2) + 0.96 * s2
                g = g * (1.0 - s2) + 0.99 * s2
                b = b * (1.0 - s2) + 1.0 * s2

            pixels[idx] = r
            pixels[idx + 1] = g
            pixels[idx + 2] = b
            pixels[idx + 3] = 1.0
    return _pack_image(name, sz, sz, pixels)


def make_face_skin_texture(name, skin_rgba, blush_rgb):
    """UV space: u=0.5 front center (-Y), v=0.5 eye/cheek midline, v=0 chin, v=1 crown."""
    sz = 192
    pixels = [0.0] * (sz * sz * 4)
    sr, sg, sb = skin_rgba[0], skin_rgba[1], skin_rgba[2]
    br, bg, bb = blush_rgb

    for y in range(sz):
        v = y / float(sz - 1)
        for x in range(sz):
            u = x / float(sz - 1)
            idx = (y * sz + x) * 4

            r, g, b = sr, sg, sb
            # Warm cheek blush on both sides of nose (u ~ 0.39 and 0.61, v ~ 0.40)
            for cu in (0.39, 0.61):
                dc = math.hypot((u - cu) * 1.45, (v - 0.40) * 1.85)
                if dc < 0.16:
                    w = ((1.0 - dc / 0.16) ** 2.0) * 0.44
                    r = r * (1.0 - w) + br * w
                    g = g * (1.0 - w) + bg * w
                    b = b * (1.0 - w) + bb * w

            # Subtle warm nose tip tint (u=0.50, v=0.44)
            dn = math.hypot((u - 0.50) * 2.2, (v - 0.44) * 2.2)
            if dn < 0.10:
                wn = ((1.0 - dn / 0.10) ** 2.0) * 0.25
                r = r * (1.0 - wn) + br * wn
                g = g * (1.0 - wn) + bg * wn
                b = b * (1.0 - wn) + bb * wn

            # Soft under-chin ambient occlusion + seamless Gaussian forehead highlight
            if v < 0.22:
                ao = ((0.22 - v) / 0.22) ** 1.5 * 0.16
                r *= (1.0 - ao)
                g *= (1.0 - ao * 1.08)
                b *= (1.0 - ao * 1.05)
            hi = math.exp(-((u - 0.50) / 0.14) ** 2 - ((v - 0.68) / 0.10) ** 2) * 0.06
            r = min(1.0, r + hi)
            g = min(1.0, g + hi * 0.95)
            b = min(1.0, b + hi * 0.85)

            pixels[idx] = r
            pixels[idx + 1] = g
            pixels[idx + 2] = b
            pixels[idx + 3] = 1.0
    return _pack_image(name, sz, sz, pixels)


def make_fabric_texture(name, base_rgba, style="weave"):
    """Subtle procedural cloth weave + soft vertical shading folds (white-neutral friendly for tinting!)."""
    sz = 128
    pixels = [0.0] * (sz * sz * 4)
    br, bg, bb = base_rgba[0], base_rgba[1], base_rgba[2]
    for y in range(sz):
        v = y / float(sz - 1)
        for x in range(sz):
            u = x / float(sz - 1)
            idx = (y * sz + x) * 4
            if style == "denim":
                twill = math.sin((x + y) * 1.45) * 0.045 + math.sin((x - y * 2) * 0.65) * 0.025
                shade = 0.96 + twill - (1.0 - v) * 0.08
            elif style == "hoodie":
                knit = math.sin(x * 1.9) * math.cos(y * 1.9) * 0.032
                fold = math.sin(u * math.tau * 5.0) * 0.04
                shade = 0.98 + knit + fold - (1.0 - v) * 0.10
            else:
                weave = (math.sin(x * 2.2) + math.cos(y * 2.2)) * 0.018
                fold = math.sin(u * math.tau * 4.0) * 0.035
                shade = 0.99 + weave + fold - (1.0 - v) * 0.09
            pixels[idx] = min(1.0, max(0.0, br * shade))
            pixels[idx + 1] = min(1.0, max(0.0, bg * shade))
            pixels[idx + 2] = min(1.0, max(0.0, bb * shade))
            pixels[idx + 3] = 1.0
    return _pack_image(name, sz, sz, pixels)


def make_hair_texture(name, dark_rgba, hi_rgba):
    """Directional hair strand highlights + root-to-tip depth gradient."""
    sz = 128
    pixels = [0.0] * (sz * sz * 4)
    dr, dg, db = dark_rgba[0], dark_rgba[1], dark_rgba[2]
    hr, hg, hb = hi_rgba[0], hi_rgba[1], hi_rgba[2]
    for y in range(sz):
        v = y / float(sz - 1)
        # Soft bright sheen band near v=0.68
        band = math.exp(-((v - 0.68) / 0.18) ** 2) * 0.55
        root_ao = 0.72 + 0.28 * min(1.0, v * 2.2)
        for x in range(sz):
            u = x / float(sz - 1)
            idx = (y * sz + x) * 4
            strand = 0.5 + 0.5 * math.sin(u * math.tau * 22.0 + math.sin(v * 6.0) * 0.8)
            t = min(1.0, max(0.0, strand * 0.45 + band * (0.65 + 0.35 * strand)))
            r = (dr * (1.0 - t) + hr * t) * root_ao
            g = (dg * (1.0 - t) + hg * t) * root_ao
            b = (db * (1.0 - t) + hb * t) * root_ao
            pixels[idx] = min(1.0, r)
            pixels[idx + 1] = min(1.0, g)
            pixels[idx + 2] = min(1.0, b)
            pixels[idx + 3] = 1.0
    return _pack_image(name, sz, sz, pixels)


def make_textured_material(name, image, roughness=0.45, metallic=0.0, coat_weight=0.0, specular=0.5, emission_color=None, emission_strength=0.0):
    mat = make_pbr_material(
        name,
        base_color=(1.0, 1.0, 1.0, 1.0),
        metallic=metallic,
        roughness=roughness,
        coat_weight=coat_weight,
        specular=specular,
        emission_color=emission_color if emission_color else (0.0, 0.0, 0.0, 1.0),
        emission_strength=emission_strength,
    )
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    tex_node = nt.nodes.new('ShaderNodeTexImage')
    tex_node.image = image
    nt.links.new(tex_node.outputs['Color'], bsdf.inputs['Base Color'])
    return mat


# ---------------------------------------------------------------------------
# ORGANIC BMESH SCULPTING & SMOOTH-WEIGHT HELPERS
# ---------------------------------------------------------------------------
def _get_uv_layer(bm):
    uv_layer = bm.loops.layers.uv.get("UVMap")
    if uv_layer is None:
        uv_layer = bm.loops.layers.uv.new("UVMap")
    return uv_layer


def _apply_uv_cylindrical(bm, center_xy=(0.0, 0.0), z_min=0.0, z_max=1.0):
    uv_layer = _get_uv_layer(bm)
    cx, cy = center_xy
    dz = max(z_max - z_min, 1e-4)
    for f in bm.faces:
        for loop in f.loops:
            co = loop.vert.co
            ang = math.atan2(co.x - cx, -(co.y - cy))  # 0 at front (-Y)
            u = 0.5 + (ang / math.tau)
            v = max(0.0, min(1.0, (co.z - z_min) / dz))
            loop[uv_layer].uv = (u, v)


def _apply_uv_planar_front(bm, center_xz, radius_xz):
    uv_layer = _get_uv_layer(bm)
    cx, cz = center_xz
    rx, rz = max(radius_xz[0], 1e-4), max(radius_xz[1], 1e-4)
    for f in bm.faces:
        for loop in f.loops:
            co = loop.vert.co
            u = 0.5 + (co.x - cx) / (2.0 * rx)
            v = 0.5 + (co.z - cz) / (2.0 * rz)
            loop[uv_layer].uv = (max(0.0, min(1.0, u)), max(0.0, min(1.0, v)))


def _obj_from_bmesh(parts_list, name, bm, mat, weights_fn):
    mesh = bpy.data.meshes.new(name)
    bm.normal_update()
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    link_obj(obj)
    obj.data.materials.append(mat)
    set_smooth(obj)
    for v_idx, v in enumerate(obj.data.vertices):
        wmap = weights_fn(v.co)
        for bname, w in wmap.items():
            if w <= 0.001:
                continue
            vg = obj.vertex_groups.get(bname)
            if vg is None:
                vg = obj.vertex_groups.new(name=bname)
            vg.add([v_idx], w, 'REPLACE')
    parts_list.append(obj)
    return obj


def build_loft_tube(parts_list, name, rings, segs, mat, weights_fn, cap_start=True, cap_end=True, uv_style="cyl"):
    """
    rings: list of (cx, cy, cz, rx, ry, tilt_x_rad, y_offset_front)
    Creates a smooth organic lofted limb/torso/collar with blended bone weights.
    """
    bm = bmesh.new()
    ring_verts = []
    z_min = min(r[2] for r in rings)
    z_max = max(r[2] for r in rings)
    cx_avg = sum(r[0] for r in rings) / len(rings)
    cy_avg = sum(r[1] for r in rings) / len(rings)

    for r_data in rings:
        cx, cy, cz, rx, ry = r_data[:5]
        tilt = r_data[5] if len(r_data) > 5 else 0.0
        verts = []
        for s in range(segs):
            ang = (s / float(segs)) * math.tau
            lx = math.sin(ang) * rx
            ly = -math.cos(ang) * ry
            lz = ly * math.sin(tilt)
            ly_t = ly * math.cos(tilt)
            verts.append(bm.verts.new((cx + lx, cy + ly_t, cz + lz)))
        ring_verts.append(verts)

    for ri in range(len(ring_verts) - 1):
        r0 = ring_verts[ri]
        r1 = ring_verts[ri + 1]
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new((r0[s], r0[sn], r1[sn], r1[s]))

    if cap_start and len(ring_verts[0]) >= 3:
        c0 = rings[0]
        cv = bm.verts.new((c0[0], c0[1], c0[2]))
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new((ring_verts[0][sn], ring_verts[0][s], cv))
    if cap_end and len(ring_verts[-1]) >= 3:
        ce = rings[-1]
        cv = bm.verts.new((ce[0], ce[1], ce[2]))
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new((ring_verts[-1][s], ring_verts[-1][sn], cv))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    _apply_uv_cylindrical(bm, (cx_avg, cy_avg), z_min, z_max)
    return _obj_from_bmesh(parts_list, name, bm, mat, weights_fn)


def build_open_jacket_shell(parts_list, name, rings, arc_segs, mat, weights_fn, open_deg_start=23.0, open_deg_end=25.0, thickness=0.015, front_patch=False):
    """Builds a watertight manifold open-front jacket/blazer shell (or curved front kangaroo pocket if front_patch=True)."""
    bm = bmesh.new()
    ring_verts = []
    z_min = min(r[2] for r in rings)
    z_max = max(r[2] for r in rings)
    n_rings = len(rings)

    for ri, r in enumerate(rings):
        cx, cy, cz, rx, ry = r[0], r[1], r[2], r[3], r[4]
        t_r = ri / float(max(1, n_rings - 1))
        deg = r[5] if len(r) >= 6 else (open_deg_start * (1.0 - t_r) + open_deg_end * t_r)
        if front_patch:
            ang_0 = math.radians(-deg)
            ang_1 = math.radians(deg)
        else:
            ang_0 = math.radians(deg)
            ang_1 = math.radians(360.0 - deg)

        verts = []
        for j in range(arc_segs + 1):
            ang = ang_0 + (j / float(arc_segs)) * (ang_1 - ang_0)
            verts.append(bm.verts.new((cx + math.sin(ang) * rx, cy - math.cos(ang) * ry, cz)))
        rx_in = max(0.02, rx - thickness)
        ry_in = max(0.02, ry - thickness)
        for j in range(arc_segs, -1, -1):
            ang = ang_0 + (j / float(arc_segs)) * (ang_1 - ang_0)
            verts.append(bm.verts.new((cx + math.sin(ang) * rx_in, cy - math.cos(ang) * ry_in, cz)))
        ring_verts.append(verts)

    m_loop = 2 * (arc_segs + 1)
    for ri in range(n_rings - 1):
        r0 = ring_verts[ri]
        r1 = ring_verts[ri + 1]
        for k in range(m_loop):
            kn = (k + 1) % m_loop
            bm.faces.new((r0[k], r0[kn], r1[kn], r1[k]))

    r_bot = ring_verts[0]
    r_top = ring_verts[-1]
    for j in range(arc_segs):
        jn = j + 1
        in_j = m_loop - 1 - j
        in_jn = m_loop - 1 - jn
        bm.faces.new((r_bot[jn], r_bot[j], r_bot[in_j], r_bot[in_jn]))
        bm.faces.new((r_top[j], r_top[jn], r_top[in_jn], r_top[in_j]))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    _apply_uv_cylindrical(bm, (0.0, 0.0), z_min, z_max)
    w_fn = (lambda _co: {weights_fn: 1.0}) if isinstance(weights_fn, str) else weights_fn
    return _obj_from_bmesh(parts_list, name, bm, mat, w_fn)


def build_tapered_strand(parts_list, name, points_radii, segs, mat, bone_name):
    """Builds a smooth tapered 3D hair lock / eyebrow / strap along a 3D curve."""
    bm = bmesh.new()
    ring_verts = []
    n = len(points_radii)
    for i, (pt, rx, ry) in enumerate(points_radii):
        p = Vector(pt)
        if i == 0:
            tangent = (Vector(points_radii[1][0]) - p).normalized()
        elif i == n - 1:
            tangent = (p - Vector(points_radii[i - 1][0])).normalized()
        else:
            tangent = (Vector(points_radii[i + 1][0]) - Vector(points_radii[i - 1][0])).normalized()
        up = Vector((0, 0, 1)) if abs(tangent.z) < 0.92 else Vector((0, 1, 0))
        side_x = tangent.cross(up).normalized()
        side_y = side_x.cross(tangent).normalized()

        verts = []
        for s in range(segs):
            ang = (s / float(segs)) * math.tau
            offset = side_x * (math.cos(ang) * rx) + side_y * (math.sin(ang) * ry)
            verts.append(bm.verts.new(p + offset))
        ring_verts.append(verts)

    for i in range(n - 1):
        r0, r1 = ring_verts[i], ring_verts[i + 1]
        for s in range(segs):
            sn = (s + 1) % segs
            bm.faces.new((r0[s], r0[sn], r1[sn], r1[s]))

    # Pointed/rounded tips
    p_start = Vector(points_radii[0][0])
    p_end = Vector(points_radii[-1][0])
    v_s = bm.verts.new(p_start)
    v_e = bm.verts.new(p_end)
    for s in range(segs):
        sn = (s + 1) % segs
        bm.faces.new((ring_verts[0][sn], ring_verts[0][s], v_s))
        bm.faces.new((ring_verts[-1][s], ring_verts[-1][sn], v_e))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    uv_layer = _get_uv_layer(bm)
    # Map v along strand length for glossy hair highlight band
    for f in bm.faces:
        for loop in f.loops:
            co = loop.vert.co
            v = max(0.0, min(1.0, (co.z - 0.95) / 0.72))
            u = 0.5 + math.atan2(co.x, -co.y) / math.tau
            loop[uv_layer].uv = (u, v)

    w_fn = (lambda _co: {bone_name: 1.0}) if isinstance(bone_name, str) else bone_name
    return _obj_from_bmesh(parts_list, name, bm, mat, w_fn)


def add_prim(parts_list, name, prim_fn, mat, bone_name, loc=(0, 0, 0), scale=(1, 1, 1), rot=(0, 0, 0), uv_front=None):
    prim_fn(location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    obj.rotation_euler = rot
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.data.materials.append(mat)
    set_smooth(obj)
    if uv_front is not None:
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        _apply_uv_planar_front(bm, uv_front[0], uv_front[1])
        bm.to_mesh(obj.data)
        bm.free()
    vg = obj.vertex_groups.new(name=bone_name)
    vg.add(list(range(len(obj.data.vertices))), 1.0, 'REPLACE')
    parts_list.append(obj)
    return obj


# ---------------------------------------------------------------------------
# ARMATURE (Preserves ALL existing bone names + adds EyelidL / EyelidR)
# ---------------------------------------------------------------------------
def build_armature(height_scale=1.0, shoulder_scale=1.0):
    arm_data = bpy.data.armatures.new("CharArmature")
    arm_obj = bpy.data.objects.new("Armature", arm_data)
    link_obj(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode='EDIT')

    eb = arm_data.edit_bones
    hs = height_scale
    ss = shoulder_scale

    def add_bone(name, head, tail, parent=None, connected=False):
        b = eb.new(name)
        b.head = Vector((head[0], head[1], head[2] * hs))
        b.tail = Vector((tail[0], tail[1], tail[2] * hs))
        if parent is not None:
            b.parent = parent
            b.use_connect = connected
        return b

    root = add_bone("Root", (0, 0, 0), (0, 0, 0.14))
    hips = add_bone("Hips", (0, 0, 0.56), (0, 0, 0.68), root)
    spine = add_bone("Spine", (0, 0, 0.68), (0, 0, 0.85), hips, True)
    chest = add_bone("Chest", (0, 0, 0.85), (0, 0, 1.02), spine, True)
    neck = add_bone("Neck", (0, 0, 1.02), (0, 0, 1.09), chest, True)
    head = add_bone("Head", (0, 0, 1.09), (0, 0, 1.54), neck, True)
    add_bone("HeadTop", (0, 0, 1.54), (0, 0, 1.66), head)
    add_bone("Jaw", (0, -0.10, 1.19), (0, -0.24, 1.17), head)
    add_bone("BrowL", (0.082, -0.22, 1.39), (0.145, -0.21, 1.39), head)
    add_bone("BrowR", (-0.082, -0.22, 1.39), (-0.145, -0.21, 1.39), head)
    add_bone("EyeL", (0.084, -0.195, 1.31), (0.084, -0.26, 1.31), head)
    add_bone("EyeR", (-0.084, -0.195, 1.31), (-0.084, -0.26, 1.31), head)
    add_bone("EyelidL", (0.084, -0.195, 1.31), (0.084, -0.25, 1.355), head)
    add_bone("EyelidR", (-0.084, -0.195, 1.31), (-0.084, -0.25, 1.355), head)

    # Arms (Left = +X, Right = -X in Blender front -Y view)
    sh_x = 0.185 * ss
    el_x = 0.270 * ss
    wr_x = 0.305 * ss
    sh_l = add_bone("ShoulderL", (0.09 * ss, 0, 0.97), (sh_x, 0, 0.96), chest)
    ua_l = add_bone("UpperArmL", (sh_x, 0, 0.96), (el_x, 0.01, 0.75), sh_l, True)
    la_l = add_bone("LowerArmL", (el_x, 0.01, 0.75), (wr_x, -0.04, 0.56), ua_l, True)
    add_bone("HandL", (wr_x, -0.04, 0.56), (wr_x + 0.02, -0.06, 0.45), la_l, True)

    sh_r = add_bone("ShoulderR", (-0.09 * ss, 0, 0.97), (-sh_x, 0, 0.96), chest)
    ua_r = add_bone("UpperArmR", (-sh_x, 0, 0.96), (-el_x, 0.01, 0.75), sh_r, True)
    la_r = add_bone("LowerArmR", (-el_x, 0.01, 0.75), (-wr_x, -0.04, 0.56), ua_r, True)
    add_bone("HandR", (-wr_x, -0.04, 0.56), (-wr_x - 0.02, -0.06, 0.45), la_r, True)

    # Legs
    th_l = add_bone("ThighL", (0.095, 0, 0.56), (0.10, 0, 0.31), hips)
    kn_l = add_bone("ShinL", (0.10, 0, 0.31), (0.10, 0.01, 0.09), th_l, True)
    add_bone("FootL", (0.10, 0.01, 0.09), (0.10, -0.14, 0.03), kn_l, True)

    th_r = add_bone("ThighR", (-0.095, 0, 0.56), (-0.10, 0, 0.31), hips)
    kn_r = add_bone("ShinR", (-0.10, 0, 0.31), (-0.10, 0.01, 0.09), th_r, True)
    add_bone("FootR", (-0.10, 0.01, 0.09), (-0.10, -0.14, 0.03), kn_r, True)

    bpy.ops.object.mode_set(mode='OBJECT')
    return arm_obj


# ---------------------------------------------------------------------------
# SCULPTED PIXAR-STYLE HEAD, EYES, MOUTH, HANDS, CLOTHING & HAIR
# ---------------------------------------------------------------------------
def build_sculpted_head(parts, preset, mat_skin, mat_lid, mat_lash, mat_sclera, mat_iris, mat_hair, mat_lip, mat_teeth, mat_mouth_in, mat_tongue, hs):
    """Sculpts a 100% smooth C-infinity stylized cartoon head with zero eye-socket creases, flush large eyes & friendly smile."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=48, v_segments=36, radius=0.236)

    jaw_w = preset["jaw_width"]
    head_cz = 1.320 * hs

    for v in bm.verts:
        x, y, z = v.co.x, v.co.y, v.co.z
        zn = z / 0.236
        yn = -y / 0.236

        # Smooth continuous C-infinity facial shape (no recessed socket indentations or sharp folds!)
        t_chin = max(0.0, (-zn - 0.15) / 0.85)
        chin_taper = 1.0 - 0.16 * (t_chin ** 1.5)
        cheek_bell = math.exp(-((zn + 0.10) / 0.36) ** 2)

        x *= (0.94 * chin_taper + 0.08 * cheek_bell) * jaw_w
        y *= 0.90 - 0.05 * (t_chin ** 1.4) + 0.04 * cheek_bell
        if yn > 0.0:
            y -= 0.008 * cheek_bell * (yn ** 1.2)
        z *= 1.01

        v.co = Vector((x, y, z + head_cz))

    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    _apply_uv_cylindrical(bm, (0.0, 0.0), (1.320 - 0.25) * hs, (1.320 + 0.25) * hs)
    _obj_from_bmesh(parts, "HeadSculpt", bm, mat_skin, lambda _co: {"Head": 1.0})

    # Cute subtle button nose sitting naturally on the face curve
    add_prim(parts, "NoseTip", lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=14, radius=0.022, location=location), mat_skin, "Head", (0.0, -0.224, 1.264 * hs), (1.02, 0.72, 0.82))

    # Sculpted rounded ears
    for side in (-1, 1):
        add_prim(parts, f"EarOuter_{side}", lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=12, radius=0.044, location=location), mat_skin, "Head", (side * 0.222 * jaw_w, 0.008, 1.292 * hs), (0.45, 0.82, 1.12), (0.0, 0.0, side * math.radians(-10)))

    # BIG EXPRESSIVE EYES (Flush with the smooth head curvature, tilted 11 degrees outward, no dark UpperLid hood!)
    eye_z = 1.304 * hs
    for side, eye_b, lid_b in ((1, "EyeL", "EyelidL"), (-1, "EyeR", "EyelidR")):
        ex = side * 0.078
        ey_rot = (0.0, 0.0, side * math.radians(-11))
        # Glossy white sclera embedded flush into the smooth cheek/forehead curve
        add_prim(parts, f"Sclera_{eye_b}", lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=28, ring_count=20, radius=0.056, location=location), mat_sclera, eye_b, (ex, -0.194, eye_z), (0.94, 0.38, 1.04), ey_rot)
        # Painted textured iris+pupil+catchlight cornea dome sitting flush on the sclera front
        add_prim(
            parts,
            f"Iris_{eye_b}",
            lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=28, ring_count=20, radius=0.043, location=location),
            mat_iris,
            eye_b,
            (ex * 1.01, -0.205, eye_z),
            (0.92, 0.34, 1.02),
            ey_rot,
            uv_front=((0.0, 0.0), (0.040, 0.042)),
        )

        # Clean upper eyelash arch hugging the upper eye contour
        lash_pts = [
            ((ex - side * 0.044, -0.203, eye_z + 0.022), 0.0045, 0.0055),
            ((ex - side * 0.016, -0.214, eye_z + 0.048), 0.0070, 0.0080),
            ((ex + side * 0.016, -0.213, eye_z + 0.048), 0.0075, 0.0085),
            ((ex + side * 0.044, -0.198, eye_z + 0.024), 0.0065, 0.0075),
        ]
        if preset["eyelash_wing"]:
            lash_pts.append(((ex + side * 0.056, -0.188, eye_z + 0.035), 0.0035, 0.0045))
        build_tapered_strand(parts, f"Lash_{lid_b}", lash_pts, 10, mat_lash, lid_b)

    # Expressive arched eyebrows sitting cleanly on the forehead
    brow_z = 1.384 * hs
    for side, brow_b in ((1, "BrowL"), (-1, "BrowR")):
        bx = side * 0.078
        brow_pts = [
            ((bx - side * 0.038, -0.204, brow_z - 0.003), 0.0075, 0.0080),
            ((bx - side * 0.010, -0.210, brow_z + 0.008), 0.0085, 0.0090),
            ((bx + side * 0.018, -0.204, brow_z + 0.007), 0.0075, 0.0080),
            ((bx + side * 0.042, -0.190, brow_z - 0.004), 0.0045, 0.0050),
        ]
        build_tapered_strand(parts, f"Brow_{brow_b}", brow_pts, 10, mat_hair, brow_b)

    # CLEAN FRIENDLY SMILE (Flush with the lower face curvature, zero protruding mouth cavity)
    mz = 1.210 * hs
    smile_curve = [
        ((-0.046, -0.197, mz + 0.011), 0.0035, 0.0035),
        ((-0.024, -0.205, mz - 0.001), 0.0052, 0.0050),
        ((0.000, -0.207, mz - 0.005), 0.0058, 0.0055),
        ((0.024, -0.205, mz - 0.001), 0.0052, 0.0050),
        ((0.046, -0.197, mz + 0.011), 0.0035, 0.0035),
    ]
    build_tapered_strand(parts, "SmileMouth", smile_curve, 12, mat_lip, "Jaw")


def build_hair_and_extras(parts, preset, mat_hair, mat_accent, mat_gold, mat_shades, mat_tech_body, mat_tech_glow, hs):
    style = preset["hair_style"]
    hz0 = 1.325 * hs

    if style == "curly":
        # Lush sculpted Pixar afro-curls sitting cleanly above the forehead!
        add_prim(parts, "CurlyCap", lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=22, ring_count=14, radius=0.246, location=location), mat_hair, "Head", (0.0, 0.055, hz0 + 0.095), (1.06, 1.02, 0.98))
        curl_specs = [
            # Front brow curl crown (cleanly above eyebrows!)
            (0.00, -0.19, 0.23, 0.088), (-0.10, -0.18, 0.22, 0.086), (0.10, -0.18, 0.22, 0.086),
            (-0.18, -0.12, 0.19, 0.084), (0.18, -0.12, 0.19, 0.084),
            (-0.23, -0.03, 0.14, 0.082), (0.23, -0.03, 0.14, 0.082),
            # Top voluminous tier
            (0.00, -0.06, 0.28, 0.110), (-0.12, -0.05, 0.27, 0.105), (0.12, -0.05, 0.27, 0.105),
            (-0.22, 0.04, 0.22, 0.098), (0.22, 0.04, 0.22, 0.098),
            (0.00, 0.08, 0.27, 0.112), (-0.13, 0.09, 0.25, 0.102), (0.13, 0.09, 0.25, 0.102),
            # Mid sides & temple framing
            (-0.26, 0.05, 0.10, 0.092), (0.26, 0.05, 0.10, 0.092),
            (-0.24, 0.12, 0.02, 0.086), (0.24, 0.12, 0.02, 0.086),
            # Rich rounded back volume
            (0.00, 0.21, 0.19, 0.110), (-0.14, 0.19, 0.16, 0.102), (0.14, 0.19, 0.16, 0.102),
            (0.00, 0.23, 0.06, 0.105), (-0.14, 0.21, 0.04, 0.096), (0.14, 0.21, 0.04, 0.096),
            (0.00, 0.20, -0.06, 0.092), (-0.12, 0.18, -0.06, 0.084), (0.12, 0.18, -0.06, 0.084),
            # Accent mini top-tuft curls for organic silhouette
            (-0.06, -0.14, 0.27, 0.078), (0.07, -0.13, 0.28, 0.078),
            (-0.17, -0.09, 0.25, 0.080), (0.17, -0.09, 0.25, 0.080),
        ]
        for idx, (dx, dy, dz, r) in enumerate(curl_specs):
            # Slightly varied ellipsoid rotation per curl so it catches studio highlights organically!
            rot = (idx * 0.41, idx * 0.27, idx * 0.53)
            add_prim(
                parts,
                f"LeoCurl_{idx}",
                lambda location, rad=r: bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=10, radius=rad, location=location),
                mat_hair,
                "Head",
                (dx, dy, hz0 + dz),
                (1.08, 0.94, 1.02),
                rot,
            )

    elif style == "long":
        # Luna: glossy side-parted flowing chestnut hair + swept layered bangs + flowing shoulder waves
        add_prim(parts, "LunaCrown", lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=26, ring_count=18, radius=0.258, location=location), mat_hair, "Head", (0.0, 0.025, hz0 + 0.042), (1.04, 1.02, 1.04))
        # Swept side-parted front bangs (layered curving ribbons)
        bangs_l = [
            ((0.06, -0.15, hz0 + 0.23), 0.032, 0.024),
            ((-0.05, -0.22, hz0 + 0.18), 0.048, 0.026),
            ((-0.17, -0.19, hz0 + 0.09), 0.046, 0.028),
            ((-0.24, -0.08, hz0 - 0.05), 0.040, 0.026),
            ((-0.24, -0.02, hz0 - 0.21), 0.026, 0.018),
        ]
        bangs_r = [
            ((0.06, -0.15, hz0 + 0.23), 0.030, 0.022),
            ((0.15, -0.19, hz0 + 0.16), 0.042, 0.026),
            ((0.23, -0.11, hz0 + 0.04), 0.042, 0.026),
            ((0.25, -0.03, hz0 - 0.11), 0.036, 0.024),
            ((0.23, 0.00, hz0 - 0.24), 0.022, 0.016),
        ]
        build_tapered_strand(parts, "LunaBangL", bangs_l, 12, mat_hair, "Head")
        build_tapered_strand(parts, "LunaBangR", bangs_r, 12, mat_hair, "Head")

        # Flowing layered back & shoulder waves (9 lush curved strands draping smoothly)
        for i in range(-4, 5):
            ang = i * 0.27
            bx = math.sin(ang) * 0.235
            by = math.cos(ang) * 0.215
            len_drop = 0.34 if abs(i) <= 2 else 0.29
            wave_pts = [
                ((bx * 0.85, by * 0.85, hz0 + 0.18), 0.052, 0.034),
                ((bx * 1.05, by * 1.02, hz0 + 0.02), 0.062, 0.040),
                ((bx * 1.12, by * 1.08 + 0.02, hz0 - 0.15), 0.058, 0.038),
                ((bx * 1.02, by * 1.04 - 0.01, hz0 - len_drop), 0.032, 0.022),
            ]
            build_tapered_strand(parts, f"LunaWave_{i}", wave_pts, 10, mat_hair, "Head")

    elif style == "pompadour":
        # Rafa7: crisp faded sides + stylish high-volume swept pompadour quiff cleanly above forehead!
        add_prim(parts, "RafaFadeBase", lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=16, radius=0.238, location=location), mat_hair, "Head", (0.0, 0.048, hz0 + 0.088), (1.01, 0.99, 0.90))
        quiff_specs = [
            # Center high sweeping crest
            ((0.00, -0.21, 0.16), (0.00, -0.17, 0.29), (0.00, -0.02, 0.32), (0.00, 0.16, 0.24), 0.058),
            ((-0.07, -0.19, 0.15), (-0.08, -0.14, 0.27), (-0.07, 0.00, 0.30), (-0.06, 0.16, 0.22), 0.052),
            ((0.07, -0.19, 0.15), (0.08, -0.14, 0.27), (0.07, 0.00, 0.30), (0.06, 0.16, 0.22), 0.052),
            ((-0.14, -0.14, 0.13), (-0.15, -0.08, 0.23), (-0.14, 0.04, 0.25), (-0.13, 0.17, 0.17), 0.044),
            ((0.14, -0.14, 0.13), (0.15, -0.08, 0.23), (0.14, 0.04, 0.25), (0.13, 0.17, 0.17), 0.044),
            # Front flick accent tips
            ((-0.03, -0.20, 0.22), (-0.05, -0.24, 0.31), (-0.02, -0.12, 0.34), (0.01, 0.04, 0.31), 0.036),
            ((0.05, -0.19, 0.21), (0.08, -0.22, 0.29), (0.06, -0.10, 0.32), (0.04, 0.06, 0.29), 0.034),
        ]
        for idx, (p0, p1, p2, p3, r) in enumerate(quiff_specs):
            pts = [
                ((p0[0], p0[1], hz0 + p0[2]), r * 0.72, r * 0.60),
                ((p1[0], p1[1], hz0 + p1[2]), r, r * 0.85),
                ((p2[0], p2[1], hz0 + p2[2]), r * 0.90, r * 0.78),
                ((p3[0], p3[1], hz0 + p3[2]), r * 0.36, r * 0.32),
            ]
            build_tapered_strand(parts, f"RafaLock_{idx}", pts, 10, mat_hair, "Head")

    elif style == "spiky":
        # Mika: dynamic spiky layered anime-cartoon hair with swept forehead fringe locks cleanly above eyes!
        add_prim(parts, "MikaBaseCap", lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=16, radius=0.244, location=location), mat_hair, "Head", (0.0, 0.048, hz0 + 0.080), (1.03, 1.01, 0.96))
        # Front swept spiky fringe locks
        fringe_specs = [
            ((-0.02, -0.12, 0.24), (-0.03, -0.23, 0.18), (-0.06, -0.255, 0.08), 0.042),
            ((0.06, -0.12, 0.24), (0.08, -0.22, 0.17), (0.11, -0.24, 0.07), 0.040),
            ((-0.11, -0.11, 0.22), (-0.15, -0.20, 0.15), (-0.18, -0.21, 0.05), 0.038),
            ((0.14, -0.10, 0.21), (0.19, -0.17, 0.13), (0.21, -0.16, 0.04), 0.036),
            # Top & crown energetic spikes
            ((0.00, -0.04, 0.24), (-0.04, -0.06, 0.32), (-0.10, -0.04, 0.36), 0.044),
            ((0.04, -0.02, 0.24), (0.10, -0.03, 0.32), (0.16, 0.00, 0.34), 0.042),
            ((-0.08, 0.04, 0.22), (-0.16, 0.05, 0.29), (-0.23, 0.08, 0.29), 0.040),
            ((0.08, 0.04, 0.22), (0.16, 0.06, 0.28), (0.23, 0.09, 0.27), 0.040),
            ((0.00, 0.10, 0.22), (0.00, 0.20, 0.26), (0.02, 0.28, 0.22), 0.045),
            ((-0.10, 0.14, 0.15), (-0.16, 0.22, 0.12), (-0.21, 0.26, 0.04), 0.040),
            ((0.10, 0.14, 0.15), (0.16, 0.22, 0.12), (0.21, 0.26, 0.04), 0.040),
        ]
        for idx, (p0, p1, p2, r) in enumerate(fringe_specs):
            pts = [
                ((p0[0], p0[1], hz0 + p0[2]), r, r * 0.78),
                ((p1[0], p1[1], hz0 + p1[2]), r * 0.78, r * 0.62),
                ((p2[0], p2[1], hz0 + p2[2]), r * 0.14, r * 0.12),
            ]
            build_tapered_strand(parts, f"MikaSpike_{idx}", pts, 8, mat_hair, "Head")

    # CHARACTER SIGNATURE ACCESSORIES
    extra = preset["extra"]
    if extra == "headband_hoops":
        # Coral curved hairband + shiny gold hoop earrings (Luna)
        band_pts = []
        for k in range(11):
            ang = math.radians(-82 + k * 16.4)
            band_pts.append(((math.sin(ang) * 0.258, -0.055 + abs(math.sin(ang)) * 0.05, hz0 + 0.06 + math.cos(ang) * 0.245), 0.018, 0.012))
        build_tapered_strand(parts, "LunaHeadband", band_pts, 8, mat_accent, "Head")
        for side in (-1, 1):
            add_prim(parts, f"LunaHoop_{side}", lambda location: bpy.ops.mesh.primitive_torus_add(major_segments=20, minor_segments=8, major_radius=0.034, minor_radius=0.007, location=location), mat_gold, "Head", (side * 0.242, -0.012, hz0 - 0.075), (1.0, 1.0, 1.0), (0.0, math.radians(82 * side), 0.0))

    elif extra == "goatee":
        # Rafa7: stylish sculpted goatee chin beard & mustache soul-patch (glasses attach cleanly via 3D GlassesSocket!)
        gz = 1.158 * hs
        goatee_pts = [
            ((-0.036, -0.184, gz + 0.012), 0.008, 0.007),
            ((-0.020, -0.194, gz - 0.004), 0.012, 0.009),
            ((0.000, -0.198, gz - 0.010), 0.015, 0.011),
            ((0.020, -0.194, gz - 0.004), 0.012, 0.009),
            ((0.036, -0.184, gz + 0.012), 0.008, 0.007),
        ]
        build_tapered_strand(parts, "RafaGoatee", goatee_pts, 10, mat_hair, "Jaw")
        add_prim(parts, "RafaSoulPatch", lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.010, location=location), mat_hair, "Jaw", (0.0, -0.200, gz + 0.024), (0.85, 0.55, 1.15))

    elif extra == "headphones":
        # Mika: chunky gaming over-ear headphones with padded band, soft cushions & glowing neon cyan LED rings!
        hp_z = 1.298 * hs
        # Arching padded headband
        hb_pts = []
        for k in range(13):
            ang = math.radians(-88 + k * 14.66)
            hb_pts.append(((math.sin(ang) * 0.285, 0.015, hp_z + 0.02 + math.cos(ang) * 0.285), 0.032, 0.018))
        build_tapered_strand(parts, "MikaHeadband", hb_pts, 10, mat_tech_body, "Head")
        for side in (-1, 1):
            # Cushion pad
            add_prim(parts, f"MikaPad_{side}", lambda location: bpy.ops.mesh.primitive_cylinder_add(vertices=22, radius=0.095, depth=0.045, location=location), mat_shades, "Head", (side * 0.255, 0.01, hp_z), (1.0, 1.0, 1.0), (0.0, math.radians(90), 0.0))
            # Outer sculpted earcup shell
            add_prim(parts, f"MikaCup_{side}", lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=14, radius=0.092, location=location), mat_tech_body, "Head", (side * 0.285, 0.01, hp_z), (0.58, 1.0, 1.05))
            # Glowing neon cyan LED ring!
            add_prim(parts, f"MikaLedRing_{side}", lambda location: bpy.ops.mesh.primitive_torus_add(major_segments=24, minor_segments=8, major_radius=0.068, minor_radius=0.011, location=location), mat_tech_glow, "Head", (side * 0.318, 0.01, hp_z), (1.0, 1.0, 1.0), (0.0, math.radians(90), 0.0))


def build_body_outfit_limbs(parts, preset, mat_skin, mat_torso, mat_shirt, mat_accent, mat_pants, mat_shoe, mat_sole, mat_sock, mat_gold, hs, ss):
    """Builds smooth continuous blended-weight Torso, Outfit details, Sleeves, 5-Finger Hands, Legs & Detailed Sneakers."""
    outfit = preset["outfit_style"]

    # Smooth weight helper along vertical torso Z
    def torso_weights(co):
        z = co.z / hs
        if z < 0.64:
            return {"Hips": 1.0}
        elif z < 0.74:
            t = (z - 0.64) / 0.10
            return {"Hips": 1.0 - t, "Spine": t}
        elif z < 0.85:
            return {"Spine": 1.0}
        elif z < 0.94:
            t = (z - 0.85) / 0.09
            return {"Spine": 1.0 - t, "Chest": t}
        elif z < 1.04:
            return {"Chest": 1.0}
        else:
            t = min(1.0, (z - 1.04) / 0.06)
            return {"Chest": 1.0 - t, "Neck": t}

    # 1. NECK (seamless taper from upper chest into skull base)
    neck_rings = [
        (0, 0.005, 0.99 * hs, 0.072, 0.066),
        (0, 0.002, 1.05 * hs, 0.060, 0.058),
        (0, 0.000, 1.13 * hs, 0.064, 0.062),
    ]
    build_loft_tube(parts, "NeckSmooth", neck_rings, 18, mat_skin, lambda co: {"Neck": 0.75, "Head": 0.25} if co.z > 1.08 * hs else {"Chest": 0.35, "Neck": 0.65})

    # 2. TORSO & DISTINCTIVE OUTFIT GEOMETRY (Real Open-Front Jackets & Smooth Trousers — Zero Bulging Cylinders!)
    if outfit == "blazer":
        # Léo: Smooth golden dress shirt + Real Open-Front Royal Blue Showman Blazer (V-opening from 14° at waist to 27° at chest)
        inner_shirt = [
            (0, 0.004, 0.565 * hs, 0.146 * ss, 0.108),
            (0, 0.002, 0.690 * hs, 0.140 * ss, 0.106),
            (0, 0.000, 0.820 * hs, 0.146 * ss, 0.114),
            (0, 0.000, 0.935 * hs, 0.156 * ss, 0.118),
            (0, 0.002, 1.015 * hs, 0.108 * ss, 0.088),
        ]
        build_loft_tube(parts, "LeoShirt", inner_shirt, 28, mat_shirt, torso_weights)

        # Open-front V-necked Showman Blazer shell
        blazer_rings = [
            (0, 0.008, 0.560 * hs, 0.168 * ss, 0.124, 16.0),
            (0, 0.008, 0.675 * hs, 0.162 * ss, 0.122, 16.0),
            (0, 0.006, 0.805 * hs, 0.168 * ss, 0.126, 21.0),
            (0, 0.004, 0.930 * hs, 0.188 * ss, 0.132, 25.0),
            (0, 0.005, 1.005 * hs, 0.144 * ss, 0.106, 28.0),
        ]
        build_open_jacket_shell(parts, "LeoBlazer", blazer_rings, 24, mat_torso, torso_weights, 16.0, 28.0, 0.015)

        # Clean dress shirt collar & showman bowtie sitting flush at the top of the inner shirt
        shirt_collar_rings = [
            (0, 0.001, 0.988 * hs, 0.120 * ss, 0.096, 18.0),
            (0, 0.001, 1.016 * hs, 0.106 * ss, 0.088, 22.0),
        ]
        build_open_jacket_shell(parts, "LeoShirtCollar", shirt_collar_rings, 20, mat_shirt, "Chest", 18.0, 22.0, 0.012)

        add_prim(parts, "LeoBowtieKnot", lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.014, location=location), mat_gold, "Chest", (0.0, -0.096, 0.992 * hs))
        for side in (-1, 1):
            add_prim(parts, f"LeoBowtieWing_{side}", lambda location: bpy.ops.mesh.primitive_cone_add(vertices=12, radius1=0.022, radius2=0.007, depth=0.038, location=location), mat_accent, "Chest", (side * 0.022, -0.094, 0.992 * hs), (1.0, 0.45, 0.82), (0.0, side * math.radians(-90), 0.0))
            lapel = [
                ((side * math.sin(math.radians(17.0)) * 0.164 * ss, 0.007 - math.cos(math.radians(17.0)) * 0.123, 0.70 * hs), 0.014, 0.010),
                ((side * math.sin(math.radians(22.0)) * 0.172 * ss, 0.006 - math.cos(math.radians(22.0)) * 0.128, 0.84 * hs), 0.018, 0.011),
                ((side * math.sin(math.radians(26.5)) * 0.168 * ss, 0.005 - math.cos(math.radians(26.5)) * 0.122, 0.97 * hs), 0.016, 0.011),
            ]
            build_tapered_strand(parts, f"LeoLapel_{side}", lapel, 8, mat_torso, "Chest")

        # Blazer pocket square + gold buttons along right lapel + belt & buckle
        add_prim(parts, "PocketSquare", lambda location: bpy.ops.mesh.primitive_cube_add(size=1.0, location=location), mat_accent, "Chest", (0.105 * ss, -0.118, 0.89 * hs), (0.042, 0.012, 0.022), (0.0, 0.0, -0.15))
        for bz in (0.68, 0.77):
            add_prim(parts, f"BlazerBtn_{bz}", lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=8, radius=0.011, location=location), mat_gold, "Spine", (0.068 * ss, -0.118, bz * hs))
        add_prim(parts, "BeltBuckle", lambda location: bpy.ops.mesh.primitive_cube_add(size=1.0, location=location), mat_gold, "Hips", (0.0, -0.106, 0.585 * hs), (0.046, 0.016, 0.032))
        # Back 360° Details: Golden Showman Medallion & Tailored Back Half-Belt
        add_prim(parts, "LeoBackMedallion", lambda location: bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=0.062, depth=0.014, location=location), mat_gold, "Chest", (0.0, 0.132, 0.855 * hs), (1.0, 1.0, 1.0), (math.radians(88), 0.0, 0.0))
        add_prim(parts, "LeoBackInner", lambda location: bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.042, depth=0.016, location=location), mat_accent, "Chest", (0.0, 0.135, 0.855 * hs), (1.0, 1.0, 1.0), (math.radians(88), 0.0, 0.0))
        add_prim(parts, "LeoBackBelt", lambda location: bpy.ops.mesh.primitive_cube_add(size=1.0, location=location), mat_gold, "Spine", (0.0, 0.128, 0.685 * hs), (0.14, 0.014, 0.024))

    elif outfit == "overalls":
        tee_rings = [
            (0, 0.0, 0.63 * hs, 0.140 * ss, 0.112),
            (0, 0.0, 0.78 * hs, 0.138 * ss, 0.110),
            (0, 0.0, 0.92 * hs, 0.168 * ss, 0.120),
            (0, 0.0, 1.01 * hs, 0.112 * ss, 0.092),
        ]
        build_loft_tube(parts, "LunaTee", tee_rings, 22, mat_shirt, torso_weights)

    elif outfit == "moto_jacket":
        # Rafa7: Smooth white crew tee + Real Open-Front Crimson-Red Street Moto Jacket (Zero bulging white cylinder!)
        tee_rings = [
            (0, 0.004, 0.565 * hs, 0.146 * ss, 0.108),
            (0, 0.002, 0.690 * hs, 0.142 * ss, 0.108),
            (0, 0.000, 0.820 * hs, 0.148 * ss, 0.114),
            (0, 0.000, 0.935 * hs, 0.158 * ss, 0.118),
            (0, 0.002, 1.015 * hs, 0.108 * ss, 0.090),
        ]
        build_loft_tube(parts, "RafaTee", tee_rings, 28, mat_shirt, torso_weights)

        jacket_rings = [
            (0, 0.008, 0.580 * hs, 0.168 * ss, 0.126, 22.0),
            (0, 0.008, 0.695 * hs, 0.165 * ss, 0.124, 22.0),
            (0, 0.006, 0.825 * hs, 0.172 * ss, 0.128, 24.0),
            (0, 0.005, 0.935 * hs, 0.192 * ss, 0.134, 25.0),
            (0, 0.005, 1.008 * hs, 0.146 * ss, 0.106, 27.0),
        ]
        build_open_jacket_shell(parts, "RafaJacket", jacket_rings, 24, mat_torso, torso_weights, 22.0, 27.0, 0.016)

        # Moto stand-up collar with gold racing trim
        moto_collar = [
            (0, 0.005, 0.995 * hs, 0.146 * ss, 0.108, 27.0),
            (0, 0.005, 1.022 * hs, 0.130 * ss, 0.096, 28.0),
        ]
        build_open_jacket_shell(parts, "RafaMotoCollar", moto_collar, 20, mat_accent, "Chest", 27.0, 28.0, 0.015)

        # Solar-Gold front zipper borders & Back Racing Stripes & Shield!
        for side in (-1, 1):
            trim = [
                ((side * math.sin(math.radians(22.5)) * 0.168 * ss, 0.008 - math.cos(math.radians(22.5)) * 0.126, 0.59 * hs), 0.012, 0.011),
                ((side * math.sin(math.radians(23.5)) * 0.168 * ss, 0.007 - math.cos(math.radians(23.5)) * 0.126, 0.78 * hs), 0.013, 0.012),
                ((side * math.sin(math.radians(25.5)) * 0.176 * ss, 0.005 - math.cos(math.radians(25.5)) * 0.128, 0.96 * hs), 0.013, 0.012),
            ]
            build_tapered_strand(parts, f"RafaTrim_{side}", trim, 8, mat_accent, "Chest")
            back_stripe = [
                ((side * 0.044 * ss, 0.132, 0.62 * hs), 0.014, 0.009),
                ((side * 0.048 * ss, 0.134, 0.78 * hs), 0.015, 0.009),
                ((side * 0.056 * ss, 0.128, 0.95 * hs), 0.015, 0.009),
            ]
            build_tapered_strand(parts, f"RafaBackStripe_{side}", back_stripe, 8, mat_accent, "Chest")
        add_prim(parts, "RafaBackShield", lambda location: bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=0.070, depth=0.014, location=location), mat_accent, "Chest", (0.0, 0.136, 0.835 * hs), (1.0, 1.0, 1.15), (math.radians(88), 0.0, 0.0))
        add_prim(parts, "RafaBackCore", lambda location: bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=0.046, depth=0.016, location=location), mat_shirt, "Chest", (0.0, 0.139, 0.835 * hs), (1.0, 1.0, 1.15), (math.radians(88), 0.0, 0.0))

    elif outfit == "hoodie":
        # Mika: Smooth Emerald-Green pullover gamer hoodie + curved contour kangaroo pocket + snug hood collar!
        hoodie_rings = [
            (0, 0.006, 0.560 * hs, 0.164 * ss, 0.122),
            (0, 0.006, 0.640 * hs, 0.172 * ss, 0.130),
            (0, 0.004, 0.780 * hs, 0.168 * ss, 0.128),
            (0, 0.004, 0.925 * hs, 0.188 * ss, 0.134),
            (0, 0.004, 1.008 * hs, 0.140 * ss, 0.104),
        ]
        build_loft_tube(parts, "MikaHoodie", hoodie_rings, 28, mat_torso, torso_weights)

        # Snug open-front hood collar ring hugging the neckline & shoulders (not an oversized floating donut!)
        hood_collar_rings = [
            (0, 0.008, 0.990 * hs, 0.146 * ss, 0.112, 16.0),
            (0, 0.012, 1.022 * hs, 0.136 * ss, 0.106, 22.0),
            (0, 0.016, 1.044 * hs, 0.122 * ss, 0.096, 28.0),
        ]
        build_open_jacket_shell(parts, "MikaHoodCollar", hood_collar_rings, 22, mat_torso, "Chest", 16.0, 28.0, 0.022)
        add_prim(parts, "MikaBackHood", lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=14, radius=0.088, location=location), mat_torso, "Chest", (0.0, 0.122, 0.945 * hs), (1.14, 0.58, 1.00), (math.radians(-18), 0.0, 0.0))
        add_prim(parts, "MikaBackCyberRing", lambda location: bpy.ops.mesh.primitive_torus_add(major_segments=24, minor_segments=10, major_radius=0.056, minor_radius=0.011, location=location), mat_accent, "Spine", (0.0, 0.132, 0.775 * hs), (1.0, 1.0, 1.0), (math.radians(88), 0.0, 0.0))
        add_prim(parts, "MikaBackCyberCore", lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=10, radius=0.026, location=location), mat_accent, "Spine", (0.0, 0.135, 0.775 * hs), (1.0, 0.35, 1.0))

        # Curved Kangaroo Front Pocket following the cylindrical front contour of the hoodie (zero blocky cube!)
        pocket_rings = [
            (0, 0.006, 0.610 * hs, 0.180 * ss, 0.138, 36.0),
            (0, 0.006, 0.665 * hs, 0.181 * ss, 0.139, 34.0),
            (0, 0.005, 0.725 * hs, 0.175 * ss, 0.135, 26.0),
        ]
        build_open_jacket_shell(parts, "MikaPocket", pocket_rings, 14, mat_torso, "Spine", 36.0, 26.0, 0.014, front_patch=True)

        # Curved neon cyan hoodie drawstrings hugging the front chest contour
        for side in (-1, 1):
            draw = [
                ((side * 0.036, -0.106, 0.99 * hs), 0.007, 0.007),
                ((side * 0.042, -0.128, 0.90 * hs), 0.007, 0.007),
                ((side * 0.045, -0.130, 0.80 * hs), 0.008, 0.008),
            ]
            build_tapered_strand(parts, f"MikaString_{side}", draw, 8, mat_accent, "Chest")

    # 3. CONTINUOUS SEAMLESS ARMS (Top ring tucked inside shoulder deltoid!) + 5-FINGER HANDS
    for side, sname in ((1, "L"), (-1, "R")):
        def arm_weights(co, s=side, sn=sname):
            z = co.z / hs
            ax = abs(co.x) / ss
            if z > 0.90 and ax < 0.20:
                return {"Chest": 0.45, f"Shoulder{sn}": 0.55}
            elif z > 0.79:
                t = min(1.0, max(0.0, (0.93 - z) / 0.14))
                return {f"Shoulder{sn}": 1.0 - t, f"UpperArm{sn}": t}
            elif z > 0.71:
                t = (0.79 - z) / 0.08
                return {f"UpperArm{sn}": 1.0 - t, f"LowerArm{sn}": t}
            elif z > 0.58:
                return {f"LowerArm{sn}": 1.0}
            else:
                t = min(1.0, (0.58 - z) / 0.05)
                return {f"LowerArm{sn}": 1.0 - t, f"Hand{sn}": t}

        r_arm = 0.064 if outfit == "hoodie" else 0.060
        sleeve_rings = [
            (side * 0.125 * ss, 0.004, 0.968 * hs, r_arm * 0.80, r_arm * 0.84),
            (side * 0.172 * ss, 0.002, 0.942 * hs, r_arm * 1.02, r_arm * 1.00),
            (side * 0.222 * ss, 0.004, 0.865 * hs, r_arm * 0.96, r_arm * 0.94),
            (side * 0.268 * ss, 0.008, 0.750 * hs, r_arm * 0.88, r_arm * 0.86),
            (side * 0.292 * ss, -0.016, 0.650 * hs, r_arm * 0.84, r_arm * 0.82),
            (side * 0.305 * ss, -0.040, 0.575 * hs, r_arm * 0.74, r_arm * 0.72),
        ]
        build_loft_tube(parts, f"LongSleeve_{sname}", sleeve_rings, 18, mat_torso, arm_weights)
        # Wrist skin bridge
        add_prim(parts, f"Wrist_{sname}", lambda location: bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=0.033, depth=0.044, location=location), mat_skin, f"Hand{sname}", (side * 0.308 * ss, -0.044, 0.558 * hs))

        # SCULPTED 5-FINGER ARTICULATED CARTOON HAND (Palm + Multi-segment Thumb + 4 distinct fingers!)
        hx = side * 0.312 * ss
        hy = -0.048
        hz = 0.522 * hs
        add_prim(parts, f"Palm_{sname}", lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=14, radius=0.044, location=location), mat_skin, f"Hand{sname}", (hx, hy, hz), (0.78, 0.86, 1.02))
        thumb_pts = [
            ((hx - side * 0.012, hy - 0.022, hz + 0.008), 0.015, 0.014),
            ((hx - side * 0.028, hy - 0.040, hz - 0.006), 0.013, 0.012),
            ((hx - side * 0.036, hy - 0.052, hz - 0.022), 0.010, 0.010),
        ]
        build_tapered_strand(parts, f"Thumb_{sname}", thumb_pts, 10, mat_skin, f"Hand{sname}")
        finger_specs = [
            ("Index",  -0.024, 0.052, 0.0115),
            ("Middle", -0.008, 0.058, 0.0120),
            ("Ring",    0.008, 0.054, 0.0112),
            ("Pinky",   0.023, 0.043, 0.0098),
        ]
        for fname, fy_off, flen, frad in finger_specs:
            f_pts = [
                ((hx + side * 0.004, hy + fy_off, hz - 0.024), frad, frad * 0.94),
                ((hx + side * 0.008, hy + fy_off * 1.02 - 0.003, hz - 0.024 - flen * 0.52), frad * 0.90, frad * 0.86),
                ((hx + side * 0.005, hy + fy_off * 1.04 - 0.006, hz - 0.024 - flen), frad * 0.74, frad * 0.72),
            ]
            build_tapered_strand(parts, f"Finger_{sname}_{fname}", f_pts, 10, mat_skin, f"Hand{sname}")

    # 4. SEAMLESS ANATOMICAL TROUSERS & PELVIS (Zero Hip Step / Shelf!)
    pelvis_rings = [
        (0, 0.003, 0.455 * hs, 0.160 * ss, 0.078),
        (0, 0.005, 0.505 * hs, 0.166 * ss, 0.102),
        (0, 0.006, 0.555 * hs, 0.162 * ss, 0.108),
        (0, 0.005, 0.605 * hs, 0.144 * ss, 0.102),
    ]
    build_loft_tube(parts, "PelvisSmooth", pelvis_rings, 28, mat_pants, lambda _co: {"Hips": 1.0})

    for side, sname in ((1, "L"), (-1, "R")):
        lx = side * 0.098

        def leg_weights(co, sn=sname):
            z = co.z / hs
            if z > 0.52:
                return {"Hips": 0.65, f"Thigh{sn}": 0.35}
            elif z > 0.35:
                return {f"Thigh{sn}": 1.0}
            elif z > 0.27:
                t = (0.35 - z) / 0.08
                return {f"Thigh{sn}": 1.0 - t, f"Shin{sn}": t}
            elif z > 0.11:
                return {f"Shin{sn}": 1.0}
            else:
                t = min(1.0, (0.11 - z) / 0.04)
                return {f"Shin{sn}": 1.0 - t, f"Foot{sn}": t}

        # Smooth continuous trousers / denim / joggers with top ring tucked inside pelvis (zero hip step!)
        pant_rings = [
            (side * 0.072 * ss, 0.004, 0.550 * hs, 0.070 * ss, 0.074),
            (side * 0.088 * ss, 0.002, 0.480 * hs, 0.074 * ss, 0.074),
            (lx, 0.001, 0.400 * hs, 0.070, 0.070),
            (lx, 0.004, 0.300 * hs, 0.066, 0.066),
            (lx, 0.008, 0.190 * hs, 0.062, 0.062),
            (lx, 0.008, 0.105 * hs, 0.056, 0.056),
        ]
        build_loft_tube(parts, f"TrouserLeg_{sname}", pant_rings, 20, mat_pants, leg_weights)
        # Crisp sneaker-top cuff
        add_prim(parts, f"PantCuff_{sname}", lambda location: bpy.ops.mesh.primitive_torus_add(major_segments=18, minor_segments=8, major_radius=0.055, minor_radius=0.009, location=location), mat_pants, f"Shin{sname}", (lx, 0.008, 0.106 * hs))

        # DETAILED MULTI-PART CARTOON SNEAKERS (Sculpted midsole + vamp + toe cap + tongue + 3D laces!)
        # Chunky rounded white midsole (sits cleanly on z=0.00!)
        bm_sole = bmesh.new()
        bmesh.ops.create_cube(bm_sole, size=1.0)
        bmesh.ops.scale(bm_sole, vec=(0.132, 0.255, 0.038), verts=bm_sole.verts)
        bmesh.ops.bevel(bm_sole, geom=list(bm_sole.edges), offset=0.016, segments=3, affect='EDGES')
        bmesh.ops.translate(bm_sole, vec=(lx, -0.046, 0.019), verts=bm_sole.verts)
        bmesh.ops.recalc_face_normals(bm_sole, faces=bm_sole.faces)
        _apply_uv_cylindrical(bm_sole, (lx, -0.046), 0.0, 0.04)
        _obj_from_bmesh(parts, f"SneakerSole_{sname}", bm_sole, mat_sole, lambda _co, sn=sname: {f"Foot{sn}": 1.0})

        # Colored sneaker upper vamp + heel collar
        add_prim(parts, f"SneakerUpper_{sname}", lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=12, radius=0.080, location=location), mat_shoe, f"Foot{sname}", (lx, -0.044, 0.064), (0.82, 1.48, 0.66))
        add_prim(parts, f"SneakerCollar_{sname}", lambda location: bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=0.056, depth=0.056, location=location), mat_shoe, f"Foot{sname}", (lx, 0.004, 0.088), (1.0, 1.05, 1.0))
        # White rubber toe-cap + tongue + 3 crisp horizontal shoe laces!
        add_prim(parts, f"SneakerToeCap_{sname}", lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=10, radius=0.056, location=location), mat_sole, f"Foot{sname}", (lx, -0.116, 0.052), (0.98, 0.92, 0.68))
        for li, (ly, lz) in enumerate(((-0.082, 0.095), (-0.064, 0.105), (-0.046, 0.112))):
            add_prim(parts, f"SneakerLace_{sname}_{li}", lambda location: bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.007, depth=0.068, location=location), mat_sole, f"Foot{sname}", (lx, ly, lz), (1.0, 1.0, 1.0), (0.0, math.radians(90), 0.0))


def build_character_geometry(preset):
    cid = preset["id"]
    hs = preset["height_scale"]
    ss = preset["shoulder_scale"]

    # Procedural packed PBR textures
    tex_skin = make_face_skin_texture(f"{cid}_SkinTex", preset["skin"], preset["blush"])
    tex_iris = make_iris_texture(f"{cid}_IrisTex", preset["eye_color"], preset["eye_ring"])
    fab_style = "denim" if preset["outfit_style"] == "overalls" else ("hoodie" if preset["outfit_style"] == "hoodie" else "weave")
    tex_torso = make_fabric_texture(f"{cid}_TorsoTex", preset["torso_color"], fab_style)
    tex_pants = make_fabric_texture(f"{cid}_PantsTex", preset["pants_color"], "denim")
    tex_hair = make_hair_texture(f"{cid}_HairTex", preset["hair_color"], preset["hair_hi"])

    # Soft velvety Pixar-inspired materials (matte warm skin, silky hair, glossy sparkling eyes!)
    mat_skin = make_textured_material(f"{cid}_Skin", tex_skin, roughness=0.62, coat_weight=0.0, specular=0.25)
    lid_col = (preset["skin"][0] * 0.88, preset["skin"][1] * 0.80, preset["skin"][2] * 0.78, 1.0)
    mat_lid = make_pbr_material(f"{cid}_Eyelid", base_color=lid_col, roughness=0.62, coat_weight=0.0, specular=0.25)
    mat_lash = make_pbr_material(f"{cid}_Lash", base_color=(0.05, 0.03, 0.03, 1.0), roughness=0.35)
    mat_sclera = make_pbr_material(f"{cid}_Sclera", base_color=(0.99, 0.99, 1.0, 1.0), roughness=0.10, coat_weight=0.95)
    mat_iris = make_textured_material(f"{cid}_Iris", tex_iris, roughness=0.08, coat_weight=1.0, specular=0.85)
    mat_hair = make_textured_material(f"{cid}_Hair", tex_hair, roughness=0.50, coat_weight=0.14, specular=0.45)
    mat_lip = make_pbr_material(f"{cid}_Lip", base_color=preset["lip"], roughness=0.48, coat_weight=0.10)
    mat_teeth = make_pbr_material(f"{cid}_Teeth", base_color=(0.99, 0.99, 1.0, 1.0), roughness=0.16, coat_weight=0.65)
    mat_mouth_in = make_pbr_material(f"{cid}_MouthIn", base_color=(0.24, 0.05, 0.07, 1.0), roughness=0.75)
    mat_tongue = make_pbr_material(f"{cid}_Tongue", base_color=(0.88, 0.32, 0.36, 1.0), roughness=0.35, coat_weight=0.22)

    mat_torso = make_textured_material(f"{cid}_Torso", tex_torso, roughness=0.58, coat_weight=0.06)
    mat_shirt = make_pbr_material(f"{cid}_Shirt", base_color=preset["shirt_color"], roughness=0.52, coat_weight=0.08)
    mat_accent = make_pbr_material(f"{cid}_Accent", base_color=preset["accent_color"], roughness=0.34, coat_weight=0.28)
    mat_pants = make_textured_material(f"{cid}_Pants", tex_pants, roughness=0.64, coat_weight=0.04)
    mat_shoe = make_pbr_material(f"{cid}_Shoe", base_color=preset["shoe_color"], roughness=0.30, coat_weight=0.40)
    mat_sole = make_pbr_material(f"{cid}_Sole", base_color=(0.98, 0.98, 1.0, 1.0), roughness=0.34)
    mat_sock = make_pbr_material(f"{cid}_Sock", base_color=preset["sock_color"], roughness=0.68)
    mat_gold = make_pbr_material(f"{cid}_Gold", base_color=(1.0, 0.78, 0.16, 1.0), metallic=0.82, roughness=0.20, coat_weight=0.65)
    mat_shades = make_pbr_material(f"{cid}_Shades", base_color=(0.04, 0.04, 0.08, 1.0), metallic=0.75, roughness=0.08, coat_weight=1.0)
    mat_tech_body = make_pbr_material(f"{cid}_TechBody", base_color=(0.14, 0.18, 0.32, 1.0), metallic=0.40, roughness=0.22, coat_weight=0.75)
    mat_tech_glow = make_pbr_material(f"{cid}_TechGlow", base_color=(0.12, 0.88, 1.0, 1.0), roughness=0.14, emission_color=(0.10, 0.88, 1.0, 1.0), emission_strength=2.2)

    parts = []
    build_sculpted_head(parts, preset, mat_skin, mat_lid, mat_lash, mat_sclera, mat_iris, mat_hair, mat_lip, mat_teeth, mat_mouth_in, mat_tongue, hs)
    build_hair_and_extras(parts, preset, mat_hair, mat_accent, mat_gold, mat_shades, mat_tech_body, mat_tech_glow, hs)
    build_body_outfit_limbs(parts, preset, mat_skin, mat_torso, mat_shirt, mat_accent, mat_pants, mat_shoe, mat_sole, mat_sock, mat_gold, hs, ss)

    # Join all parts cleanly into 1 optimized skinned mesh per character
    bpy.ops.object.select_all(action='DESELECT')
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    body_mesh = bpy.context.active_object
    body_mesh.name = f"{cid}_Mesh"
    for uv in list(body_mesh.data.uv_layers):
        if uv.name != "UVMap":
            body_mesh.data.uv_layers.remove(uv)
    if "UVMap" in body_mesh.data.uv_layers:
        body_mesh.data.uv_layers.active = body_mesh.data.uv_layers["UVMap"]
    bpy.ops.object.select_all(action='DESELECT')
    return body_mesh


# ---------------------------------------------------------------------------
# FLUID EXPRESSIVE ANIMATIONS (12 rich cartoon animations w/ natural blinking!)
# ---------------------------------------------------------------------------
ALL_ANIM_BONES = [
    "Hips", "Spine", "Chest", "Neck", "Head",
    "ShoulderL", "UpperArmL", "LowerArmL", "HandL",
    "ShoulderR", "UpperArmR", "LowerArmR", "HandR",
    "ThighL", "ShinL", "FootL",
    "ThighR", "ShinR", "FootR",
    "Jaw", "BrowL", "BrowR", "EyelidL", "EyelidR",
]


_KEYED_TRACKS = set()


def _ensure_neutral_tracks(arm_obj, frame_end):
    """Guarantee every animation clip resets all unkeyed bones so poses/expressions never stick across transitions."""
    for bname in ALL_ANIM_BONES:
        pb = arm_obj.pose.bones.get(bname)
        if pb is None:
            continue
        if (bname, "rotation_euler") not in _KEYED_TRACKS:
            pb.rotation_euler = (0.0, 0.0, 0.0)
            pb.keyframe_insert(data_path="rotation_euler", frame=1)
            pb.keyframe_insert(data_path="rotation_euler", frame=frame_end)
        if bname in ("Hips", "BrowL", "BrowR") and (bname, "location") not in _KEYED_TRACKS:
            pb.location = (0.0, 0.0, 0.0)
            pb.keyframe_insert(data_path="location", frame=1)
            pb.keyframe_insert(data_path="location", frame=frame_end)
        if bname == "Jaw" and (bname, "scale") not in _KEYED_TRACKS:
            pb.scale = (1.0, 1.0, 1.0)
            pb.keyframe_insert(data_path="scale", frame=1)
            pb.keyframe_insert(data_path="scale", frame=frame_end)


def create_pose_action(arm_obj, anim_name, frame_end, keyframes_fn):
    scene = bpy.context.scene
    scene.render.fps = 24
    action = bpy.data.actions.new(name=anim_name)
    arm_obj.animation_data_create()
    arm_obj.animation_data.action = action

    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode='POSE')

    for pb in arm_obj.pose.bones:
        pb.rotation_mode = 'XYZ'
        pb.location = (0, 0, 0)
        pb.rotation_euler = (0, 0, 0)
        pb.scale = (1, 1, 1)

    _KEYED_TRACKS.clear()
    keyframes_fn(arm_obj)
    _ensure_neutral_tracks(arm_obj, frame_end)

    bpy.ops.object.mode_set(mode='OBJECT')
    track = arm_obj.animation_data.nla_tracks.new()
    track.name = anim_name
    strip = track.strips.new(anim_name, 1, action)
    strip.name = anim_name
    strip.frame_end = frame_end
    arm_obj.animation_data.action = None


def key_bone(arm_obj, bone_name, frame, loc=None, rot_deg=None, scale=None):
    pb = arm_obj.pose.bones.get(bone_name)
    if pb is None:
        return
    if loc is not None:
        pb.location = loc
        pb.keyframe_insert(data_path="location", frame=frame)
        _KEYED_TRACKS.add((bone_name, "location"))
    if rot_deg is not None:
        pb.rotation_euler = tuple(math.radians(a) for a in rot_deg)
        pb.keyframe_insert(data_path="rotation_euler", frame=frame)
        _KEYED_TRACKS.add((bone_name, "rotation_euler"))
    if scale is not None:
        pb.scale = scale
        pb.keyframe_insert(data_path="scale", frame=frame)
        _KEYED_TRACKS.add((bone_name, "scale"))


def _key_blink(arm, start_f):
    """Smooth realistic eyelid sweep blink (open -> closed -> open)."""
    for f, pitch in [(start_f, 0.0), (start_f + 3, 52.0), (start_f + 6, 0.0)]:
        key_bone(arm, "EyelidL", f, rot_deg=(pitch, 0, 0))
        key_bone(arm, "EyelidR", f, rot_deg=(pitch, 0, 0))


def build_all_animations(arm_obj):
    # NOTE ON ARM BONE Z-AXIS: UpperArmL rot_z < 0 = OUTWARD (away from body/head); UpperArmR rot_z > 0 = OUTWARD!
    # 1. Idle (72 frames — relaxed natural breathing at sides, gentle gaze & realistic blinking)
    def anim_idle(arm):
        for f, z, chest_x, head_y, head_z, arm_x in [
            (1, 0.000, 0.0, 0.0, 0.0, 2.0),
            (18, 0.010, -2.0, 3.5, 1.5, -2.5),
            (36, 0.002, 1.0, 0.0, 0.0, 2.0),
            (54, 0.010, -2.0, -3.5, -1.5, -2.0),
            (72, 0.000, 0.0, 0.0, 0.0, 2.0),
        ]:
            key_bone(arm, "Hips", f, loc=(0, z, 0))
            key_bone(arm, "Spine", f, rot_deg=(chest_x * 0.5, 0, 0))
            key_bone(arm, "Chest", f, rot_deg=(chest_x, 0, 0))
            key_bone(arm, "Head", f, rot_deg=(-chest_x * 0.5, head_y, head_z))
            key_bone(arm, "UpperArmL", f, rot_deg=(arm_x, 0, 4))
            key_bone(arm, "UpperArmR", f, rot_deg=(arm_x, 0, -4))
            key_bone(arm, "LowerArmL", f, rot_deg=(-12, 0, 0))
            key_bone(arm, "LowerArmR", f, rot_deg=(-12, 0, 0))
        _key_blink(arm, 26)
        _key_blink(arm, 58)

    # 2. Present (60 frames — Léo holds mic comfortably in Right hand while Left hand gestures openly outward!)
    def anim_present(arm):
        for f, chest_y, head_x, head_y, l_up_x, l_up_z, l_lo_x, r_up_x, r_lo_x, jaw_s in [
            (1, -4, 0, 4, -22, -12, -26, -36, -66, 1.0),
            (15, -10, -4, 8, -44, -20, -34, -40, -72, 1.26),
            (30, -2, 2, 0, -32, -14, -28, -34, -64, 0.96),
            (45, 4, -3, -4, -42, -18, -36, -38, -70, 1.22),
            (60, -4, 0, 4, -22, -12, -26, -36, -66, 1.0),
        ]:
            key_bone(arm, "Hips", f, loc=(0, 0.008 if f in (15, 45) else 0.0, 0))
            key_bone(arm, "Chest", f, rot_deg=(-3, chest_y, 0))
            key_bone(arm, "Head", f, rot_deg=(head_x, head_y, -chest_y * 0.35))
            key_bone(arm, "UpperArmL", f, rot_deg=(l_up_x, 0, l_up_z))
            key_bone(arm, "LowerArmL", f, rot_deg=(l_lo_x, 0, 0))
            key_bone(arm, "UpperArmR", f, rot_deg=(r_up_x, 0, 10))
            key_bone(arm, "LowerArmR", f, rot_deg=(r_lo_x, 0, -10))
            key_bone(arm, "BrowL", f, loc=(0, 0.012 if jaw_s > 1.1 else 0.004, 0))
            key_bone(arm, "BrowR", f, loc=(0, 0.012 if jaw_s > 1.1 else 0.004, 0))
            key_bone(arm, "Jaw", f, scale=(1.06, 1.0, jaw_s))
        _key_blink(arm, 40)

    # 3. Confident (48 frames — proud hero stance matching entrance screen pose!)
    def anim_confident(arm):
        for f, z, head_y in [(1, 0.0, -4), (24, 0.012, 5), (48, 0.0, -4)]:
            key_bone(arm, "Hips", f, loc=(0, z, 0))
            key_bone(arm, "Chest", f, rot_deg=(-4, 4, 0))
            key_bone(arm, "Head", f, rot_deg=(-3, head_y, -3))
            key_bone(arm, "UpperArmR", f, rot_deg=(-18, 0, 16))
            key_bone(arm, "LowerArmR", f, rot_deg=(-64, 0, -22))
            key_bone(arm, "UpperArmL", f, rot_deg=(-32, 0, -14))
            key_bone(arm, "LowerArmL", f, rot_deg=(-40, 0, 0))
            key_bone(arm, "BrowL", f, loc=(0, 0.010, 0), rot_deg=(0, -6, 0))
            key_bone(arm, "BrowR", f, loc=(0, 0.005, 0), rot_deg=(0, 4, 0))
            key_bone(arm, "Jaw", f, scale=(1.10, 1.0, 1.10))
        _key_blink(arm, 30)

    # 4. Celebrate (44 frames — joyful wide V-arms jump overhead, verified outside head/glasses!)
    def anim_celebrate(arm):
        for f, jump, arm_x, arm_y, arm_z, body_tilt, knee in [
            (1, 0.00, -14.0, -8.0, 6.0, 2.0, 8.0),
            (10, 0.12, -140.0, -32.0, 60.0, -6.0, 0.0),
            (22, 0.01, -118.0, -28.0, 46.0, 3.0, 10.0),
            (32, 0.14, -145.0, -35.0, 65.0, -5.0, 0.0),
            (44, 0.00, -12.0, -6.0, 4.0, 0.0, 0.0),
        ]:
            key_bone(arm, "Hips", f, loc=(0, jump, 0))
            key_bone(arm, "ThighL", f, rot_deg=(-knee, 0, 0))
            key_bone(arm, "ThighR", f, rot_deg=(-knee, 0, 0))
            key_bone(arm, "ShinL", f, rot_deg=(knee * 1.4, 0, 0))
            key_bone(arm, "ShinR", f, rot_deg=(knee * 1.4, 0, 0))
            key_bone(arm, "Chest", f, rot_deg=(body_tilt, 0, 0))
            key_bone(arm, "Head", f, rot_deg=(-8, 0, 0))
            key_bone(arm, "UpperArmL", f, rot_deg=(arm_x, arm_y, arm_z))
            key_bone(arm, "UpperArmR", f, rot_deg=(arm_x, -arm_y, -arm_z))
            key_bone(arm, "LowerArmL", f, rot_deg=(-12, 0, 0))
            key_bone(arm, "LowerArmR", f, rot_deg=(-12, 0, 0))
            key_bone(arm, "BrowL", f, loc=(0, 0.018, 0))
            key_bone(arm, "BrowR", f, loc=(0, 0.018, 0))
            key_bone(arm, "Jaw", f, scale=(1.15, 1.0, 1.38))

    # 5. Excited (36 frames — open fist-pump bounce cleanly outside chest & face!)
    def anim_excited(arm):
        for f, y, l_x, l_y, l_z, r_x, r_y, r_z in [
            (1, 0.0, -16, -10, 4, -16, -10, 4),
            (9, 0.09, -112, -40, 38, -74, -36, 16),
            (18, 0.01, -74, -36, 16, -112, -40, 38),
            (27, 0.10, -118, -40, 42, -118, -40, 42),
            (36, 0.0, -14, -8, 4, -14, -8, 4),
        ]:
            key_bone(arm, "Hips", f, loc=(0, y, 0))
            key_bone(arm, "Chest", f, rot_deg=(-5, 6 if f == 9 else (-6 if f == 18 else 0), 0))
            key_bone(arm, "Head", f, rot_deg=(-6, 0, 0))
            key_bone(arm, "UpperArmL", f, rot_deg=(l_x, l_y, l_z))
            key_bone(arm, "UpperArmR", f, rot_deg=(r_x, -r_y, -r_z))
            key_bone(arm, "LowerArmL", f, rot_deg=(-36, 0, 0))
            key_bone(arm, "LowerArmR", f, rot_deg=(-36, 0, 0))
            key_bone(arm, "BrowL", f, loc=(0, 0.020, 0))
            key_bone(arm, "BrowR", f, loc=(0, 0.020, 0))
            key_bone(arm, "Jaw", f, scale=(1.15, 1.0, 1.38))

    # 6. Thinking (60 frames — pondering quiz question, hand cleanly near chin without clipping face!)
    def anim_thinking(arm):
        for f, tilt, yaw in [(1, 0, 0), (16, 8, 8), (42, 10, 12), (60, 0, 0)]:
            key_bone(arm, "Head", f, rot_deg=(-4, yaw, tilt))
            key_bone(arm, "UpperArmR", f, rot_deg=(-52, 0, 14))
            key_bone(arm, "LowerArmR", f, rot_deg=(-76, 12, -16))
            key_bone(arm, "UpperArmL", f, rot_deg=(-14, 0, 4))
            key_bone(arm, "LowerArmL", f, rot_deg=(-28, 0, 0))
            key_bone(arm, "BrowL", f, loc=(0, 0.014, 0), rot_deg=(0, -8, 0))
            key_bone(arm, "BrowR", f, loc=(0, -0.006, 0), rot_deg=(0, 10, 0))
            key_bone(arm, "Jaw", f, scale=(0.86, 1.0, 0.78))
        _key_blink(arm, 28)

    # 7. Sad (52 frames — disappointed shoulder slump, feet grounded, glasses/face clear of chest!)
    def anim_sad(arm):
        for f, slump, head_x, head_z in [(1, 0, 0, 0), (15, 9, 10, -6), (34, 10, 12, 6), (52, 8, 9, 0)]:
            key_bone(arm, "Hips", f, loc=(0, 0.0, 0))
            key_bone(arm, "Spine", f, rot_deg=(slump, 0, 0))
            key_bone(arm, "Chest", f, rot_deg=(slump * 0.4, 0, 0))
            key_bone(arm, "Head", f, rot_deg=(head_x, 0, head_z))
            key_bone(arm, "UpperArmL", f, rot_deg=(6, 0, 4))
            key_bone(arm, "UpperArmR", f, rot_deg=(6, 0, -4))
            key_bone(arm, "LowerArmL", f, rot_deg=(-16, 0, 0))
            key_bone(arm, "LowerArmR", f, rot_deg=(-16, 0, 0))
            key_bone(arm, "BrowL", f, loc=(0, -0.012, 0), rot_deg=(0, 14, 0))
            key_bone(arm, "BrowR", f, loc=(0, -0.012, 0), rot_deg=(0, -14, 0))
            key_bone(arm, "EyelidL", f, rot_deg=(14, 0, 0))
            key_bone(arm, "EyelidR", f, rot_deg=(14, 0, 0))
            key_bone(arm, "Jaw", f, scale=(0.82, 1.0, 0.68))

    # 8. Surprise (36 frames — startled lean-back with hands raised WIDE outside face/eyes!)
    def anim_surprise(arm):
        for f, jump, arm_x, arm_y, arm_z, jaw_s in [
            (1, 0.00, -10.0, -6.0, 4.0, 1.0),
            (8, 0.035, -75.0, -45.0, 18.0, 1.65),
            (22, 0.015, -68.0, -42.0, 15.0, 1.45),
            (36, 0.00, -10.0, -6.0, 4.0, 1.0),
        ]:
            key_bone(arm, "Hips", f, loc=(0, jump, 0))
            key_bone(arm, "Chest", f, rot_deg=(-8 if f in (8, 22) else 0, 0, 0))
            key_bone(arm, "Head", f, rot_deg=(-5 if f in (8, 22) else 0, 0, 0))
            key_bone(arm, "UpperArmL", f, rot_deg=(arm_x, arm_y, arm_z))
            key_bone(arm, "UpperArmR", f, rot_deg=(arm_x, -arm_y, -arm_z))
            key_bone(arm, "LowerArmL", f, rot_deg=(-45 if f in (8, 22) else -12, 0, 0))
            key_bone(arm, "LowerArmR", f, rot_deg=(-45 if f in (8, 22) else -12, 0, 0))
            key_bone(arm, "BrowL", f, loc=(0, 0.024, 0))
            key_bone(arm, "BrowR", f, loc=(0, 0.024, 0))
            key_bone(arm, "Jaw", f, scale=(0.96, 1.0, jaw_s))

    # 9. Confused (56 frames — puzzled head tilt + open shrug & hand cleanly beside cheek!)
    def anim_confused(arm):
        for f, tilt_z, rot_y in [(1, 0, 0), (14, 12, 10), (36, 15, 14), (56, 8, 8)]:
            key_bone(arm, "Head", f, rot_deg=(-4, rot_y, tilt_z))
            key_bone(arm, "UpperArmR", f, rot_deg=(-54, 24, -10))
            key_bone(arm, "LowerArmR", f, rot_deg=(-72, 10, -12))
            key_bone(arm, "UpperArmL", f, rot_deg=(-28, -32, 0))
            key_bone(arm, "LowerArmL", f, rot_deg=(-42, 0, 0))
            key_bone(arm, "BrowL", f, loc=(0, 0.018, 0), rot_deg=(0, -10, 0))
            key_bone(arm, "BrowR", f, loc=(0, -0.012, 0), rot_deg=(0, 14, 0))
            key_bone(arm, "Jaw", f, scale=(0.86, 1.0, 0.74))

    # 10. Defeat (50 frames — dramatic knee bend & slump with flat grounded feet and clear face!)
    def anim_defeat(arm):
        for f, knee, spine_x in [(1, 0, 0), (16, 18, 12), (34, 20, 14), (50, 18, 12)]:
            key_bone(arm, "Hips", f, loc=(0, -0.025 if f > 1 else 0.0, 0))
            key_bone(arm, "ThighL", f, rot_deg=(-knee, 0, 0))
            key_bone(arm, "ThighR", f, rot_deg=(-knee, 0, 0))
            key_bone(arm, "ShinL", f, rot_deg=(knee * 1.5, 0, 0))
            key_bone(arm, "ShinR", f, rot_deg=(knee * 1.5, 0, 0))
            key_bone(arm, "FootL", f, rot_deg=(-knee * 0.5, 0, 0))
            key_bone(arm, "FootR", f, rot_deg=(-knee * 0.5, 0, 0))
            key_bone(arm, "Spine", f, rot_deg=(spine_x, 0, 0))
            key_bone(arm, "Head", f, rot_deg=(14, 0, 0))
            key_bone(arm, "UpperArmL", f, rot_deg=(-40, -35, 0))
            key_bone(arm, "LowerArmL", f, rot_deg=(-45, 0, 0))
            key_bone(arm, "UpperArmR", f, rot_deg=(-40, 35, 0))
            key_bone(arm, "LowerArmR", f, rot_deg=(-45, 0, 0))
            key_bone(arm, "EyelidL", f, rot_deg=(18, 0, 0))
            key_bone(arm, "EyelidR", f, rot_deg=(18, 0, 0))
            key_bone(arm, "Jaw", f, scale=(0.80, 1.0, 0.62))

    # 11. WinPodium (72 frames — charismatic champion bounce holding trophy HIGH & WIDE clear of face!)
    def anim_win_podium(arm):
        for f, sway, l_x, r_x in [
            (1, -5, -138, -142),
            (18, 5, -148, -132),
            (36, -5, -132, -148),
            (54, 5, -146, -144),
            (72, -5, -138, -142),
        ]:
            key_bone(arm, "Hips", f, loc=(0, 0.055 if f in (18, 54) else 0.0, 0))
            key_bone(arm, "Chest", f, rot_deg=(-6, sway, 0))
            key_bone(arm, "Head", f, rot_deg=(-6, -sway, 0))
            key_bone(arm, "UpperArmL", f, rot_deg=(l_x, -35, 65))
            key_bone(arm, "UpperArmR", f, rot_deg=(r_x, 35, -65))
            key_bone(arm, "LowerArmL", f, rot_deg=(-12, 0, 0))
            key_bone(arm, "LowerArmR", f, rot_deg=(-12, 0, 0))
            key_bone(arm, "BrowL", f, loc=(0, 0.018, 0))
            key_bone(arm, "BrowR", f, loc=(0, 0.018, 0))
            key_bone(arm, "Jaw", f, scale=(1.18, 1.0, 1.40))
        _key_blink(arm, 32)

    # 12. Walk (36 frames — lively cartoon stride)
    def anim_walk(arm):
        for f, l_leg, r_leg, bounce in [
            (1, 22, -22, 0.005),
            (9, 0, 0, 0.032),
            (18, -22, 22, 0.005),
            (27, 0, 0, 0.032),
            (36, 22, -22, 0.005),
        ]:
            key_bone(arm, "Hips", f, loc=(0, bounce, 0))
            key_bone(arm, "ThighL", f, rot_deg=(l_leg, 0, 0))
            key_bone(arm, "ThighR", f, rot_deg=(r_leg, 0, 0))
            key_bone(arm, "ShinL", f, rot_deg=(max(0, -l_leg * 0.9), 0, 0))
            key_bone(arm, "ShinR", f, rot_deg=(max(0, -r_leg * 0.9), 0, 0))
            key_bone(arm, "UpperArmL", f, rot_deg=(r_leg * 0.85, 0, 4))
            key_bone(arm, "UpperArmR", f, rot_deg=(l_leg * 0.85, 0, -4))
            key_bone(arm, "LowerArmL", f, rot_deg=(-18, 0, 0))
            key_bone(arm, "LowerArmR", f, rot_deg=(-18, 0, 0))

    create_pose_action(arm_obj, "Idle", 72, anim_idle)
    create_pose_action(arm_obj, "Present", 60, anim_present)
    create_pose_action(arm_obj, "Confident", 48, anim_confident)
    create_pose_action(arm_obj, "Celebrate", 44, anim_celebrate)
    create_pose_action(arm_obj, "Excited", 36, anim_excited)
    create_pose_action(arm_obj, "Thinking", 60, anim_thinking)
    create_pose_action(arm_obj, "Sad", 52, anim_sad)
    create_pose_action(arm_obj, "Surprise", 36, anim_surprise)
    create_pose_action(arm_obj, "Confused", 56, anim_confused)
    create_pose_action(arm_obj, "Defeat", 50, anim_defeat)
    create_pose_action(arm_obj, "WinPodium", 72, anim_win_podium)
    create_pose_action(arm_obj, "Walk", 36, anim_walk)


def build_character(preset):
    reset_scene()
    arm_obj = build_armature(preset["height_scale"], preset["shoulder_scale"])
    body_mesh = build_character_geometry(preset)

    body_mesh.parent = arm_obj
    mod = body_mesh.modifiers.new(name="Armature", type='ARMATURE')
    mod.object = arm_obj
    mod.use_vertex_groups = True

    build_all_animations(arm_obj)

    cid = preset["id"]
    verts_n = len(body_mesh.data.vertices)
    polys_n = len(body_mesh.data.polygons)
    print(f"[CHAR BUILT] {cid}: {verts_n} verts, {polys_n} polys")
    save_blend(os.path.join(BLEND_OUT, f"{cid}.blend"))
    export_glb(os.path.join(MODELS_OUT, f"{cid}.glb"))


from build_female_character import build_super_quiz_female_character

if __name__ == "__main__":
    for preset in CHARACTER_PRESETS:
        if preset["id"] == "char_luna":
            build_super_quiz_female_character("char_luna")
        else:
            build_character(preset)
    print("DONE build_characters")
