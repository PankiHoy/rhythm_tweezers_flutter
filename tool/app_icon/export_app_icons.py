"""Exports the rendered icon masters into the iOS and Android projects.

Run `flutter test tool/app_icon/render_app_icon_test.dart` first.
"""

import json
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
MASTERS = ROOT / "build" / "app_icon"
IOS_SET = ROOT / "ios" / "Runner" / "Assets.xcassets" / "AppIcon.appiconset"
ANDROID_RES = ROOT / "android" / "app" / "src" / "main" / "res"

ANDROID_DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}


def resized(image: Image.Image, size: int) -> Image.Image:
    return image.resize((size, size), Image.Resampling.LANCZOS)


def export_ios(full: Image.Image) -> None:
    # App Store icons must be opaque.
    opaque = full.convert("RGB")
    contents = json.loads((IOS_SET / "Contents.json").read_text())
    for entry in contents["images"]:
        points = float(entry["size"].split("x")[0])
        scale = int(entry["scale"].rstrip("x"))
        resized(opaque, round(points * scale)).save(IOS_SET / entry["filename"])


def rounded(image: Image.Image, radius_ratio: float = 0.22) -> Image.Image:
    size = image.width
    mask = Image.new("L", (size * 4, size * 4), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, size * 4 - 1, size * 4 - 1), radius=int(size * 4 * radius_ratio), fill=255
    )
    result = image.convert("RGBA")
    result.putalpha(mask.resize((size, size), Image.Resampling.LANCZOS))
    return result


def export_android(full: Image.Image, background: Image.Image, foreground: Image.Image) -> None:
    for density, factor in ANDROID_DENSITIES.items():
        folder = ANDROID_RES / f"mipmap-{density}"
        folder.mkdir(exist_ok=True)
        rounded(resized(full, round(48 * factor))).save(folder / "ic_launcher.png")
        layer = round(108 * factor)
        resized(background, layer).convert("RGB").save(folder / "ic_launcher_background.png")
        resized(foreground, layer).save(folder / "ic_launcher_foreground.png")

    adaptive = ANDROID_RES / "mipmap-anydpi-v26"
    adaptive.mkdir(exist_ok=True)
    (adaptive / "ic_launcher.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@mipmap/ic_launcher_background" />\n'
        '    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n'
        '    <monochrome android:drawable="@mipmap/ic_launcher_foreground" />\n'
        "</adaptive-icon>\n"
    )


def main() -> None:
    full = Image.open(MASTERS / "icon_full.png")
    background = Image.open(MASTERS / "icon_background.png")
    foreground = Image.open(MASTERS / "icon_foreground.png")
    export_ios(full)
    export_android(full, background, foreground)
    print("App icons exported.")


if __name__ == "__main__":
    main()
