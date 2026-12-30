"""Compare the composed views of completed night runs against one visual reference."""
import argparse
import json
from pathlib import Path

from PIL import Image, ImageChops, ImageStat

from replay import captured_images

FRAMES = (4530, 4750)


def load_views(run):
    report = json.loads((run / 'report.json').read_text(encoding='utf-8'))
    images = captured_images(run, FRAMES)
    views = {}
    for frame in FRAMES:
        with Image.open(images / f'{frame:06}-replay-output.png') as image:
            if image.width % 2:
                raise ValueError(f'Cannot split odd output width in {run}')
            width = image.width // 2
            for index, eye in enumerate(('L', 'R')):
                half = image.crop((index * width, 0, (index + 1) * width, image.height))
                # Exclude the edge with the frame marker. Keep both camera views independent.
                thumb = half.convert('L').resize((320, 360), Image.Resampling.BOX)
                views[f'{frame}-{eye}'] = (half.size, thumb.crop((8, 8, 312, 352)))
    return report['route_sha256'], views


def compare(reference, candidate):
    route, views = reference
    other_route, other = candidate
    if route != other_route:
        raise ValueError('Different input routes')
    errors = {}
    for key, (size, view) in views.items():
        other_size, target = other[key]
        if size != other_size:
            raise ValueError(f'Different eye dimensions at {key}')
        diff = ImageChops.difference(view, target)
        errors[key] = ImageStat.Stat(diff).mean[0]
    return errors


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('reference', type=Path)
    parser.add_argument('runs', type=Path, nargs='+')
    parser.add_argument('--max-mae', type=float,
                        help='Flag a run if any mean absolute brightness difference exceeds this value (0–255)')
    args = parser.parse_args()
    if args.max_mae is not None and not 0 <= args.max_mae <= 255:
        parser.error('--max-mae must be between 0 and 255')
    ref = load_views(args.reference)
    flagged = False
    for run in args.runs:
        errors = compare(ref, load_views(run))
        review = args.max_mae is not None and max(errors.values()) > args.max_mae
        flagged |= review
        print(run.name, *(f'{key}={value:.3f}' for key, value in errors.items()),
              'REVIEW' if review else '')
    return int(flagged)


if __name__ == '__main__':
    raise SystemExit(main())
