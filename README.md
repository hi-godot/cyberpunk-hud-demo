# Cyberpunk HUD demo

<p align="center">
  <img src="docs/signal.webp" alt="The early 2026 HUD wipes into Signal, the December 2026 rebuild with a moving skyline, radar, and ability controls" width="800"><br>
  <em>From the original HUD to Signal, built in Godot with <a href="https://github.com/hi-godot/godot-ai">Godot AI</a>.</em>
</p>

## Play Signal (v4)

Import [project.godot](project.godot) in Godot 4.6 or later and press **F5**. The project starts in autoplay and runs without plugins.

Press **Q**, **E**, or **R** or click an ability to take control. Press **Space** to switch between manual play and autoplay. The radar, vital signs, credit balance, and system log stay active in both modes.

| Key | Ability | Effect | Recharge |
| --- | --- | --- | --- |
| Q | Pulse | Sends a scan ring across the skyline | 1.2 s |
| E | Barrier | Raises a barrier and adds temporary shield charge | 1.8 s |
| R | Surge | Accelerates the road lights | 3 s |

## Compare the four versions

In [main.tscn](main.tscn), select **HUDLoader**, choose **Hud Version** in the Inspector, and run the project again. You can also open any scene below and press **F6**.

| Scene | What changed |
| --- | --- |
| [v1](hud_v1.tscn) | Health and shield bars, ammo counter, and minimap placeholder |
| [v2](hud_v2.tscn) | Terminal styling, corner brackets, barcode, QR block, and log feed |
| [v3](hud_v3.tscn) | Radar sweep, circular cooldowns, crosshair, scanlines, and low-health pulse |
| [v4 · Signal](hud_v4.tscn) | A new scene with a moving highway, compass, radar contacts, and playable abilities |

## How it works

Godot draws the city and instruments in code. In v4, [Skyline](scripts/v4/skyline.gd) draws the city once. [Transit](scripts/v4/transit.gd) animates traffic, lane markers, and ability effects. [Signal](scripts/v4/signal.gd) tracks input and cooldowns, while [Interface](scripts/v4/interface.gd) draws the instruments and scrolls the log.

Claude Code built the first three versions with Godot AI. The [friction log](docs/friction-log-cyberpunk-hud.md), [v2 prompt](docs/prompt-hud-v2.md), and [v3 prompt](docs/prompt-hud-v3.md) document that process. Codex rebuilt v4 from the early demo footage using Godot AI in Godot 4.8.
