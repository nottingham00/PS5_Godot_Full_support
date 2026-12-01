# PS5 Game Porting Template

A minimal Godot 4 project pre-configured for the Godot PS5 port.

## How to port your game to PS5

1. Copy this folder and rename it to your game name.
2. Build your game in Godot 4.7+ using the **Compatibility (gl_compatibility)** renderer.
3. Export a PCK:
   ```
   godot --headless --path . --script res://make_pack.gd
   ```
   (or use Godot's Export -> PCK)
4. Bundle it for the console:
   ```
   python3 make_ps5_bundle.py game.pck ./release --name mygame
   ```
5. Install the PS5 homebrew (`PPSA99847`/`PPSA99848`) on a jailbroken PS5.
6. Copy the `GodotPS5/` contents from the bundle zip to `/data/GodotPS5/` on the console.
7. Set `launch.txt` to your `.pck` filename and restart.

## Notes
- Renderer must be `gl_compatibility` (GLES3) — Vulkan/Forward+ is not supported on PS5.
- Keep 2D default gravity 980 and 3D gravity 9.8 (already set).
- DualSense input: use `Input` / `JOY_BUTTON_*` / `JOY_AXIS_*` as in the samples.
- Buffered logging: leave `/data/GodotPS5/m26_log_mode.txt` absent for 60 FPS.

## 2D performance tips (many entities)
- Use `MultiMeshInstance2D` for identical sprites to reduce draw calls (see `samples/2d-stress`).
- Avoid per-frame `print()` in `_process` — logging stalls the render thread even when buffered.
- Prefer object pooling over `instantiate()`/`queue_free()` in hot loops.
- Keep `present_mode.txt` absent (VSync) for stable 60 FPS; only use "immediate" for A/B testing.