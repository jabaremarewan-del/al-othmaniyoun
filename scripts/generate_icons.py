#!/usr/bin/env python3
"""Generate crisp Android launcher icons and monochrome notification icon for Al-Othmaniyoun."""
import math
import os
import struct
import zlib

RES_DIR = os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
    "android",
    "app",
    "src",
    "main",
    "res",
)


def write_png(path: str, width: int, height: int, rgba_bytes: bytes) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)

    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)
        raw.extend(rgba_bytes[y * stride : (y + 1) * stride])

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def clamp(v: float) -> int:
    return max(0, min(255, int(round(v))))


def blend(dst, src):
    sa = src[3] / 255.0
    da = dst[3] / 255.0
    out_a = sa + da * (1.0 - sa)
    if out_a <= 0:
        return (0, 0, 0, 0)
    r = (src[0] * sa + dst[0] * da * (1.0 - sa)) / out_a
    g = (src[1] * sa + dst[1] * da * (1.0 - sa)) / out_a
    b = (src[2] * sa + dst[2] * da * (1.0 - sa)) / out_a
    return (clamp(r), clamp(g), clamp(b), clamp(out_a * 255))


def render_launcher_icon(size: int) -> bytes:
    buf = bytearray(size * size * 4)
    half = size / 2.0
    pad = size * 0.04
    radius = size * 0.24

    for y in range(size):
        for x in range(size):
            px = x + 0.5
            py = y + 0.5
            # Rounded square SDF
            qx = abs(px - half) - (half - pad - radius)
            qy = abs(py - half) - (half - pad - radius)
            dist = math.hypot(max(qx, 0), max(qy, 0)) + min(max(qx, qy), 0) - radius
            alpha = clamp((0.7 - dist) * 255)
            if alpha <= 0:
                continue

            # Rich emerald diagonal gradient
            t = ((px / size) * 0.4 + (py / size) * 0.6)
            r = 8 + t * 8
            g = 92 - t * 28
            b = 69 - t * 20
            # Subtle radial sheen
            dcenter = math.hypot(px - size * 0.35, py - size * 0.28) / (size * 0.7)
            sheen = max(0.0, 1.0 - dcenter) * 26
            col = (clamp(r + sheen * 0.3), clamp(g + sheen), clamp(b + sheen * 0.5), alpha)

            # Gold border ring inside rounded square
            border_d = abs(dist + size * 0.055)
            if border_d < size * 0.016:
                ba = clamp((1.0 - border_d / (size * 0.016)) * 210)
                col = blend(col, (212, 175, 55, ba))

            # Cream/Gold speech bubble circle
            bx = px - size * 0.50
            by = py - size * 0.47
            br = size * 0.29
            bd = math.hypot(bx, by) - br
            # Small speech tail bottom-right
            tail_d = 999.0
            tx = px - size * 0.68
            ty = py - size * 0.68
            if abs(tx - ty * 0.25) < size * 0.095 and ty > -size * 0.14 and ty < size * 0.11:
                tail_d = max(abs(tx - ty * 0.9) - size * 0.045 * (1.0 - (ty + size * 0.12) / (size * 0.28)), ty - size * 0.085)

            bubble_d = min(bd, tail_d)
            if bubble_d < 1.0:
                ba = clamp((0.8 - bubble_d) * 255)
                col = blend(col, (249, 244, 232, ba))

                # Inside bubble: gold crescent moon
                cx = px - size * 0.48
                cy = py - size * 0.47
                outer = math.hypot(cx, cy) - size * 0.165
                inner = math.hypot(cx - size * 0.058, cy + size * 0.025) - size * 0.132
                cres_d = max(outer, -inner)
                if cres_d < 1.0:
                    ca = clamp((0.8 - cres_d) * 255)
                    col = blend(col, (186, 140, 28, ca))

                # Small 5-point-like emerald/gold diamond star
                sx = px - size * 0.585
                sy = py - size * 0.43
                sd = (abs(sx) + abs(sy)) - size * 0.048
                if sd < 1.0:
                    sa = clamp((0.8 - sd) * 255)
                    col = blend(col, (11, 78, 58, sa))

            idx = (y * size + x) * 4
            buf[idx : idx + 4] = bytes(col)
    return bytes(buf)


def render_notification_icon(size: int) -> bytes:
    """Monochrome white silhouette icon for Android status bar notifications."""
    buf = bytearray(size * size * 4)
    for y in range(size):
        for x in range(size):
            px = x + 0.5
            py = y + 0.5
            cx = px - size * 0.46
            cy = py - size * 0.50
            outer = math.hypot(cx, cy) - size * 0.36
            inner = math.hypot(cx - size * 0.13, cy + size * 0.03) - size * 0.29
            cres_d = max(outer, -inner)

            sx = px - size * 0.67
            sy = py - size * 0.45
            star_d = (abs(sx) + abs(sy)) - size * 0.11

            d = min(cres_d, star_d)
            if d < 1.0:
                a = clamp((0.7 - d) * 255)
                idx = (y * size + x) * 4
                buf[idx : idx + 4] = bytes((255, 255, 255, a))
    return bytes(buf)


def main() -> None:
    densities = {
        "mipmap-mdpi": 48,
        "mipmap-hdpi": 72,
        "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144,
        "mipmap-xxxhdpi": 192,
    }
    for folder, size in densities.items():
        out = os.path.join(RES_DIR, folder, "ic_launcher.png")
        write_png(out, size, size, render_launcher_icon(size))
        print(f"Generated {folder}/ic_launcher.png ({size}x{size})")

    notif_densities = {
        "drawable-mdpi": 24,
        "drawable-hdpi": 36,
        "drawable-xhdpi": 48,
        "drawable-xxhdpi": 72,
        "drawable-xxxhdpi": 96,
    }
    for folder, size in notif_densities.items():
        out = os.path.join(RES_DIR, folder, "ic_stat_ottoman.png")
        write_png(out, size, size, render_notification_icon(size))
        print(f"Generated {folder}/ic_stat_ottoman.png ({size}x{size})")


if __name__ == "__main__":
    main()
