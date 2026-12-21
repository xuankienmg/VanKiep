"""Build smooth clips from the original keyframes without replacing the source art."""
import json

import cv2
import numpy as np

from smooth_yeu import ROOT, save_clip, transition


def read(model, action, height):
    base = ROOT / f"{model}_{action}"
    meta = json.loads(base.with_suffix(".json").read_text()) if action != "snap" else dict(
        w=768, h=512, frames=4, cols=2)
    atlas = cv2.imread(str(base.with_suffix(".png")), cv2.IMREAD_UNCHANGED)
    w, h = meta["w"], meta["h"]
    frames = []
    for i in range(meta["frames"]):
        x, y = i % meta["cols"] * w, i // meta["cols"] * h
        frame = atlas[y:y+h, x:x+w].astype(np.float32)
        frame[:, :, :3] *= frame[:, :, 3:] / 255
        if action == "snap" and i >= 2:
            # The two extended neck poses have their feet 4% lower in the source.
            frame = cv2.copyMakeBorder(frame[20:], 0, 20, 0, 0, cv2.BORDER_CONSTANT)
        frames.append(cv2.resize(frame, (round(w*height/h), height), interpolation=cv2.INTER_AREA))
    return frames


# Four paw tips, foreleg joint, hip and muzzle in each original 256-unit pose.
# Explicit correspondences keep crossing legs from following the other paw.
PAWS = {
    "lang_vuong": [
        [(24,225),(82,210),(201,205),(229,205),(133,179),(178,172),(29,176)],
        [(33,225),(116,223),(180,209),(191,210),(143,181),(179,172),(25,183)],
        [(58,224),(104,225),(142,220),(165,219),(135,184),(180,177),(28,189)],
        [(59,218),(93,219),(195,209),(228,225),(129,178),(179,169),(24,166)]],
    "ho_vuong": [
        [(22,212),(73,229),(164,208),(190,213),(104,187),(144,177),(33,139)],
        [(44,229),(95,215),(118,211),(176,216),(99,187),(144,179),(31,138)],
        [(59,229),(77,216),(108,219),(116,222),(85,188),(136,177),(30,143)],
        [(28,219),(89,216),(131,217),(119,229),(96,186),(133,179),(27,147)]]}


def guided_step(a, b, start, end, count):
    # Interpolate a displacement field along the paw paths. Anchor the torso
    # separately so tails and manes continue to follow the original artwork.
    h, w = a.shape[:2]
    anchors = [(x, y) for y in (0, 118, 160) for x in (0, 70, 130, 195, 256)]
    p, q = (np.float32(points + anchors) for points in (start, end))
    grid = np.indices((h, w), dtype=np.float32)[::-1].transpose(1, 2, 0)
    coarse = cv2.resize(grid, (64, 64)) * (256 / w)
    legs = np.clip((grid[:, :, 1:2] / h - .69) / .10, 0, 1)
    for j, body in enumerate(transition(a, b, count, ease=False)):
        if j == 0:
            yield a
            continue
        t = j / count
        centers = p + t * (q-p)
        dist = np.sum((coarse[:, :, None, :] - centers)**2, axis=3)
        weights = 1 / (dist + 40)**1.6
        delta = (weights @ (q-p)) / weights.sum(axis=2, keepdims=True)
        field = cv2.resize(delta, (w, h), interpolation=cv2.INTER_CUBIC) * (w / 256)
        x = cv2.remap(a, grid - field*t, None, cv2.INTER_LINEAR)
        y = cv2.remap(b, grid + field*(1-t), None, cv2.INTER_LINEAR)
        mix = t*t / (t*t + (1-t)**2)
        paws = x*(1-mix) + y*mix
        # Keep full optical flow on the face and tail. Only constrain the legs.
        yield body*(1-legs) + paws*legs


def sequence(keys, lengths):
    frames = []
    for a, b, n in zip(keys[:-1], keys[1:], lengths, strict=True):
        frames.extend(transition(a, b, n, ease=False))
    return frames


def regular(model, gait):
    run = read(model, gait, 144)
    bite = read(model, "bite", 144)
    heavy = model == "thach_quy"
    if len(run) == 16:
        # Preserve the original 12 fps cycle duration, with four samples per frame.
        save_clip(model, "move", sequence(run + run[:1], [4]*16), 48, 8, True)
    else:
        # The original gallop starts midair. Begin at ground contact instead.
        if not heavy:
            run = run[1:] + run[:1]
        n = 8 if heavy else 6
        save_clip(model, "move", sequence(run+run[:1], [n]*4), 56 if heavy else 60, 4, True)
    fps = 42 if heavy else (60 if model == "phong_ho" else 54)
    frames = sequence(bite, [5, 5, 13]) + [bite[-1]]
    save_clip(model, "strike", frames, fps, 4, False)
    if model in ("hac_nha", "yeu_vu"):
        return
    # Forepaw extension from the original gallop, or the raised hand of the ghoul.
    if model == "bao_thi":
        keys = [bite[0], bite[1], bite[2], bite[3]]
    else:
        keys = [bite[0], run[1], run[3], bite[3]]
    save_clip(model, "scratch", sequence(keys, [6, 4, 13])+[keys[-1]], fps, 4, False)


def boss(model):
    if model == "huyen_quy":
        rest, step, windup, snap = read(model, "snap", 240)
        move = sequence([rest, step, rest], [12, 12]) + [rest]
        attack = [rest, windup, snap, rest]
    else:
        walk = read(model, "walk", 320)
        attack = read(model, "bite", 320)
        move = []
        guides = PAWS[model]
        for i in [1, 2, 3, 0]:
            j = (i+1) % 4
            move.extend(guided_step(walk[i], walk[j], guides[i], guides[j], 6))
        move.append(walk[1])
    # Boss shader uses square grids. Cell 24 closes the walk loop.
    save_clip(model, "move", move, 60, 5, True)
    save_clip(model, "strike", sequence(attack, [8]*3)+[attack[-1]], 60, 5, False)


if __name__ == "__main__":
    for name, gait in dict(yeu_lang="run", phong_ho="run", thach_quy="stride",
                           bao_thi="walk", hac_nha="walk", yeu_vu="walk").items():
        regular(name, gait)
    for name in ["lang_vuong", "ho_vuong", "huyen_quy"]:
        boss(name)
