# -*- coding: utf-8 -*-
"""Gera um ícone PNG 512x512 nítido para o aplicativo SUPER QUIZ sem dependências externas."""
import math
import os
import struct
import zlib

SIZE = 512

def make_png(path, width, height, rgba_bytes):
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)
        raw.extend(rgba_bytes[y * stride : (y + 1) * stride])

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    idat = zlib.compress(bytes(raw), 9)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", idat) + chunk(b"IEND", b"")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(png)
    print(f"[ICON] {path} ({len(png)} bytes)")

def main():
    buf = bytearray(SIZE * SIZE * 4)
    cx = cy = SIZE / 2.0
    for y in range(SIZE):
        for x in range(SIZE):
            nx = (x - cx) / (SIZE * 0.5)
            ny = (y - cy) / (SIZE * 0.5)
            r = math.hypot(nx, ny)
            # Rounded square mask
            ax = max(abs(nx) - 0.72, 0.0)
            ay = max(abs(ny) - 0.72, 0.0)
            corner_d = math.hypot(ax, ay)
            alpha = 255 if corner_d <= 0.25 else 0

            # Deep royal blue to purple radial gradient
            t = min(1.0, r * 0.85)
            cr = int(12 + 45 * (1.0 - t) + 55 * max(0.0, ny))
            cg = int(28 + 55 * (1.0 - t))
            cb = int(120 + 115 * (1.0 - t))

            # Glowing cyan border ring
            if 0.20 < corner_d <= 0.25:
                cr, cg, cb = 46, 178, 255

            # Golden crown + 'Q' stylized circle emblem in center
            if 0.42 < r < 0.56:
                cr, cg, cb = 255, 186, 18
            elif r <= 0.42 and (0.28 < r < 0.42 or (nx > 0.08 and ny > 0.08 and abs(nx - ny) < 0.12)):
                if r <= 0.42 and r >= 0.26:
                    cr, cg, cb = 255, 224, 90

            # Q tail
            if 0.12 < nx < 0.58 and 0.12 < ny < 0.58 and abs(nx - ny) < 0.09:
                cr, cg, cb = 255, 196, 28

            # Crown silhouette at top
            if -0.68 < ny < -0.44 and abs(nx) < 0.34:
                peak_l = -0.52 - 0.16 * max(0.0, 1.0 - abs(nx + 0.22) * 7.0)
                peak_c = -0.50 - 0.20 * max(0.0, 1.0 - abs(nx) * 7.0)
                peak_r = -0.52 - 0.16 * max(0.0, 1.0 - abs(nx - 0.22) * 7.0)
                top_y = min(peak_l, peak_c, peak_r)
                if ny > top_y:
                    cr, cg, cb = 255, 204, 30

            idx = (y * SIZE + x) * 4
            buf[idx] = max(0, min(255, cr))
            buf[idx + 1] = max(0, min(255, cg))
            buf[idx + 2] = max(0, min(255, cb))
            buf[idx + 3] = alpha

    root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    make_png(os.path.join(root, "godot_project", "assets", "textures", "app_icon.png"), SIZE, SIZE, buf)

if __name__ == "__main__":
    main()
