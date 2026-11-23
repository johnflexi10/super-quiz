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
# HIGH-RESOLUTION PROCEDURAL PBR TEXTURES (Packed directly into the GLB)
# ---------------------------------------------------------------------------
def _pack_image(name, width, height, pixels):
    if name in bpy.data.images:
        bpy.data.images.remove(bpy.data.images[name])
    img = bpy.data.images.new(name=name, width=width, height=height, alpha=True)
    img.pixels.foreach_set(pixels)
    img.pack()
    return img


def make_iris_texture(name, iris_rgb=(0.42, 0.22, 0.08), ring_rgb=(0.12, 0.05, 0.02)):
    sz = 256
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
                r, g, b = 0.98, 0.98, 1.0
            elif dist > 0.80:
                t = (dist - 0.80) / 0.16
                r = rr * (1.0 - t * 0.35) + 0.05 * t
                g = rg * (1.0 - t * 0.35) + 0.05 * t
                b = rb * (1.0 - t * 0.35) + 0.08 * t
            elif dist > 0.35:
                rad_t = (dist - 0.35) / 0.45
                fiber = 0.5 + 0.5 * math.sin(ang * 28.0 + math.sin(ang * 7.0) * 1.5)
                lower_glow = max(0.0, -ny) * 0.48
                upper_shadow = max(0.0, ny) * 0.32
                amber_rim = math.exp(-((dist - 0.44) / 0.12) ** 2) * 0.22
                bright = 0.84 + 0.24 * fiber + lower_glow + amber_rim - upper_shadow - rad_t * 0.22
                r = min(1.0, max(0.0, ir * bright + amber_rim * 0.18))
                g = min(1.0, max(0.0, ig * bright + amber_rim * 0.10))
                b = min(1.0, max(0.0, ib * bright))
            else:
                r, g, b = 0.02, 0.02, 0.035

            # Primary and secondary catchlights for expressive cartoon appeal
            d_hi1 = math.hypot(nx + 0.25, ny - 0.27)
            if d_hi1 < 0.21:
                s = max(0.0, 1.0 - (d_hi1 / 0.21) ** 3.2)
                r = r * (1.0 - s) + 1.0 * s
                g = g * (1.0 - s) + 1.0 * s
                b = b * (1.0 - s) + 1.0 * s

            d_hi2 = math.hypot(nx - 0.25, ny + 0.25)
            if d_hi2 < 0.10:
                s2 = max(0.0, 1.0 - (d_hi2 / 0.10) ** 3.0) * 0.88
                r = r * (1.0 - s2) + 0.96 * s2
                g = g * (1.0 - s2) + 0.99 * s2
                b = b * (1.0 - s2) + 1.0 * s2

            pixels[idx] = r
            pixels[idx + 1] = g
            pixels[idx + 2] = b
            pixels[idx + 3] = 1.0
    return _pack_image(name, sz, sz, pixels)


def make_face_skin_texture(name, skin_rgba=(0.93, 0.70, 0.55, 1.0), blush_rgb=(0.98, 0.45, 0.46)):
    sz = 256
    pixels = [0.0] * (sz * sz * 4)
    sr, sg, sb = skin_rgba[0], skin_rgba[1], skin_rgba[2]
    br, bg, bb = blush_rgb

    for y in range(sz):
        v = y / float(sz - 1)
        for x in range(sz):
            u = x / float(sz - 1)
            idx = (y * sz + x) * 4

            r, g, b = sr, sg, sb
            # Rosy cheeks
            for cu in (0.39, 0.61):
                dc = math.hypot((u - cu) * 1.45, (v - 0.42) * 1.85)
                if dc < 0.16:
                    w = ((1.0 - dc / 0.16) ** 2.0) * 0.42
                    r = r * (1.0 - w) + br * w
                    g = g * (1.0 - w) + bg * w
                    b = b * (1.0 - w) + bb * w

            # Nose tip warmth
            dn = math.hypot((u - 0.50) * 2.2, (v - 0.45) * 2.2)
            if dn < 0.10:
                wn = ((1.0 - dn / 0.10) ** 2.0) * 0.24
                r = r * (1.0 - wn) + br * wn
                g = g * (1.0 - wn) + bg * wn
                b = b * (1.0 - wn) + bb * wn

            # Soft under-chin shadow & forehead highlight
            if v < 0.20:
                ao = ((0.20 - v) / 0.20) ** 1.5 * 0.14
                r *= (1.0 - ao)
                g *= (1.0 - ao * 1.06)
                b *= (1.0 - ao * 1.04)
            hi = math.exp(-((u - 0.50) / 0.15) ** 2 - ((v - 0.68) / 0.11) ** 2) * 0.06
            r = min(1.0, r + hi)
            g = min(1.0, g + hi * 0.95)
            b = min(1.0, b + hi * 0.85)

            pixels[idx] = r
            pixels[idx + 1] = g
            pixels[idx + 2] = b
            pixels[idx + 3] = 1.0
    return _pack_image(name, sz, sz, pixels)


def make_varsity_jacket_texture(name, purple_rgba=(0.48, 0.18, 0.78, 1.0)):
    """Rich purple wool varsity texture with subtle fabric grain and soft vertical fold shading."""
    sz = 256
    pixels = [0.0] * (sz * sz * 4)
    pr, pg, pb = purple_rgba[0], purple_rgba[1], purple_rgba[2]
    for y in range(sz):
        v = y / float(sz - 1)
        for x in range(sz):
            u = x / float(sz - 1)
            idx = (y * sz + x) * 4
            grain = (math.sin(x * 1.8) * math.cos(y * 1.8)) * 0.022
            fold = math.sin(u * math.tau * 4.0) * 0.032
            shade = 0.99 + grain + fold - (1.0 - v) * 0.08
            pixels[idx] = min(1.0, max(0.0, pr * shade))
            pixels[idx + 1] = min(1.0, max(0.0, pg * shade))
            pixels[idx + 2] = min(1.0, max(0.0, pb * shade))
            pixels[idx + 3] = 1.0
    return _pack_image(name, sz, sz, pixels)


def make_denim_shorts_texture(name, blue_rgba=(0.17, 0.45, 0.82, 1.0)):
    """Crisp blue denim twill weave texture for shorts."""
    sz = 256
    pixels = [0.0] * (sz * sz * 4)
    br, bg, bb = blue_rgba[0], blue_rgba[1], blue_rgba[2]
    for y in range(sz):
        v = y / float(sz - 1)
        for x in range(sz):
            u = x / float(sz - 1)
            idx = (y * sz + x) * 4
            twill = math.sin((x + y) * 1.35) * 0.038 + math.sin((x - y * 2) * 0.55) * 0.020
            cuff_hi = 0.06 if v < 0.14 else 0.0
            shade = 0.97 + twill + cuff_hi - (1.0 - v) * 0.06
            pixels[idx] = min(1.0, max(0.0, br * shade))
            pixels[idx + 1] = min(1.0, max(0.0, bg * shade))
            pixels[idx + 2] = min(1.0, max(0.0, bb * shade))
            pixels[idx + 3] = 1.0
    return _pack_image(name, sz, sz, pixels)


def make_hair_texture(name, dark_rgba=(0.25, 0.13, 0.06, 1.0), hi_rgba=(0.52, 0.30, 0.15, 1.0)):
    """Silky brown hair strand texture with anisotropic highlight band."""
    sz = 256
    pixels = [0.0] * (sz * sz * 4)
    dr, dg, db = dark_rgba[0], dark_rgba[1], dark_rgba[2]
    hr, hg, hb = hi_rgba[0], hi_rgba[1], hi_rgba[2]
    for y in range(sz):
        v = y / float(sz - 1)
        band1 = math.exp(-((v - 0.68) / 0.16) ** 2) * 0.58
        band2 = math.exp(-((v - 0.34) / 0.14) ** 2) * 0.30
        root_ao = 0.74 + 0.26 * min(1.0, v * 2.0)
        for x in range(sz):
            u = x / float(sz - 1)
            idx = (y * sz + x) * 4
            strand = 0.5 + 0.5 * math.sin(u * math.tau * 26.0 + math.sin(v * 8.0) * 0.9)
            t = min(1.0, max(0.0, strand * 0.42 + (band1 + band2) * (0.62 + 0.38 * strand)))
            r = (dr * (1.0 - t) + hr * t) * root_ao
            g = (dg * (1.0 - t) + hg * t) * root_ao
            b = (db * (1.0 - t) + hb * t) * root_ao
            pixels[idx] = min(1.0, r)
            pixels[idx + 1] = min(1.0, g)
            pixels[idx + 2] = min(1.0, b)
            pixels[idx + 3] = 1.0
    return _pack_image(name, sz, sz, pixels)


def make_textured_material(name, image, roughness=0.45, metallic=0.0, coat_weight=0.0, specular=0.5):
    mat = make_pbr_material(
        name,
        base_color=(1.0, 1.0, 1.0, 1.0),
        metallic=metallic,
        roughness=roughness,
        coat_weight=coat_weight,
        specular=specular,
    )
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    for n in list(nt.nodes):
        if n.type == 'TEX_IMAGE':
            nt.nodes.remove(n)
    tex_node = nt.nodes.new('ShaderNodeTexImage')
    tex_node.image = image
    nt.links.new(tex_node.outputs['Color'], bsdf.inputs['Base Color'])
    return mat


# ---------------------------------------------------------------------------
# GEOMETRY & UV HELPERS (Watertight, Manifold, Symmetrical, Clean Quad Topology)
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
            ang = math.atan2(co.x - cx, -(co.y - cy))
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
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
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
        total_w = sum(w for w in wmap.values() if w > 0.001)
        if total_w <= 0.0:
            wmap = {"Hips": 1.0}
            total_w = 1.0
        for bname, w in wmap.items():
            if w <= 0.001:
                continue
            vg = obj.vertex_groups.get(bname)
            if vg is None:
                vg = obj.vertex_groups.new(name=bname)
            vg.add([v_idx], w / total_w, 'REPLACE')
    parts_list.append(obj)
    return obj


def build_loft_tube(parts_list, name, rings, segs, mat, weights_fn, cap_start=True, cap_end=True):
    """
    rings: list of (cx, cy, cz, rx, ry) or (cx, cy, cz, rx, ry, tilt_x, tilt_y)
    Lofts a closed, watertight quad-ring tube with rounded caps.
    """
    bm = bmesh.new()
    ring_verts = []
    z_min = min(r[2] for r in rings)
    z_max = max(r[2] for r in rings)
    cx_avg = sum(r[0] for r in rings) / len(rings)
    cy_avg = sum(r[1] for r in rings) / len(rings)

    for r_data in rings:
        cx, cy, cz, rx, ry = r_data[:5]
        tilt_x = r_data[5] if len(r_data) > 5 else 0.0
        tilt_y = r_data[6] if len(r_data) > 6 else 0.0
        verts = []
        for s in range(segs):
            ang = (s / float(segs)) * math.tau
            lx = math.sin(ang) * rx
            ly = -math.cos(ang) * ry
            # Apply gentle plane tilts for angled joints (like A-pose arms)
            lz = ly * math.sin(tilt_x) + lx * math.sin(tilt_y)
            ly_t = ly * math.cos(tilt_x)
            lx_t = lx * math.cos(tilt_y)
            verts.append(bm.verts.new((cx + lx_t, cy + ly_t, cz + lz)))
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

    _apply_uv_cylindrical(bm, (cx_avg, cy_avg), z_min, z_max)
    return _obj_from_bmesh(parts_list, name, bm, mat, weights_fn)


def build_open_jacket_shell(parts_list, name, rings, arc_segs, mat, weights_fn, open_deg_start=23.0, open_deg_end=25.0, thickness=0.015):
    """Builds a watertight manifold open-front jacket/blazer shell with real front opening and fabric thickness."""
    bm = bmesh.new()
    ring_verts = []
    z_min = min(r[2] for r in rings)
    z_max = max(r[2] for r in rings)
    n_rings = len(rings)

    for ri, r in enumerate(rings):
        cx, cy, cz, rx, ry = r[0], r[1], r[2], r[3], r[4]
        t_r = ri / float(max(1, n_rings - 1))
        open_deg = r[5] if len(r) >= 6 else (open_deg_start * (1.0 - t_r) + open_deg_end * t_r)
        ang_0 = math.radians(open_deg)
        ang_1 = math.radians(360.0 - open_deg)

        verts = []
        # Outer wall from left front lapel (+open_deg) around back (180) to right front lapel (360-open_deg)
        for j in range(arc_segs + 1):
            ang = ang_0 + (j / float(arc_segs)) * (ang_1 - ang_0)
            verts.append(bm.verts.new((cx + math.sin(ang) * rx, cy - math.cos(ang) * ry, cz)))
        # Inner wall returning from right front lapel back to left front lapel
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

    # Cap bottom rim & top rim with clean quad strips between outer and inner wall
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


def build_tapered_strand(parts_list, name, points_radii, segs, mat, weights_fn):
    """Builds a smooth tapered 3D curve mesh (for wavy hair locks, eyebrows, lashes, lips, jacket trim)."""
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

    p_start = Vector(points_radii[0][0])
    p_end = Vector(points_radii[-1][0])
    t0 = (Vector(points_radii[1][0]) - p_start).normalized()
    t1 = (p_end - Vector(points_radii[-2][0])).normalized()
    v_s = bm.verts.new(p_start - t0 * (points_radii[0][1] * 0.45))
    v_e = bm.verts.new(p_end + t1 * (points_radii[-1][1] * 0.45))
    for s in range(segs):
        sn = (s + 1) % segs
        bm.faces.new((ring_verts[0][sn], ring_verts[0][s], v_s))
        bm.faces.new((ring_verts[-1][s], ring_verts[-1][sn], v_e))

    uv_layer = _get_uv_layer(bm)
    for f in bm.faces:
        for loop in f.loops:
            co = loop.vert.co
            v = max(0.0, min(1.0, (co.z - 0.85) / 0.80))
            u = 0.5 + math.atan2(co.x, -co.y) / math.tau
            loop[uv_layer].uv = (u, v)

    w_fn = (lambda _co: {weights_fn: 1.0}) if isinstance(weights_fn, str) else weights_fn
    return _obj_from_bmesh(parts_list, name, bm, mat, w_fn)


def add_prim(parts_list, name, prim_fn, mat, bone_name, loc=(0, 0, 0), scale=(1, 1, 1), rot=(0, 0, 0), uv_front=None):
    prim_fn(location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = scale
    obj.rotation_euler = rot
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if uv_front is not None:
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        _apply_uv_planar_front(bm, uv_front[0], uv_front[1])
        bm.to_mesh(obj.data)
        bm.free()
    # Apply location so all parts share world space around origin (0,0,0) before joining
    bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)
    if uv_front is None:
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        zs = [v.co.z for v in bm.verts]
        _apply_uv_cylindrical(bm, (loc[0], loc[1]), min(zs), max(zs))
        bm.to_mesh(obj.data)
        bm.free()
    obj.data.materials.append(mat)
    set_smooth(obj)
    vg = obj.vertex_groups.new(name=bone_name)
    vg.add(list(range(len(obj.data.vertices))), 1.0, 'REPLACE')
    parts_list.append(obj)
    return obj


# ---------------------------------------------------------------------------
# RIGGED ARMATURE IN NEUTRAL SYMMETRICAL A-POSE
# ---------------------------------------------------------------------------
def build_female_armature(hs=0.96, ss=0.92):
    arm_data = bpy.data.armatures.new("CharArmature")
    arm_obj = bpy.data.objects.new("Armature", arm_data)
    link_obj(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode='EDIT')

    eb = arm_data.edit_bones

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
    neck = add_bone("Neck", (0, 0, 1.02), (0, 0, 1.10), chest, True)
    head = add_bone("Head", (0, 0, 1.10), (0, 0, 1.54), neck, True)
    add_bone("HeadTop", (0, 0, 1.54), (0, 0, 1.66), head)
    add_bone("Jaw", (0, -0.10, 1.19), (0, -0.24, 1.17), head)
    add_bone("BrowL", (0.082, -0.22, 1.39), (0.145, -0.21, 1.39), head)
    add_bone("BrowR", (-0.082, -0.22, 1.39), (-0.145, -0.21, 1.39), head)
    add_bone("EyeL", (0.084, -0.195, 1.31), (0.084, -0.26, 1.31), head)
    add_bone("EyeR", (-0.084, -0.195, 1.31), (-0.084, -0.26, 1.31), head)
    add_bone("EyelidL", (0.084, -0.195, 1.31), (0.084, -0.25, 1.355), head)
    add_bone("EyelidR", (-0.084, -0.195, 1.31), (-0.084, -0.25, 1.355), head)

    # Neutral A-pose arms: clearly separated from torso (~30 deg outward angle)
    sh_x = 0.165 * ss
    el_x = 0.275 * ss
    wr_x = 0.370 * ss
    hand_x = 0.415 * ss

    sh_l = add_bone("ShoulderL", (0.085 * ss, 0.0, 0.965), (sh_x, 0.0, 0.955), chest)
    ua_l = add_bone("UpperArmL", (sh_x, 0.0, 0.955), (el_x, 0.008, 0.765), sh_l, True)
    la_l = add_bone("LowerArmL", (el_x, 0.008, 0.765), (wr_x, -0.020, 0.585), ua_l, True)
    add_bone("HandL", (wr_x, -0.020, 0.585), (hand_x, -0.032, 0.475), la_l, True)

    sh_r = add_bone("ShoulderR", (-0.085 * ss, 0.0, 0.965), (-sh_x, 0.0, 0.955), chest)
    ua_r = add_bone("UpperArmR", (-sh_x, 0.0, 0.955), (-el_x, 0.008, 0.765), sh_r, True)
    la_r = add_bone("LowerArmR", (-el_x, 0.008, 0.765), (-wr_x, -0.020, 0.585), ua_r, True)
    add_bone("HandR", (-wr_x, -0.020, 0.585), (-hand_x, -0.032, 0.475), la_r, True)

    # Symmetrical legs
    th_l = add_bone("ThighL", (0.096, 0.0, 0.55), (0.098, 0.0, 0.31), hips)
    kn_l = add_bone("ShinL", (0.098, 0.0, 0.31), (0.098, 0.008, 0.09), th_l, True)
    add_bone("FootL", (0.098, 0.008, 0.09), (0.098, -0.145, 0.03), kn_l, True)

    th_r = add_bone("ThighR", (-0.096, 0.0, 0.55), (-0.098, 0.0, 0.31), hips)
    kn_r = add_bone("ShinR", (-0.098, 0.0, 0.31), (-0.098, 0.008, 0.09), th_r, True)
    add_bone("FootR", (-0.098, 0.008, 0.09), (-0.098, -0.145, 0.03), kn_r, True)

    bpy.ops.object.mode_set(mode='OBJECT')
    return arm_obj


# ---------------------------------------------------------------------------
# SCULPTED FEMALE HEAD, EXPRESSIVE EYES, FRIENDLY SMILE & LONG WAVY BROWN HAIR
# ---------------------------------------------------------------------------
def build_female_head_and_hair(parts, mats, hs=0.96):
    head_cz = 1.325 * hs
    jaw_w = 0.89

    # 1. Smooth, clean, seamless cartoon head (NO flat vertices, NO sharp creases!)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=48, v_segments=36, radius=0.242)

    for v in bm.verts:
        x, y, z = v.co.x, v.co.y, v.co.z
        z_norm = z / 0.242

        # Smooth all-around feminine oval contour (gentle chin taper + soft cheeks, smooth C-infinity curvature)
        t_chin = max(0.0, -z_norm) ** 1.65
        cheek_bell = math.exp(-((z_norm + 0.14) / 0.34) ** 2)
        x_scale = (1.0 - 0.14 * t_chin + 0.045 * cheek_bell) * (jaw_w + (1.0 - jaw_w) * max(0.0, (z_norm + 1.0) * 0.5))
        y_scale = 0.94 * (1.0 - 0.05 * t_chin + 0.020 * cheek_bell)

        v.co = Vector((x * x_scale, y * y_scale, z + head_cz))

    _apply_uv_cylindrical(bm, (0.0, 0.0), (1.325 - 0.25) * hs, (1.325 + 0.25) * hs)
    _obj_from_bmesh(parts, "HeadSculpt", bm, mats["skin"], lambda _co: {"Head": 1.0})

    # Cute delicate button nose emerging gently from the front face surface (y ~ -0.228)
    add_prim(
        parts, "NoseTip",
        lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=12, radius=0.020, location=location),
        mats["skin"], "Head", (0.0, -0.227, 1.272 * hs), (1.00, 0.72, 0.74)
    )

    # Symmetrical sculpted ears
    for side in (-1, 1):
        add_prim(
            parts, f"EarOuter_{side}",
            lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=12, radius=0.046, location=location),
            mats["skin"], "Head", (side * 0.226, 0.008, 1.290 * hs), (0.46, 0.82, 1.12), (0.0, 0.0, side * math.radians(-10))
        )
        add_prim(
            parts, f"EarInner_{side}",
            lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.024, location=location),
            mats["lid"], "Head", (side * 0.232, -0.004, 1.290 * hs), (0.34, 0.68, 0.92), (0.0, 0.0, side * math.radians(-10))
        )

    # 2. Large expressive cartoon eyes (Embedded flush into the smooth head surface — zero goggle pop-out!)
    # At (x=0.080, z=1.308*hs), the head surface is at y = -0.214.
    eye_z = 1.308 * hs
    for side, eye_b, lid_b in ((1, "EyeL", "EyelidL"), (-1, "EyeR", "EyelidR")):
        ex = side * 0.080
        # Sclera centered at y = -0.194 with y-radius 0.027 -> front reaches -0.221 (only 7mm proud of skin!)
        add_prim(
            parts, f"Sclera_{eye_b}",
            lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=28, ring_count=18, radius=0.052, location=location),
            mats["sclera"], eye_b, (ex, -0.194, eye_z), (1.02, 0.52, 1.08),
            (0.0, 0.0, side * math.radians(-11))
        )
        # Large glossy iris + pupil + dual catchlights flush over the front of the sclera (front reaches -0.224)
        add_prim(
            parts, f"Iris_{eye_b}",
            lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=28, ring_count=18, radius=0.042, location=location),
            mats["iris"], eye_b, (ex - side * 0.002, -0.205, eye_z), (0.96, 0.45, 1.05),
            uv_front=((0.0, 0.0), (0.040, 0.044)),
        )

        # Crisp dark winged feminine upper eyelash hugging the upper rim of the eye
        lash_pts = [
            ((ex - side * 0.046, -0.214, eye_z + 0.016), 0.0045, 0.0055),
            ((ex - side * 0.018, -0.222, eye_z + 0.044), 0.0075, 0.0090),
            ((ex + side * 0.016, -0.220, eye_z + 0.045), 0.0085, 0.0100),
            ((ex + side * 0.046, -0.208, eye_z + 0.020), 0.0075, 0.0085),
            ((ex + side * 0.060, -0.199, eye_z + 0.032), 0.0038, 0.0048),
        ]
        build_tapered_strand(parts, f"Lash_{lid_b}", lash_pts, 10, mats["lash"], lid_b)

    # Expressive arched feminine eyebrows (sitting flush on the brow surface y ~ -0.208)
    brow_z = 1.385 * hs
    for side, brow_b in ((1, "BrowL"), (-1, "BrowR")):
        bx = side * 0.080
        brow_pts = [
            ((bx - side * 0.040, -0.211, brow_z - 0.002), 0.0065, 0.0070),
            ((bx - side * 0.010, -0.214, brow_z + 0.010), 0.0075, 0.0080),
            ((bx + side * 0.020, -0.209, brow_z + 0.008), 0.0065, 0.0070),
            ((bx + side * 0.045, -0.197, brow_z - 0.003), 0.0038, 0.0042),
        ]
        build_tapered_strand(parts, f"Brow_{brow_b}", brow_pts, 10, mats["hair"], brow_b)

    # 3. Clean, sweet, appealing smile sitting flush on the lower face curve
    # At z=1.206*hs (dz=-0.114), the front head skin is at y = -0.201 at x=0, y = -0.197 at x=0.042.
    mz = 1.206 * hs
    cavity_pts = [
        ((-0.042, -0.197, mz + 0.009), 0.0045, 0.0040),
        ((-0.022, -0.202, mz - 0.001), 0.0125, 0.0065),
        ((0.000, -0.204, mz - 0.004), 0.0155, 0.0075),
        ((0.022, -0.202, mz - 0.001), 0.0125, 0.0065),
        ((0.042, -0.197, mz + 0.009), 0.0045, 0.0040),
    ]
    build_tapered_strand(parts, "MouthCavity", cavity_pts, 12, mats["mouth_in"], "Jaw")

    # Bright white upper teeth row flush inside the top of the smile
    teeth_pts = [
        ((-0.033, -0.200, mz + 0.007), 0.0040, 0.0035),
        ((-0.016, -0.205, mz + 0.004), 0.0068, 0.0045),
        ((0.000, -0.207, mz + 0.003), 0.0078, 0.0050),
        ((0.016, -0.205, mz + 0.004), 0.0068, 0.0045),
        ((0.033, -0.200, mz + 0.007), 0.0040, 0.0035),
    ]
    build_tapered_strand(parts, "UpperTeeth", teeth_pts, 10, mats["teeth"], "Jaw")

    # Subtle warm tongue inside lower smile
    tongue_pts = [
        ((-0.018, -0.201, mz - 0.007), 0.0040, 0.0035),
        ((0.000, -0.205, mz - 0.009), 0.0065, 0.0045),
        ((0.018, -0.201, mz - 0.007), 0.0040, 0.0035),
    ]
    build_tapered_strand(parts, "Tongue", tongue_pts, 10, mats["tongue"], "Jaw")

    # Delicate rosy lip rim flush with the smile contour
    upper_lip = [
        ((-0.045, -0.197, mz + 0.010), 0.0022, 0.0022),
        ((-0.022, -0.204, mz + 0.010), 0.0030, 0.0028),
        ((0.000, -0.207, mz + 0.009), 0.0032, 0.0030),
        ((0.022, -0.204, mz + 0.010), 0.0030, 0.0028),
        ((0.045, -0.197, mz + 0.010), 0.0022, 0.0022),
    ]
    lower_lip = [
        ((-0.043, -0.197, mz + 0.008), 0.0020, 0.0020),
        ((-0.022, -0.202, mz - 0.011), 0.0032, 0.0030),
        ((0.000, -0.204, mz - 0.015), 0.0036, 0.0034),
        ((0.022, -0.202, mz - 0.011), 0.0032, 0.0030),
        ((0.043, -0.197, mz + 0.008), 0.0020, 0.0020),
    ]
    build_tapered_strand(parts, "UpperLip", upper_lip, 8, mats["lip"], "Jaw")
    build_tapered_strand(parts, "LowerLip", lower_lip, 8, mats["lip"], "Jaw")

    # 4. LONG, WAVY BROWN HAIR (Parted higher on forehead so eyebrows and eyes are 100% open & unobstructed!)
    hz0 = head_cz
    add_prim(
        parts, "HairCrownCap",
        lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=28, ring_count=18, radius=0.256, location=location),
        mats["hair"], "Head", (0.0, 0.032, hz0 + 0.048), (1.04, 1.01, 1.03)
    )

    def hair_weights(co):
        z = co.z / hs
        if z > 1.12:
            return {"Head": 1.0}
        elif z > 0.98:
            t = (1.12 - z) / 0.14
            return {"Head": 1.0 - t * 0.45, "Neck": t * 0.25, "Chest": t * 0.20}
        else:
            return {"Head": 0.45, "Chest": 0.55}

    # Symmetrical swept curtain bangs framing the sides of the face cleanly outside the eyebrows
    for side in (-1, 1):
        bang_pts = [
            ((side * 0.018, -0.145, hz0 + 0.244), 0.030, 0.022),
            ((side * 0.125, -0.198, hz0 + 0.210), 0.044, 0.025),
            ((side * 0.212, -0.165, hz0 + 0.120), 0.046, 0.027),
            ((side * 0.246, -0.095, hz0 - 0.015), 0.044, 0.027),
            ((side * 0.232, -0.072, hz0 - 0.145), 0.042, 0.026),
            ((side * 0.248, -0.090, hz0 - 0.265), 0.036, 0.024),
            ((side * 0.218, -0.082, hz0 - 0.375), 0.020, 0.015),
        ]
        build_tapered_strand(parts, f"HairFaceWave_{side}", bang_pts, 12, mats["hair"], hair_weights)

        # Secondary upper temple wave lock
        temple_pts = [
            ((side * 0.075, -0.115, hz0 + 0.235), 0.036, 0.024),
            ((side * 0.195, -0.110, hz0 + 0.155), 0.052, 0.032),
            ((side * 0.262, -0.015, hz0 + 0.020), 0.054, 0.034),
            ((side * 0.248, 0.020, hz0 - 0.125), 0.050, 0.032),
            ((side * 0.270, 0.005, hz0 - 0.260), 0.044, 0.028),
            ((side * 0.238, 0.015, hz0 - 0.395), 0.024, 0.018),
        ]
        build_tapered_strand(parts, f"HairTempleWave_{side}", temple_pts, 12, mats["hair"], hair_weights)

    # Symmetrical Long Wavy Back & Shoulder Cascades (11 lush S-wave locks reaching upper-mid back)
    for i in range(-5, 6):
        ang = i * 0.235
        bx = math.sin(ang) * 0.235
        by = math.cos(ang) * 0.215
        phase = 0.022 if (abs(i) % 2 == 0) else -0.022
        drop_len = 0.455 if abs(i) <= 3 else 0.415
        wave_pts = [
            ((bx * 0.82, by * 0.82, hz0 + 0.185), 0.052, 0.034),
            ((bx * 1.04, by * 1.02 + 0.012, hz0 + 0.040), 0.064, 0.042),
            ((bx * 1.12, by * 1.09 + phase, hz0 - 0.095), 0.062, 0.040),
            ((bx * 1.06, by * 1.06 - phase, hz0 - 0.225), 0.058, 0.038),
            ((bx * 1.13, by * 1.12 + phase, hz0 - 0.345), 0.046, 0.030),
            ((bx * 1.04, by * 1.07, hz0 - drop_len), 0.024, 0.017),
        ]
        build_tapered_strand(parts, f"HairBackWave_{i}", wave_pts, 12, mats["hair"], hair_weights)


# ---------------------------------------------------------------------------
# PURPLE VARSITY JACKET WITH WHITE DETAILS, WHITE SHIRT, BLUE SHORTS,
# SYMMETRICAL A-POSE ARMS WITH 5 FINGERS & PURPLE/WHITE SNEAKERS
# ---------------------------------------------------------------------------
def build_female_body_and_outfit(parts, mats, hs=0.96, ss=0.92):
    def torso_weights(co):
        z = co.z / hs
        if z < 0.63:
            return {"Hips": 1.0}
        elif z < 0.74:
            t = (z - 0.63) / 0.11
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

    # 1. Smooth graceful neck
    neck_rings = [
        (0, 0.004, 0.985 * hs, 0.066, 0.062),
        (0, 0.002, 1.050 * hs, 0.056, 0.054),
        (0, 0.000, 1.130 * hs, 0.060, 0.058),
    ]
    build_loft_tube(
        parts, "NeckSmooth", neck_rings, 18, mats["skin"],
        lambda co: {"Neck": 0.72, "Head": 0.28} if co.z > 1.075 * hs else {"Chest": 0.35, "Neck": 0.65}
    )

    # 2. Crisp White Inner Shirt (Smooth anatomical torso visible through the open-front varsity jacket!)
    shirt_rings = [
        (0, 0.004, 0.565 * hs, 0.146 * ss, 0.106),
        (0, 0.002, 0.680 * hs, 0.138 * ss, 0.104),
        (0, 0.000, 0.810 * hs, 0.144 * ss, 0.112),
        (0, 0.000, 0.930 * hs, 0.156 * ss, 0.116),
        (0, 0.002, 1.015 * hs, 0.106 * ss, 0.088),
    ]
    build_loft_tube(parts, "WhiteInnerShirt", shirt_rings, 28, mats["shirt"], torso_weights)

    # White crew-neck shirt collar trim at top of inner shirt
    shirt_collar_rings = [
        (0, 0.001, 0.985 * hs, 0.122 * ss, 0.098),
        (0, 0.001, 1.012 * hs, 0.108 * ss, 0.089),
    ]
    build_loft_tube(parts, "WhiteShirtCollar", shirt_collar_rings, 24, mats["shirt"], torso_weights)

    # 3. Real Open-Front Purple Varsity Jacket Shell (No fake front shirt cylinder; real 3D open front!)
    jacket_rings = [
        (0, 0.008, 0.585 * hs, 0.168 * ss, 0.124, 23.0),
        (0, 0.008, 0.675 * hs, 0.164 * ss, 0.122, 23.0),
        (0, 0.006, 0.805 * hs, 0.168 * ss, 0.126, 24.0),
        (0, 0.005, 0.925 * hs, 0.188 * ss, 0.132, 25.0),
        (0, 0.005, 1.005 * hs, 0.144 * ss, 0.106, 27.0),
    ]
    build_open_jacket_shell(parts, "VarsityJacketBody", jacket_rings, 24, mats["torso"], torso_weights, 23.0, 27.0, 0.015)

    # Open-front White varsity ribbed waist hem band & purple accent stripe
    hem_white_rings = [
        (0, 0.008, 0.560 * hs, 0.165 * ss, 0.121, 23.0),
        (0, 0.008, 0.588 * hs, 0.171 * ss, 0.126, 23.0),
        (0, 0.008, 0.614 * hs, 0.170 * ss, 0.125, 23.0),
    ]
    build_open_jacket_shell(parts, "VarsityHemWhite", hem_white_rings, 24, mats["accent"], torso_weights, 23.0, 23.0, 0.016)

    hem_stripe_rings = [
        (0, 0.008, 0.580 * hs, 0.173 * ss, 0.127, 23.0),
        (0, 0.008, 0.595 * hs, 0.173 * ss, 0.127, 23.0),
    ]
    build_open_jacket_shell(parts, "VarsityHemStripe", hem_stripe_rings, 24, mats["torso"], torso_weights, 23.0, 23.0, 0.017)

    # Open-front White varsity stand-up ribbed collar hugging the jacket neckline
    collar_rings = [
        (0, 0.005, 0.992 * hs, 0.146 * ss, 0.108, 27.0),
        (0, 0.005, 1.015 * hs, 0.132 * ss, 0.098, 28.0),
        (0, 0.005, 1.032 * hs, 0.122 * ss, 0.092, 29.0),
    ]
    build_open_jacket_shell(parts, "VarsityCollarWhite", collar_rings, 22, mats["accent"], "Chest", 27.0, 29.0, 0.015)

    # Symmetrical white vertical front placket edges along the open jacket borders + snap buttons
    for side in (-1, 1):
        ang_p = math.radians(23.5)
        placket_pts = [
            ((side * math.sin(ang_p) * 0.168 * ss, 0.008 - math.cos(ang_p) * 0.124, 0.575 * hs), 0.011, 0.011),
            ((side * math.sin(ang_p) * 0.165 * ss, 0.007 - math.cos(ang_p) * 0.123, 0.720 * hs), 0.012, 0.012),
            ((side * math.sin(math.radians(24.5)) * 0.174 * ss, 0.006 - math.cos(math.radians(24.5)) * 0.128, 0.865 * hs), 0.012, 0.012),
            ((side * math.sin(math.radians(26.5)) * 0.146 * ss, 0.005 - math.cos(math.radians(26.5)) * 0.107, 1.000 * hs), 0.011, 0.011),
        ]
        build_tapered_strand(parts, f"VarsityPlacket_{side}", placket_pts, 10, mats["accent"], torso_weights)

        for bi, bz in enumerate((0.64, 0.73, 0.82, 0.91)):
            add_prim(
                parts, f"VarsitySnap_{side}_{bi}",
                lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=8, radius=0.0085, location=location),
                mats["accent"], "Chest" if bz > 0.80 else "Spine",
                (side * 0.082 * ss, -0.114, bz * hs), (1.0, 0.65, 1.0)
            )

    # Varsity Back Emblem Badge (White outer circle + inner purple ring on back of jacket for 360° view!)
    add_prim(
        parts, "VarsityBackPatch",
        lambda location: bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=0.068, depth=0.014, location=location),
        mats["accent"], "Spine", (0.0, 0.130, 0.755 * hs), (1.0, 1.0, 1.0), (math.radians(88), 0.0, 0.0)
    )
    add_prim(
        parts, "VarsityBackInner",
        lambda location: bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.046, depth=0.016, location=location),
        mats["torso"], "Spine", (0.0, 0.133, 0.755 * hs), (1.0, 1.0, 1.0), (math.radians(88), 0.0, 0.0)
    )
    add_prim(
        parts, "VarsityBackStar",
        lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=10, radius=0.025, location=location),
        mats["accent"], "Spine", (0.0, 0.139, 0.755 * hs), (1.0, 0.35, 1.0)
    )

    # 4. Symmetrical A-Pose Arms (Tucked cleanly inside shoulder curve so zero shoulder crease!) + 5-Finger Hands
    for side, sname in ((1, "L"), (-1, "R")):
        def arm_weights(co, sn=sname):
            z = co.z / hs
            ax = abs(co.x) / ss
            if z > 0.91 and ax < 0.19:
                return {"Chest": 0.45, f"Shoulder{sn}": 0.55}
            elif z > 0.80:
                t = min(1.0, max(0.0, (0.93 - z) / 0.13))
                return {f"Shoulder{sn}": 1.0 - t, f"UpperArm{sn}": t}
            elif z > 0.72:
                t = (0.80 - z) / 0.08
                return {f"UpperArm{sn}": 1.0 - t, f"LowerArm{sn}": t}
            elif z > 0.61:
                return {f"LowerArm{sn}": 1.0}
            else:
                t = min(1.0, max(0.0, (0.61 - z) / 0.05))
                return {f"LowerArm{sn}": 1.0 - t, f"Hand{sn}": t}

        tilt_y = -side * 0.44
        # Purple varsity sleeves starting tucked inside shoulder deltoid (zero flat cap sticking out!)
        sleeve_rings = [
            (side * 0.122 * ss, 0.004, 0.968 * hs, 0.048, 0.052, 0.0, tilt_y * 0.85),
            (side * 0.168 * ss, 0.003, 0.938 * hs, 0.060, 0.058, 0.0, tilt_y * 0.65),
            (side * 0.218 * ss, 0.005, 0.865 * hs, 0.056, 0.055, 0.0, tilt_y),
            (side * 0.275 * ss, 0.008, 0.765 * hs, 0.052, 0.051, 0.0, tilt_y),
            (side * 0.325 * ss, -0.006, 0.675 * hs, 0.048, 0.047, 0.0, tilt_y),
            (side * 0.358 * ss, -0.017, 0.610 * hs, 0.044, 0.043, 0.0, tilt_y),
        ]
        build_loft_tube(parts, f"VarsitySleeve_{sname}", sleeve_rings, 18, mats["torso"], arm_weights)

        # Classic White Varsity Shoulder Trim Ring & Outer Sleeve Stripe
        shoulder_ring_pts = []
        for k in range(13):
            ang = (k / 12.0) * math.tau
            rx = math.sin(ang) * 0.016
            ry = -math.cos(ang) * 0.060
            rz = math.sin(ang) * 0.060
            shoulder_ring_pts.append(((side * (0.168 * ss + rx), 0.003 + ry, (0.935 + rz * 0.85) * hs), 0.009, 0.009))
        build_tapered_strand(parts, f"VarsityShoulderStripe_{sname}", shoulder_ring_pts, 8, mats["accent"], arm_weights)

        sleeve_stripe_pts = [
            ((side * 0.205 * ss, 0.004, 0.922 * hs), 0.009, 0.007),
            ((side * 0.264 * ss, 0.007, 0.835 * hs), 0.009, 0.007),
            ((side * 0.318 * ss, 0.008, 0.745 * hs), 0.009, 0.007),
            ((side * 0.368 * ss, -0.008, 0.645 * hs), 0.008, 0.006),
        ]
        build_tapered_strand(parts, f"VarsitySleeveLine_{sname}", sleeve_stripe_pts, 8, mats["accent"], arm_weights)

        # White Ribbed Varsity Wrist Cuff
        cuff_rings = [
            (side * 0.354 * ss, -0.016, 0.618 * hs, 0.046, 0.045, 0.0, tilt_y),
            (side * 0.365 * ss, -0.019, 0.596 * hs, 0.044, 0.043, 0.0, tilt_y),
            (side * 0.374 * ss, -0.021, 0.578 * hs, 0.038, 0.037, 0.0, tilt_y),
        ]
        build_loft_tube(parts, f"VarsityCuffWhite_{sname}", cuff_rings, 18, mats["accent"], arm_weights)

        # Seamless Wrist-to-Palm + 5 Complete Sculpted Fingers per Hand!
        hand_dir = Vector((side * 0.45, -0.11, -0.88)).normalized()
        u_down = hand_dir
        u_fwd = Vector((0.0, -1.0, 0.12)).normalized()

        wrist_p = Vector((side * 0.372 * ss, -0.020, 0.582 * hs))
        palm_c = wrist_p + u_down * (0.042 * hs)

        palm_rings = [
            (wrist_p.x, wrist_p.y, wrist_p.z, 0.032, 0.028, 0.0, tilt_y),
            (wrist_p.x + u_down.x * 0.018 * hs, wrist_p.y + u_down.y * 0.018 * hs, wrist_p.z + u_down.z * 0.018 * hs, 0.035, 0.029, 0.0, tilt_y),
            (palm_c.x, palm_c.y, palm_c.z, 0.038, 0.038, 0.0, tilt_y),
            (palm_c.x + u_down.x * 0.024 * hs, palm_c.y + u_down.y * 0.024 * hs, palm_c.z + u_down.z * 0.024 * hs, 0.034, 0.037, 0.0, tilt_y),
        ]
        build_loft_tube(parts, f"HandPalm_{sname}", palm_rings, 16, mats["skin"], lambda _co, sn=sname: {f"Hand{sn}": 1.0})

        thumb_base = palm_c - u_down * (0.010 * hs) + u_fwd * 0.020
        thumb_mid = thumb_base + u_down * (0.020 * hs) + u_fwd * 0.018 - Vector((side * 0.010, 0.0, 0.0))
        thumb_tip = thumb_mid + u_down * (0.018 * hs) + u_fwd * 0.012 - Vector((side * 0.006, 0.0, 0.0))
        thumb_pts = [
            (tuple(thumb_base), 0.014, 0.013),
            (tuple(thumb_mid), 0.012, 0.011),
            (tuple(thumb_tip), 0.009, 0.009),
        ]
        build_tapered_strand(parts, f"FingerThumb_{sname}", thumb_pts, 10, mats["skin"], f"Hand{sname}")

        finger_specs = [
            ("Index", -0.024, 0.044),
            ("Middle", -0.008, 0.049),
            ("Ring", 0.008, 0.045),
            ("Pinky", 0.023, 0.037),
        ]
        knuckle_center = palm_c + u_down * (0.022 * hs)
        for fname, y_spread, flen in finger_specs:
            f_base = knuckle_center + Vector((0.0, y_spread, 0.0))
            f_mid = f_base + u_down * (flen * 0.52 * hs) + Vector((-side * 0.003, 0.0, 0.0))
            f_tip = f_base + u_down * (flen * 1.00 * hs) + Vector((-side * 0.008, 0.0, 0.0))
            f_pts = [
                (tuple(f_base), 0.0105, 0.0105),
                (tuple(f_mid), 0.0095, 0.0095),
                (tuple(f_tip), 0.0075, 0.0075),
            ]
            build_tapered_strand(parts, f"Finger{fname}_{sname}", f_pts, 10, mats["skin"], f"Hand{sname}")

    # 5. Seamless Anatomical Blue Shorts (Pelvis outer contour matches upper thigh outer contour so ZERO hip step!)
    pelvis_rings = [
        (0, 0.003, 0.455 * hs, 0.160, 0.078),
        (0, 0.005, 0.505 * hs, 0.168, 0.102),
        (0, 0.006, 0.555 * hs, 0.164, 0.108),
        (0, 0.005, 0.605 * hs, 0.144 * ss, 0.100),
    ]
    build_loft_tube(parts, "BlueShortsPelvis", pelvis_rings, 28, mats["pants"], lambda _co: {"Hips": 1.0})

    # 6. Two Complete Symmetrical Legs, Socks & Purple-and-White Sneakers
    for side, sname in ((1, "L"), (-1, "R")):
        lx = side * 0.098

        def leg_weights(co, sn=sname):
            z = co.z / hs
            if z > 0.52:
                return {"Hips": 0.62, f"Thigh{sn}": 0.38}
            elif z > 0.35:
                return {f"Thigh{sn}": 1.0}
            elif z > 0.27:
                t = (0.35 - z) / 0.08
                return {f"Thigh{sn}": 1.0 - t, f"Shin{sn}": t}
            elif z > 0.11:
                return {f"Shin{sn}": 1.0}
            else:
                t = min(1.0, max(0.0, (0.11 - z) / 0.04))
                return {f"Shin{sn}": 1.0 - t, f"Foot{sn}": t}

        # Blue shorts legs with top ring tucked inside pelvis (0.072+0.074=0.146 < 0.164) and smoothly blending at z=0.47 (0.094+0.074=0.168)
        shorts_rings = [
            (side * 0.072, 0.004, 0.550 * hs, 0.072, 0.076),
            (side * 0.090, 0.002, 0.485 * hs, 0.076, 0.076),
            (lx, 0.000, 0.400 * hs, 0.072, 0.072),
            (lx, 0.000, 0.380 * hs, 0.075, 0.075),
        ]
        build_loft_tube(parts, f"BlueShortsLeg_{sname}", shorts_rings, 22, mats["pants"], leg_weights)

        # Continuous bare leg (thigh -> knee -> calf -> ankle)
        bare_leg_rings = [
            (lx, 0.000, 0.415 * hs, 0.058, 0.058),
            (lx, 0.002, 0.315 * hs, 0.056, 0.056),
            (lx, 0.006, 0.220 * hs, 0.053, 0.053),
            (lx, 0.008, 0.155 * hs, 0.045, 0.045),
        ]
        build_loft_tube(parts, f"BareLeg_{sname}", bare_leg_rings, 20, mats["skin"], leg_weights)

        # Clean athletic crew socks (white with purple top stripe)
        sock_rings = [
            (lx, 0.008, 0.172 * hs, 0.049, 0.049),
            (lx, 0.008, 0.130 * hs, 0.047, 0.047),
            (lx, 0.008, 0.085 * hs, 0.048, 0.048),
        ]
        build_loft_tube(parts, f"CrewSock_{sname}", sock_rings, 18, mats["sock"], leg_weights)

        sock_stripe_rings = [
            (lx, 0.008, 0.154 * hs, 0.050, 0.050),
            (lx, 0.008, 0.165 * hs, 0.050, 0.050),
        ]
        build_loft_tube(parts, f"SockPurpleStripe_{sname}", sock_stripe_rings, 18, mats["shoe"], leg_weights)

        # PURPLE AND WHITE SNEAKERS (Feet fully visible, grounded cleanly on z=0.0)
        # 1) Chunky White Rubber Midsole
        bm_sole = bmesh.new()
        bmesh.ops.create_cube(bm_sole, size=1.0)
        bmesh.ops.scale(bm_sole, vec=(0.130, 0.252, 0.038), verts=bm_sole.verts)
        bmesh.ops.bevel(bm_sole, geom=list(bm_sole.edges), offset=0.015, segments=3, affect='EDGES')
        bmesh.ops.translate(bm_sole, vec=(lx, -0.046, 0.019), verts=bm_sole.verts)
        _apply_uv_cylindrical(bm_sole, (lx, -0.046), 0.0, 0.04)
        _obj_from_bmesh(parts, f"SneakerWhiteSole_{sname}", bm_sole, mats["sole"], lambda _co, sn=sname: {f"Foot{sn}": 1.0})

        # 2) Purple Sneaker Upper Vamp & Ankle Collar
        add_prim(
            parts, f"SneakerPurpleUpper_{sname}",
            lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=14, radius=0.079, location=location),
            mats["shoe"], f"Foot{sname}", (lx, -0.044, 0.063), (0.82, 1.48, 0.66)
        )
        collar_sneaker_rings = [
            (lx, 0.004, 0.060, 0.056, 0.058),
            (lx, 0.004, 0.092, 0.055, 0.057),
            (lx, 0.004, 0.112, 0.052, 0.054),
        ]
        build_loft_tube(parts, f"SneakerPurpleCollar_{sname}", collar_sneaker_rings, 18, mats["shoe"], lambda _co, sn=sname: {f"Foot{sn}": 1.0})

        # 3) White Rubber Toe Cap, White Side Accent Stripe & 3 Crisp White Laces
        add_prim(
            parts, f"SneakerWhiteToe_{sname}",
            lambda location: bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=12, radius=0.055, location=location),
            mats["sole"], f"Foot{sname}", (lx, -0.115, 0.051), (0.98, 0.92, 0.68)
        )
        for s_side in (-1, 1):
            stripe_pts = [
                ((lx + s_side * 0.060, -0.082, 0.046), 0.007, 0.009),
                ((lx + s_side * 0.063, -0.042, 0.062), 0.008, 0.011),
                ((lx + s_side * 0.058, 0.002, 0.078), 0.007, 0.009),
            ]
            build_tapered_strand(parts, f"SneakerSideStripe_{sname}_{s_side}", stripe_pts, 8, mats["sole"], f"Foot{sname}")

        for li, (ly, lz) in enumerate(((-0.084, 0.092), (-0.066, 0.102), (-0.048, 0.110))):
            lace_pts = [
                ((lx - 0.032, ly, lz - 0.003), 0.006, 0.006),
                ((lx, ly - 0.004, lz + 0.003), 0.007, 0.007),
                ((lx + 0.032, ly, lz - 0.003), 0.006, 0.006),
            ]
            build_tapered_strand(parts, f"SneakerWhiteLace_{sname}_{li}", lace_pts, 8, mats["sole"], f"Foot{sname}")


# ---------------------------------------------------------------------------
# ANIMATION SUITE (Compatible with A-Pose Rest Armature & All Game Triggers)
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
    if anim_name in bpy.data.actions:
        bpy.data.actions.remove(bpy.data.actions[anim_name])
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
    for f, pitch in [(start_f, 0.0), (start_f + 3, 52.0), (start_f + 6, 0.0)]:
        key_bone(arm, "EyelidL", f, rot_deg=(pitch, 0, 0))
        key_bone(arm, "EyelidR", f, rot_deg=(pitch, 0, 0))


def build_all_animations(arm_obj):
    # NOTE: Luna's rest armature is a ~28 deg A-pose; UpperArmL rot_z > 0 relaxes INWARD, rot_z < 0 spreads OUTWARD!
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
            key_bone(arm, "UpperArmL", f, rot_deg=(arm_x, 0, 16))
            key_bone(arm, "UpperArmR", f, rot_deg=(arm_x, 0, -16))
            key_bone(arm, "LowerArmL", f, rot_deg=(-14, 0, 0))
            key_bone(arm, "LowerArmR", f, rot_deg=(-14, 0, 0))
        _key_blink(arm, 26)
        _key_blink(arm, 58)

    def anim_present(arm):
        for f, chest_y, head_x, head_y, l_up_x, l_up_z, l_lo_x, r_up_x, r_lo_x, jaw_s in [
            (1, -4, 0, 4, -22, 2, -26, -36, -66, 1.0),
            (15, -10, -4, 8, -44, -8, -34, -40, -72, 1.26),
            (30, -2, 2, 0, -32, -2, -28, -34, -64, 0.96),
            (45, 4, -3, -4, -42, -6, -36, -38, -70, 1.22),
            (60, -4, 0, 4, -22, 2, -26, -36, -66, 1.0),
        ]:
            key_bone(arm, "Hips", f, loc=(0, 0.008 if f in (15, 45) else 0.0, 0))
            key_bone(arm, "Chest", f, rot_deg=(-3, chest_y, 0))
            key_bone(arm, "Head", f, rot_deg=(head_x, head_y, -chest_y * 0.35))
            key_bone(arm, "UpperArmL", f, rot_deg=(l_up_x, 0, l_up_z))
            key_bone(arm, "LowerArmL", f, rot_deg=(l_lo_x, 0, 0))
            key_bone(arm, "UpperArmR", f, rot_deg=(r_up_x, 0, -2))
            key_bone(arm, "LowerArmR", f, rot_deg=(r_lo_x, 0, -10))
            key_bone(arm, "BrowL", f, loc=(0, 0.012 if jaw_s > 1.1 else 0.004, 0))
            key_bone(arm, "BrowR", f, loc=(0, 0.012 if jaw_s > 1.1 else 0.004, 0))
            key_bone(arm, "Jaw", f, scale=(1.06, 1.0, jaw_s))
        _key_blink(arm, 40)

    def anim_confident(arm):
        for f, z, head_y in [(1, 0.0, -4), (24, 0.012, 5), (48, 0.0, -4)]:
            key_bone(arm, "Hips", f, loc=(0, z, 0))
            key_bone(arm, "Chest", f, rot_deg=(-4, 4, 0))
            key_bone(arm, "Head", f, rot_deg=(-3, head_y, -3))
            key_bone(arm, "UpperArmR", f, rot_deg=(-18, 0, 2))
            key_bone(arm, "LowerArmR", f, rot_deg=(-64, 0, -20))
            key_bone(arm, "UpperArmL", f, rot_deg=(-32, 0, -2))
            key_bone(arm, "LowerArmL", f, rot_deg=(-40, 0, 0))
            key_bone(arm, "BrowL", f, loc=(0, 0.010, 0), rot_deg=(0, -6, 0))
            key_bone(arm, "BrowR", f, loc=(0, 0.005, 0), rot_deg=(0, 4, 0))
            key_bone(arm, "Jaw", f, scale=(1.10, 1.0, 1.10))
        _key_blink(arm, 30)

    def anim_celebrate(arm):
        for f, jump, arm_x, arm_y, arm_z, body_tilt, knee in [
            (1, 0.00, -14.0, -8.0, 14.0, 2.0, 8.0),
            (10, 0.12, -140.0, -32.0, 66.0, -6.0, 0.0),
            (22, 0.01, -118.0, -28.0, 52.0, 3.0, 10.0),
            (32, 0.14, -145.0, -35.0, 70.0, -5.0, 0.0),
            (44, 0.00, -12.0, -6.0, 14.0, 0.0, 0.0),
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
            key_bone(arm, "LowerArmL", f, rot_deg=(-10, 0, 0))
            key_bone(arm, "LowerArmR", f, rot_deg=(-10, 0, 0))
            key_bone(arm, "BrowL", f, loc=(0, 0.018, 0))
            key_bone(arm, "BrowR", f, loc=(0, 0.018, 0))
            key_bone(arm, "Jaw", f, scale=(1.15, 1.0, 1.38))

    def anim_excited(arm):
        for f, y, l_x, l_y, l_z, r_x, r_y, r_z in [
            (1, 0.0, -16, -10, 14, -16, -10, 14),
            (9, 0.09, -110, -40, 44, -74, -36, 24),
            (18, 0.01, -74, -36, 24, -110, -40, 44),
            (27, 0.10, -116, -40, 48, -116, -40, 48),
            (36, 0.0, -14, -8, 14, -14, -8, 14),
        ]:
            key_bone(arm, "Hips", f, loc=(0, y, 0))
            key_bone(arm, "Chest", f, rot_deg=(-5, 6 if f == 9 else (-6 if f == 18 else 0), 0))
            key_bone(arm, "Head", f, rot_deg=(-6, 0, 0))
            key_bone(arm, "UpperArmL", f, rot_deg=(l_x, l_y, l_z))
            key_bone(arm, "UpperArmR", f, rot_deg=(r_x, -r_y, -r_z))
            key_bone(arm, "LowerArmL", f, rot_deg=(-35, 0, 0))
            key_bone(arm, "LowerArmR", f, rot_deg=(-35, 0, 0))
            key_bone(arm, "BrowL", f, loc=(0, 0.020, 0))
            key_bone(arm, "BrowR", f, loc=(0, 0.020, 0))
            key_bone(arm, "Jaw", f, scale=(1.15, 1.0, 1.38))

    def anim_thinking(arm):
        for f, tilt, yaw in [(1, 0, 0), (16, 8, 8), (42, 10, 12), (60, 0, 0)]:
            key_bone(arm, "Head", f, rot_deg=(-4, yaw, tilt))
            key_bone(arm, "UpperArmR", f, rot_deg=(-52, 0, 4))
            key_bone(arm, "LowerArmR", f, rot_deg=(-76, 12, -16))
            key_bone(arm, "UpperArmL", f, rot_deg=(-14, 0, 14))
            key_bone(arm, "LowerArmL", f, rot_deg=(-28, 0, 0))
            key_bone(arm, "BrowL", f, loc=(0, 0.014, 0), rot_deg=(0, -8, 0))
            key_bone(arm, "BrowR", f, loc=(0, -0.006, 0), rot_deg=(0, 10, 0))
            key_bone(arm, "Jaw", f, scale=(0.86, 1.0, 0.78))
        _key_blink(arm, 28)

    def anim_sad(arm):
        for f, slump, head_x, head_z in [(1, 0, 0, 0), (15, 9, 10, -6), (34, 10, 12, 6), (52, 8, 9, 0)]:
            key_bone(arm, "Hips", f, loc=(0, 0.0, 0))
            key_bone(arm, "Spine", f, rot_deg=(slump, 0, 0))
            key_bone(arm, "Chest", f, rot_deg=(slump * 0.4, 0, 0))
            key_bone(arm, "Head", f, rot_deg=(head_x, 0, head_z))
            key_bone(arm, "UpperArmL", f, rot_deg=(6, 0, 16))
            key_bone(arm, "UpperArmR", f, rot_deg=(6, 0, -16))
            key_bone(arm, "LowerArmL", f, rot_deg=(-16, 0, 0))
            key_bone(arm, "LowerArmR", f, rot_deg=(-16, 0, 0))
            key_bone(arm, "BrowL", f, loc=(0, -0.012, 0), rot_deg=(0, 14, 0))
            key_bone(arm, "BrowR", f, loc=(0, -0.012, 0), rot_deg=(0, -14, 0))
            key_bone(arm, "EyelidL", f, rot_deg=(14, 0, 0))
            key_bone(arm, "EyelidR", f, rot_deg=(14, 0, 0))
            key_bone(arm, "Jaw", f, scale=(0.82, 1.0, 0.68))

    def anim_surprise(arm):
        for f, jump, arm_x, arm_y, arm_z, jaw_s in [
            (1, 0.00, -10.0, -6.0, 14.0, 1.0),
            (8, 0.035, -75.0, -45.0, 26.0, 1.65),
            (22, 0.015, -68.0, -42.0, 22.0, 1.45),
            (36, 0.00, -10.0, -6.0, 14.0, 1.0),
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

    def anim_confused(arm):
        for f, tilt_z, rot_y in [(1, 0, 0), (14, 12, 10), (36, 15, 14), (56, 8, 8)]:
            key_bone(arm, "Head", f, rot_deg=(-4, rot_y, tilt_z))
            key_bone(arm, "UpperArmR", f, rot_deg=(-54, 24, -18))
            key_bone(arm, "LowerArmR", f, rot_deg=(-72, 10, -12))
            key_bone(arm, "UpperArmL", f, rot_deg=(-28, -32, 10))
            key_bone(arm, "LowerArmL", f, rot_deg=(-42, 0, 0))
            key_bone(arm, "BrowL", f, loc=(0, 0.018, 0), rot_deg=(0, -10, 0))
            key_bone(arm, "BrowR", f, loc=(0, -0.012, 0), rot_deg=(0, 14, 0))
            key_bone(arm, "Jaw", f, scale=(0.86, 1.0, 0.74))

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
            key_bone(arm, "UpperArmL", f, rot_deg=(-40, -35, 10))
            key_bone(arm, "LowerArmL", f, rot_deg=(-45, 0, 0))
            key_bone(arm, "UpperArmR", f, rot_deg=(-40, 35, -10))
            key_bone(arm, "LowerArmR", f, rot_deg=(-45, 0, 0))
            key_bone(arm, "EyelidL", f, rot_deg=(18, 0, 0))
            key_bone(arm, "EyelidR", f, rot_deg=(18, 0, 0))
            key_bone(arm, "Jaw", f, scale=(0.80, 1.0, 0.62))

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
            key_bone(arm, "UpperArmL", f, rot_deg=(l_x, -35, 70))
            key_bone(arm, "UpperArmR", f, rot_deg=(r_x, 35, -70))
            key_bone(arm, "LowerArmL", f, rot_deg=(-10, 0, 0))
            key_bone(arm, "LowerArmR", f, rot_deg=(-10, 0, 0))
            key_bone(arm, "BrowL", f, loc=(0, 0.018, 0))
            key_bone(arm, "BrowR", f, loc=(0, 0.018, 0))
            key_bone(arm, "Jaw", f, scale=(1.18, 1.0, 1.40))
        _key_blink(arm, 32)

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
            key_bone(arm, "UpperArmL", f, rot_deg=(r_leg * 0.85, 0, 14))
            key_bone(arm, "UpperArmR", f, rot_deg=(l_leg * 0.85, 0, -14))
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


# ---------------------------------------------------------------------------
# MAIN BUILD & VALIDATION PIPELINE
# ---------------------------------------------------------------------------
def build_super_quiz_female_character(cid="char_luna"):
    reset_scene()
    hs = 0.96
    ss = 0.92

    arm_obj = build_female_armature(hs=hs, ss=ss)

    # Packed PBR textures
    skin_col = (0.93, 0.70, 0.55, 1.0)
    blush_col = (0.98, 0.46, 0.48)
    purple_varsity = (0.48, 0.18, 0.78, 1.0)
    white_clean = (0.98, 0.98, 1.00, 1.0)
    blue_shorts = (0.17, 0.45, 0.82, 1.0)
    brown_hair_dark = (0.26, 0.13, 0.06, 1.0)
    brown_hair_hi = (0.52, 0.30, 0.15, 1.0)

    tex_skin = make_face_skin_texture(f"{cid}_SkinTex", skin_col, blush_col)
    tex_iris = make_iris_texture(f"{cid}_IrisTex", (0.42, 0.22, 0.08), (0.12, 0.05, 0.02))
    tex_torso = make_varsity_jacket_texture(f"{cid}_TorsoTex", purple_varsity)
    tex_pants = make_denim_shorts_texture(f"{cid}_PantsTex", blue_shorts)
    tex_hair = make_hair_texture(f"{cid}_HairTex", brown_hair_dark, brown_hair_hi)

    lid_col = (skin_col[0] * 0.88, skin_col[1] * 0.80, skin_col[2] * 0.78, 1.0)
    mats = {
        "skin": make_textured_material(f"{cid}_Skin", tex_skin, roughness=0.60, coat_weight=0.0, specular=0.28),
        "lid": make_pbr_material(f"{cid}_Eyelid", base_color=lid_col, roughness=0.60, specular=0.25),
        "lash": make_pbr_material(f"{cid}_Lash", base_color=(0.05, 0.03, 0.03, 1.0), roughness=0.32),
        "sclera": make_pbr_material(f"{cid}_Sclera", base_color=(0.99, 0.99, 1.0, 1.0), roughness=0.08, coat_weight=0.95),
        "iris": make_textured_material(f"{cid}_Iris", tex_iris, roughness=0.06, coat_weight=1.0, specular=0.88),
        "hair": make_textured_material(f"{cid}_Hair", tex_hair, roughness=0.46, coat_weight=0.18, specular=0.48),
        "lip": make_pbr_material(f"{cid}_Lip", base_color=(0.84, 0.36, 0.42, 1.0), roughness=0.44, coat_weight=0.14),
        "teeth": make_pbr_material(f"{cid}_Teeth", base_color=(0.99, 0.99, 1.0, 1.0), roughness=0.15, coat_weight=0.65),
        "mouth_in": make_pbr_material(f"{cid}_MouthIn", base_color=(0.24, 0.05, 0.07, 1.0), roughness=0.75),
        "tongue": make_pbr_material(f"{cid}_Tongue", base_color=(0.88, 0.34, 0.38, 1.0), roughness=0.35, coat_weight=0.20),
        "torso": make_textured_material(f"{cid}_Torso", tex_torso, roughness=0.54, coat_weight=0.08),
        "shirt": make_pbr_material(f"{cid}_Shirt", base_color=white_clean, roughness=0.50, coat_weight=0.06),
        "accent": make_pbr_material(f"{cid}_Accent", base_color=white_clean, roughness=0.36, coat_weight=0.22),
        "pants": make_textured_material(f"{cid}_Pants", tex_pants, roughness=0.62, coat_weight=0.04),
        "shoe": make_pbr_material(f"{cid}_Shoe", base_color=purple_varsity, roughness=0.30, coat_weight=0.38),
        "sole": make_pbr_material(f"{cid}_Sole", base_color=white_clean, roughness=0.34),
        "sock": make_pbr_material(f"{cid}_Sock", base_color=white_clean, roughness=0.65),
    }

    parts = []
    build_female_head_and_hair(parts, mats, hs=hs)
    build_female_body_and_outfit(parts, mats, hs=hs, ss=ss)

    # Join into a single unified character mesh
    bpy.ops.object.select_all(action='DESELECT')
    for p in parts:
        p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    body_mesh = bpy.context.active_object
    body_mesh.name = f"{cid}_Mesh"

    # Ensure single active UVMap and clean normals
    for uv in list(body_mesh.data.uv_layers):
        if uv.name != "UVMap":
            body_mesh.data.uv_layers.remove(uv)
    if "UVMap" in body_mesh.data.uv_layers:
        body_mesh.data.uv_layers.active = body_mesh.data.uv_layers["UVMap"]

    # Apply transforms so location=(0,0,0), rotation=(0,0,0), scale=(1,1,1)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

    # Verify mesh integrity (0 non-manifold edges, 0 loose verts, symmetrical bounds)
    bm_check = bmesh.new()
    bm_check.from_mesh(body_mesh.data)
    non_manifold_edges = [e for e in bm_check.edges if not e.is_manifold]
    loose_verts = [v for v in bm_check.verts if len(v.link_edges) == 0]
    xs = [v.co.x for v in bm_check.verts]
    ys = [v.co.y for v in bm_check.verts]
    zs = [v.co.z for v in bm_check.verts]
    bm_check.free()

    print(
        f"[TOPOLOGY CHECK] {cid}: verts={len(body_mesh.data.vertices)}, "
        f"polys={len(body_mesh.data.polygons)}, non_manifold_edges={len(non_manifold_edges)}, "
        f"loose_verts={len(loose_verts)}, "
        f"X=[{min(xs):.3f}, {max(xs):.3f}], Y=[{min(ys):.3f}, {max(ys):.3f}], Z=[{min(zs):.3f}, {max(zs):.3f}]"
    )
    assert len(non_manifold_edges) == 0, f"Found {len(non_manifold_edges)} non-manifold edges!"
    assert len(loose_verts) == 0, f"Found {len(loose_verts)} loose vertices!"

    body_mesh.parent = arm_obj
    mod = body_mesh.modifiers.new(name="Armature", type='ARMATURE')
    mod.object = arm_obj
    mod.use_vertex_groups = True

    build_all_animations(arm_obj)

    # Export to project & standard output locations
    save_blend(os.path.join(BLEND_OUT, f"{cid}.blend"))
    export_glb(os.path.join(MODELS_OUT, f"{cid}.glb"))
    export_glb(os.path.join(MODELS_OUT, "super_quiz_female_character.glb"))
    export_glb(os.path.join(PROJECT_ROOT, "super_quiz_female_character.glb"))


if __name__ == "__main__":
    build_super_quiz_female_character("char_luna")
    print("DONE build_super_quiz_female_character")
