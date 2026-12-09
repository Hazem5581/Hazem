extends Control

const BG := Color("#050713")
const GOLD := Color("#ffd95a")
const MUTED := Color("#929db6")
const TEXT := Color("#f7f9ff")
const SAVE_PATH := "user://stickman_arena_profile.json"

var state := "boot"
var current_game := ""
var boot_progress := 0.0
var credits := 1200
var level := 1
var score := 0
var timer := 0.0
var lane := 1
var hp := 100
var energy := 0.0
var streak := 0
var paused := false

var root_box: VBoxContainer
var title_label: Label
var body_label: Label
var hud_label: Label
var button_box: VBoxContainer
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

func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
        _save_profile()

func _create_actions() -> void:
    var defs := {
        "left": [KEY_A, KEY_LEFT],
        "right": [KEY_D, KEY_RIGHT],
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
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if file == null:
        return
    var parsed = JSON.parse_string(file.get_as_text())
    if parsed is Dictionary:
        credits = int(parsed.get("credits", credits))
        level = int(parsed.get("level", level))

func _save_profile() -> void:
    var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if file:
        file.store_string(JSON.stringify({"credits": credits, "level": level}))

func _make_label(font_size: int, color: Color) -> Label:
    var label := Label.new()
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    return label

func _build_ui() -> void:
    var bg := ColorRect.new()
    bg.color = BG
    bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(bg)

    root_box = VBoxContainer.new()
    root_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root_box.alignment = BoxContainer.ALIGNMENT_CENTER
    root_box.add_theme_constant_override("separation", 18)
    add_child(root_box)

    title_label = _make_label(58, TEXT)
    root_box.add_child(title_label)
    body_label = _make_label(24, MUTED)
    root_box.add_child(body_label)
    hud_label = _make_label(28, GOLD)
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

func _add_button(text: String, callback: Callable, target: Container = null) -> void:
    if target == null:
        target = button_box
    var button := Button.new()
    button.text = text
    button.custom_minimum_size = Vector2(300, 64)
    button.add_theme_font_size_override("font_size", 20)
    button.pressed.connect(callback)
    target.add_child(button)

func _show_boot() -> void:
    state = "boot"
    boot_progress = 0.0
    title_label.text = "STICKMAN ARENA"
    body_label.text = "Initialising combat core..."
    hud_label.text = "0%"

func _show_home() -> void:
    state = "menu"
    current_game = ""
    paused = false
    _clear(button_box)
    _clear(play_box)
    title_label.text = "STICKMAN ARENA"
    body_label.text = "Credits %d  ·  Level %d" % [credits, level]
    hud_label.text = "Choose a mode"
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
    energy = 0.0
    streak = 0
    paused = false
    _clear(button_box)
    _clear(play_box)
    title_label.text = game_id.to_upper()
    body_label.text = _instructions_for(game_id)
    _add_button("LEFT", _tap_left, play_box)
    _add_button("ACTION", _tap_action, play_box)
    _add_button("SPECIAL", _tap_special, play_box)
    _add_button("RIGHT", _tap_right, play_box)
    _add_button("BACK TO HOME", _show_home)

func _instructions_for(game_id: String) -> String:
    match game_id:
        "duel":
            return "ACTION attacks. SPECIAL fires a Rift strike at full energy. Reach 3000."
        "runner":
            return "Switch lanes, keep moving and use Rift Blast at full energy."
        "siege":
            return "Defend the Rift Core. Fire to hold the lanes for 60 seconds."
        "shadow":
            return "Read the enemy. ACTION strikes, SPECIAL performs a Rift Read."
        "breaker":
            return "Break core tiles and unleash a purge at full energy."
    return "Fight."

func _process(delta: float) -> void:
    if state == "boot":
        boot_progress += delta * 0.55
        hud_label.text = "%d%%" % int(minf(boot_progress, 1.0) * 100.0)
        if boot_progress >= 1.0:
            _show_home()
        return

    if state != "playing":
        return

    if Input.is_action_just_pressed("pause"):
        paused = not paused
    if paused:
        hud_label.text = "PAUSED  ·  Score %d" % score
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
        return

    timer -= delta
    energy = minf(100.0, energy + delta * 6.0)
    score += int(delta * (40 + streak * 2))

    var damage_chance := 0.45
    if current_game == "siege":
        damage_chance = 0.65
    if rng.randf() < delta * damage_chance:
        hp -= rng.randi_range(3, 6)

    hud_label.text = "Score %d  ·  HP %d  ·  Energy %d  ·  Lane %d  ·  Time %d" % [
        score, hp, int(energy), lane + 1, maxi(0, int(timer))
    ]

    if current_game == "duel" and score >= 3000:
        _finish(true)
    elif timer <= 0.0:
        _finish(true)
    elif hp <= 0:
        _finish(false)

func _tap_left() -> void:
    lane = maxi(0, lane - 1)
    score += 20
    streak += 1

func _tap_right() -> void:
    lane = mini(2, lane + 1)
    score += 20
    streak += 1

func _tap_action() -> void:
    if state != "playing":
        return
    score += 160
    energy = minf(100.0, energy + 10.0)
    streak += 1

func _tap_special() -> void:
    if state != "playing":
        return
    if energy < 100.0:
        return
    energy = 0.0
    score += 900
    hp = mini(100, hp + 15)
    streak += 3

func _finish(won: bool) -> void:
    var reward := score / 25 + (300 if won else 80)
    credits += reward
    if score > level * 900:
        level += 1
        credits += 250
    _save_profile()
    state = "result"
    _clear(button_box)
    _clear(play_box)
    title_label.text = "VICTORY" if won else "RUN COMPLETE"
    body_label.text = "Score %d  ·  Reward %d credits\nTotal %d credits  ·  Level %d" % [score, reward, credits, level]
    hud_label.text = current_game.to_upper()
    var replay_id := current_game
    _add_button("PLAY AGAIN", func(): _start_game(replay_id))
    _add_button("BACK TO HOME", _show_home)
