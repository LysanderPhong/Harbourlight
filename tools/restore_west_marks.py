"""Prepare optional marks outside Git. The game itself never downloads files."""

import argparse
import hashlib
from pathlib import Path
from urllib.request import Request, urlopen

MARKS = {
    "mahan.png.hkd": (
        "1/15/Mahan_Air_Logo.png",
        "356ff06d53e8c47bad925a93360591487b6f0ac87f5f0e278fe67ee92095e518",
    ),
    "alliance.svg.hkd": (
        "d/d8/Star_Alliance_Logo.svg",
        "301a46dc81cac8bca2a3708e41aad78110cffaf55c667f2999b35a67b7f91f24",
    ),
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--game", type=Path, default=Path(__file__).resolve().parents[1] / "game")
    parser.add_argument("--source", type=Path, help="Read the original .png and .svg from this folder offline")
    args = parser.parse_args()
    dest = args.game / "art/livery_titles"
    if not (args.game / "project.godot").is_file():
        raise SystemExit("Expected a Harbourlight project directory")
    dest.mkdir(parents=True, exist_ok=True)
    for out, (remote, digest) in MARKS.items():
        target = dest / out
        if target.exists():
            data = target.read_bytes()
        elif args.source:
            data = (args.source / Path(remote).name).read_bytes()
        else:
            req = Request("https://upload.wikimedia.org/wikipedia/commons/" + remote,
                          headers={"User-Agent": "Harbourlight/1 (github.com/LysanderPhong/Harbourlight)"})
            with urlopen(req, timeout=30) as response:
                data = response.read(1024 * 1024)
        if hashlib.sha256(data).hexdigest() != digest:
            raise SystemExit(f"Unexpected content for {out}. Check the source before replacing it.")
        if not target.exists():
            with target.open("xb") as stream:
                stream.write(data)
        print("Verified", out)


if __name__ == "__main__":
    main()
