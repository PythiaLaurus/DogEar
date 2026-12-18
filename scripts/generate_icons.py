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
  apps/dogear/assets/system/tray_icon.ico            Flutter runtime tray icon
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
import subprocess
import tempfile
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
TRAY_ICO_SIZES = [16, 20, 24, 32, 40, 48, 64]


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

        max_size = max(sizes)
        base = frames[max_size]
        append = [frames[size] for size in sizes if size != max_size]
        base.save(
            ico_path,
            format="ICO",
            sizes=[(size, size) for size in sizes],
            append_images=append,
        )


def main() -> None:
    for svg_path in (APP_SVG, TRAY_SVG):
        if not svg_path.exists():
            raise SystemExit(f"Missing vector source: {svg_path}")

    vectorcraft_cli = find_vectorcraft_cli()

    build_ico(vectorcraft_cli, APP_SVG, APP_ICO, APP_ICO_SIZES)
    build_ico(vectorcraft_cli, TRAY_SVG, TRAY_ICO, TRAY_ICO_SIZES)

    with tempfile.TemporaryDirectory(prefix="dogear-preview-") as temp_dir:
        render_svg_to_png(vectorcraft_cli, APP_SVG, APP_PNG, 512)
        render_svg_to_png(vectorcraft_cli, TRAY_SVG, TRAY_PNG, 512)

    FLUTTER_ASSETS_DIR.mkdir(parents=True, exist_ok=True)
    WINDOWS_RESOURCES_DIR.mkdir(parents=True, exist_ok=True)
    for source, target_dir in (
        (APP_ICO, FLUTTER_ASSETS_DIR),
        (TRAY_ICO, FLUTTER_ASSETS_DIR),
        (APP_ICO, WINDOWS_RESOURCES_DIR),
    ):
        shutil.copyfile(source, target_dir / source.name)

    print(f"Generated icons in {VISUALS_DIR}")
    for path in (APP_SVG, TRAY_SVG, APP_ICO, TRAY_ICO, APP_PNG, TRAY_PNG):
        print(f"  {path.relative_to(ROOT)}: {path.stat().st_size} bytes")


if __name__ == "__main__":
    main()
