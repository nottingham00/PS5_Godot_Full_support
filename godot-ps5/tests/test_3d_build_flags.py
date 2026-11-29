#!/usr/bin/env python3
"""M28 regression: the opt-in 3D module set must stay minimal and explicit."""
from pathlib import Path

root = Path(__file__).resolve().parents[1]
build = (root / "scripts/build-engine.sh").read_text()
workflow = (root.parent / ".github/workflows/build-godot-ps5-3d.yml").read_text()

# The proven 2D path is preserved verbatim; 3D is a separate opt-in.
assert 'disable_3d=yes' in build
assert '  3d)' in build
assert '  game3d)' in build
assert 'disable_3d=no' in build
assert 'module_godot_physics_3d_enabled=yes' in build
assert 'module_raycast_enabled=no' in build
assert 'module_jolt_physics_enabled=no' in build
assert 'module_lightmapper_rd_enabled=no' in build
assert 'module_xatlas_unwrap_enabled=no' in build
assert 'module_vhacd_enabled=no' in build
assert 'module_openxr_enabled=no' in build
assert 'module_webxr_enabled=no' in build
assert 'module_mobile_vr_enabled=no' in build
assert 'GODOT_PS5_3D_MODULE_SET_ENABLED=1' in build
assert '"GODOT_MODULE_SET=$module_set requires GODOT_PS5_GLES3_ARCHIVES=1"' in build
assert 'GODOT_MODULE_SET must be smoke, 3d, game3d or full' in build
assert '!= "smoke" && "$module_set" != "3d"' in build

# CI must build the real engine, verify the archives and host-run the 3D PCK.
assert "GODOT_MODULE_SET: '3d'" in workflow
assert "GODOT_PS5_NATIVE_GLES3: '1'" in workflow
assert 'GODOT_PS5_M28_3D_AND_PHYSICS_ARCHIVES_OK' in workflow
assert '3d-smoke.pck' in workflow
assert 'GodotPS5-M28-3D-PCK-HARDWARE-ZIP' in workflow
assert 'GODOT_PS5_3D_TEST_PASS' in workflow
assert "contentVersion='01.000.022'" in workflow
assert 'PS5-HARDWARE-UNTESTED' in workflow

print('PASS: M28 3D build path is opt-in, Embree/Jolt-free and CI-verified')
