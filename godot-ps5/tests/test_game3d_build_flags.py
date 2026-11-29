#!/usr/bin/env python3
"""M29 regression: game3d must broaden 3D support without re-admitting bad modules."""
from pathlib import Path

root = Path(__file__).resolve().parents[1]
build = (root / "scripts/build-engine.sh").read_text()
workflow = (root.parent / ".github/workflows/build-godot-ps5-game3d.yml").read_text()

assert '  game3d)' in build
assert "GODOT_MODULE_SET='game3d'" in workflow or 'GODOT_MODULE_SET: game3d' in workflow
assert 'GODOT_PS5_GAME3D_MODULE_SET_ENABLED=1' in build

# Needed by real 3D games: runtime glTF/texture compression, shaders,
# navigation, level building helpers, scripting data and audio decoders.
for flag in ('module_gltf_enabled=yes',
             'module_meshoptimizer_enabled=yes',
             'module_basis_universal_enabled=yes',
             'module_ktx_enabled=yes',
             'module_visual_shader_enabled=yes',
             'module_navigation_3d_enabled=yes',
             'module_gridmap_enabled=yes',
             'module_csg_enabled=yes',
             'module_noise_enabled=yes',
             'module_regex_enabled=yes',
             'module_zip_enabled=yes',
             'module_ogg_enabled=yes',
             'module_vorbis_enabled=yes',
             'module_mp3_enabled=yes',
             'module_freetype_enabled=yes',
             'module_godot_physics_2d_enabled=yes',
             'module_godot_physics_3d_enabled=yes',
             'disable_advanced_gui=no'):
    assert flag in build, flag

# Known PS5 link breakers / out-of-scope modules must stay excluded.
for flag in ('module_raycast_enabled=no',
             'module_jolt_physics_enabled=no',
             'module_lightmapper_rd_enabled=no',
             'module_xatlas_unwrap_enabled=no',
             'module_vhacd_enabled=no',
             'module_openxr_enabled=no',
             'module_webxr_enabled=no',
             'module_mobile_vr_enabled=no',
             'disable_xr=yes',
             'module_mono_enabled=no'):
    assert flag in build, flag

# The manual CI job must actually compile, inspect and sign the wider set.
assert 'GODOT_PS5_M29_GAME3D_ARCHIVES_OK' in workflow
assert 'libmodule_gltf.' in workflow
assert 'libmodule_visual_shader.' in workflow
assert 'libmodule_navigation_3d.' in workflow
assert 'libmodule_ogg.' in workflow
assert "contentVersion='01.000.023'" in workflow
assert 'Godot-PS5-M29-GAME3D-v0.4.0-PS5-HARDWARE-UNTESTED' in workflow
assert 'PS5-HARDWARE-UNTESTED' in workflow
assert 'workflow_dispatch:' in workflow  # manual, never blocks the stable 2D title

print('PASS: M29 game3d broadens real 3D game support while excluding link breakers')
