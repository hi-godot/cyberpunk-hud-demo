# Friction Log: Cyberpunk HUD Build

**Date**: 2026-04-15
**Exercise**: Build a full cyberpunk HUD + pause menu in `test_project/` using only MCP tools.
**Purpose**: Stress-test UI, theme, animation, input, autoload, and signal tools under real composition pressure.

## Summary

Built a cyberpunk-styled HUD with health/shield bars, ability cooldowns, ammo counter, log feed, and a full pause menu with settings panel. All authored via MCP tools -- zero hand-edited `.tscn`/`.tres`/`project.godot`.

**Approximate MCP calls by family:**
- `node_*`: ~15 (create, reparent, set_property, delete)
- `ui_build_layout`: 6 calls (TopLeft, TopRight, BottomLeft, BottomRight, LogFeed, PauseOverlay)
- `theme_*`: 12 calls (1 create + 7 styleboxes + 4 colors + 2 font sizes + 2 constants + 1 apply)
- `animation_*`: 12 calls (1 player_create + 4 create_simple + 2 create + 3 add_property_track + 1 add_method_track + 1 set_autoplay)
- `input_map_*`: 9 calls (3 add_action + 6 bind_event)
- `script_*`: 4 calls (2 create + 2 attach)
- `autoload_*`: 1 call (add)
- `signal_*`: 2 calls (both failed -- deliberate poke)
- `scene_*`: ~8 calls (create, open, save, get_hierarchy)
- `batch_execute`: 1 call (7 node_create ops)
- `editor_*`: ~6 calls (state, screenshot, logs)

**Where composers held up**: `ui_build_layout` handled all static layout including 13-node deeply nested PauseOverlay in one atomic call. `animation_create_simple` handled multi-target tweens (same node different properties) and multi-tween clips cleanly. `theme_*` covered all standard slots.

**Where I fell back to low-level**: `animation_add_property_track` for multi-keyframe shake animation (3+ keyframes per track). `node_set_property` for all `theme_override_*` properties. `animation_add_method_track` for method-call tracks.

---

## Friction Entries

### 1. `theme_create` fails if parent directory doesn't exist
- **Tool**: `theme_create`
- **What I tried**: `theme_create res://themes/cyberpunk.tres` when `themes/` dir didn't exist
- **What happened**: Error 19 (ERR_FILE_NOT_FOUND or ERR_FILE_CANT_WRITE)
- **What I wanted**: Auto-create parent directories
- **Workaround**: Call `filesystem_write_text res://themes/.gitkeep` first to create the directory
- **Proposed tool change**: `theme_create` (and other file-creating tools) should `DirAccess.make_dir_recursive_p()` before saving

### 2. Can't rename scene root via `node_rename`
- **Tool**: `node_rename`
- **What I tried**: Rename `/cyberpunk_hud` (scene root) to `HUD`
- **What happened**: `INVALID_PARAMS: Cannot rename the scene root`
- **What I wanted**: Scene root renamed to `HUD`
- **Workaround**: Worked with the auto-generated name `cyberpunk_hud`
- **Proposed tool change**: Allow renaming the scene root -- Godot's editor UI allows this

### 3. No scene instancing tool
- **Tool**: (missing)
- **What I tried**: Instance `cyberpunk_hud.tscn` into `main.tscn`
- **What happened**: `node_create` only creates by type, not by scene reference. No `scene_instance` or similar tool exists.
- **What I wanted**: `node_create` with a `scene_path` parameter, or a dedicated `scene_instance` tool
- **Workaround**: Created a runtime loader script (`hud_loader.gd`) that `preload`s and `instantiate`s the scene
- **Proposed tool change**: Add a `scene_instance` tool or extend `node_create` with an optional `scene_path` parameter

### 4. `editor_screenshot` game view fails
- **Tool**: `editor_screenshot`
- **What I tried**: `editor_screenshot source="game"` while the project was running
- **What happened**: Error: `'source'` (KeyError-style)
- **What I wanted**: Screenshot of the running game view
- **Workaround**: No workaround -- could only capture the editor viewport, which doesn't show the CanvasLayer HUD
- **Proposed tool change**: Fix the `source="game"` path in the screenshot handler

### 5. `theme_set_stylebox_flat` only supports uniform borders
- **Tool**: `theme_set_stylebox_flat`
- **What I tried**: Wanted thick bottom border + thin top border for a neon underline effect
- **What happened**: Only `border_width` (uniform all sides) is available
- **What I wanted**: `border_width_top`, `border_width_bottom`, `border_width_left`, `border_width_right`
- **Workaround**: Used uniform border width
- **Proposed tool change**: Add per-side border width parameters (StyleBoxFlat supports this natively via `border_width_top/bottom/left/right`)

### 6. `theme_apply` rejects CanvasLayer
- **Tool**: `theme_apply`
- **What I tried**: Apply theme to the scene root (`CanvasLayer`)
- **What happened**: `INVALID_PARAMS: Node /cyberpunk_hud is not a Control or Window (got CanvasLayer)`
- **What I wanted**: Theme applied to cascade to all children
- **Workaround**: Created a `ThemeRoot` (Control, full_rect) under the CanvasLayer, reparented all regions under it, applied theme there
- **Proposed tool change**: Could auto-detect this pattern and suggest the workaround, or `ui_build_layout` could accept a `theme` parameter that auto-wraps

### 7. `ui_build_layout` can't set `theme_override_*` properties
- **Tool**: `ui_build_layout`
- **What I tried**: `"theme_override_colors/font_color": "#00eaff"` in properties dict
- **What happened**: `INVALID_PARAMS: Property 'theme_override_colors/font_color' not found on PanelContainer`
- **What I wanted**: Theme overrides settable in the layout spec
- **Workaround**: Build layout first, then call `node_set_property` for each override
- **Proposed tool change**: Support `theme_override_*` property paths in the layout builder's property coercion

### 8. `signal_connect` can't target autoload singletons (deliberately tested)
- **Tool**: `signal_connect`
- **What I tried**: Both `/root/GameState` and `GameState` as source path
- **What happened**: `INVALID_PARAMS: Source node not found` for both forms
- **What I wanted**: Wire signals from an autoload to a scene node
- **Workaround**: Connected signals in GDScript code (`_ready()` function)
- **Proposed tool change**: `signal_connect` could resolve autoload paths by checking the ProjectSettings autoload registry, not just the edited scene tree

### 9. No `animation_delete` tool
- **Tool**: (missing)
- **What I tried**: Recreate `damage_shake` animation after node paths changed
- **What happened**: `INVALID_PARAMS: Animation 'damage_shake' already exists. Delete it first or choose a different name.`
- **What I wanted**: Delete or overwrite an existing animation clip
- **Workaround**: Created new clips with incremented names (`dmg_shake2`, `dmg_shake3`) -- left stale clips in the library
- **Proposed tool change**: Add `animation_delete` tool. Also consider an `overwrite` parameter on `animation_create`

### 10. `scene_open` reports play mode after stop
- **Tool**: `scene_open`
- **What I tried**: Open a scene immediately after `project_stop` returned success
- **What happened**: `EDITOR_NOT_READY: Editor is in play mode — stop the game first` even though `editor_state` showed `is_playing: false`
- **What I wanted**: Scene opens after stop completes
- **Workaround**: Wait 3-5 seconds and retry
- **Proposed tool change**: Readiness gating should wait for the play-state transition to fully settle, or `scene_open` should internally retry

### 11. No per-side border/corner/margin in `theme_set_stylebox_flat`
- **Tool**: `theme_set_stylebox_flat`
- **What I tried**: Needed asymmetric content margins (more padding top for header areas)
- **What happened**: Only `content_margin` (uniform) available, same for `corner_radius` and `border_width`
- **What I wanted**: `content_margin_top`, `content_margin_bottom`, `corner_radius_top_left`, etc.
- **Workaround**: Used uniform values
- **Proposed tool change**: Expose per-side parameters -- StyleBoxFlat supports all of these natively

### 12. Stale animation tracks after layout restructuring
- **Tool**: `animation_*`
- **What I tried**: Restructured node tree (moved HealthBar deeper), existing animation tracks still pointed at old paths
- **What happened**: Animations silently target non-existent paths at runtime (no error, just no effect)
- **What I wanted**: Either a way to update track paths, or a validation tool that flags broken track references
- **Workaround**: Recreated animations with new names (see #9) pointing at new paths
- **Proposed tool change**: Add `animation_update_track_path` or a `animation_validate` tool that checks track paths resolve

---

## Deliberate Poke Checklist

| # | Poke | Result |
|---|------|--------|
| 1 | `ui_build_layout` can't express `theme_override_*` | **Confirmed** -- falls back to `node_set_property` |
| 2 | StyleBoxFlat uniform-side limitation | **Confirmed** -- no per-side border width |
| 3 | Tween coercion on `self_modulate`, `custom_minimum_size` | **Works** -- hex strings for Color, dict for Vector2 both coerce correctly |
| 4 | `animation_create_simple` duplicate-target | **Partial** -- same node + different property works fine; only same node + same property is rejected (better than expected) |
| 5 | Animating stylebox property inside theme resource | **Not tested** -- used `self_modulate` on ProgressBar as planned workaround |
| 6 | `signal_connect` target form for autoloads | **Both forms fail** -- neither `/root/GameState` nor bare `GameState` resolves |
| 7 | `input_map_bind_event` modifiers + multiple bindings | **Works** -- Shift+E and plain E coexist on `ability_2`, `input_map_list` shows both correctly |
| 8 | `animation_create_simple` with many concurrent tweens | **Works** -- tested 2 tweens on same node (different properties) in one call |
| 9 | Atomic undo across `batch_execute` | **Works** -- 7-node batch created atomically with `undoable: true` |
| 10 | Scene instancing gap | **Confirmed** -- no MCP tool for instancing a scene into another scene |
| 11 | Theme apply before vs after children | **Moot** -- theme applied to empty container first, children added after; cascade worked once children existed |

---

## Tests That Should Exist But Don't

These gaps were surfaced by the exercise:

1. **Multi-track composer test**: `animation_create_simple` with 2+ tweens targeting the same node but different properties
2. **Theme cascade + override interplay**: Apply theme to parent, then set `theme_override_*` on a child, verify both apply
3. **`signal_connect` to autoload**: Test and document the error clearly (currently generic "not found")
4. **Realistic `batch_execute` workflow**: batch that creates nodes + sets properties + applies anchor presets as sub-commands
5. **`theme_create` missing directory**: Test error path and verify error message is actionable
6. **`editor_screenshot source="game"`**: Integration test for game-view capture
7. **Deep `ui_build_layout` undo**: 10+ node deep tree, verify single Ctrl+Z undoes the whole tree
8. **Scene instancing workflow**: Document the gap and test the runtime-loader workaround pattern

---

## Files Created

| File | Method | Description |
|------|--------|-------------|
| `cyberpunk_hud.tscn` | `scene_create` + MCP tools | HUD scene with all regions |
| `themes/cyberpunk.tres` | `theme_create` + `theme_set_*` | Full cyberpunk theme |
| `autoload/game_state.gd` | `script_create` | GameState singleton |
| `cyberpunk_hud.gd` | `script_create` | HUD controller script |
| `hud_loader.gd` | `script_create` | Runtime scene instancing workaround |
| `project.godot` | `autoload_add` + `input_map_*` | Modified: autoload + 3 input actions |
