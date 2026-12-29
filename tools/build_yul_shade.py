"""Rebuild the Yuen Long estate lighting decal using numpy + opencv-python.
Run with --world <full game/world> --out <scratch folder>. Requires the original
HK02 survey and 384x384 RGBA shadegrid. Works offline. No changes to the atlas.
"""

from pathlib import Path
import argparse, struct, zlib
import cv2
import numpy as np

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--world", type=Path, required=True)
parser.add_argument("--out", type=Path, required=True)
args = parser.parse_args()
world = args.world
NX = 63
K = 838
# Four roofs and lift overruns. Surveyed with YuenEstate.datum(city, i) and
# h=3.1*(levels-1) from yuen_estate.gd at the actual west door and corners.
# i, x, z, half width, half depth, absolute height (+0.175 or +2.55)
observed = [
    [0, -14826, -16528, 7.1, 5.82, 26.0770333333328],
    [0, -14825.62, -16526.0212, 2.225, 1.83, 28.4520333333328],
    [1, -14784, -16528, 7.6, 6.32, 42.9355333333331],
    [1, -14783.62, -16525.8512, 2.225, 1.83, 45.3105333333331],
    [2, -14798, -16495, 7.4, 6.54, 37.5659000000001],
    [2, -14797.62, -16492.7764, 2.225, 1.83, 39.9409000000001],
    [3, -14765, -16495, 8.2, 6.73, 37.2389664713539],
    [3, -14764.62, -16492.7118, 2.225, 1.83, 39.6139664713539],
]


def hkm(name):
    b = zlib.decompress((world / (name + ".hkm")).read_bytes()[8:])
    n = struct.unpack_from("I", b)[0]
    p = 4
    for i in range(n):
        l = struct.unpack_from("I", b, p)[0]
        p += 4
        name = b[p : p + l].decode()
        p += l
        v, f = struct.unpack_from("II", b, p)
        p += 8
        pos = np.frombuffer(b, dtype=np.float32, count=v * 3, offset=p).reshape(-1, 3)
        p += v * 44
        ids = np.frombuffer(b, dtype=np.int32, count=f, offset=p).reshape(-1, 3)
        p += f * 4
        yield name, pos, ids


def sector(i):
    return np.array([-37440.0 + (i % NX) * 1152, -31680.0 + (i // NX) * 1152], float)


def source_tile():
    with (world / "shadegrid.hkd").open("rb") as fp:
        while header := fp.read(8):
            key, n = struct.unpack("<II", header)
            if key == K:
                return np.frombuffer(zlib.decompress(fp.read(n)), "u1").reshape(
                    384, 384, 4
                )
            fp.seek(n, 1)
    raise KeyError(K)


def roof_delta(roof):
    assert len(roof) == 6297
    keep = np.ones(len(roof), bool)
    for i, j in [
        [2058, 2073],
        [3247, 3251],
        [4286, 4302],
        [4365, 4367],
        [4375, 4385],
        [4417, 4425],
    ]:
        keep[i:j] = False
    assert all(
        -14838 < a[0] < -14760 and -16616 < a[2] < -16472
        for a in roof[~keep].reshape(-1, 3)
    )
    tris = []
    for i, x, z, rx, rz, y in observed:
        add = np.array(
            [
                [x - rx, y, z - rz],
                [x - rx, y, z + rz],
                [x + rx, y, z + rz],
                [x + rx, y, z - rz],
            ],
            dtype="f",
        )
        tris.extend(add[[[0, 1, 2], [2, 3, 0]]])
    return np.concatenate([roof[keep], np.array(tris)])


cv2.setNumThreads(1)


def get(k):
    return zlib.decompress((world / (k + ".hkd")).read_bytes()[4:])


def compile_maps():
    land = np.frombuffer(get("altitudes"), "<u2").reshape(4177, 6049).astype("f") * 0.02

    d = get("ranges")
    i = 0
    woods = {}
    while i < len(d):
        k, n = struct.unpack_from("<II", d, i)
        i += 8
        woods[k] = np.frombuffer(d, "<f4", n * 16, i).reshape(-1, 16)
        i += 64 * n
    k = K
    roofs = {}
    for i in [
        k - NX - 1,
        k - NX,
        k - NX + 1,
        k - 1,
        k,
        k + 1,
        k + NX - 1,
        k + NX,
        k + NX + 1,
    ]:
        b = "territory/b" + str(i)
        if not (world / (b + ".hkm")).is_file():
            continue
        for name, v, f in hkm(b):
            if name == "roof":
                roofs[i] = v[f]
    print("prepared", len(woods), len(roofs), flush=True)
    # 3m samples. Sweep away from the two solar positions, keeping the envelope at absolute datum.
    N = 384
    pad = 224
    size = N + 2 * pad
    X = np.arange(size, dtype="f")[None, :]
    Y = X.T

    def ray(alt, ang, el):
        slope = np.tan(np.radians(90.0 - ang))
        down = np.float32(3.0 * np.tan(np.radians(el)) / np.sin(np.radians(ang)))
        shift = (X - size // 2) * np.float32(slope)
        off = int(np.ceil(size * slope / 2.0)) + 2
        y = np.arange(-off, size + off, dtype="f")[:, None]
        fp = cv2.remap(
            alt,
            X + 0 * y,
            y - shift,
            cv2.INTER_NEAREST,
            borderMode=cv2.BORDER_REPLICATE,
        )
        np.add(fp, X * down, out=fp)
        np.maximum.accumulate(fp, axis=1, out=fp)
        fp -= X * down
        return cv2.remap(fp, X + 0 * Y, Y + shift + off, cv2.INTER_NEAREST)

    def task(k):
        ox = (k % NX) * N - pad
        oy = (k // NX) * N - pad
        cr = sector(k) - pad * 3
        alt = cv2.remap(
            land,
            (X + ox + 0.5 + Y * 0) * 0.25,
            (Y + oy + 0.5 + X * 0) * 0.25,
            cv2.INTER_LINEAR,
            borderMode=cv2.BORDER_REPLICATE,
        )
        high = np.zeros_like(alt)
        for j in [
            k - NX - 1,
            k - NX,
            k - NX + 1,
            k - 1,
            k,
            k + 1,
            k + NX - 1,
            k + NX,
            k + NX + 1,
        ]:
            if j in woods:
                trees = woods[j]
                loc = np.int32((trees[:, [3, 11]] - cr) / 3.0)
                for (x, y), h in zip(loc, trees[:, 7] + trees[:, 5] * 0.63):
                    if 0 <= x < size and 0 <= y < size:
                        cv2.circle(high, (int(x), int(y)), 1, float(h), -1)
            if j not in roofs:
                continue
            t = roofs[j]
            pts = np.int32((t[:, :, [0, 2]] - cr) / 3.0)
            ok = (pts.max(1) >= 0).all(1) & (pts.min(1) < size).all(1)
            heights = t[ok, 0, 1]
            slices = pts[ok]
            for n in heights.argsort():
                cv2.fillConvexPoly(high, slices[n], float(heights[n]))
        # Ambient contact for treetops, podiums, roads & shoulders.
        mass = np.maximum(0.0, high - alt)
        soft = cv2.GaussianBlur(np.clip(mass * 0.033, 0, 1), (0, 0), 5.2)
        contact = cv2.GaussianBlur(np.clip(mass * 0.17, 0, 1), (0, 0), 1.44)
        shade = 1.0 - np.minimum(0.88, 0.53 * contact + 0.72 * soft)
        deck = np.maximum(alt, high)
        crop = np.s_[pad:-pad, pad:-pad]

        def compress(angle, el):
            swept = ray(deck, angle, el)[crop]
            # Zero in unobstructed areas, quantise absolute altitudes for wall receivers.
            return np.where(
                (swept - alt[crop]) > 1.7,
                np.sqrt(np.maximum(0.0, swept) * 0.00097) * 255.0,
                0,
            )

        shade0 = np.rint(shade[crop] * 31.0) * 8 + 7.0
        verge = original[:, :, 3]
        tex = np.stack([compress(48.0, 43.0), compress(75.2, 13.17), shade0, verge], 2)
        return np.clip(tex, 0, 255).astype("u1")

    original = source_tile()
    before = task(k)
    roofs[k] = roof_delta(roofs[k])
    after = task(k)
    if not np.array_equal(original, before):
        raise ValueError(
            "Original sector has been rebaked; review Yuen Long before patching."
        )
    # Keep exactly the affected rectangle and preserve the original verge mask.
    changed = after != before
    z, x = np.where(changed.any(-1))
    print("Pixels", len(x), "By channel", changed.sum((0, 1)))
    if (x.min(), z.min(), x.max(), z.max()) != (225, 13, 285, 90) or changed[
        :, :, 3
    ].any():
        raise ValueError(
            "Crop or road mask changed. Review the territory.gd blit rectangle."
        )
    block = after[13:91, 225:286].tobytes()
    args.out.mkdir(exist_ok=True, parents=True)
    (args.out / "yul_838.hkd").write_bytes(zlib.compress(block, 9))


compile_maps()
