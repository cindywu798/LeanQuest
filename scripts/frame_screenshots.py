#!/usr/bin/env python3
"""
Reusable App Store marketing screenshot framer.
Wraps genuine iOS/iPadOS Simulator screenshots inside sleek device bezels
with themed vibrant backdrops, pill badges, and high-contrast headlines,
outputting exact Apple App Store Connect RGB PNG dimensions (zero alpha).
"""
import argparse
import json
import math
import os
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont

# Official Apple App Store Connect portrait dimensions (width, height)
PRESETS = {
    "iphone_67": (1290, 2796),      # APP_IPHONE_67 (iPhone 6.7" / 6.9" compatible)
    "iphone_69": (1320, 2868),      # 6.9" iPhone Pro Max native
    "ipad_13":   (2048, 2732),      # APP_IPAD_PRO_3GEN_129 (iPad 13" / 12.9")
}

BOLD_FONT_CANDIDATES = [
    "/System/Library/Fonts/SFNSRounded.ttf",
    "/System/Library/Fonts/Supplemental/Arial Rounded Bold.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
    "/usr/share/fonts/truetype/freefont/FreeSansBold.ttf",
]

REGULAR_FONT_CANDIDATES = [
    "/System/Library/Fonts/SFNSRounded.ttf",
    "/System/Library/Fonts/Supplemental/Arial.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
    "/usr/share/fonts/truetype/freefont/FreeSans.ttf",
]


def load_font(size: int, bold: bool = True) -> ImageFont.FreeTypeFont:
    candidates = BOLD_FONT_CANDIDATES if bold else REGULAR_FONT_CANDIDATES
    for path in candidates:
        if os.path.exists(path):
            try:
                return ImageFont.truetype(path, size=size)
            except Exception:
                pass
    return ImageFont.load_default()


def hex_to_rgb(hex_str: str) -> tuple[int, int, int]:
    s = hex_str.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16))


def make_vertical_gradient(w: int, h: int, top_hex: str, bot_hex: str) -> Image.Image:
    c1 = hex_to_rgb(top_hex)
    c2 = hex_to_rgb(bot_hex)
    grad = Image.new("RGB", (1, h))
    px = grad.load()
    for y in range(h):
        t = y / max(1, h - 1)
        r = int(c1[0] + (c2[0] - c1[0]) * t)
        g = int(c1[1] + (c2[1] - c1[1]) * t)
        b = int(c1[2] + (c2[2] - c1[2]) * t)
        px[0, y] = (r, g, b)
    return grad.resize((w, h), Image.Resampling.BILINEAR)


def rounded_mask(size: tuple[int, int], radius: int) -> Image.Image:
    w, h = size
    # Oversample 2x for silky smooth antialiasing
    m = Image.new("L", (w * 2, h * 2), 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle([0, 0, w * 2 - 1, h * 2 - 1], radius=radius * 2, fill=255)
    return m.resize((w, h), Image.Resampling.LANCZOS)


def draw_centered_text(
    draw: ImageDraw.ImageDraw,
    text: str,
    y: int,
    canvas_w: int,
    font: ImageFont.FreeTypeFont,
    fill: tuple[int, int, int, int],
    shadow: bool = True,
) -> int:
    bbox = draw.textbbox((0, 0), text, font=font)
    tw = bbox[2] - bbox[0]
    th = bbox[3] - bbox[1]
    x = (canvas_w - tw) // 2 - bbox[0]
    if shadow:
        draw.text((x, y + 4), text, font=font, fill=(15, 23, 42, 65))
    draw.text((x, y), text, font=font, fill=fill)
    return th


def frame_one(raw_path: Path, out_path: Path, target_size: tuple[int, int], meta: dict, is_ipad: bool):
    W, H = target_size
    bg = make_vertical_gradient(W, H, meta["bg_top"], meta["bg_bottom"]).convert("RGBA")

    # Subtle ambient glowing orbs in background
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    accent = hex_to_rgb(meta.get("accent", "#FFFFFF"))
    gd.ellipse([int(-W * 0.18), int(-H * 0.06), int(W * 0.55), int(H * 0.28)], fill=(*accent, 42))
    gd.ellipse([int(W * 0.58), int(H * 0.08), int(W * 1.18), int(H * 0.40)], fill=(255, 255, 255, 34))
    gd.ellipse([int(-W * 0.10), int(H * 0.65), int(W * 0.45), int(H * 1.05)], fill=(255, 255, 255, 24))
    glow = glow.filter(ImageFilter.GaussianBlur(radius=int(W * 0.06)))
    bg = Image.alpha_composite(bg, glow)

    # Render header badge, headline, and subtitle on an RGBA overlay for true alpha blending
    header_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(header_layer)

    # Typography sizing scaled to iPhone vs iPad aspect ratio
    if is_ipad:
        badge_font = load_font(36, bold=True)
        title_font = load_font(84, bold=True)
        sub_font = load_font(42, bold=False)
        top_y = 84
        line_gap = 20
        sub_gap = 32
        bezel_pad = 26
        screen_radius = 44
        bezel_radius = 64
        device_w_ratio = 0.78
        header_bottom_pad = 54
    else:
        badge_font = load_font(32, bold=True)
        title_font = load_font(82, bold=True)
        sub_font = load_font(39, bold=False)
        top_y = 104
        line_gap = 20
        sub_gap = 34
        bezel_pad = 24
        screen_radius = 86
        bezel_radius = 108
        device_w_ratio = 0.80
        header_bottom_pad = 62

    # Top glass pill badge
    badge_text = meta["badge"].upper()
    bb = draw.textbbox((0, 0), badge_text, font=badge_font)
    bw = bb[2] - bb[0]
    bh = bb[3] - bb[1]
    px_pad = 36
    py_pad = 16
    pill_w = bw + px_pad * 2
    pill_h = bh + py_pad * 2
    pill_x = (W - pill_w) // 2
    draw.rounded_rectangle(
        [pill_x, top_y, pill_x + pill_w, top_y + pill_h],
        radius=pill_h // 2,
        fill=(255, 255, 255, 48),
        outline=(255, 255, 255, 135),
        width=3,
    )
    draw.text(
        (pill_x + px_pad - bb[0], top_y + py_pad - bb[1]),
        badge_text,
        font=badge_font,
        fill=(255, 255, 255, 255),
    )

    cur_y = top_y + pill_h + (36 if not is_ipad else 28)

    # Headline (1 or 2 lines)
    for line in meta["title_lines"]:
        h_line = draw_centered_text(draw, line, cur_y, W, title_font, (255, 255, 255, 255), shadow=True)
        cur_y += h_line + line_gap

    # Subtitle
    if meta.get("subtitle"):
        cur_y += (sub_gap - line_gap)
        h_sub = draw_centered_text(draw, meta["subtitle"], cur_y, W, sub_font, (255, 255, 255, 235), shadow=False)
        cur_y += h_sub

    bg = Image.alpha_composite(bg, header_layer)

    # Compute device mockup geometry
    raw = Image.open(raw_path).convert("RGB")
    rw, rh = raw.size
    avail_top = cur_y + header_bottom_pad
    avail_bottom = H - (56 if is_ipad else 44)
    avail_h = max(400, avail_bottom - avail_top)

    max_screen_w = int(W * device_w_ratio) - bezel_pad * 2
    max_screen_h = avail_h - bezel_pad * 2

    # Scale preserving native aspect ratio (fit nicely inside available frame!)
    scale = min(max_screen_w / rw, max_screen_h / rh)
    screen_w = int(round(rw * scale))
    screen_h = int(round(rh * scale))

    resized = raw.resize((screen_w, screen_h), Image.Resampling.LANCZOS).convert("RGBA")
    s_mask = rounded_mask((screen_w, screen_h), screen_radius)

    bezel_w = screen_w + bezel_pad * 2
    bezel_h = screen_h + bezel_pad * 2
    bezel_x = (W - bezel_w) // 2
    # Slightly center vertically in remaining space with subtle bleed-friendly lower bias
    extra_v = avail_h - bezel_h
    bezel_y = avail_top + max(0, int(extra_v * 0.42))

    # Drop shadow behind device bezel
    shadow_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow_layer)
    sd.rounded_rectangle(
        [bezel_x - 4, bezel_y + 24, bezel_x + bezel_w + 4, bezel_y + bezel_h + 36],
        radius=bezel_radius + 4,
        fill=(15, 23, 42, 115),
    )
    shadow_layer = shadow_layer.filter(ImageFilter.GaussianBlur(radius=38))
    bg = Image.alpha_composite(bg, shadow_layer)

    # Outer titanium rim + dark bezel body
    bezel_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    bd = ImageDraw.Draw(bezel_layer)
    bd.rounded_rectangle(
        [bezel_x - 4, bezel_y - 4, bezel_x + bezel_w + 4, bezel_y + bezel_h + 4],
        radius=bezel_radius + 4,
        fill=(255, 255, 255, 95),
    )
    bd.rounded_rectangle(
        [bezel_x, bezel_y, bezel_x + bezel_w, bezel_y + bezel_h],
        radius=bezel_radius,
        fill=(15, 23, 42, 255),
    )
    bg = Image.alpha_composite(bg, bezel_layer)

    # Paste rounded real screenshot inside bezel
    screen_canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    screen_canvas.paste(resized, (bezel_x + bezel_pad, bezel_y + bezel_pad), mask=s_mask)
    bg = Image.alpha_composite(bg, screen_canvas)

    # Subtle inner glass reflection hairline
    hair = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    hd = ImageDraw.Draw(hair)
    hd.rounded_rectangle(
        [bezel_x + bezel_pad, bezel_y + bezel_pad, bezel_x + bezel_pad + screen_w, bezel_y + bezel_pad + screen_h],
        radius=screen_radius,
        outline=(255, 255, 255, 45),
        width=2,
    )
    bg = Image.alpha_composite(bg, hair)

    out_path.parent.mkdir(parents=True, exist_ok=True)
    # Save strictly as opaque RGB PNG (Apple App Store Connect rejects transparent PNGs!)
    bg.convert("RGB").save(out_path, format="PNG", optimize=True)
    print(f"Framed: {out_path.name} ({W}x{H}, RGB) from {raw_path.name} ({rw}x{rh})")


def main():
    ap = argparse.ArgumentParser(description="Frame raw simulator screenshots for App Store Connect.")
    ap.add_argument("--raw-dir", required=True, help="Directory with raw PNGs (e.g. 01_map.png)")
    ap.add_argument("--out-dir", required=True, help="Output directory for framed PNGs")
    ap.add_argument("--config", required=True, help="JSON config mapping scene keys to titles & gradients")
    ap.add_argument("--preset", required=True, choices=sorted(PRESETS.keys()))
    args = ap.parse_args()

    cfg = json.loads(Path(args.config).read_text(encoding="utf-8"))
    raw_dir = Path(args.raw_dir)
    out_dir = Path(args.out_dir)
    target_size = PRESETS[args.preset]
    is_ipad = args.preset.startswith("ipad")

    for scene in cfg["scenes"]:
        key = scene["key"]
        raw_path = raw_dir / f"{key}.png"
        if not raw_path.exists():
            raise FileNotFoundError(f"Missing raw screenshot: {raw_path}")
        out_path = out_dir / f"{key}.png"
        frame_one(raw_path, out_path, target_size, scene, is_ipad=is_ipad)


if __name__ == "__main__":
    main()
