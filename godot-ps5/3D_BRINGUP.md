# M28/M29 — experimental 3D bring-up on the PS5 GLES3 runtime

**Status: source-complete, host-testable, PS5 HARDWARE UNTESTED.** This is an
engineering path to 3D-capable TESTBUILDs, not a claim that 3D works yet.
M28 proves the minimal renderer/physics path; M29 adds a broader `game3d`
profile aimed at real 3D games.

## What changed

1. `scripts/build-engine.sh` gained a third, opt-in module set:
   `GODOT_MODULE_SET=3d`. It keeps the known-good `smoke` (2D) path byte-for-byte
   intact. The new set:
   - clears `disable_3d` so Godot's original 3D scene/renderer code is compiled;
   - enables `module_godot_physics_3d_enabled=yes` so `RigidBody3D`,
     `StaticBody3D`, gravity and `body_entered` are real engine physics;
   - explicitly disables Raycast/Embree, Jolt, lightmapper, xatlas, VHACD and
     all XR modules. Those optional modules are what made the old
     `GODOT_MODULE_SET=full` attempt fail at the final PS5 link;
   - requires `GODOT_PS5_GLES3_ARCHIVES=1`, so 3D is never silently built
     against the dummy renderer;
   - still allows the already-proven Physics2D, FreeType and AudioOut opt-ins.

2. `.github/workflows/build-godot-ps5-3d.yml` is a self-contained TESTBUILD
   pipeline: host-test the fixture with official Godot 4.7.2, build the real
   PS5 engine archives, verify the module manifests, stage `PPSA99847`, link
   and sign, then publish an artifact for hardware testing. It never touches
   the released v0.2.10 source or binary.

3. `samples/3d-smoke/` is a real Godot 4.7.2 project (`3d-smoke.pck`) with
   `Camera3D`, `DirectionalLight3D`, `MeshInstance3D`/`BoxMesh`/`SphereMesh`
   and genuine 3D rigid-body gravity/contact. It has a host acceptance
   (`GODOT_PS5_3D_TEST_PASS`) and PS5 log markers.

4. `tests/test_3d_build_flags.py` and `tests/test_3d_smoke_fixture.py` lock the
   module exclusions, CI wiring and PCK bundling down without needing a PS5.

5. **M29 `GODOT_MODULE_SET=game3d`** is a broader, manually triggered profile
   for real 3D games. On top of the M28 base it adds runtime glTF + meshopt,
   BasisU/KTX2, `VisualShader3D`, `Navigation3D`, `GridMap`, `CSG`, `FastNoiseLite`,
   regex, ZIP, Ogg/Vorbis/MP3 decoders, FreeType and full advanced GUI. It still
   excludes Embree/Raycast, Jolt, lightmapper, xatlas, VHACD, XR and Mono — the
   code that caused the old `full`-module link failure. Its CI workflow is
   `.github/workflows/build-godot-ps5-game3d.yml` (`workflow_dispatch` only) and
   its regression test is `tests/test_game3d_build_flags.py`.

## Why this should work on the existing PS5 stack

- The DevBridge EGL config already requests a **24-bit depth + 8-bit stencil**
  window surface and an OpenGL 4.6 Core context, so the GLES3 3D renderer's
  default framebuffer has the buffers it needs.
- The existing `DisplayServerPS5` hook installs GLAD's EGL resolver and calls
  `RasterizerGLES3::make_current(true)` before Godot constructs the renderer.
  No second context or native draw path is introduced.
- `vulkan=no` stays correct: the Compatibility renderer's 3D path is GLES3.
- The PS5-specific audio, input, logging and PCK-loading code is untouched.

## Build locally / in CI

```bash
export GODOT_SOURCE=/path/to/godot-4.7.2
export PS5_PAYLOAD_SDK=/path/to/ps5-payload-sdk
export PS5_CLANG=clang-18
export GODOT_MODULE_SET=3d
export GODOT_PS5_GLES3_ARCHIVES=1
export GODOT_PS5_DISPLAY_EXPERIMENT=1
export GODOT_PS5_NATIVE_GLES3=1
export GODOT_PS5_PHYSICS2D=1
export GODOT_PS5_FREETYPE=1
export GODOT_PS5_AUDIOOUT=1
bash godot-ps5/scripts/build-engine.sh
```

For the wider real-game profile, replace the module line with:

```bash
export GODOT_MODULE_SET=game3d
# GODOT_PS5_PHYSICS2D and GODOT_PS5_FREETYPE are already included in game3d.
```

Both workflows run on `ubuntu-24.04` with the pinned Godot 4.7.2 source and
DevBridge revision used by the v0.2.10 2D build. Each publishes the
host-validated `3d-smoke.pck`, the ready-to-copy `GodotPS5-3D-SMOKE-TEST.zip`,
a signed `PPSA99847.zip` TESTBUILD, and link diagnostics. The M29 TESTBUILD is
contentVersion `01.000.023`; the M28 TESTBUILD is `01.000.022`. Both are
**PS5-HARDWARE-UNTESTED** until the acceptance gate below passes.

## Hardware acceptance gate

Install the experimental `PPSA99847` artifact (contentVersion `01.000.022`)
on a jailbroken PS5 firmware 5.10, copy the `GodotPS5` contents from
`GodotPS5-3D-SMOKE-TEST.zip` into `/data/GodotPS5/`, and restart.

Accept **only** if all of the following are true:

- picture shows the rotating cube, lit blue ground and green sphere falling
  and resting on it (not a black screen or a 2D substitute);
- `gles3-stdout.log` has `GODOT_PS5_3D_SCENE_READY`,
  `GODOT_PS5_3D_CONTACT_OK` and `GODOT_PS5_3D_TEST_PASS`;
- `gles3-runtime.log` has `GODOT_RETURN=0`, `NORMAL_SHUTDOWN`, `EGL_CLOSED`;
- X toggles the cube colour (`GODOT_PS5_3D_DUALSENSE_X`);
- no `GODOT_PS5_3D_FAIL_*` marker and no `SCRIPT ERROR`.

If the link fails again, inspect `Godot-PS5-M28-3D-Link-Diagnostics` first:
the intended fix is to keep more optional 3D helper modules **out**, not to
fall back to `GODOT_MODULE_SET=full`.

## Known risks and non-goals

- The PS5's Gallium/AGC driver may reject some GLES3 3D shader constructs or
  have poor performance even with a correct build. This is the main unknown.
- M29 enables runtime glTF/meshopt/BasisU/KTX2, `Navigation3D`, `GridMap`,
  `CSG`, `VisualShader3D` and advanced GUI, but **none of them are
  PS5-hardware-verified**. FBX/glTF *editor import* is still out of scope:
  assets should be imported into the PCK on a host machine.
- Lightmapping, raycast/Embree acceleration, Jolt, VHACD decomposition, XR,
  Mono/C# and Vulkan/Forward+ remain out of scope. Do not assume arbitrary
  third-party 3D games will pass just because this build links.
- Keep 128 KiB buffered logging (`m26_log_mode.txt` absent). Do not compare
  FPS while unbuffered logging is enabled.
- Rollback is the released v0.2.10 `PPSA99847.zip` and the previously chosen
  `launch.txt`/PCKs; nothing in the 3D TESTBUILD rewrites existing saves.
