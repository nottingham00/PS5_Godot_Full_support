#!/usr/bin/env python3
"""Package a Godot PCK into a PS5-ready bundle zip."""
import argparse
import hashlib
import struct
import sys
import zipfile
from pathlib import Path

def bundle(pck: Path, out_dir: Path, game_name: str = "game") -> tuple[Path, str]:
    out_dir.mkdir(parents=True, exist_ok=True)
    data = pck.read_bytes()
    digest = hashlib.sha256(data).hexdigest()
    zip_path = out_dir / ("GodotPS5-" + game_name.upper() + "-GAME.zip")
    with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("GodotPS5/games/" + game_name + ".pck", data)
        z.writestr("GodotPS5/launch.txt", game_name + ".pck\n")
        z.writestr("GodotPS5/" + game_name + ".sha256", digest + "\n")
        z.writestr("GodotPS5/M28-3D-README.txt" if False else "GodotPS5/README.txt",
                   "PS5 Godot game bundle: " + game_name + "\n"
                   "Copy the GodotPS5 folder contents to /data/GodotPS5/ on the console.\n"
                   "Set launch.txt to " + game_name + ".pck then restart the homebrew.\n")
    return zip_path, digest

def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("pck")
    ap.add_argument("out_dir")
    ap.add_argument("--name", default="game")
    args = ap.parse_args()
    result, digest = bundle(Path(args.pck), Path(args.out_dir), args.name)
    print("PS5_GAME_BUNDLE_READY", result, "sha256=", digest)
    return 0

if __name__ == "__main__":
    sys.exit(main())