extends Control

const BG := Color("#050713")
const PANEL := Color("#0d1224")
const CYAN := Color("#39f5ff")
const PINK := Color("#ff42cf")
const PURPLE := Color("#916eff")
const GOLD := Color("#ffd95a")
const GREEN := Color("#57ff9b")
const RED := Color("#ff476b")
const MUTED := Color("#929db6")
const TEXT := Color("#f7f9ff")

var state := "boot"
var current_game := ""
var boot_progress := 0.0
var credits := 1200
var level := 1
var score := 0
var timer := 0.0
var lane := 1
var hp := 100
var energy := 0
var streak := 0
var paused := false

var root_box: VBoxContainer
var title_label: Label
var body_label: Label
var button_box: VBoxContainer
var hud_label: Label
var play_box: HBoxContainer
var rng := RandomNumberGenerator.new()

func _ready() -> void:
rng.randomize()

if DisplayServer.has_feature(DisplayServer.FEATURE_ORIENTATION):
DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE)

_create_actions()
_load_profile()
_build_ui()
_show_boot()
set_process(true)

func _notification(what: int) -> void:
if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
_save_profile()

func _create_actions() -> void:
var defs := {
"left": [KEY_A, KEY_LEFT],
"right": [KEY_D, KEY_RIGHT],
"jump": [KEY_W, KEY_UP, KEY_SPACE],
"down": [KEY_S, KEY_DOWN],
"action": [KEY_J, KEY_ENTER],
"special": [KEY_K, KEY_L],
"pause": [KEY_ESCAPE, KEY_P],
"back": [KEY_BACKSPACE]
}

for action_name in defs.keys():
if not InputMap.has_action(action_name):
InputMap.add_action(action_name)

for keycode in defs[action_name]:
var ev := InputEventKey.new()
ev.physical_keycode = keycode
InputMap.action_add_event(action_name, ev)

func _load_profile() -> void:
if not FileAccess.file_exists("user://stickman_arena_profile.json"):
return

var file := FileAccess.open("user://stickman_arena_profile.json", FileAccess.READ)
if file == null:
return

var parsed = JSON.parse_string(file.get_as_text())

if parsed is Dictionary:
credits = int(parsed.get("credits", credits))
level = int(parsed.get("level", level))

func _save_profile() -> void:
var file := FileAccess.open("user://stickman_arena_profile.json", FileAccess.WRITE)
if file:
file.store_string(JSON.stringify({
"credits": credits,
"level": level
}))

func _build_ui() -> void:
var bg := ColorRect.new()
bg.color = BG
bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
add_child(bg)

root_box = VBoxContainer.new()
root_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
root_box.alignment = BoxContainer.ALIGNMENT_CENTER
root_box.add_theme_constant_override("separation", 18)
root_box.add_theme_constant_override("margin_left", 80)
root_box.add_theme_constant_override("margin_right", 80)
root_box.add_theme_constant_override("margin_top", 40)
root_box.add_theme_constant_override("margin_bottom", 40)
add_child(root_box)

title_label = Label.new()
title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
title_label.add_theme_font_size_override("font_size", 58)
title_label.add_theme_color_override("font_color", TEXT)
root_box.add_child(title_label)

body_label = Label.new()
body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
body_label.add_theme_font_size_override("font_size", 24)
body_label.add_theme_color_override("font_color", MUTED)
body_label.custom_minimum_size = Vector2(980, 120)
root_box.add_child(body_label)

hud_label = Label.new()
hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
hud_label.add_theme_font_size_override("font_size", 28)
hud_label.add_theme_color_override("font_color", GOLD)
root_box.add_child(hud_label)

button_box = VBoxContainer.new()
button_box.alignment = BoxContainer.ALIGNMENT_CENTER
button_box.add_theme_constant_override("separation", 10)
root_box.add_child(button_box)

play_box = HBoxContainer.new()
play_box.alignment = BoxContainer.ALIGNMENT_CENTER
play_box.add_theme_constant_override("separation", 10)
root_box.add_child(play_box)

func _clear(container: Container) -> void:
for child in container.get_children():
child.queue_free()

func _add_button(text: String, callback: Callable, target: Container = button_box) -> void:
var button := Button.new()
button.text = text
button.custom_minimum_size = Vector2(360, 56)
button.add_theme_font_size_override("font_size", 18)
button.pressed.connect(callback)
target.add_child(button)

func _show_boot() -> void:
state = "boot"
current_game = ""
boot_progress = 0.0
_clear(button_box)
_clear(play_box)
hud_label.text = ""
title_label.text = "STICKMAN ARENA"
body_label.text = "Initialising native Godot Android build..."

func _show_home() -> void:
state = "menu"
current_game = ""
paused = false
_clear(button_box)
_clear(play_box)

title_label.text = "STICKMAN ARENA"
body_label.text = "Credits %d · Level %d\nLandscape native APK build. Choose a mode." % [credits, level]
hud_label.text = "Campaign · Arena · Arcade"

_add_button("CAMPAIGN DUEL", func(): _start_game("duel"))
_add_button("RIFT RUSH", func(): _start_game("runner"))
_add_button("PULSE SIEGE", func(): _start_game("siege"))
_add_button("SHADOW DUEL", func(): _start_game("shadow"))
_add_button("CORE BREAKER", func(): _start_game("breaker"))

func _start_game(game_id: String) -> void:
state = "playing"
current_game = game_id
score = 0
timer = 60.0
lane = 1
hp = 100
energy = 0
streak = 0
paused = false

_clear(button_box)
_clear(play_box)

title_label.text = game_id.replace("_", " ").to_upper()
body_label.text = _instructions_for(game_id)

_add_button("LEFT", func(): _tap_left(), play_box)
_add_button("ACTION", func(): _tap_action(), play_box)
_add_button("SPECIAL", func(): _tap_special(), play_box)
_add_button("RIGHT", func(): _tap_right(), play_box)

var back := Button.new()
back.text = "BACK TO HOME"
back.custom_minimum_size = Vector2(260, 48)
back.pressed.connect(_show_home)
button_box.add_child(back)

func _instructions_for(game_id: String) -> String:
match game_id:
"duel":
return "J / ACTION attacks. K / SPECIAL uses Rift strike. Reach 3000 score."
"runner":
return "Move between lanes, collect shards, avoid hazards and use Rift Blast."
"siege":
return "Defend the Rift Core. Fire at enemies in matching lanes."
"shadow":
return "React to cues. ACTION strikes, SPECIAL performs Rift Read."
"breaker":
return "Break core tiles, build purge energy and clear the grid."
return "Fight."

func _process(delta: float) -> void:
if state == "boot":
boot_progress += delta * 0.55
hud_label.text = "%d%%" % int(min(boot_progress, 1.0) * 100.0)
if boot_progress >= 1.0:
_show_home()
return

if state != "playing":
return

if Input.is_action_just_pressed("pause"):
paused = not paused

if paused:
hud_label.text = "PAUSED · Score %d" % score
return

if Input.is_action_just_pressed("left"):
_tap_left()
if Input.is_action_just_pressed("right"):
_tap_right()
if Input.is_action_just_pressed("action"):
_tap_action()
if Input.is_action_just_pressed("special"):
_tap_special()
if Input.is_action_just_pressed("back"):
_finish(false)

timer -= delta

match current_game:
"duel":
score += int(delta * 35)
if rng.randf() < delta * 0.35:
hp -= 4
"runner":
score += int(delta * (90 + streak * 4))
if rng.randf() < delta * 0.5:
hp -= 5
energy = min(100, energy + int(delta * 5))
"siege":
score += int(delta * 45)
if rng.randf() < delta * 0.65:
hp -= 6
"shadow":
score += int(delta * 25)
if rng.randf() < delta * 0.45:
hp -= 3
energy = min(100, energy + int(delta * 6))
"breaker":
score += int(delta * 30)
if rng.randf() < delta * 0.4:
hp -= 3

hud_label.text = "Score %d · HP %d · Energy %d · Lane %d · Time %d" % [
score,
hp,
energy,
lane + 1,
max(0, int(timer))
]

if current_game == "duel" and score >= 3000:
_finish(true)
elif timer <= 0:
_finish(true)
elif hp <= 0:
_finish(false)

func _tap_left() -> void:
lane = max(0, lane - 1)
score += 20
streak += 1

func _tap_right() -> void:
lane = min(2, lane + 1)
score += 20
streak += 1

func _tap_action() -> void:
match current_game:
"duel":
score += 160
energy = min(100, energy + 12)
"runner":
score += 100
hp = min(100, hp + 2)
"siege":
score += 220
energy = min(100, energy + 10)
"shadow":
score += 260
energy = min(100, energy + 16)
"breaker":
score += 180
energy = min(100, energy + 8)
streak += 1

func _tap_special() -> void:
if energy < 100:
score += 30
return

energy = 0

match current_game:
"duel":
score += 700
"runner":
score += 900
hp = min(100, hp + 18)
"siege":
score += 1000
hp = min(100, hp + 22)
"shadow":
score += 850
"breaker":
score += 1100

streak += 3

func _finish(won: bool) -> void:
var reward := int(score / 25) + (300 if won else 80)
credits += reward

if score > level * 900:
level += 1
credits += 250

_save_profile()

state = "result"
_clear(button_box)
_clear(play_box)

title_label.text = "VICTORY" if won else "RUN COMPLETE"
body_label.text = "Mode: %s\nScore: %d\nReward: %d credits\nTotal: %d credits · Level %d" % [
current_game.to_upper(),
score,
reward,
credits,
level
]
hud_label.text = "Stickman Arena"

_add_button("PLAY AGAIN", func(): _start_game(current_game))
_add_button("BACK TO HOME", _show_home)
