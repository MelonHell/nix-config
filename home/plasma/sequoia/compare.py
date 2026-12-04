"""Compare original pixels from a 2880 × 1800 preview output and the Sequoia reference."""

import argparse
import io
from itertools import groupby
from pathlib import Path

from PIL import Image, ImageCms, ImageDraw, ImageFont


def srgb(image):
    rgb = image.convert("RGB")
    profile = image.info.get("icc_profile")
    if profile:
        return ImageCms.profileToProfile(rgb, ImageCms.ImageCmsProfile(io.BytesIO(profile)),
                                         ImageCms.createProfile("sRGB"))
    return rgb


def comparison(reference, current, label_height):
    rows = [("macOS 15 Sequoia", reference), ("Quickshell / KWin", current),
            ("50% overlay", Image.blend(reference, current, 0.5))]
    height = reference.height + label_height
    result = Image.new("RGB", (reference.width, len(rows) * height), "#19191d")
    draw = ImageDraw.Draw(result)
    font = ImageFont.load_default(size=label_height * 2 // 3)
    for index, (label, image) in enumerate(rows):
        top = index * height
        draw.text((label_height // 2, top + 3), label, fill="#ececee", font=font)
        result.paste(image, (0, top + label_height))
    return result


def indicator_centers(image):
    # The four running indicators in Dark Multicolor sit just above the lower rim.
    gray = image.convert("L")
    pixels = gray.load()
    y = image.height - 19

    def bright(x, row):
        background = (pixels[x, y - 10] + pixels[x, y + 8]) / 2
        return pixels[x, row] - background > 63

    centers = []
    for lit, run in groupby(range(image.width), key=lambda x: bright(x, y)):
        if not lit:
            continue
        xs = list(run)
        if 5 <= len(xs) <= 10:
            x = (xs[0] + xs[-1]) / 2
            ys = [row for row in range(y - 7, y + 7) if bright(round(x), row)]
            if 5 <= len(ys) <= 10:
                centers.append((x, (ys[0] + ys[-1]) / 2))
    return centers


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("screenshot", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--reference", type=Path, default=Path("/etc/xdg/sequoia-reference/reference.png"))
    parser.add_argument("--head", type=int, default=0, help="Output index in a side-by-side capture")
    parser.add_argument("--corners", type=Path, help="Also save a 4x nearest-neighbor view of the upper-left corner")
    parser.add_argument("--preview-corner", nargs=2, type=int, metavar=("X", "Y"), default=(112, 1638),
                        help="Origin of the plate in physical output pixels for the corner detail")
    parser.add_argument("--check-alignment", action="store_true",
                        help="Check the four running indicators against Dark Multicolor in native pixels")
    args = parser.parse_args()
    width, height = 2880, 1800
    with Image.open(args.reference) as source:
        if source.size != (width, height):
            parser.error("Use the original 2880 × 1800 Dark Multicolor screenshot")
        reference = srgb(source)
    with Image.open(args.screenshot) as source:
        if (source.height != height or source.width % width or
                not 0 <= args.head < source.width // width):
            parser.error("Capture the 2880 × 1800 reference profile and select an available output")
        left = args.head * width
        current = srgb(source).crop((left, 0, left + width, height))
    dock = (0, height - 208, width, height)
    comparison(reference.crop(dock), current.crop(dock), 48).save(args.output)
    if args.corners:
        x, y = args.preview_corner
        originals = (reference.crop((96, 1628, 228, 1712)), current.crop((x - 16, y - 10, x + 116, y + 74)))
        patches = [img.resize((528, 336), Image.Resampling.NEAREST) for img in originals]
        comparison(*patches, 28).save(args.corners)
    if args.check_alignment:
        expected, actual = indicator_centers(reference), indicator_centers(current)
        if len(expected) != 4 or len(actual) != 4:
            parser.exit(1, f"Expected four running indicators on each dock. Found {expected} and {actual}.\n")
        offsets = [(x - rx, y - ry) for (x, y), (rx, ry) in zip(actual, expected)]
        print("Running indicator offsets (dx, dy) in physical pixels:", offsets)
        if any(max(abs(dx), abs(dy)) > 2 for dx, dy in offsets):
            parser.exit(1, "Dock alignment differs by more than two physical pixels.\n")


if __name__ == "__main__":
    main()
