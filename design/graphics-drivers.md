# Graphics drivers: Windows on DX12, Linux on Vulkan (Nov 14, Rauel)

## Why
A Radeon RX 5500 XT (8 GB) crashed at the main menu on every launch. Its
logs (`%APPDATA%\Godot\app_userdata\Overscale RC\logs`) all end with
`Vulkan device was lost`: the AMD Vulkan driver, not the game. A 7900 GRE
did the same now and then. Godot itself moved Windows to DX12 by default in
4.6 for this reason.

## What the builds use
| Build | First choice | If that can't start |
|---|---|---|
| Windows (`Windows Early Access`, `Windows Demo`) | DX12 | Vulkan, then OpenGL |
| Linux (`Linux Early Access`, `Linux Demo`) | Vulkan | OpenGL |
| The Windows build under Proton | DX12, which Proton turns into Vulkan | Vulkan, then OpenGL |

- The one setting: `project.godot`, `[rendering]`,
  `rendering_device/driver.windows="d3d12"`. The fallbacks are the engine's
  own (`fallback_to_vulkan`, `fallback_to_opengl3`, both on by default).
- This also makes the Godot editor use DX12 for this project on Windows.
- DX12 needs no extra files: each Windows build is still one exe.
- To force a driver for a test, start the game from a command prompt:
  `OverscaleRC.exe --rendering-driver vulkan` (or `d3d12`, or
  `opengl3 --rendering-method gl_compatibility`).

## Linux builds
`godot --headless --path . --export-release "Linux Early Access" build/linux/OverscaleRC.x86_64`
and the same with `"Linux Demo"` and `build/linux_demo/`. They need
`linux_release.x86_64` in the export templates folder. The Demo's smaller
lists (`tools/release/demo_trim.py --write`) are written to both Demo
presets. The GitHub workflow still makes the Windows builds only.

Checked Nov 14: the Linux Demo build starts and reaches the main menu
(on a machine with no Vulkan, so it also showed the fall to OpenGL).
TEST NEEDED on real hardware: DX12 on Windows, Vulkan in the Linux build.

## Not covered yet: a driver that starts and then crashes
The engine's fallbacks only help when a driver cannot start. A safety net
for a driver that starts and then crashes (what the RX 5500 XT did) is
written and tested on the branch `render-guard` (`scripts/render_guard.gd`),
waiting for Rauel's OK because it adds an autoload.
