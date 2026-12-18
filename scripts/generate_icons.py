#!/usr/bin/env python3
"""Render DogEar logo SVGs to Windows icon files and sync app icon assets.

Vector sources (tracked):
  visuals/app_icon.svg   original app icon extracted from the .ai artwork,
                         normalized to a 256x256 canvas with uniform padding
  visuals/tray_icon.svg  original .ai tray dog head, mirror-aligned on one
                         vertical axis with the nose/mouth centered; original
                         shapes, colors and elements are preserved

Outputs:
  visuals/app_icon.ico, visuals/tray_icon.ico        multi-size Windows icons
  visuals/app_icon.png, visuals/tray_icon.png        512px PNG previews
  apps/dogear/assets/system/app_icon.ico             Flutter runtime icon
  apps/dogear/assets/system/tray_icon.ico            multi-size tray icon
  apps/dogear/assets/system/tray_icon_<size>.png     exact-size Windows tray icons
  apps/dogear/windows/runner/resources/app_icon.ico  Windows executable icon

Requirements:
  - VectorCraft CLI (`vectorcraft-cli.exe` in PATH, VECTORCRAFT_CLI env var, or
    the default install location under %LOCALAPPDATA%\\Programs\\ArtCraft\\VectorCraft)
  - Pillow (`python -m pip install pillow`)

Usage: python scripts/generate_icons.py
"""

from __future__ import annotations

import os
import shutil
import struct
import subprocess
import tempfile
from collections import deque
from pathlib import Path

try:
    from PIL import Image
except ImportError as exc:  # pragma: no cover - dependency check
    raise SystemExit(
        "Pillow is required. Install it with: python -m pip install pillow"
    ) from exc

ROOT = Path(__file__).resolve().parent.parent
VISUALS_DIR = ROOT / "visuals"
APP_SVG = VISUALS_DIR / "app_icon.svg"
TRAY_SVG = VISUALS_DIR / "tray_icon.svg"
APP_ICO = VISUALS_DIR / "app_icon.ico"
TRAY_ICO = VISUALS_DIR / "tray_icon.ico"
APP_PNG = VISUALS_DIR / "app_icon.png"
TRAY_PNG = VISUALS_DIR / "tray_icon.png"
FLUTTER_ASSETS_DIR = ROOT / "apps" / "dogear" / "assets" / "system"
WINDOWS_RESOURCES_DIR = ROOT / "apps" / "dogear" / "windows" / "runner" / "resources"

APP_ICO_SIZES = [16, 20, 24, 32, 40, 48, 64, 128, 256]
TRAY_ICO_SIZES = [16, 20, 24, 32, 40, 48, 64, 128, 256]
# Windows asks GDI+ for the system small-icon size. Shipping exact-size PNGs
# lets nativeapi skip scaling, and opaque-edge frames avoid its HICON alpha fringe.
TRAY_PNG_SIZES = [16, 20, 24, 28, 32, 36, 40, 44, 48, 56, 64, 72, 80]
TRAY_PNG_ALPHA_THRESHOLD = 128
TRAY_ARTWORK_RENDER_SIZE = 1024
# Match the legacy tray icon footprint: full canvas width, ~84% height.
TRAY_ARTWORK_WIDTH_RATIO = 1.0
TRAY_ARTWORK_HEIGHT_RATIO = 0.84


def find_vectorcraft_cli() -> str:
    candidates = [
        os.environ.get("VECTORCRAFT_CLI"),
        shutil.which("vectorcraft-cli"),
        str(
            Path(os.environ.get("LOCALAPPDATA", ""))
            / "Programs"
            / "ArtCraft"
            / "VectorCraft"
            / "vectorcraft-cli.exe"
        ),
    ]
    for candidate in candidates:
        if candidate and Path(candidate).exists():
            return candidate
    raise SystemExit(
        "vectorcraft-cli not found. Install VectorCraft or set VECTORCRAFT_CLI "
        "to the full path of vectorcraft-cli.exe."
    )


def render_svg_to_png(
    vectorcraft_cli: str, svg_path: Path, png_path: Path, size: int
) -> Image.Image:
    subprocess.run(
        [
            vectorcraft_cli,
            "convert",
            str(svg_path),
            str(png_path),
            "--width",
            str(size),
            "--background",
            "transparent",
        ],
        check=True,
        capture_output=True,
        text=True,
    )
    return Image.open(png_path).convert("RGBA")


def save_ico(
    ico_path: Path, frames: dict[int, Image.Image], sizes: list[int]
) -> None:
    max_size = max(sizes)
    base = frames[max_size]
    append = [frames[size] for size in sizes if size != max_size]
    base.save(
        ico_path,
        format="ICO",
        sizes=[(size, size) for size in sizes],
        append_images=append,
    )


def build_ico(
    vectorcraft_cli: str, svg_path: Path, ico_path: Path, sizes: list[int]
) -> None:
    with tempfile.TemporaryDirectory(prefix="dogear-icon-") as temp_dir:
        frames: dict[int, Image.Image] = {}
        for size in sizes:
            frame_png = Path(temp_dir) / f"{svg_path.stem}-{size}.png"
            frames[size] = render_svg_to_png(
                vectorcraft_cli, svg_path, frame_png, size
            )
        save_ico(ico_path, frames, sizes)


def crop_to_alpha(image: Image.Image, threshold: int = 8) -> Image.Image:
    alpha = image.getchannel("A")
    mask = alpha.point(lambda value: 255 if value > threshold else 0)
    bbox = mask.getbbox()
    if bbox is None:
        raise SystemExit("Rendered tray artwork is fully transparent")
    return image.crop(bbox)


def bleed_transparent_pixels(image: Image.Image) -> Image.Image:
    """Copy edge colors into transparent pixels so scalers do not darken edges.

    GDI+ (used by nativeapi/tray_manager on Windows) interpolates straight-alpha
    bitmaps without premultiplying them. Transparent pixels from PNG frames
    carry black RGB, which turns into a gray fringe when the ICO is scaled.
    """
    width, height = image.size
    pixels = list(struct.iter_unpack("BBBB", image.tobytes()))
    total = width * height
    colors = [0] * total
    filled = bytearray(total)
    queue: deque[int] = deque()

    for index, (r, g, b, a) in enumerate(pixels):
        if a > 0:
            colors[index] = (r << 16) | (g << 8) | b
            filled[index] = 1
            queue.append(index)

    while queue:
        index = queue.popleft()
        color = colors[index]
        x = index % width
        y = index // width
        if x > 0 and not filled[index - 1]:
            filled[index - 1] = 1
            colors[index - 1] = color
            queue.append(index - 1)
        if x + 1 < width and not filled[index + 1]:
            filled[index + 1] = 1
            colors[index + 1] = color
            queue.append(index + 1)
        if y > 0 and not filled[index - width]:
            filled[index - width] = 1
            colors[index - width] = color
            queue.append(index - width)
        if y + 1 < height and not filled[index + width]:
            filled[index + width] = 1
            colors[index + width] = color
            queue.append(index + width)

    result = Image.new("RGBA", (width, height))
    result.putdata(
        [
            (
                (color >> 16) & 0xFF,
                (color >> 8) & 0xFF,
                color & 0xFF,
                a,
            )
            for (_, _, _, a), color in zip(pixels, colors)
        ]
    )
    return result


def make_tray_frame(artwork: Image.Image, size: int) -> Image.Image:
    content_width = max(1, round(size * TRAY_ARTWORK_WIDTH_RATIO))
    content_height = max(1, round(size * TRAY_ARTWORK_HEIGHT_RATIO))
    content = artwork.resize(
        (content_width, content_height),
        Image.Resampling.LANCZOS,
    )
    frame = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    frame.paste(
        content,
        (
            (size - content_width) // 2,
            (size - content_height) // 2,
        ),
    )
    return frame


def make_opaque_edge_png(frame: Image.Image) -> Image.Image:
    """Threshold alpha so the GDI+ HICON path cannot darken translucent edges."""
    pixels = list(struct.iter_unpack("BBBB", frame.tobytes()))
    result = Image.new("RGBA", frame.size)
    result.putdata(
        [
            (r, g, b, 255)
            if a >= TRAY_PNG_ALPHA_THRESHOLD
            else (0, 0, 0, 0)
            for r, g, b, a in pixels
        ]
    )
    return result


def build_tray_icons(
    vectorcraft_cli: str,
    svg_path: Path,
    ico_path: Path,
    png_output_dir: Path,
) -> None:
    with tempfile.TemporaryDirectory(prefix="dogear-tray-icon-") as temp_dir:
        artwork_png = Path(temp_dir) / "tray-artwork.png"
        artwork = crop_to_alpha(
            render_svg_to_png(
                vectorcraft_cli,
                svg_path,
                artwork_png,
                TRAY_ARTWORK_RENDER_SIZE,
            )
        )
        png_sizes = set(TRAY_PNG_SIZES)
        frames: dict[int, Image.Image] = {}
        for size in sorted(set(TRAY_ICO_SIZES) | png_sizes):
            frame = make_tray_frame(artwork, size)
            if size in TRAY_ICO_SIZES:
                frames[size] = bleed_transparent_pixels(frame)
            if size in png_sizes:
                make_opaque_edge_png(frame).save(
                    png_output_dir / f"tray_icon_{size}.png"
                )
        save_ico(ico_path, frames, TRAY_ICO_SIZES)

        for stale in png_output_dir.glob("tray_icon_*.png"):
            if stale.stem.removeprefix("tray_icon_").isdigit() and int(
                stale.stem.removeprefix("tray_icon_")
            ) not in png_sizes:
                stale.unlink()


def main() -> None:
    for svg_path in (APP_SVG, TRAY_SVG):
        if not svg_path.exists():
            raise SystemExit(f"Missing vector source: {svg_path}")

    vectorcraft_cli = find_vectorcraft_cli()
    FLUTTER_ASSETS_DIR.mkdir(parents=True, exist_ok=True)
    WINDOWS_RESOURCES_DIR.mkdir(parents=True, exist_ok=True)

    build_ico(vectorcraft_cli, APP_SVG, APP_ICO, APP_ICO_SIZES)
    build_tray_icons(
        vectorcraft_cli, TRAY_SVG, TRAY_ICO, FLUTTER_ASSETS_DIR
    )

    with tempfile.TemporaryDirectory(prefix="dogear-preview-") as temp_dir:
        render_svg_to_png(vectorcraft_cli, APP_SVG, APP_PNG, 512)
        render_svg_to_png(vectorcraft_cli, TRAY_SVG, TRAY_PNG, 512)

    for source, target_dir in (
        (APP_ICO, FLUTTER_ASSETS_DIR),
        (TRAY_ICO, FLUTTER_ASSETS_DIR),
        (APP_ICO, WINDOWS_RESOURCES_DIR),
    ):
        shutil.copyfile(source, target_dir / source.name)

    print(f"Generated icons in {VISUALS_DIR}")
    for path in (APP_SVG, TRAY_SVG, APP_ICO, TRAY_ICO, APP_PNG, TRAY_PNG):
        print(f"  {path.relative_to(ROOT)}: {path.stat().st_size} bytes")
    print(
        "  apps/dogear/assets/system/tray_icon_<size>.png: "
        f"{len(TRAY_PNG_SIZES)} sizes"
    )


if __name__ == "__main__":
    main()
