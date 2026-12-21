"""Build intermediate poses for ordinary monsters. Requires numpy and opencv-python-headless."""
import json
from pathlib import Path

import cv2
import numpy as np

ROOT = Path(__file__).resolve().parents[1] / "godot/assets/anim"
MODELS = ("bang_lang", "hoa_ho", "ngoc_quy", "tu_lang", "kim_ho")


def transition(a, b, steps, ease=True):
    # Estimate motion in both directions, including the outline on transparent pixels.
    def gray(frame):
        return np.uint8(frame[:, :, :3].mean(axis=2) * .65 + frame[:, :, 3] * .35)

    def flow(x, y):
        solver = cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM)
        solver.setFinestScale(0)
        return solver.calc(gray(x), gray(y), None)

    ab, ba = flow(a, b), flow(b, a)
    grid = np.indices(a.shape[:2], dtype=np.float32)[::-1].transpose(1, 2, 0)
    for j in range(steps):
        t = float(1 - np.cos(np.pi * j / steps)) / 2 if ease else j / steps
        x = cv2.remap(a, grid + ba * t, None, cv2.INTER_LINEAR)
        y = cv2.remap(b, grid + ab * (1-t), None, cv2.INTER_LINEAR)
        mix = t*t / (t*t + (1-t)**2)
        yield x * (1-mix) + y * mix


def encode(image):
    out = image.copy()
    out[:, :, :3] *= 255 / np.maximum(1, out[:, :, 3:])
    return np.uint8(out.clip(0, 255))


def save_clip(model, action, frames, fps, cols, loop):
    dest = ROOT / (model + "_" + action)
    h, w = frames[0].shape[:2]
    assert len(frames) % cols == 0
    out = np.vstack([np.hstack(frames[i:i+cols]) for i in range(0, len(frames), cols)])
    assert cv2.imwrite(str(dest.with_suffix(".png")), encode(out))
    meta = dict(cols=cols, w=w, h=h, frames=len(frames), fps=fps, loop=loop)
    dest.with_suffix(".json").write_text(json.dumps(meta, indent=1) + "\n")


def build(model, poses):
    rest, tuck, extend, jaw, paw = poses
    heavy = model == "ngoc_quy"
    # Ground contact at 0 and 0.5 lets the renderer settle either half-stride.
    steps = 8 if heavy else 6
    run = []
    for a, b in [(rest, tuck), (tuck, rest), (rest, extend), (extend, rest)]:
        run.extend(transition(a, b, steps))
    save_clip(model, "walk", run, 56 if heavy else 60, 4, True)
    for name, peak in [("bite", jaw), ("scratch", paw)]:
        # Wind up, hold a readable silhouette at contact, follow through, recover.
        frames = [rest] + list(transition(rest, peak, 7)) + [peak]*4
        frames.extend(transition(peak, rest, 11))
        frames.append(rest)
        save_clip(model, name, frames, 42 if heavy else 54, 4, False)
    save_clip(model, "idle", [rest], 1, 1, True)


if __name__ == "__main__":
    atlas = cv2.imread(str(Path(__file__).parent / "anim/yeu_moi/poses.png"), -1)
    _, _, stats, _ = cv2.connectedComponentsWithStats(np.uint8(atlas[:, :, 3] > 128))
    boxes = [b for b in stats[1:] if b[4] > 10000]
    assert len(boxes) == 25
    boxes.sort(key=lambda b: b[1]+b[3]//2)
    for i, model in enumerate(MODELS):
        poses = []
        for j, (x, y, w, h, _) in enumerate(sorted(boxes[5*i:5*i+5], key=lambda b: b[0])):
            tile = np.zeros((272, 272, 4), np.float32)
            # Same pixels per world unit. Keep the feet off ground during flight.
            bottom = 258 - [0, 19, 10, 0, 0][j]
            left = (272-w)//2
            tile[bottom-h-3:bottom+3, left-3:left+w+3] = atlas[y-3:y+h+3, x-3:x+w+3]
            if j == 0:
                assert cv2.imwrite(str(ROOT.parent / "enemies_chibi" / (model+".png")), tile.astype(np.uint8))
            tile[:, :, :3] *= tile[:, :, 3:] / 255
            poses.append(cv2.resize(tile, (144, 144), interpolation=cv2.INTER_AREA))
        build(model, poses)
