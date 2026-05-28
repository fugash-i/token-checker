#!/usr/bin/env python3
"""Generate Resources/AppIcon.icns from scratch using only stdlib."""
import os, struct, zlib, subprocess, shutil, tempfile

SIZES = [16, 32, 64, 128, 256, 512, 1024]

def make_png(size: int) -> bytes:
    """Create a minimal PNG: dark background with white 'TC' text (drawn pixel-by-pixel)."""
    # Draw using simple rasterization — no Pillow dependency.
    # Background: #1a1a2e (dark navy), text color: white
    BG = (26, 26, 46, 255)
    FG = (255, 255, 255, 255)

    # 5x7 pixel font for letters T and C (scaled up)
    GLYPHS = {
        'T': [
            "11111",
            "00100",
            "00100",
            "00100",
            "00100",
            "00100",
            "00100",
        ],
        'C': [
            "01110",
            "10001",
            "10000",
            "10000",
            "10000",
            "10001",
            "01110",
        ],
    }

    pixels = [[BG] * size for _ in range(size)]

    scale = max(1, size // 32)
    glyph_w, glyph_h = 5, 7
    gap = scale
    total_w = 2 * glyph_w * scale + gap
    total_h = glyph_h * scale
    ox = (size - total_w) // 2
    oy = (size - total_h) // 2

    for ci, ch in enumerate("TC"):
        glyph = GLYPHS[ch]
        for row_i, row in enumerate(glyph):
            for col_i, bit in enumerate(row):
                if bit == '1':
                    for sr in range(scale):
                        for sc in range(scale):
                            px = ox + ci * (glyph_w * scale + gap) + col_i * scale + sc
                            py = oy + row_i * scale + sr
                            if 0 <= px < size and 0 <= py < size:
                                pixels[py][px] = FG

    def pack_row(row):
        out = b'\x00'
        for r, g, b, a in row:
            out += bytes([r, g, b, a])
        return out

    raw = b''.join(pack_row(row) for row in pixels)
    compressed = zlib.compress(raw)

    def chunk(name: bytes, data: bytes) -> bytes:
        c = name + data
        return struct.pack('>I', len(data)) + c + struct.pack('>I', zlib.crc32(c) & 0xffffffff)

    ihdr_data = struct.pack('>IIBBBBB', size, size, 8, 2, 0, 0, 0)
    # color type 6 = RGBA
    ihdr_data = struct.pack('>II', size, size) + bytes([8, 6, 0, 0, 0])

    png = b'\x89PNG\r\n\x1a\n'
    png += chunk(b'IHDR', ihdr_data)
    png += chunk(b'IDAT', compressed)
    png += chunk(b'IEND', b'')
    return png


def main():
    script_dir = os.path.dirname(os.path.abspath(__file__))
    resources_dir = os.path.join(script_dir, '..', 'Resources')
    icns_path = os.path.join(resources_dir, 'AppIcon.icns')

    with tempfile.TemporaryDirectory() as tmp:
        iconset = os.path.join(tmp, 'AppIcon.iconset')
        os.makedirs(iconset)

        mapping = [
            (16,   'icon_16x16.png'),
            (32,   'icon_16x16@2x.png'),
            (32,   'icon_32x32.png'),
            (64,   'icon_32x32@2x.png'),
            (128,  'icon_128x128.png'),
            (256,  'icon_128x128@2x.png'),
            (256,  'icon_256x256.png'),
            (512,  'icon_256x256@2x.png'),
            (512,  'icon_512x512.png'),
            (1024, 'icon_512x512@2x.png'),
        ]

        for px, fname in mapping:
            png_data = make_png(px)
            with open(os.path.join(iconset, fname), 'wb') as f:
                f.write(png_data)

        subprocess.run(
            ['iconutil', '-c', 'icns', iconset, '-o', icns_path],
            check=True
        )

    print(f"Generated {icns_path}")


if __name__ == '__main__':
    main()
