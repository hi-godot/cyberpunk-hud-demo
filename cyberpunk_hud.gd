extends CanvasLayer

@onready var health_bar: ProgressBar = $ThemeRoot/TopLeft/HealthGroup/HealthContent/HealthBar
@onready var health_val: Label = $ThemeRoot/TopLeft/HealthGroup/HealthContent/HpHeader/HealthVal
@onready var shield_bar: ProgressBar = $ThemeRoot/TopLeft/HealthGroup/HealthContent/ShieldBar
@onready var shield_val: Label = $ThemeRoot/TopLeft/HealthGroup/HealthContent/ShHeader/ShieldVal
@onready var ammo_label: Label = $ThemeRoot/BottomRight/AmmoGroup/AmmoContent/AmmoCount
@onready var pause_overlay: Control = $ThemeRoot/PauseOverlay
@onready var ap: AnimationPlayer = $AP

var cd_labels: Array[Label] = []
var state_labels: Array[Label] = []
var ability_nodes: Array[Control] = []
var log_labels: Array[Label] = []
var _game_state: Node

const _ABILITY_ACCENT_COLORS: Array[Color] = [
	Color(0.0, 0.918, 1.0, 1.0),    # cyan
	Color(1.0, 0.176, 0.584, 1.0),  # magenta
	Color(1.0, 0.306, 0.306, 1.0),  # red
]
const _COOLDOWN_DIM := Color(0.227, 0.251, 0.333, 1.0)
const _CREDIT_SPEND := Color(1.0, 0.42, 0.18, 1.0)  # orange flash
const _CREDIT_GAIN := Color(0.22, 1.0, 0.08, 1.0)   # green flash

func _ready() -> void:
	_game_state = get_node("/root/GameState")
	cd_labels = [
		$ThemeRoot/BottomLeft/AbilityBar/Ability1/CD1,
		$ThemeRoot/BottomLeft/AbilityBar/Ability2/CD2,
		$ThemeRoot/BottomLeft/AbilityBar/Ability3/CD3,
	]
	state_labels = [
		$ThemeRoot/BottomLeft/AbilityBar/Ability1/State1,
		$ThemeRoot/BottomLeft/AbilityBar/Ability2/State2,
		$ThemeRoot/BottomLeft/AbilityBar/Ability3/State3,
	]
	ability_nodes = [
		$ThemeRoot/BottomLeft/AbilityBar/Ability1,
		$ThemeRoot/BottomLeft/AbilityBar/Ability2,
		$ThemeRoot/BottomLeft/AbilityBar/Ability3,
	]
	log_labels = [
		$ThemeRoot/LogFeed/LogPanel/Messages/Log1,
		$ThemeRoot/LogFeed/LogPanel/Messages/Log2,
		$ThemeRoot/LogFeed/LogPanel/Messages/Log3,
		$ThemeRoot/LogFeed/LogPanel/Messages/Log4,
		$ThemeRoot/LogFeed/LogPanel/Messages/Log5,
	]
	_game_state.health_changed.connect(_on_health_changed)
	_game_state.shield_changed.connect(_on_shield_changed)
	_game_state.ammo_changed.connect(_on_ammo_changed)
	if _game_state.has_signal("credits_changed"):
		_game_state.credits_changed.connect(_on_credits_changed)
	_game_state.ability_cooldown_changed.connect(_on_cooldown_changed)
	_game_state.damage_taken.connect(_on_damage_taken)
	if _game_state.has_signal("hp_direct_hit"):
		_game_state.hp_direct_hit.connect(_on_hp_direct_hit)
	_game_state.log_message.connect(_on_log_message)
	health_bar.value = _game_state.health
	health_val.text = str(int(_game_state.health))
	shield_bar.value = _game_state.shield
	shield_val.text = str(int(_game_state.shield))
	if "credits" in _game_state:
		ammo_label.text = _format_credits(_game_state.credits)
	else:
		ammo_label.text = str(_game_state.ammo)
	if ap.has_animation("hud_fade_in"):
		ap.play("hud_fade_in")
	if ap.has_animation("cursor_blink"):
		ap.queue("cursor_blink")
	_start_hp_breathe()
	_start_shield_breathe()

func _start_hp_breathe() -> void:
	# Idle breathe on alpha only — independent of dmg_flash (self_modulate RGB)
	# and _on_hp_direct_hit (tweens style bg_color + position).
	var breathe := create_tween().set_loops()
	breathe.set_trans(Tween.TRANS_SINE)
	breathe.tween_property(health_bar, "modulate:a", 0.85, 1.25)
	breathe.tween_property(health_bar, "modulate:a", 1.0, 1.25)

func _start_shield_breathe() -> void:
	# Gentle "healthy shield" tint drift from the scene's violet toward near-
	# white and back. self_modulate multiplies the stylebox fill so the cyan
	# underlying color stays intact; only the perceived saturation pulses.
	var base := Color(0.7, 0.4, 1.0, 1.0)
	var bright := Color(0.95, 0.82, 1.0, 1.0)
	var breathe := create_tween().set_loops()
	breathe.set_trans(Tween.TRANS_SINE)
	breathe.tween_property(shield_bar, "self_modulate", bright, 1.6)
	breathe.tween_property(shield_bar, "self_modulate", base, 1.6)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_toggle_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ability_1"):
		_game_state.use_ability(0)
		_shake_ability(0)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ability_2"):
		_game_state.use_ability(1)
		_shake_ability(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ability_3"):
		_game_state.use_ability(2)
		_shake_ability(2)
		get_viewport().set_input_as_handled()

func _toggle_pause() -> void:
	var is_paused := not pause_overlay.visible
	pause_overlay.visible = is_paused
	get_tree().paused = is_paused
	if is_paused and ap.has_animation("pause_slide_in"):
		ap.play("pause_slide_in")

func _on_health_changed(value: float, max_value: float) -> void:
	health_bar.max_value = max_value
	health_bar.value = value
	health_val.text = str(int(value))

func _on_shield_changed(value: float, max_value: float) -> void:
	shield_bar.max_value = max_value
	shield_bar.value = value
	shield_val.text = str(int(value))

func _on_ammo_changed(value: int) -> void:
	# Legacy path; only fires if nothing else is driving ammo_label.
	# When GameState.credits_changed is wired, _on_credits_changed wins.
	if not (_game_state != null and "credits" in _game_state):
		ammo_label.text = str(value)

func _on_credits_changed(value: int, delta: int) -> void:
	ammo_label.text = _format_credits(value)
	# Brief color flash: orange for debit, green for top-up.
	var flash := _CREDIT_SPEND if delta < 0 else _CREDIT_GAIN
	ammo_label.modulate = flash
	var tween := create_tween()
	tween.tween_property(ammo_label, "modulate", Color.WHITE, 0.35)

func _on_cooldown_changed(index: int, remaining: float) -> void:
	if index >= 0 and index < cd_labels.size():
		if remaining > 0.0:
			cd_labels[index].text = "%.1f" % remaining
			state_labels[index].text = "COOLDOWN"
			state_labels[index].add_theme_color_override("font_color", _COOLDOWN_DIM)
		else:
			cd_labels[index].text = ["Q", "E", "R"][index]
			state_labels[index].text = "ARMED"
			state_labels[index].add_theme_color_override("font_color", _ABILITY_ACCENT_COLORS[index])

func _on_hp_direct_hit(_amount: float) -> void:
	var origin := health_bar.position
	var tween := create_tween()
	tween.set_parallel(false)
	tween.set_trans(Tween.TRANS_SINE)
	for i in range(5):
		var dx := randi_range(-6, 6)
		var dy := randi_range(-3, 3)
		tween.tween_property(health_bar, "position", origin + Vector2(dx, dy), 0.03)
	tween.tween_property(health_bar, "position", origin, 0.04)
	var style := health_bar.get_theme_stylebox("fill").duplicate() as StyleBoxFlat
	health_bar.add_theme_stylebox_override("fill", style)
	var original_color := style.bg_color
	style.bg_color = Color(1.0, 0.1, 0.1, 1.0)
	var flash_tween := create_tween()
	flash_tween.tween_interval(0.2)
	flash_tween.tween_property(style, "bg_color", original_color, 1.2)

func _on_damage_taken(_amount: float) -> void:
	pass

func _on_log_message(text: String) -> void:
	for i in range(log_labels.size() - 1):
		log_labels[i].text = log_labels[i + 1].text
	var stamp := Time.get_time_string_from_system()
	log_labels[log_labels.size() - 1].text = "[%s] %s" % [stamp, text]

func _shake_ability(index: int) -> void:
	if index < 0 or index >= ability_nodes.size():
		return
	var node := ability_nodes[index]
	if node == null:
		return
	var origin := node.position
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	for i in range(6):
		var dx := randi_range(-5, 5)
		var dy := randi_range(-3, 3)
		tween.tween_property(node, "position", origin + Vector2(dx, dy), 0.035)
	tween.tween_property(node, "position", origin, 0.05)

func _format_credits(value: int) -> String:
	# Simple thousands separator (Godot has no built-in locale formatter
	# for ints without pulling in the locale system).
	var s := str(value)
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count == 3 and i > 0:
			out = "," + out
			count = 0
	return out
