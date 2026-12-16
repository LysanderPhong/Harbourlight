"""Prepare a standalone planner using the game's actual line, stop and routing code."""
from pathlib import Path
from argparse import ArgumentParser
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "game"
OUTPUT = ROOT / ".build" / "tram"
RESOURCES = [
    "scripts/ding.gd", "scripts/tramway.gd", "scripts/tram_map.gd",
    "art/plan.png", "art/plan.png.import", "world/ding_routes.hkd",
    "ui/regular.otf", "ui/regular.otf.import", "ui/strong.otf", "ui/strong.otf.import",
]


def prepare():
    for source in ["planner.gd", "project.godot", "planner.tscn", *RESOURCES]:
        base = GAME if source in RESOURCES else ROOT / "preview"
        target = OUTPUT / source
        target.parent.mkdir(exist_ok=True, parents=True)
        shutil.copyfile(base / source, target)


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--test", action="store_true")
    parser.add_argument("--prepare-only", action="store_true")
    args = parser.parse_args()
    prepare()
    if args.prepare_only:
        print(OUTPUT)
        return
    engine = [args.godot, "--path", str(OUTPUT)]
    subprocess.run([*engine, "--headless", "--import"], timeout=180, check=True)
    if args.test:
        result = subprocess.run(
            [*engine, "--headless", "--", "--smoke-tram"], timeout=60, check=True,
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, encoding="utf-8", errors="replace",
        )
        print(result.stdout)
        if "Tram smoke OK:" not in result.stdout or "ERROR:" in result.stdout:
            raise SystemExit("Tram checks did not finish cleanly")
    else:
        subprocess.run(engine, check=True)


if __name__ == "__main__":
    main()
