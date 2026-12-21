"""Restore the two versioned data packs into a clean Harbourlight checkout."""
from argparse import ArgumentParser
from hashlib import sha256
from pathlib import Path, PurePosixPath
from shutil import copyfileobj
from zipfile import ZipFile

GAME = Path(__file__).resolve().parents[1] / "game"
PACKS = {
    "Harbourlight-0.9.9.1-Assets.zip": (
        "ae9802931e783eff789fcae4fa7f26ccb2ab37ce6b8c1fb353ba6ccaa039c3a3",
        {"models", "art", "audio", "people"},
    ),
    "Harbourlight-0.9.9.1-World.zip": (
        "351dc88a7eeee1b8194bee8dd3a10334b967d912f00a3623b594640da85ed69a",
        {"world"},
    ),
}


def digest(path):
    h = sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="Folder containing both release ZIPs")
    flags = parser.parse_args()
    for name, (expected, _) in PACKS.items():
        path = flags.directory / name
        if not path.is_file() or digest(path) != expected:
            raise SystemExit(f"Missing or incorrect SHA256: {path}")
    for name, (_, roots) in PACKS.items():
        added = 0
        skipped = 0
        with ZipFile(flags.directory / name) as pack:
            for entry in pack.infolist():
                if entry.is_dir():
                    continue
                key = PurePosixPath(entry.filename)
                dest = GAME.joinpath(*key.parts)
                if key.parts[0] not in roots or ".." in key.parts or not dest.resolve().is_relative_to(GAME):
                    raise SystemExit(f"Unexpected path: {key}")
                if dest.exists():
                    skipped += 1
                    continue
                dest.parent.mkdir(parents=True, exist_ok=True)
                with pack.open(entry) as data, dest.open("xb") as file:
                    try:
                        copyfileobj(data, file, length=1024 * 1024)
                    except BaseException:
                        file.close()
                        dest.unlink()
                        raise
                added += 1
        print(f"{name}: {added} added, {skipped} existing files kept")


if __name__ == "__main__":
    main()
