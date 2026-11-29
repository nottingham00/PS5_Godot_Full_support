# M28 — real Godot 4.7.2 3D smoke fixture

This is an editable Godot 4.7.2 project that exercises the **3D** path of the
GLES3 runtime: a `Node3D` scene tree, `Camera3D`, `DirectionalLight3D`,
`MeshInstance3D` with `BoxMesh`/`SphereMesh`, and real `RigidBody3D` gravity
and `body_entered` contact from `GodotPhysics3D`. There is no native stand-in
geometry and no scripted fall or collision.

## Status

- **Host (official Godot 4.7.2):** pack + run are validated in CI.
- **PS5:** **unverified**. It needs an experimental TESTBUILD compiled with
  `GODOT_MODULE_SET=3d`. The released v0.2.10 `PPSA99847.zip` has
  `disable_3d=yes` and cannot execute this project.

## Host validation

With the official Godot 4.7.2 binary:

```bash
godot --headless --path godot-ps5/samples/3d-smoke --script res://make_pack.gd
godot --headless --main-pack godot-ps5/samples/3d-smoke/3d-smoke.pck --quit-after 1500
```

`gles3-stdout`/console must contain:

```text
GODOT_PS5_3D_PCK_WRITTEN
GODOT_PS5_3D_BOOT
GODOT_PS5_3D_SCENE_READY mesh_count=3
GODOT_PS5_3D_CONTACT_OK
GODOT_PS5_3D_TEST_PASS
```

## PS5 hardware acceptance

1. Install the **experimental 3D TESTBUILD** of `PPSA99847` — either the M28
   `3d` build or the broader M29 `game3d` build (do not replace your
   known-good v0.2.10 install unless you are prepared to roll back).
2. Obtain `GodotPS5-3D-SMOKE-TEST.zip` from the CI artifact
   `GodotPS5-M28-3D-PCK-HARDWARE-ZIP`, or build it yourself from the
   host-validated PCK:

   ```bash
   python3 godot-ps5/samples/3d-smoke/make_ps5_test_bundle.py \
     godot-ps5/samples/3d-smoke/3d-smoke.pck /tmp/m28-release
   ```

3. Extract `GodotPS5-3D-SMOKE-TEST.zip` and copy the **contents** of its
   `GodotPS5` folder to `/data/GodotPS5/` on the console.
   `launch.txt` will contain `3d-smoke.pck`.
4. Launch the homebrew. Expected picture: a magenta cube slowly rotating on
   the left, a blue ground plane and a green sphere falling from above and
   settling on the ground under real 3D physics. Press **X** to turn the cube
   cyan and back.
5. Check `/data/GodotPS5/gles3-stdout.log` for `3D_SCENE_READY`,
   `3D_CONTACT_OK` and `3D_TEST_PASS`. Check
   `/data/GodotPS5/gles3-runtime.log` for `GODOT_RETURN=0`, `NORMAL_SHUTDOWN`
   and `EGL_CLOSED`.

Failure markers are `GODOT_PS5_3D_FAIL_GRAVITY_3D_UNAVAILABLE`,
`..._FLOOR_3D_PASSTHROUGH` and `..._TIMEOUT`; they mean the 3D physics module
or renderer is not functioning and the build must not be called 3D-capable.

To restore a previous game, delete `/data/GodotPS5/launch.txt` and restart.

## Known limits

This proves basic 3D scene rendering and one rigid-body contact only. It does
**not** claim 3D editor import, glTF/FBX, lightmapping, navigation, 3D audio
occlusion, advanced GUI, or arbitrary third-party 3D game compatibility.
Keep the M26 buffered-log rule: do not create
`/data/GodotPS5/m26_log_mode.txt` with `unbuffered` during timing tests.
