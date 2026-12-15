#!/usr/bin/env python3
"""Generate the 1024x1024 AppIcon PNG using only the Python standard library.

The binary icon is not committed to the repository; CI runs this script
before building so Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png
exists at build time. Design: black background, dark capsule strip,
cyan dot, white seven-segment style time digits, smaller yellow seconds.
"""
import os
import struct
import zlib

SIZE = 1024
BLACK = (0, 0, 0)
STRIP = (18, 24, 32)
STRIP_EDGE = (64, 80, 96)
CYAN = (0, 209, 255)
WHITE = (245, 248, 255)
YELLOW = (255, 204, 0)

pixels = bytearray(SIZE * SIZE * 3)


def set_px(x, y, color):
    if 0 <= x < SIZE and 0 <= y < SIZE:
        i = (y * SIZE + x) * 3
        pixels[i:i + 3] = bytes(color)


def fill_rect(x0, y0, x1, y1, color):
    for y in range(max(0, y0), min(SIZE, y1)):
        row = y * SIZE * 3
        for x in range(max(0, x0), min(SIZE, x1)):
            i = row + x * 3
            pixels[i:i + 3] = bytes(color)


def fill_circle(cx, cy, r, color):
    for y in range(cy - r, cy + r + 1):
        for x in range(cx - r, cx + r + 1):
            if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                set_px(x, y, color)


def rounded_rect(x0, y0, x1, y1, r, color):
    fill_rect(x0 + r, y0, x1 - r, y1, color)
    fill_rect(x0, y0 + r, x1, y1 - r, color)
    for cx, cy in ((x0 + r, y0 + r), (x1 - r - 1, y0 + r),
                   (x0 + r, y1 - r - 1), (x1 - r - 1, y1 - r - 1)):
        fill_circle(cx, cy, r, color)


# Seven-segment digit segments: a b c d e f g
SEGMENTS = {
    "0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc",
    "5": "afgcd", "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abfgcd",
}


def draw_digit(ch, x, y, w, h, t, color):
    seg = SEGMENTS[ch]
    mid = y + h // 2
    rects = {
        "a": (x, y, x + w, y + t),
        "b": (x + w - t, y, x + w, mid),
        "c": (x + w - t, mid, x + w, y + h),
        "d": (x, y + h - t, x + w, y + h),
        "e": (x, mid, x + t, y + h),
        "f": (x, y, x + t, mid),
        "g": (x, mid - t // 2, x + w, mid + t // 2),
    }
    for name in seg:
        fill_rect(*rects[name], color)


def draw_colon(x, y, h, t, color):
    fill_circle(x, y + h // 3, t // 2 + 4, color)
    fill_circle(x, y + 2 * h // 3, t // 2 + 4, color)


def main():
    # Background
    fill_rect(0, 0, SIZE, SIZE, BLACK)
    # Capsule strip centered vertically (10:1-ish strip, taller for icon legibility)
    rounded_rect(52, 372, 972, 652, 140, STRIP_EDGE)
    rounded_rect(64, 384, 960, 640, 128, STRIP)
    # Cyan dot
    fill_circle(150, 512, 34, CYAN)
    # White HH:MM digits "08:02"
    x, y, w, h, t, gap = 225, 432, 92, 160, 22, 26
    for ch in "08":
        draw_digit(ch, x, y, w, h, t, WHITE)
        x += w + gap
    draw_colon(x + 8, y, h, t, WHITE)
    x += 52
    for ch in "02":
        draw_digit(ch, x, y, w, h, t, WHITE)
        x += w + gap
    # Smaller yellow seconds ":19"
    x += 2
    sy, sw, sh, st = 492, 52, 100, 14
    draw_colon(x + 4, sy, sh, st, YELLOW)
    x += 34
    for ch in "19":
        draw_digit(ch, x, sy, sw, sh, st, YELLOW)
        x += sw + 16

    # Encode PNG (RGB, filter 0 per scanline)
    raw = bytearray()
    stride = SIZE * 3
    for row in range(SIZE):
        raw.append(0)
        raw.extend(pixels[row * stride:(row + 1) * stride])

    def chunk(tag, data):
        c = struct.pack(">I", len(data)) + tag + data
        return c + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
    png += chunk(b"IEND", b"")

    out = os.path.join(
        os.path.dirname(os.path.abspath(__file__)), "..",
        "FloatingClock", "Assets.xcassets", "AppIcon.appiconset",
        "AppIcon-1024.png",
    )
    out = os.path.normpath(out)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, "wb") as f:
        f.write(png)
    print(f"Wrote {out} ({len(png)} bytes)")


if __name__ == "__main__":
    main()
