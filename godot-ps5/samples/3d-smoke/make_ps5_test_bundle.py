#!/usr/bin/env python3
"""Generate a PS5-ready M28 3D ZIP from a host-validated Godot 4.7.2 PCK."""
from pathlib import Path
import argparse
import hashlib
import struct
import zipfile


def bundle(pack: Path, out: Path) -> tuple[Path, str]:
    data = pack.read_bytes()
    if len(data) < 64 or data[:4] != b"GDPC":
        raise ValueError("not a Godot PCK")
    fmt, major, minor = struct.unpack_from("<III", data, 4)
    if not (2 <= fmt <= 4 and major == 4 and minor == 7):
        raise ValueError(f"unsupported Godot PCK: format={fmt} Godot={major}.{minor}")
    out.mkdir(parents=True, exist_ok=True)
    digest = hashlib.sha256(data).hexdigest()
    result = out / "GodotPS5-3D-SMOKE-TEST.zip"
    readme = (
        "GODOT PS5 M28: REAL Godot 4.7.2 GLES3 3D acceptance.\n"
        "REQUIRES the experimental 3D TESTBUILD of PPSA99847 (GODOT_MODULE_SET=3d or game3d).\n"
        "The released v0.2.10 title has 3D compiled out and CANNOT run this PCK.\n"
        "Extract this ZIP, then copy GodotPS5/* to /data/GodotPS5/.\n"
        "The included launch.txt selects 3d-smoke.pck.\n"
        "Expect a rotating magenta cube, a directional light, a blue ground and\n"
        "a green sphere falling under original GodotPhysics3D gravity onto it.\n"
        "Press DualSense X to switch the cube to cyan and back.\n"
        "Read /data/GodotPS5/gles3-stdout.log for 3D_SCENE_READY,\n"
        "3D_CONTACT_OK and 3D_TEST_PASS (or 3D_FAIL_* with a reason).\n"
        "Read /data/GodotPS5/gles3-runtime.log for GODOT_RETURN=0 and EGL_CLOSED.\n"
        "Delete launch.txt to restore the bundled game after testing.\n"
        "This fixture is PS5-HARDWARE-UNTESTED even when the host CI is green.\n"
    )
    with zipfile.ZipFile(result, "w", zipfile.ZIP_DEFLATED, compresslevel=7) as z:
        z.writestr("GodotPS5/games/3d-smoke.pck", data)
        z.writestr("GodotPS5/launch.txt", "3d-smoke.pck\n")
        z.writestr("GodotPS5/M28-3D-README.txt", readme)
        z.writestr("GodotPS5/3d-smoke.sha256", f"{digest}  games/3d-smoke.pck\n")
    with zipfile.ZipFile(result) as z:
        assert z.testzip() is None
        assert z.read("GodotPS5/games/3d-smoke.pck") == data
        assert z.read("GodotPS5/launch.txt") == b"3d-smoke.pck\n"
    return result, digest


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("pack", type=Path)
    parser.add_argument("out", type=Path)
    params = parser.parse_args()
    path, digest = bundle(params.pack, params.out)
    print("GODOT_PS5_3D_BUNDLE_READY", path, "sha256=", digest)
