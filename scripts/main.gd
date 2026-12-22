extends Node2D

const CombatRules = preload("res://scripts/combat_rules.gd")
const TOUCH_LAYOUT_WIDTH := 1280.0
const STANDARD_DASH_MOBILE := Vector2(115, 68)
# The desktop Shift hint needs the full width even after a theme/layout refresh.
const STANDARD_DASH_DESKTOP := Vector2(123, 68)
const TOUCH_ORIGINS := {
    "JUMP": Vector2(1110, 524), "HIT": Vector2(1012, 610),
    "BLOCK": Vector2(910, 535), "SKILL": Vector2(1160, 625),
    "DASH": Vector2(750, 540),
}
const LARGE_TOUCH_RECTS := {
    "JUMP": Rect2(1128, 472, 112, 112), "HIT": Rect2(1000, 596, 112, 112),
    "BLOCK": Rect2(875, 500, 112, 112), "SKILL": Rect2(1150, 600, 112, 112),
    "DASH": Rect2(738, 515, 126, 80),
}
var mirrored_touch := false
var large_touch_buttons := false
var touch_layout_button: Button
var touch_scale_button: Button

var hp_left := 100
var hp_right := 100
var x_left := 300.0
var x_right := 900.0
var y_left := 610.0
var velocity_y := 0.0
var attack_cooldown := 0.0
var enemy_cooldown := 0.0
var enemy_windup := 0.0
var enemy_hitstun := 0.0
var player_hitstun := 0.0
var enemy_pending_special := false
var left_rig := {}
var right_rig := {}
var controls := {}
var held := {}
# Native touches are independent of mouse-driven Button signals.
var touch_actions := {}
var round_over := false
const ROUND_HISTORY_LIMIT := 5
var match_round_history := PackedStringArray()
var player_wins := 0
var enemy_wins := 0
var draws := 0
var score_label: Label
var result_label: Label
var result_panel: PanelContainer
var result_margin: MarginContainer
var result_scroll: ScrollContainer
var result_details_button: Button
var result_full_text := ""
var result_details_expanded := false
var restart_button: Button
var change_fighter_button: Button
var player_attack_fx := 0.0
var enemy_attack_fx := 0.0
var player_hit_fx := 0.0
var enemy_hit_fx := 0.0
var ai_timer := 0.0
var ai_retreat := false
var enemy_guarding := false
var enemy_guard_stamina := 100.0
var enemy_guard_exhausted := false
var enemy_crouching := false
var ai_difficulty := 1  # 0: novice, 1: normal, 2: master
var animation_clock := 0.0
var player_motion := 0.0
var enemy_motion := 0.0
var cooldown_label: Label
var accuracy_label: Label
var in_menu := true
var menu_layer: Control
var menu_controls_page: Control
var menu_controls_button: Button
var menu_controls_back: Button
var pause_button: Button
var pause_toggle_button: Button
var pause_overlay: Label
var controls_help_label: Label
var controls_help_button: Button
var manual_paused := false
var audio_players: Array[AudioStreamPlayer] = []
var sound_muted := false
var sound_button: Button
var sound_library: Dictionary = {}
var sound_slot := 0
var fighter_names := ["ЯМАТО", "ЭРЗА", "АЛЬФА", "РИАС"]
var fighter_colors := [Color("#f0eceb"), Color("#b73545"), Color("#1c263f"), Color("#421c49")]
var fighter_hair := [Color("#e5f8ff"), Color("#a92736"), Color("#edcf86"), Color("#b7283f")]
var selected_fighter := 0
var enemy_fighter := 1
# -1 = random rival; otherwise the selected fighter index (mirror matches allowed).
var selected_opponent := -1
var opponent_button: Button
var selection_layer: Control
var selection_title: Label
var selection_buttons: Array[Button] = []
var player_name_label: Label
var enemy_name_label: Label
var fighter_textures: Array[Texture2D] = []
var costume_names := ["КАНОН", "БОЕВОЙ", "ПЛЯЖНЫЙ"]
var selected_costume := 0
var costume_button: Button
var selection_preview: TextureRect
var selection_name: Label
var selection_choice := 0
var reduced_effects := false
var effects_button: Button
var impact_flash := 0.0
var joystick_center := Vector2(112, 643)
var joystick_axis := Vector2.ZERO
var jump_was_pressed := false
var player_crouching := false
var player_attack_level := 0
var enemy_attack_level := 0
var joystick_touch := -1
var combo_hits := 0
var best_combo := 0
var personal_best_combo := 0
# Total ranked rounds survive restarts; training never modifies these counts.
var career_record := Vector3i.ZERO
var personal_record_label: Label
var damage_dealt := 0
var damage_taken := 0
var hits_landed := 0
var attacks_attempted := 0
var hits_received := 0
var blocked_hits := 0
var guard_breaks := 0
var guard_break_flash := 0.0
# A short, edge-triggered parry rewards timing instead of holding block.
var parry_window := 0.0
var parry_cooldown := 0.0
var guard_was_pressed := false
var successful_parries := 0
var combo_timer := 0.0
var block_timer := 0.0
# Guard cannot be held indefinitely: it must recover after exhaustion.
var guard_stamina := 100.0
var guard_recovery_delay := 0.0
var guard_exhausted := false
# A timed evasive dash uses guard stamina; it cannot be spammed while held.
var dash_cooldown := 0.0
var dash_invulnerable := 0.0
var dash_queued := false
var dash_button: Button
var skill_energy := 0.0
var skill_cost := 40.0
var enemy_energy := 0.0
var enemy_skill_fx := 0.0
var skill_label: Label
var guard_status_label: Label
var enemy_energy_label: Label
var round_duration := 99.0
var round_seconds := 99.0
var duration_button: Button
var difficulty_button: Button
var match_button: Button
var match_target_wins := 2 # 0 = endless rounds
var match_finished := false
var training_mode := false
var training_knockouts := 0
var training_elapsed := 0.0
var training_hud_last := 0.0
# Optional moving target for practicing spacing; it never attacks.
var training_target_moves := false
var training_target_speed := 1 # 1 = slow, 2 = fast
var training_target_direction := 1.0
var training_target_button: Button
var training_reset_button: Button
var training_spacing_button: Button
var training_height_button: Button
# Free-practice settings only: ranked combat and the defense challenge
# retain their original starting positions and random attack selection.
const TRAINING_SPACINGS := [600.0, 105.0, 175.0]
const TRAINING_HEIGHTS := [0, 1, 0, -1] # random, high, middle, low
var training_spacing_index := 0
var training_height_index := 0
var training_guard_button: Button
var training_attack_button: Button
var training_single_button: Button
var training_attack_label: Label
var training_attack_enabled := false
var training_attack_pace := 1 # 0 slow, 1 normal, 2 fast
var training_pace_button: Button
var training_attack_timer := 2.0
var training_attack_windup := 0.0
var training_attack_level := 0 # head/torso/legs, telegraphed before each strike
var training_range_label: Label
var training_target_guarding := false
var training_guarded_hits := 0
var training_attack_attempts := 0
var training_dodges := 0
var training_defense_streak := 0
var training_best_defense_streak := 0
var training_challenge_best_streak := 0
# Timed defensive drill is separate from ranked matches and their records.
var training_challenge_button: Button
var training_challenge_running := false
var _free_training_attacks_before_challenge := false
var training_challenge_remaining := 60.0
var training_challenge_best := 0
const TRAINING_PACE_NAMES := ["МЕДЛЕННЫЙ", "ОБЫЧНЫЙ", "БЫСТРЫЙ"]
var training_pace_bests: Array[int] = [0, 0, 0]
var training_pace_streaks: Array[int] = [0, 0, 0]
var training_challenge_result := ""
var timer_warning_active := false
var final_countdown_active := false
var has_game_focus := true
var hp_advantage_label: Label
var round_timer_label: Label
var round_number_label: Label
var fps_label: Label
var fps_elapsed := 0.0
var fps_enabled := false

func _ready() -> void:
    # Sound preference is device-local until secure cross-device sync exists.
    var saved_settings := ConfigFile.new()
    if saved_settings.load("user://settings.cfg") == OK:
        sound_muted = saved_settings.get_value("audio", "muted", false) == true
        mirrored_touch = saved_settings.get_value("controls", "mirror_touch", false) == true
        large_touch_buttons = saved_settings.get_value("controls", "large_touch_buttons", false) == true
        reduced_effects = saved_settings.get_value("display", "reduced_effects", false) == true
        # Restore the desktop display choice; Android keeps its own layout.
        if not OS.has_feature("mobile"):
            if saved_settings.get_value("display", "fullscreen", false) == true:
                DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
            fps_enabled = saved_settings.get_value("display", "show_fps", false) == true
        # Restore selection only when the stored values are valid integers.
        # Corrupted or older settings must not index outside the fighter list.
        var stored_fighter = saved_settings.get_value("selection", "fighter", 0)
        var stored_costume = saved_settings.get_value("selection", "costume", 0)
        if typeof(stored_fighter) == TYPE_INT:
            selection_choice = clampi(stored_fighter, 0, fighter_names.size() - 1)
            selected_fighter = selection_choice
        if typeof(stored_costume) == TYPE_INT:
            selected_costume = clampi(stored_costume, 0, costume_names.size() - 1)
        var stored_opponent = saved_settings.get_value("selection", "opponent", -1)
        if typeof(stored_opponent) == TYPE_INT and stored_opponent >= -1 and stored_opponent < fighter_names.size():
            selected_opponent = stored_opponent
        # Older saves default to the original 99-second round; new presets are optional.
        var saved_duration = saved_settings.get_value("match", "duration", 99)
        if typeof(saved_duration) == TYPE_INT and saved_duration in [30, 60, 99, 120, 180]:
            round_duration = float(saved_duration)
        # The AI level is local to this device and does not alter save data.
        var saved_challenge = saved_settings.get_value("training", "best_defense_60s", 0)
        if typeof(saved_challenge) == TYPE_INT and saved_challenge >= 0 and saved_challenge <= 99999:
            training_challenge_best = saved_challenge
        var saved_streak = saved_settings.get_value("training", "best_defense_streak", 0)
        if typeof(saved_streak) == TYPE_INT and saved_streak >= 0 and saved_streak <= 99999:
            training_challenge_best_streak = saved_streak
        for pace in range(TRAINING_PACE_NAMES.size()):
            var points = saved_settings.get_value("training", "defense_60s_pace_%d" % pace, 0)
            var streak = saved_settings.get_value("training", "defense_streak_pace_%d" % pace, 0)
            if typeof(points) == TYPE_INT and points >= 0 and points <= 99999:
                training_pace_bests[pace] = points
            if typeof(streak) == TYPE_INT and streak >= 0 and streak <= 99999:
                training_pace_streaks[pace] = streak
        var stored_training_pace = saved_settings.get_value("training", "attack_pace", 1)
        if typeof(stored_training_pace) == TYPE_INT and stored_training_pace in [0, 1, 2]:
            training_attack_pace = stored_training_pace
        var stored_difficulty = saved_settings.get_value("match", "ai_difficulty", 1)
        if typeof(stored_difficulty) == TYPE_INT and stored_difficulty in [0, 1, 2]:
            ai_difficulty = stored_difficulty
        var stored_match_target = saved_settings.get_value("match", "target_wins", 2)
        if typeof(stored_match_target) == TYPE_INT and stored_match_target in [0, 2]:
            match_target_wins = stored_match_target
        # Personal records are local until secure account sync is implemented.
        var stored_best = saved_settings.get_value("records", "best_combo", 0)
        if typeof(stored_best) == TYPE_INT and stored_best >= 0 and stored_best <= 9999:
            personal_best_combo = stored_best
        var career_values := Vector3i.ZERO
        for field in ["career_wins", "career_losses", "career_draws"]:
            var saved_count = saved_settings.get_value("records", field, 0)
            if typeof(saved_count) == TYPE_INT and saved_count >= 0 and saved_count <= 99999:
                if field == "career_wins":
                    career_values.x = saved_count
                elif field == "career_losses":
                    career_values.y = saved_count
                else:
                    career_values.z = saved_count
        career_record = career_values
    for character in ["yamato", "erza", "alpha", "rias"]:
        fighter_textures.append(load("res://assets/fighters/%s.svg" % character))
    sound_library["swing"] = make_sound(0.13, 220.0, 90.0, 0.14, 0)
    sound_library["hit"] = make_sound(0.19, 130.0, 45.0, 0.29, 1)
    sound_library["jump"] = make_sound(0.17, 280.0, 570.0, 0.13, 0)
    sound_library["victory"] = make_sound(0.55, 420.0, 840.0, 0.15, 0)
    sound_library["defeat"] = make_sound(0.48, 320.0, 90.0, 0.15, 0)
    sound_library["menu"] = make_sound(0.11, 470.0, 720.0, 0.11, 0)
    # One brief warning at ten seconds; respects the saved mute setting.
    sound_library["countdown"] = make_sound(0.12, 750.0, 520.0, 0.12, 0)
    for i in range(6):
        var audio := AudioStreamPlayer.new()
        audio.volume_db = -7.0
        add_child(audio)
        audio_players.append(audio)
    left_rig = make_rig()
    right_rig = make_rig()
    for label in ["JUMP", "HIT", "BLOCK", "SKILL"]:
        var button := Button.new()
        button.text = {"JUMP": "ПРЫЖОК", "HIT": "УДАР", "BLOCK": "БЛОК", "SKILL": "СПЕЦ"}[label]
        # Native touch uses each button's full rectangle. Keep a gap between
        # them even when canvas_items scales the arena onto a small screen.
        button.position = TOUCH_ORIGINS[label]
        button.size = Vector2(92, 92)
        button.add_theme_font_size_override("font_size", 16)
        var normal := StyleBoxFlat.new()
        normal.bg_color = Color("#41375e")
        normal.border_color = Color("#c8a5f7")
        normal.set_border_width_all(2)
        normal.set_corner_radius_all(46)
        button.add_theme_stylebox_override("normal", normal)
        var pressed := normal.duplicate()
        pressed.bg_color = Color("#7650ac")
        button.add_theme_stylebox_override("pressed", pressed)
        button.add_theme_stylebox_override("hover", pressed)
        add_child(button)
        controls[label] = button
        held[label] = false
        button.button_down.connect(func():
            if _combat_input_enabled():
                held[label] = true
        )
        button.button_up.connect(func(): held[label] = false)
    dash_button = Button.new()
    dash_button.text = "РЫВОК" if OS.has_feature("mobile") else "РЫВОК (SHIFT)"
    dash_button.position = TOUCH_ORIGINS["DASH"]
    dash_button.size = STANDARD_DASH_MOBILE if OS.has_feature("mobile") else STANDARD_DASH_DESKTOP
    dash_button.pressed.connect(func() -> void:
        if _combat_input_enabled():
            dash_queued = true
    )
    add_child(dash_button)
    training_target_button = Button.new()
    training_target_button.position = Vector2(515, 137)
    training_target_button.size = Vector2(250, 48)
    training_target_button.visible = false
    training_target_button.pressed.connect(toggle_training_target)
    add_child(training_target_button)
    training_reset_button = Button.new()
    training_reset_button.text = "СБРОС ТРЕНИРОВКИ" if OS.has_feature("mobile") else "СБРОС ТРЕНИРОВКИ (R)"
    training_reset_button.position = Vector2(515, 191)
    training_reset_button.size = Vector2(250, 46)
    training_reset_button.visible = false
    training_reset_button.pressed.connect(reset_training_session)
    add_child(training_reset_button)
    training_spacing_button = Button.new()
    training_spacing_button.position = Vector2(780, 191)
    training_spacing_button.size = Vector2(260, 46)
    training_spacing_button.add_theme_font_size_override("font_size", 16)
    training_spacing_button.visible = false
    training_spacing_button.pressed.connect(cycle_training_spacing)
    add_child(training_spacing_button)
    training_height_button = Button.new()
    training_height_button.position = Vector2(780, 245)
    training_height_button.size = Vector2(260, 46)
    training_height_button.add_theme_font_size_override("font_size", 16)
    training_height_button.visible = false
    training_height_button.pressed.connect(cycle_training_height)
    add_child(training_height_button)
    _sync_training_drill_controls()
    training_guard_button = Button.new()
    training_guard_button.position = Vector2(515, 245)
    training_guard_button.size = Vector2(250, 46)
    training_guard_button.visible = false
    training_guard_button.pressed.connect(toggle_training_guard)
    add_child(training_guard_button)
    training_attack_button = Button.new()
    training_attack_button.position = Vector2(515, 340)
    training_attack_button.size = Vector2(250, 46)
    training_attack_button.visible = false
    training_attack_button.pressed.connect(toggle_training_attacks)
    add_child(training_attack_button)
    training_pace_button = Button.new()
    training_pace_button.position = Vector2(515, 395)
    training_pace_button.size = Vector2(250, 46)
    training_pace_button.visible = false
    training_pace_button.pressed.connect(cycle_training_attack_pace)
    add_child(training_pace_button)
    training_challenge_button = Button.new()
    training_challenge_button.position = Vector2(780, 395)
    training_challenge_button.size = Vector2(260, 46)
    training_challenge_button.visible = false
    training_challenge_button.text = "ЗАЩИТА 60 С • СТАРТ"
    training_challenge_button.pressed.connect(toggle_training_challenge)
    add_child(training_challenge_button)
    training_single_button = Button.new()
    training_single_button.name = "SingleTrainingStrike"
    training_single_button.text = "ОДИН УДАР МИШЕНИ"
    training_single_button.tooltip_text = "Один замах в выбранном темпе. Выключи автоатаки."
    training_single_button.position = Vector2(780, 448)
    training_single_button.size = Vector2(260, 46)
    training_single_button.focus_mode = Control.FOCUS_NONE
    training_single_button.visible = false
    training_single_button.pressed.connect(request_training_strike)
    add_child(training_single_button)
    training_attack_label = Label.new()
    training_attack_label.position = Vector2(780, 345)
    training_attack_label.size = Vector2(285, 42)
    training_attack_label.add_theme_font_size_override("font_size", 13)
    training_attack_label.add_theme_color_override("font_color", Color("#ffd17a"))
    training_attack_label.visible = false
    add_child(training_attack_label)
    # Training-only spacing guide, shared by keyboard and touch controls.
    training_range_label = Label.new()
    training_range_label.position = Vector2(515, 297)
    training_range_label.size = Vector2(600, 62)
    training_range_label.add_theme_font_size_override("font_size", 17)
    training_range_label.visible = false
    add_child(training_range_label)
    player_name_label = Label.new()
    player_name_label.position = Vector2(55, 10)
    player_name_label.add_theme_font_size_override("font_size", 20)
    add_child(player_name_label)
    enemy_name_label = Label.new()
    enemy_name_label.position = Vector2(850, 10)
    enemy_name_label.add_theme_font_size_override("font_size", 20)
    add_child(enemy_name_label)
    round_timer_label = Label.new()
    round_timer_label.position = Vector2(590, 42)
    round_timer_label.size = Vector2(100, 48)
    round_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    round_timer_label.add_theme_font_size_override("font_size", 40)
    add_child(round_timer_label)
    round_number_label = Label.new()
    round_number_label.position = Vector2(540, 5)
    round_number_label.size = Vector2(200, 30)
    round_number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    round_number_label.add_theme_font_size_override("font_size", 22)
    add_child(round_number_label)
    score_label = Label.new()
    score_label.position = Vector2(545, 97)
    score_label.add_theme_font_size_override("font_size", 16)
    score_label.text = "ИГРОК 0 : 0 ПРОТИВНИК"
    add_child(score_label)
    hp_advantage_label = Label.new()
    hp_advantage_label.position = Vector2(490, 126)
    hp_advantage_label.size = Vector2(300, 28)
    hp_advantage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hp_advantage_label.add_theme_font_size_override("font_size", 14)
    hp_advantage_label.add_theme_color_override("font_color", Color("#80d9ff"))
    hp_advantage_label.text = CombatRules.health_advantage_label(100, 100)
    add_child(hp_advantage_label)
    # Optional desktop performance diagnostic; disabled by default.
    fps_label = Label.new()
    fps_label.position = Vector2(1110, 94)
    fps_label.add_theme_font_size_override("font_size", 18)
    fps_label.add_theme_color_override("font_color", Color("#58c9ff"))
    fps_label.visible = fps_enabled and not OS.has_feature("mobile")
    add_child(fps_label)
    # The arena remains visible behind a bounded, scrollable results card.
    result_panel = PanelContainer.new()
    result_panel.position = Vector2(280, 170)
    result_panel.size = Vector2(720, 438)
    result_panel.visible = false
    var result_style := StyleBoxFlat.new()
    result_style.bg_color = Color("#101b35", 0.97)
    result_style.border_color = Color("#70bce9")
    result_style.set_border_width_all(3)
    result_style.set_corner_radius_all(20)
    result_panel.add_theme_stylebox_override("panel", result_style)
    add_child(result_panel)
    result_margin = MarginContainer.new()
    result_margin.add_theme_constant_override("margin_left", 24)
    result_margin.add_theme_constant_override("margin_right", 24)
    result_margin.add_theme_constant_override("margin_top", 18)
    result_margin.add_theme_constant_override("margin_bottom", 18)
    result_panel.add_child(result_margin)
    var result_stack := VBoxContainer.new()
    result_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
    result_margin.add_child(result_stack)
    result_scroll = ScrollContainer.new()
    result_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    result_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    result_stack.add_child(result_scroll)
    result_label = Label.new()
    result_label.custom_minimum_size = Vector2.ZERO
    result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    result_label.add_theme_font_size_override("font_size", 19)
    result_label.add_theme_color_override("font_color", Color("#d7ebff"))
    result_scroll.add_child(result_label)
    result_details_button = Button.new()
    result_details_button.text = CombatRules.result_details_caption(false, get_viewport_rect().size)
    result_details_button.custom_minimum_size = Vector2(0, 38)
    result_details_button.add_theme_font_size_override("font_size", 16)
    result_details_button.pressed.connect(toggle_result_details)
    result_stack.add_child(result_details_button)
    restart_button = Button.new()
    restart_button.text = "ЗАНОВО" if OS.has_feature("mobile") else "ЗАНОВО (R)"
    restart_button.position = Vector2(740, 625)
    restart_button.size = Vector2(145, 65)
    restart_button.visible = false
    restart_button.pressed.connect(restart_round)
    add_child(restart_button)
    change_fighter_button = Button.new()
    change_fighter_button.text = "СМЕНИТЬ БОЙЦА" if OS.has_feature("mobile") else "БОЕЦ (Q)"
    change_fighter_button.position = Vector2(510, 625)
    change_fighter_button.size = Vector2(210, 65)
    change_fighter_button.visible = false
    change_fighter_button.pressed.connect(show_selection)
    add_child(change_fighter_button)
    # Keep results and their actions inside the current viewport, including
    # narrow Android windows and desktop resizes.
    _layout_result_overlay()
    get_viewport().size_changed.connect(_layout_result_overlay)
    skill_label = Label.new()
    skill_label.position = Vector2(650, 615)
    skill_label.size = Vector2(240, 30)
    skill_label.add_theme_font_size_override("font_size", 20)
    add_child(skill_label)
    # Numeric enemy energy makes the special-attack threat readable on mobile.
    enemy_energy_label = Label.new()
    enemy_energy_label.position = Vector2(925, 75)
    enemy_energy_label.size = Vector2(310, 22)
    enemy_energy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    enemy_energy_label.add_theme_font_size_override("font_size", 13)
    enemy_energy_label.add_theme_color_override("font_color", Color("#fff0d7"))
    enemy_energy_label.text = "ЭНЕРГИЯ ВРАГА: 0/100"
    add_child(enemy_energy_label)
    cooldown_label = Label.new()
    cooldown_label.position = Vector2(640, 650)
    cooldown_label.add_theme_font_size_override("font_size", 17)
    add_child(cooldown_label)
    guard_status_label = Label.new()
    guard_status_label.position = Vector2(35, 112)
    guard_status_label.add_theme_font_size_override("font_size", 12)
    guard_status_label.add_theme_color_override("font_color", Color("#80d9ff"))
    guard_status_label.text = CombatRules.guard_readiness_label(100.0, false)
    add_child(guard_status_label)
    # Live accuracy feedback during the round, not only on the result screen.
    accuracy_label = Label.new()
    # Two-line adaptive combat stats avoid clipping combos on small screens.
    accuracy_label.position = Vector2(400, 663)
    accuracy_label.size = Vector2(570, 54)
    accuracy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    accuracy_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    accuracy_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    accuracy_label.add_theme_font_size_override("font_size", 15)
    accuracy_label.add_theme_color_override("font_color", Color("#80d9ff"))
    add_child(accuracy_label)
    _layout_accuracy_hud()
    pause_button = Button.new()
    pause_button.text = "МЕНЮ" if OS.has_feature("mobile") else "МЕНЮ (ESC)"
    pause_button.position = Vector2(1100, 132)
    pause_button.size = Vector2(155, 52)
    pause_button.pressed.connect(show_menu)
    add_child(pause_button)
    pause_toggle_button = Button.new()
    pause_toggle_button.text = "ПАУЗА" if OS.has_feature("mobile") else "ПАУЗА (P)"
    pause_toggle_button.position = Vector2(910, 132)
    pause_toggle_button.size = Vector2(180, 52)
    pause_toggle_button.pressed.connect(toggle_pause)
    add_child(pause_toggle_button)
    controls_help_button = Button.new()
    controls_help_button.text = "УПРАВЛЕНИЕ" if OS.has_feature("mobile") else "ПОМОЩЬ (F1)"
    controls_help_button.position = Vector2(735, 132)
    controls_help_button.size = Vector2(165, 52)
    controls_help_button.pressed.connect(toggle_controls_help)
    add_child(controls_help_button)
    pause_overlay = Label.new()
    pause_overlay.text = "ПАУЗА\nP — ПРОДОЛЖИТЬ" if not OS.has_feature("mobile") else "ПАУЗА\nНАЖМИ ПРОДОЛЖИТЬ"
    pause_overlay.position = Vector2(430, 250)
    pause_overlay.size = Vector2(420, 150)
    pause_overlay.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    pause_overlay.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    pause_overlay.add_theme_font_size_override("font_size", 34)
    pause_overlay.add_theme_color_override("font_color", Color("#b8d9ff"))
    pause_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    pause_overlay.visible = false
    add_child(pause_overlay)
    # Desktop-only help can be opened during a match or while paused.
    controls_help_label = Label.new()
    controls_help_label.text = "УПРАВЛЕНИЕ (кнопка — скрыть)\nБой на паузе, пока открыта помощь\nДжойстик: ← → ходьба, ↑ прыжок, ↓ приседание\nУДАР + ↑ голова, УДАР + ↓ ноги, УДАР корпус\nБЛОК стоя — верх, БЛОК сидя — низ\nПРЫЖОК / УДАР / БЛОК / СПЕЦ — справа\nРЫВОК — уклонение (30 щита)  •  ПАУЗА — остановить бой  •  МЕНЮ — выйти\nВ тренировке: выбери дистанцию и нажми СБРОС; УДАР МИШЕНИ — высота\nПосле раунда: ЗАНОВО или СМЕНИТЬ БОЙЦА" if OS.has_feature("mobile") else "УПРАВЛЕНИЕ (F1 — скрыть)\nБой на паузе, пока открыта помощь\nA/D — ходьба  •  W/ПРОБЕЛ — прыжок  •  S — приседание\nW+J — голова  •  J — корпус  •  S+J — ноги\nK — блок (S+K — нижний)  •  L — спец\nSHIFT — рывок  •  P — пауза  •  M — звук  •  F3 — FPS  •  ESC — помощь\nТренировка: T — скорость мишени  •  G — щит  •  R — сброс\nПосле раунда: R — заново  •  Q — боец"
    controls_help_label.position = Vector2(355, 185)
    controls_help_label.size = Vector2(580, 240)
    controls_help_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    controls_help_label.add_theme_font_size_override("font_size", 22)
    controls_help_label.add_theme_color_override("font_color", Color("#e7f0ff"))
    controls_help_label.add_theme_color_override("font_shadow_color", Color("#050b20"))
    controls_help_label.add_theme_constant_override("shadow_offset_x", 2)
    controls_help_label.add_theme_constant_override("shadow_offset_y", 2)
    controls_help_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    controls_help_label.visible = false
    add_child(controls_help_label)
    menu_layer = Control.new()
    menu_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(menu_layer)
    var background := TextureRect.new()
    background.texture = load("res://assets/menu_background.svg")
    background.position = Vector2.ZERO
    background.size = Vector2(1280, 720)
    background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    background.stretch_mode = TextureRect.STRETCH_SCALE
    menu_layer.add_child(background)
    var title := Label.new()
    title.text = "ECLIPSE\nARENA"
    title.position = Vector2(42, 70)
    title.size = Vector2(380, 165)
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 62)
    title.add_theme_color_override("font_color", Color("#e9c8ff"))
    menu_layer.add_child(title)
    var subtitle := Label.new()
    subtitle.text = "ANIME FIGHTING ARENA"
    subtitle.position = Vector2(42, 250)
    subtitle.size = Vector2(380, 40)
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_font_size_override("font_size", 23)
    menu_layer.add_child(subtitle)
    if not OS.has_feature("mobile"):
        var keyboard_hint := Label.new()
        keyboard_hint.text = "A/D — движение  •  W/ПРОБЕЛ — прыжок\nJ — удар  •  K — блок  •  L — спец  •  P — пауза  •  F1 — помощь  •  F3 — FPS"
        keyboard_hint.position = Vector2(55, 285)
        keyboard_hint.size = Vector2(460, 44)
        keyboard_hint.add_theme_font_size_override("font_size", 14)
        menu_layer.add_child(keyboard_hint)
    var start_button := Button.new()
    start_button.text = "⚔  БЫСТРЫЙ БОЙ"
    start_button.position = Vector2(55, 335)
    start_button.size = Vector2(350, 75)
    start_button.add_theme_font_size_override("font_size", 29)
    start_button.pressed.connect(_choose_new_bout.bind(false))
    menu_layer.add_child(start_button)
    # Practice with a stationary, respawning dummy and no round timer.
    # It cannot improve the ranked personal combo record.
    var training_button := Button.new()
    training_button.text = "ТРЕНИРОВКА • БЕЗ ТАЙМЕРА"
    training_button.position = Vector2(470, 430)
    training_button.size = Vector2(390, 75)
    training_button.add_theme_font_size_override("font_size", 22)
    training_button.pressed.connect(_choose_new_bout.bind(true))
    menu_layer.add_child(training_button)
    menu_controls_button = Button.new()
    menu_controls_button.name = "MenuControls"
    menu_controls_button.text = "УПРАВЛЕНИЕ"
    menu_controls_button.position = Vector2(470, 335)
    menu_controls_button.size = Vector2(390, 75)
    menu_controls_button.add_theme_font_size_override("font_size", 24)
    menu_controls_button.pressed.connect(_open_menu_controls)
    menu_layer.add_child(menu_controls_button)
    var reset_button := Button.new()
    reset_button.text = "НОВЫЙ БОЙ"
    reset_button.position = Vector2(55, 430)
    reset_button.size = Vector2(350, 75)
    reset_button.pressed.connect(_choose_new_bout.bind(false))
    menu_layer.add_child(reset_button)
    sound_button = Button.new()
    sound_button.text = ("ЗВУК: ВЫКЛ" if sound_muted else "ЗВУК: ВКЛ") + ("  •  M" if not OS.has_feature("mobile") else "")
    sound_button.position = Vector2(55, 530)
    sound_button.size = Vector2(350, 60)
    sound_button.add_theme_font_size_override("font_size", 22)
    sound_button.pressed.connect(toggle_sound)
    menu_layer.add_child(sound_button)
    duration_button = Button.new()
    duration_button.text = "ТАЙМЕР РАУНДА: %d СЕК" % int(round_duration)
    duration_button.position = Vector2(55, 595)
    duration_button.size = Vector2(350, 46)
    duration_button.add_theme_font_size_override("font_size", 19)
    duration_button.pressed.connect(cycle_round_duration)
    menu_layer.add_child(duration_button)
    difficulty_button = Button.new()
    difficulty_button.text = "СЛОЖНОСТЬ ИИ: " + ["НОВИЧОК", "СТАНДАРТ", "МАСТЕР"][ai_difficulty]
    difficulty_button.position = Vector2(470, 530)
    difficulty_button.size = Vector2(390, 60)
    difficulty_button.add_theme_font_size_override("font_size", 22)
    difficulty_button.pressed.connect(cycle_ai_difficulty)
    menu_layer.add_child(difficulty_button)
    match_button = Button.new()
    match_button.text = "МАТЧ: ДО 2 ПОБЕД" if match_target_wins == 2 else "МАТЧ: БЕЗ ЛИМИТА"
    match_button.position = Vector2(870, 530)
    match_button.size = Vector2(350, 60)
    match_button.add_theme_font_size_override("font_size", 20)
    match_button.pressed.connect(cycle_match_target)
    menu_layer.add_child(match_button)
    var version_label := Label.new()
    version_label.text = "ECLIPSE ARENA  •  v%s" % str(ProjectSettings.get_setting("application/config/version", "0.6.5"))
    version_label.position = Vector2(65, 650)
    version_label.add_theme_font_size_override("font_size", 18)
    menu_layer.add_child(version_label)
    selection_layer = Control.new()
    selection_layer.visible = false
    add_child(selection_layer)
    var selection_shade := ColorRect.new()
    selection_shade.color = Color("#0e1027")
    selection_shade.size = Vector2(1280, 720)
    selection_layer.add_child(selection_shade)
    selection_title = Label.new()
    selection_title.text = "ВЫБОР ПЕРСОНАЖА"
    selection_title.position = Vector2(275, 55)
    selection_title.size = Vector2(730, 80)
    selection_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    selection_title.add_theme_font_size_override("font_size", 45)
    selection_layer.add_child(selection_title)
    for i in range(fighter_names.size()):
        var fighter_button := Button.new()
        fighter_button.text = fighter_names[i]
        fighter_button.icon = fighter_textures[i]
        fighter_button.expand_icon = true
        fighter_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
        fighter_button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
        fighter_button.position = Vector2(75 + i * 295, 220)
        fighter_button.size = Vector2(255, 270)
        fighter_button.add_theme_font_size_override("font_size", 29)
        fighter_button.add_theme_color_override("font_color", fighter_hair[i])
        fighter_button.pressed.connect(preview_fighter.bind(i))
        selection_layer.add_child(fighter_button)
        selection_buttons.append(fighter_button)
    selection_preview = TextureRect.new()
    selection_preview.position = Vector2(405, 470)
    selection_preview.size = Vector2(180, 208)
    selection_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    selection_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    selection_layer.add_child(selection_preview)
    selection_name = Label.new()
    selection_name.position = Vector2(600, 492)
    selection_name.size = Vector2(240, 38)
    selection_name.add_theme_font_size_override("font_size", 24)
    selection_layer.add_child(selection_name)
    costume_button = Button.new()
    costume_button.position = Vector2(600, 530)
    costume_button.size = Vector2(245, 56)
    costume_button.pressed.connect(cycle_costume)
    selection_layer.add_child(costume_button)
    opponent_button = Button.new()
    opponent_button.position = Vector2(600, 600)
    opponent_button.size = Vector2(245, 55)
    opponent_button.pressed.connect(cycle_opponent)
    selection_layer.add_child(opponent_button)
    var confirm_button := Button.new()
    confirm_button.text = "В БОЙ"
    confirm_button.position = Vector2(930, 620)
    confirm_button.size = Vector2(260, 70)
    confirm_button.add_theme_font_size_override("font_size", 25)
    confirm_button.pressed.connect(func() -> void: select_fighter(selection_choice))
    selection_layer.add_child(confirm_button)
    # Show the saved record before a match, on Windows and Android.
    personal_record_label = Label.new()
    personal_record_label.position = Vector2(930, 550)
    personal_record_label.size = Vector2(270, 50)
    personal_record_label.add_theme_font_size_override("font_size", 18)
    personal_record_label.add_theme_color_override("font_color", Color("#80d9ff"))
    selection_layer.add_child(personal_record_label)
    var selection_hint := Label.new()
    selection_hint.text = "ВЫБЕРИ БОЙЦА И СОПЕРНИКА — СЛУЧАЙНЫЙ ИЛИ КОНКРЕТНЫЙ"
    selection_hint.position = Vector2(95, 150)
    selection_hint.add_theme_font_size_override("font_size", 22)
    selection_layer.add_child(selection_hint)
    var selection_controls := Label.new()
    selection_controls.text = "ПК: ←/→ БОЕЦ • C КОСТЮМ • O СОПЕРНИК • ENTER В БОЙ • ESC НАЗАД"
    selection_controls.position = Vector2(95, 188)
    selection_controls.add_theme_font_size_override("font_size", 17)
    selection_layer.add_child(selection_controls)
    var back_button := Button.new()
    back_button.text = "НАЗАД"
    back_button.position = Vector2(50, 620)
    back_button.size = Vector2(180, 65)
    back_button.pressed.connect(func() -> void:
        selection_layer.visible = false
        show_menu()
    )
    selection_layer.add_child(back_button)
    _build_menu_controls()
    _style_veyrion_buttons()
    show_menu()

func _guide_label(parent: Control, node_name: String, copy: String, box: Rect2, font_size: int, color: Color) -> void:
    var label := Label.new()
    label.name = node_name
    label.text = copy
    label.position = box.position
    label.size = box.size
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    label.add_theme_constant_override("line_spacing", 9)
    parent.add_child(label)

func _build_menu_controls() -> void:
    menu_controls_page = Control.new()
    menu_controls_page.name = "ControlsPage"
    add_child(menu_controls_page)
    menu_controls_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    menu_controls_page.hide()

    var background := ColorRect.new()
    background.color = Color("#10152e")
    menu_controls_page.add_child(background)
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    _guide_label(menu_controls_page, "GuideTitle", "УПРАВЛЕНИЕ", Rect2(65, 55, 1100, 75), 48, Color("#e9c8ff"))
    _guide_label(menu_controls_page, "TouchTitle", "ANDROID  •  СЕНСОР", Rect2(65, 155, 550, 48), 30, Color("#a3d5ff"))
    _guide_label(menu_controls_page, "KeyboardTitle", "WINDOWS  •  КЛАВИАТУРА", Rect2(665, 155, 550, 48), 30, Color("#a3d5ff"))
    var touch_copy := "Джойстик ← / →: ходьба\nВниз: присесть  •  вверх или ПРЫЖОК\nУДАР: корпус  •  вверх + УДАР: голова\nВниз + УДАР: ноги\nБЛОК: стоя — верх, сидя — низ\nСПЕЦ: особая атака  •  РЫВОК: уклон\nПАУЗА: остановить бой"
    var keyboard_copy := "A / D: ходьба  •  S: присесть\nW / ПРОБЕЛ: прыжок\nJ: корпус  •  W + J: голова\nS + J: ноги\nK: верхний блок  •  S + K: нижний\nL: особая атака  •  Shift: рывок\nP: пауза  •  F1: помощь в бою"
    _guide_label(menu_controls_page, "TouchGuide", touch_copy, Rect2(65, 210, 550, 325), 25, Color("#ecf5ff"))
    _guide_label(menu_controls_page, "KeyboardGuide", keyboard_copy, Rect2(665, 210, 550, 325), 25, Color("#ecf5ff"))
    _guide_label(menu_controls_page, "TryGuide", "Потренировать приёмы можно без таймера: МЕНЮ → ТРЕНИРОВКА.",
        Rect2(65, 510, 750, 45), 22, Color("#b4c6e3"))

    touch_layout_button = Button.new()
    touch_layout_button.name = "TouchLayout"
    touch_layout_button.position = Vector2(65, 578)
    touch_layout_button.size = Vector2(317, 78)
    touch_layout_button.add_theme_font_size_override("font_size", 17)
    _sync_touch_layout_caption()
    touch_layout_button.pressed.connect(_toggle_touch_layout)
    menu_controls_page.add_child(touch_layout_button)

    touch_scale_button = Button.new()
    touch_scale_button.name = "TouchButtonSize"
    touch_scale_button.position = Vector2(395, 578)
    touch_scale_button.size = Vector2(250, 78)
    touch_scale_button.add_theme_font_size_override("font_size", 19)
    _sync_touch_scale_caption()
    touch_scale_button.pressed.connect(_toggle_touch_scale)
    menu_controls_page.add_child(touch_scale_button)

    effects_button = Button.new()
    effects_button.name = "ReducedEffects"
    effects_button.position = Vector2(658, 578)
    effects_button.size = Vector2(283, 78)
    effects_button.add_theme_font_size_override("font_size", 17)
    effects_button.tooltip_text = "Без вспышек на всей арене и пульсации полос здоровья"
    _sync_effects_caption()
    effects_button.pressed.connect(_toggle_reduced_effects)
    menu_controls_page.add_child(effects_button)

    menu_controls_back = Button.new()
    menu_controls_back.name = "ControlsBack"
    menu_controls_back.text = "НАЗАД В МЕНЮ"
    menu_controls_back.position = Vector2(954, 578)
    menu_controls_back.size = Vector2(261, 78)
    menu_controls_back.add_theme_font_size_override("font_size", 25)
    menu_controls_back.pressed.connect(_close_menu_controls)
    menu_controls_page.add_child(menu_controls_back)

# ConfigFile can retain a partial result on parse failure. Never save that
# partial file over the original; a missing file is the normal first run.
func _save_settings_if_readable(settings: ConfigFile, read_error: Error) -> Error:
    if read_error != OK and read_error != ERR_FILE_NOT_FOUND:
        push_warning("Profile settings could not be read. The existing file was not overwritten.")
        return read_error
    return settings.save("user://settings.cfg")

func _sync_effects_caption() -> void:
    effects_button.text = "ЭФФЕКТЫ: СПОКОЙНЫЕ" if reduced_effects else "ЭФФЕКТЫ: ОБЫЧНЫЕ"

func _toggle_reduced_effects() -> void:
    if not in_menu or not menu_controls_page.visible:
        return
    var settings := ConfigFile.new()
    var settings_read_error := settings.load("user://settings.cfg")
    settings.set_value("display", "reduced_effects", not reduced_effects)
    if _save_settings_if_readable(settings, settings_read_error) != OK:
        return
    reduced_effects = not reduced_effects
    _sync_effects_caption()
    queue_redraw()
    play_sound("menu")

func _arena_flash_opacity() -> float:
    return 0.0 if reduced_effects else impact_flash

func _critical_outline_opacity() -> float:
    return 0.72 if reduced_effects else 0.55 + 0.35 * sin(animation_clock * 7.0)

func _sync_touch_scale_caption() -> void:
    touch_scale_button.text = "КНОПКИ: КРУПНЫЕ" if large_touch_buttons else "КНОПКИ: ОБЫЧНЫЕ"

func _toggle_touch_scale() -> void:
    if not in_menu or not menu_controls_page.visible:
        return
    var settings := ConfigFile.new()
    var settings_read_error := settings.load("user://settings.cfg")
    settings.set_value("controls", "large_touch_buttons", not large_touch_buttons)
    if _save_settings_if_readable(settings, settings_read_error) != OK:
        return
    large_touch_buttons = not large_touch_buttons
    _sync_touch_scale_caption()
    _layout_touch_controls()
    play_sound("menu")

func _sync_touch_layout_caption() -> void:
    touch_layout_button.text = "СЕНСОР: ДЖОЙСТИК СПРАВА" if mirrored_touch else "СЕНСОР: ДЖОЙСТИК СЛЕВА"

func _toggle_touch_layout() -> void:
    if not in_menu or not menu_controls_page.visible:
        return
    var settings := ConfigFile.new()
    var settings_read_error := settings.load("user://settings.cfg")
    settings.set_value("controls", "mirror_touch", not mirrored_touch)
    if _save_settings_if_readable(settings, settings_read_error) != OK:
        return
    mirrored_touch = not mirrored_touch
    _sync_touch_layout_caption()
    _layout_touch_controls()
    play_sound("menu")

func _open_menu_controls() -> void:
    if not menu_layer.visible:
        return
    menu_layer.hide()
    menu_controls_page.show()
    menu_controls_back.grab_focus()

func _close_menu_controls() -> void:
    if not menu_controls_page.visible:
        return
    menu_controls_page.hide()
    menu_layer.show()
    menu_controls_button.grab_focus()

# A shared theme for real menu, selection and training controls on both
# Android and Windows. Circular combat controls retain their distinct HUD.
func _style_veyrion_buttons() -> void:
    for node in find_children("*", "Button", true, false):
        var button := node as Button
        if button in controls.values():
            continue
        var normal := StyleBoxFlat.new()
        normal.bg_color = Color("#1b3157")
        normal.border_color = Color("#568bc9")
        normal.set_border_width_all(2)
        normal.set_corner_radius_all(14)
        normal.shadow_color = Color(0.0, 0.0, 0.0, 0.3)
        normal.shadow_size = 4
        var hover := normal.duplicate() as StyleBoxFlat
        hover.bg_color = Color("#30568b")
        var pressed := normal.duplicate() as StyleBoxFlat
        pressed.bg_color = Color("#4371aa")
        var disabled := normal.duplicate() as StyleBoxFlat
        disabled.bg_color = Color("#182339")
        button.add_theme_stylebox_override("normal", normal)
        button.add_theme_stylebox_override("hover", hover)
        button.add_theme_stylebox_override("pressed", pressed)
        button.add_theme_stylebox_override("disabled", disabled)
        if button not in selection_buttons:
            button.add_theme_color_override("font_color", Color("#ecf5ff"))
        button.add_theme_color_override("font_hover_color", Color("#ffffff"))

func _choose_new_bout(practice: bool) -> void:
    # Menu actions select the mode explicitly; leaving practice is not a
    # request to reuse it. The score is reset when the fighter is confirmed.
    training_mode = practice
    show_selection()

func show_selection() -> void:
    personal_record_label.text = "КОМБО: x%d\nПОБЕДЫ В КАРЬЕРЕ: %d%%" % [
        personal_best_combo, CombatRules.career_win_rate(career_record)]
    play_sound("menu")
    in_menu = true
    menu_layer.visible = false
    selection_layer.visible = true
    dash_button.visible = false
    training_target_button.visible = false
    training_reset_button.visible = false
    training_spacing_button.visible = false
    training_height_button.visible = false
    training_guard_button.visible = false
    training_attack_button.visible = false
    training_pace_button.visible = false
    training_challenge_button.visible = false
    training_single_button.visible = false
    training_attack_label.visible = false
    training_challenge_button.visible = false
    training_range_label.visible = false
    dash_queued = false
    preview_fighter(selection_choice)

func preview_fighter(index: int) -> void:
    selection_choice = index
    selection_preview.texture = fighter_textures[index]
    selection_name.text = fighter_names[index]
    costume_button.text = "КОСТЮМ: " + costume_names[selected_costume]
    opponent_button.text = "СОПЕРНИК: " + ("СЛУЧАЙНЫЙ" if selected_opponent < 0 else fighter_names[selected_opponent])
    # Reflect the restored costume immediately on the selection screen.
    selection_preview.modulate = Color.WHITE if selected_costume == 0 else Color("#c9d7ff") if selected_costume == 1 else Color("#ffc4d9")
    for i in range(selection_buttons.size()):
        selection_buttons[i].modulate = Color("#ffffff") if i == index else Color("#85849a")

func save_selection_preferences() -> void:
    # Keep audio and any future settings intact when saving fighter choices.
    var settings := ConfigFile.new()
    var settings_read_error := settings.load("user://settings.cfg")
    # Costume and opponent can be saved while browsing another fighter.
    # Only "В БОЙ" changes the fighter to restore on the next startup.
    settings.set_value("selection", "fighter", selected_fighter)
    settings.set_value("selection", "costume", selected_costume)
    settings.set_value("selection", "opponent", selected_opponent)
    _save_settings_if_readable(settings, settings_read_error)

# Match length is a local preference; changing it affects the next round only.
func cycle_round_duration() -> void:
    var durations := [30, 60, 99, 120, 180]
    var index := durations.find(int(round_duration))
    round_duration = float(durations[(index + 1) % durations.size()])
    duration_button.text = "ТАЙМЕР РАУНДА: %d СЕК" % int(round_duration)
    var settings := ConfigFile.new()
    var settings_read_error := settings.load("user://settings.cfg")
    settings.set_value("match", "duration", int(round_duration))
    _save_settings_if_readable(settings, settings_read_error)
    play_sound("menu")

# A full gameplay setting: opponent movement, decisions and attack recovery
# scale together. Changes apply to the next frame and persist across restarts.
func cycle_ai_difficulty() -> void:
    ai_difficulty = (ai_difficulty + 1) % 3
    difficulty_button.text = "СЛОЖНОСТЬ ИИ: " + ["НОВИЧОК", "СТАНДАРТ", "МАСТЕР"][ai_difficulty]
    var settings := ConfigFile.new()
    var settings_read_error := settings.load("user://settings.cfg")
    settings.set_value("match", "ai_difficulty", ai_difficulty)
    _save_settings_if_readable(settings, settings_read_error)
    play_sound("menu")

func cycle_match_target() -> void:
    match_target_wins = 0 if match_target_wins == 2 else 2
    match_button.text = "МАТЧ: ДО 2 ПОБЕД" if match_target_wins == 2 else "МАТЧ: БЕЗ ЛИМИТА"
    var settings := ConfigFile.new()
    var settings_read_error := settings.load("user://settings.cfg")
    settings.set_value("match", "target_wins", match_target_wins)
    _save_settings_if_readable(settings, settings_read_error)
    play_sound("menu")

func cycle_costume() -> void:
    selected_costume = (selected_costume + 1) % costume_names.size()
    costume_button.text = "КОСТЮМ: " + costume_names[selected_costume]
    selection_preview.modulate = Color.WHITE if selected_costume == 0 else Color("#c9d7ff") if selected_costume == 1 else Color("#ffc4d9")
    save_selection_preferences()
    play_sound("menu")

func cycle_opponent() -> void:
    selected_opponent = (selected_opponent + 2) % (fighter_names.size() + 1) - 1
    opponent_button.text = "СОПЕРНИК: " + ("СЛУЧАЙНЫЙ" if selected_opponent < 0 else fighter_names[selected_opponent])
    save_selection_preferences()
    play_sound("menu")

func select_fighter(index: int) -> void:
    selected_fighter = index
    selection_choice = index
    save_selection_preferences()
    enemy_fighter = selected_opponent if selected_opponent >= 0 else (index + randi_range(1, 3)) % fighter_names.size()
    # Choosing a fighter starts a new match. Never carry a previous
    # character's wins, losses or draws into the next match.
    player_wins = 0
    enemy_wins = 0
    draws = 0
    match_round_history.clear()
    training_knockouts = 0
    training_guarded_hits = 0
    training_attack_attempts = 0
    training_dodges = 0
    training_defense_streak = 0
    training_best_defense_streak = 0
    training_challenge_running = false
    training_challenge_remaining = 60.0
    training_challenge_result = ""
    training_attack_timer = training_attack_interval()
    training_attack_windup = 0.0
    training_elapsed = 0.0
    training_hud_last = 0.0
    score_label.text = "МИШЕНЕЙ: 0 • УРОН: 0 • DPS: 0 • БЛОК: 0 • ПАРИР: 0/0 • УКЛ: 0" if training_mode else "ИГРОК 0 : 0 ПРОТИВНИК  •  НИЧЬИХ: 0"
    update_health_labels()
    selection_layer.visible = false
    restart_round()
    start_game()

func make_sound(duration: float, start_hz: float, end_hz: float, volume: float, noise_mix: int) -> AudioStreamWAV:
    var sample_rate := 22050
    var sample_count := int(duration * float(sample_rate))
    var bytes := PackedByteArray()
    bytes.resize(sample_count * 2)
    var phase := 0.0
    for i in range(sample_count):
        var t: float = float(i) / float(sample_count)
        var hz: float = lerpf(start_hz, end_hz, t)
        phase += TAU * hz / float(sample_rate)
        var envelope: float = pow(1.0 - t, 2.0) * minf(1.0, t * 80.0)
        var wave: float = sin(phase) * (1.0 - float(noise_mix) * 0.5)
        if noise_mix == 1:
            wave += randf_range(-0.6, 0.6)
        var sample: int = clampi(int(wave * envelope * volume * 32767.0), -32768, 32767)
        bytes.encode_s16(i * 2, sample)
    var sound := AudioStreamWAV.new()
    sound.format = AudioStreamWAV.FORMAT_16_BITS
    sound.mix_rate = sample_rate
    sound.stereo = false
    sound.data = bytes
    return sound

func toggle_sound() -> void:
    sound_muted = not sound_muted
    sound_button.text = ("ЗВУК: ВЫКЛ" if sound_muted else "ЗВУК: ВКЛ") + ("  •  M" if not OS.has_feature("mobile") else "")
    # Preserve unrelated settings and avoid resetting the user's preference.
    var saved_settings := ConfigFile.new()
    var settings_read_error := saved_settings.load("user://settings.cfg")
    saved_settings.set_value("audio", "muted", sound_muted)
    _save_settings_if_readable(saved_settings, settings_read_error)
    if sound_muted:
        for player in audio_players:
            player.stop()
    else:
        play_sound("menu")

func play_sound(sound_name: String) -> void:
    if sound_muted or not sound_library.has(sound_name):
        return
    var player: AudioStreamPlayer = audio_players[sound_slot]
    sound_slot = (sound_slot + 1) % audio_players.size()
    player.stop()
    player.stream = sound_library[sound_name]
    player.play()

# Stop any lingering impact or victory sound when gameplay is interrupted.
func stop_active_sounds() -> void:
    for player in audio_players:
        player.stop()

# Display the reason for a stopped round, including desktop Alt-Tab
# and Android notification interruptions. No gameplay resumes until focused.
func sync_pause_overlay() -> void:
    if pause_overlay == null:
        return
    if in_menu or round_over:
        pause_overlay.visible = false
    elif manual_paused:
        pause_overlay.text = "ПАУЗА\nНАЖМИ ПРОДОЛЖИТЬ" if OS.has_feature("mobile") else "ПАУЗА\nP — ПРОДОЛЖИТЬ"
        pause_overlay.visible = true
    elif not has_game_focus:
        pause_overlay.text = "ПАУЗА\nВЕРНИСЬ В ИГРУ"
        pause_overlay.visible = true
    else:
        pause_overlay.visible = false

func toggle_pause() -> void:
    if in_menu or round_over or controls_help_label.visible or not has_game_focus:
        return
    manual_paused = not manual_paused
    sync_pause_overlay()
    pause_toggle_button.text = ("ПРОДОЛЖИТЬ" if OS.has_feature("mobile") else "ПРОДОЛЖИТЬ (P)") if manual_paused else ("ПАУЗА" if OS.has_feature("mobile") else "ПАУЗА (P)")
    if manual_paused:
        stop_active_sounds()
        _clear_combat_input()

func toggle_controls_help() -> void:
    if in_menu:
        return
    controls_help_label.visible = not controls_help_label.visible
    # Reading the controls must not cost round time or let the AI attack.
    # Release held inputs so closing help cannot resume a stuck action.
    if controls_help_label.visible:
        stop_active_sounds()
        _clear_combat_input()


func show_menu() -> void:
    # Leaving training abandons the timed challenge without saving a record.
    # It cannot remain active invisibly behind the main menu.
    if training_challenge_running:
        finish_training_challenge(false)
    training_attack_windup = 0.0
    training_single_button.visible = false
    training_challenge_button.visible = false
    controls_help_label.visible = false
    play_sound("menu")
    manual_paused = false
    pause_overlay.visible = false
    pause_toggle_button.text = "ПАУЗА" if OS.has_feature("mobile") else "ПАУЗА (P)"
    in_menu = true
    menu_controls_page.hide()
    sync_pause_overlay()
    # Release touch and button states when leaving combat so returning to
    # the arena cannot trigger a stuck attack, block, or movement.
    _clear_combat_input()
    menu_layer.visible = true
    selection_layer.visible = false
    for key in controls.keys():
        controls[key].visible = false
    pause_button.visible = false
    dash_button.visible = false
    training_target_button.visible = false
    training_reset_button.visible = false
    training_spacing_button.visible = false
    training_height_button.visible = false
    training_guard_button.visible = false
    training_attack_button.visible = false
    training_pace_button.visible = false
    training_attack_label.visible = false
    training_range_label.visible = false
    pause_toggle_button.visible = false
    controls_help_button.visible = false
    cooldown_label.visible = false
    skill_label.visible = false
    enemy_energy_label.visible = false
    round_timer_label.visible = false
    round_number_label.visible = false
    score_label.visible = false
    player_name_label.visible = false
    enemy_name_label.visible = false
    restart_button.visible = false
    change_fighter_button.visible = false
    result_panel.visible = false

func _sync_training_drill_controls() -> void:
    training_spacing_button.text = "СТАРТ ПРИ СБРОСЕ: " + ["ВДАЛИ", "ВБЛИЗИ", "СРЕДНИЙ"][training_spacing_index]
    var height := "СЛУЧАЙНЫЙ" if training_height_index == 0 else CombatRules.attack_level_label(TRAINING_HEIGHTS[training_height_index])
    training_height_button.text = "УДАР МИШЕНИ: " + height
    training_spacing_button.disabled = training_challenge_running
    training_height_button.disabled = training_challenge_running
    training_target_button.disabled = training_challenge_running
    if training_guard_button != null:
        training_guard_button.disabled = training_challenge_running
    if training_pace_button != null:
        training_pace_button.disabled = training_challenge_running
    _sync_training_single_button()

func _sync_training_single_button() -> void:
    if training_reset_button != null:
        training_reset_button.disabled = training_challenge_running or _manual_training_windup()
    if training_challenge_button != null:
        training_challenge_button.disabled = not training_challenge_running and _manual_training_windup()
    if training_attack_button != null:
        training_attack_button.disabled = training_challenge_running or _manual_training_windup()

    if training_single_button != null:
        training_single_button.disabled = (training_challenge_running or
            training_attack_enabled or training_attack_windup > 0.0)

func _begin_training_strike() -> void:
    training_challenge_result = ""
    training_attack_level = randi_range(-1, 1) if training_challenge_running or training_height_index == 0 else TRAINING_HEIGHTS[training_height_index]
    training_attack_windup = training_attack_telegraph()
    training_attack_label.text = "ЗАМАХ: %s %.1fс" % [
        CombatRules.attack_level_label(training_attack_level), training_attack_windup]
    _sync_training_single_button()

func request_training_strike() -> void:
    if not training_mode or not _combat_input_enabled():
        return
    if training_challenge_running or training_attack_enabled or training_attack_windup > 0.0:
        return
    if absf(x_left - x_right) >= 150.0:
        training_attack_label.text = "ПОДОЙДИ БЛИЖЕ"
        return
    _begin_training_strike()

func cycle_training_spacing() -> void:
    if not training_mode or not _combat_input_enabled() or training_challenge_running:
        return
    training_spacing_index = (training_spacing_index + 1) % TRAINING_SPACINGS.size()
    _sync_training_drill_controls()
    play_sound("menu")

func cycle_training_height() -> void:
    if not training_mode or not _combat_input_enabled() or training_challenge_running:
        return
    training_height_index = (training_height_index + 1) % TRAINING_HEIGHTS.size()
    # A new height applies to the next strike, not the current windup.
    if training_attack_windup <= 0.0:
        training_attack_timer = training_attack_interval()
    _sync_training_drill_controls()
    play_sound("menu")

func training_target_caption() -> String:
    if not training_target_moves:
        return "МИШЕНЬ: СТОИТ"
    return "МИШЕНЬ: БЫСТРО" if training_target_speed == 2 else "МИШЕНЬ: МЕДЛЕННО"

func update_training_range() -> void:
    if not training_mode:
        return
    var distance := absf(x_left - x_right)
    var aligned := absf(y_left - 610.0) < 115.0
    var normal_hit := distance < 155.0 and aligned
    var special_hit := distance < 195.0 and aligned
    var preview := CombatRules.training_damage_preview(combo_hits, training_target_guarding)
    training_range_label.text = "ДИСТ: %d • УДАР: %s • СПЕЦ: %s\nУРОН: %d • СПЕЦ: %d (нужно %d энергии)" % [
        roundi(distance), "ДА" if normal_hit else "НЕТ",
        "ДА" if special_hit else "НЕТ",
        preview.x, preview.y, int(skill_cost)]
    training_range_label.add_theme_color_override("font_color",
        Color("#76e5b0") if normal_hit else
        Color("#ffd17a") if special_hit else Color("#ff8b9e"))

func toggle_training_guard() -> void:
    if not training_mode or not _combat_input_enabled() or training_challenge_running:
        return
    training_target_guarding = not training_target_guarding
    training_guard_button.text = "ЩИТ МИШЕНИ: ВКЛ" if training_target_guarding else "ЩИТ МИШЕНИ: ВЫКЛ"
    play_sound("menu")

func training_attack_interval() -> float:
    return 4.0 if training_attack_pace == 0 else 1.5 if training_attack_pace == 2 else 2.5

func training_attack_telegraph() -> float:
    return 1.0 if training_attack_pace == 0 else 0.4 if training_attack_pace == 2 else 0.65

func training_pace_caption() -> String:
    return "ТЕМП МИШЕНИ: " + TRAINING_PACE_NAMES[training_attack_pace]

func _training_pace_record_caption(pace: int) -> String:
    return "%s • РЕКОРД %d" % [TRAINING_PACE_NAMES[pace], training_pace_bests[pace]]

func cycle_training_attack_pace() -> void:
    if not training_mode or not _combat_input_enabled():
        return
    if training_challenge_running:
        return
    training_attack_pace = (training_attack_pace + 1) % 3
    training_pace_button.text = training_pace_caption()
    training_challenge_result = ""
    if training_attack_windup <= 0.0 and not training_attack_enabled:
        training_attack_label.text = _training_pace_record_caption(training_attack_pace)
    # Preserve the already-announced strike; the new pace applies next.
    if training_attack_windup <= 0.0:
        training_attack_timer = training_attack_interval()
    _sync_training_single_button()
    var settings := ConfigFile.new()
    var settings_read_error := settings.load("user://settings.cfg")
    settings.set_value("training", "attack_pace", training_attack_pace)
    _save_settings_if_readable(settings, settings_read_error)
    play_sound("menu")

func _manual_training_windup() -> bool:
    return not training_attack_enabled and training_attack_windup > 0.0

func toggle_training_attacks() -> void:
    if not training_mode or not _combat_input_enabled():
        return
    if training_challenge_running:
        return # Keep the 60-second drill's attack pattern fixed.
    if _manual_training_windup():
        return # Let the requested strike finish before switching to automatic attacks.
    training_attack_enabled = not training_attack_enabled
    training_attack_timer = training_attack_interval()
    training_attack_windup = 0.0
    training_attack_button.text = "МИШЕНЬ АТАКУЕТ: ДА" if training_attack_enabled else "МИШЕНЬ АТАКУЕТ: НЕТ"
    training_attack_label.text = "Тренировка парирования" if training_attack_enabled else ""
    _sync_training_single_button()
    play_sound("menu")

func toggle_training_challenge() -> void:
    if not training_mode or not _combat_input_enabled():
        return
    if training_challenge_running:
        finish_training_challenge(false)
        return
    if _manual_training_windup():
        return # Let the requested strike land before resetting the session.
    # Start with fresh counters; keep normal training records separate.
    _free_training_attacks_before_challenge = training_attack_enabled
    reset_training_session()
    training_challenge_running = true
    x_left = x_right - TRAINING_SPACINGS[0]
    update_training_range()
    _sync_training_drill_controls()
    training_challenge_remaining = 60.0
    round_timer_label.text = str(ceili(training_challenge_remaining))
    training_challenge_result = ""
    training_attack_enabled = true
    training_attack_timer = training_attack_interval()
    training_attack_windup = 0.0
    training_attack_button.text = "МИШЕНЬ АТАКУЕТ: ДА"
    training_challenge_button.text = "ЗАЩИТА 60 С • ЗАВЕРШИТЬ"
    _refresh_training_score_label()
    play_sound("menu")

func finish_training_challenge(completed: bool) -> void:
    if not training_challenge_running:
        return
    training_challenge_running = false
    training_attack_enabled = _free_training_attacks_before_challenge
    training_attack_windup = 0.0
    training_attack_timer = training_attack_interval()
    _sync_training_drill_controls()
    training_attack_button.text = "МИШЕНЬ АТАКУЕТ: ДА" if training_attack_enabled else "МИШЕНЬ АТАКУЕТ: НЕТ"
    training_challenge_button.text = "ЗАЩИТА 60 С • СТАРТ"
    round_timer_label.text = "∞"
    var score := CombatRules.defense_challenge_score(successful_parries, training_dodges)
    var eligible := CombatRules.eligible_defense_record(
        completed, training_attack_attempts)
    var pace := training_attack_pace
    if eligible and (score > training_challenge_best or
            training_best_defense_streak > training_challenge_best_streak or
            score > training_pace_bests[pace] or
            training_best_defense_streak > training_pace_streaks[pace]):
        training_pace_bests[pace] = maxi(training_pace_bests[pace], score)
        training_pace_streaks[pace] = maxi(training_pace_streaks[pace], training_best_defense_streak)
        training_challenge_best = maxi(training_challenge_best, score)
        training_challenge_best_streak = maxi(
            training_challenge_best_streak, training_best_defense_streak)
        var settings := ConfigFile.new()
        var settings_read_error := settings.load("user://settings.cfg")
        settings.set_value("training", "best_defense_60s", training_challenge_best)
        settings.set_value("training", "best_defense_streak", training_challenge_best_streak)
        settings.set_value("training", "defense_60s_pace_%d" % pace, training_pace_bests[pace])
        settings.set_value("training", "defense_streak_pace_%d" % pace, training_pace_streaks[pace])
        _save_settings_if_readable(settings, settings_read_error)
    var rank := CombatRules.defense_challenge_grade(
        successful_parries, training_dodges, training_attack_attempts)
    var result_title := "ПРЕРВАНО" if not completed else (
        "ИТОГ" if eligible else "НЕ ЗАЧТЕНО (меньше 3 атак)")
    training_challenge_result = "%s: %d • РАНГ %s\n%s • СЕРИЯ %d/%d" % [
        result_title, score, rank, _training_pace_record_caption(pace),
        training_best_defense_streak, training_pace_streaks[pace]]
    training_attack_label.text = training_challenge_result
    _refresh_training_score_label()
    play_sound("victory" if completed else "menu")

func toggle_training_target() -> void:
    if not training_mode or not _combat_input_enabled() or training_challenge_running:
        return
    # Cycle stationary -> slow -> fast -> stationary for a repeatable
    # spacing drill on keyboard and touch devices.
    if not training_target_moves:
        training_target_moves = true
        training_target_speed = 1
    elif training_target_speed == 1:
        training_target_speed = 2
    else:
        training_target_moves = false
    training_target_button.text = training_target_caption()
    play_sound("menu")

# Reset the entire training drill without changing the chosen fighter or
# accidentally modifying ranked combo records.
func reset_training_session() -> void:
    if not training_mode or not _combat_input_enabled() or training_challenge_running or _manual_training_windup():
        return
    training_knockouts = 0
    training_guarded_hits = 0
    training_attack_attempts = 0
    training_dodges = 0
    training_challenge_running = false
    training_challenge_remaining = 60.0
    training_challenge_result = ""
    training_challenge_button.text = "ЗАЩИТА 60 С • СТАРТ"
    _sync_training_drill_controls()
    training_elapsed = 0.0
    training_hud_last = 0.0
    score_label.text = "ТРЕНИРОВКА • МИШЕНЕЙ: 0 • УРОН: 0 • DPS: 0 • БЛОК: 0 • ПАРИР: 0/0 • УКЛ: 0"
    restart_round()
    play_sound("menu")

func start_game() -> void:
    controls_help_label.visible = false
    play_sound("menu")
    in_menu = false
    sync_pause_overlay()
    menu_layer.visible = false
    for key in controls.keys():
        controls[key].visible = true
    pause_button.visible = true
    dash_button.visible = true
    training_target_button.visible = training_mode
    training_reset_button.visible = training_mode
    training_spacing_button.visible = training_mode
    training_height_button.visible = training_mode
    training_single_button.visible = training_mode
    _sync_training_drill_controls()
    training_guard_button.visible = training_mode
    training_attack_button.visible = training_mode
    training_pace_button.visible = training_mode
    training_pace_button.text = training_pace_caption()
    training_attack_label.visible = training_mode
    training_challenge_button.visible = training_mode
    training_range_label.visible = training_mode
    update_training_range()
    training_target_button.text = training_target_caption()
    training_guard_button.text = "ЩИТ МИШЕНИ: ВКЛ" if training_target_guarding else "ЩИТ МИШЕНИ: ВЫКЛ"
    training_attack_button.text = "МИШЕНЬ АТАКУЕТ: ДА" if training_attack_enabled else "МИШЕНЬ АТАКУЕТ: НЕТ"
    training_attack_label.text = "" if not training_attack_enabled else "Тренировка парирования"
    pause_toggle_button.visible = true
    controls_help_button.visible = true
    cooldown_label.visible = true
    skill_label.visible = true
    enemy_energy_label.visible = true
    round_timer_label.visible = true
    round_number_label.visible = true
    score_label.visible = true
    player_name_label.visible = true
    enemy_name_label.visible = true
    restart_button.visible = round_over
    change_fighter_button.visible = round_over
    result_panel.visible = round_over
    update_health_labels()

func toggle_result_details() -> void:
    if not round_over or result_full_text.is_empty():
        return
    result_details_expanded = not result_details_expanded
    if result_details_expanded:
        result_label.text = result_full_text
        result_details_button.text = CombatRules.result_details_caption(true, get_viewport_rect().size)
    else:
        result_label.text = CombatRules.compact_result_summary(result_full_text)
        result_details_button.text = CombatRules.result_details_caption(false, get_viewport_rect().size)
    result_scroll.scroll_vertical = 0


func _touch_origin(action: String, width: float) -> Vector2:
    var origin: Vector2 = TOUCH_ORIGINS[action]
    if mirrored_touch:
        origin.x = TOUCH_LAYOUT_WIDTH - origin.x - width
    return origin

func _large_touch_rect(action: String, viewport: Vector2) -> Rect2:
    var design: Rect2 = LARGE_TOUCH_RECTS[action]
    var factor := clampf(minf(viewport.x / TOUCH_LAYOUT_WIDTH, viewport.y / 720.0), 0.01, 1.0)
    var position := Vector2(
        viewport.x - (TOUCH_LAYOUT_WIDTH - design.position.x) * factor,
        viewport.y - (720.0 - design.position.y) * factor)
    var size := design.size * factor
    if mirrored_touch:
        position.x = viewport.x - position.x - size.x
    return Rect2(position, size)

func _layout_touch_controls() -> void:
    var viewport_size := get_viewport_rect().size
    joystick_center = CombatRules.joystick_center_for_viewport(viewport_size)
    if mirrored_touch:
        joystick_center.x = viewport_size.x - joystick_center.x
    for action in controls:
        var button: Button = controls[action]
        if large_touch_buttons:
            var hitbox := _large_touch_rect(action, viewport_size)
            button.size = hitbox.size
            button.position = hitbox.position
        else:
            button.size = Vector2(92, 92)
            button.position = _touch_origin(action, button.size.x)
    if dash_button != null:
        if large_touch_buttons:
            var hitbox := _large_touch_rect("DASH", viewport_size)
            dash_button.size = hitbox.size
            dash_button.position = hitbox.position
        else:
            dash_button.size = STANDARD_DASH_MOBILE if OS.has_feature("mobile") else STANDARD_DASH_DESKTOP
            dash_button.position = _touch_origin("DASH", dash_button.size.x)
    # Release active inputs before different controls occupy their old positions.
    _clear_combat_input()
    queue_redraw()

func _layout_result_overlay() -> void:
    if result_panel == null or result_label == null or restart_button == null or change_fighter_button == null:
        return
    _layout_touch_controls()
    var rects := CombatRules.result_overlay_rects(get_viewport_rect().size)
    var panel_rect: Rect2 = rects["panel"]
    var restart_rect: Rect2 = rects["restart"]
    var change_rect: Rect2 = rects["change"]
    result_panel.position = panel_rect.position
    result_panel.size = panel_rect.size
    var insets := CombatRules.result_content_insets(panel_rect.size)
    result_margin.add_theme_constant_override("margin_left", insets.x)
    result_margin.add_theme_constant_override("margin_right", insets.x)
    result_margin.add_theme_constant_override("margin_top", insets.y)
    result_margin.add_theme_constant_override("margin_bottom", insets.y)
    result_label.custom_minimum_size = Vector2(
        maxf(0.0, panel_rect.size.x - float(insets.x * 2) - 12.0), 0.0)
    result_label.add_theme_font_size_override("font_size",
        CombatRules.result_font_size(get_viewport_rect().size))
    result_details_button.text = CombatRules.result_details_caption(
        result_details_expanded, get_viewport_rect().size)
    result_details_button.add_theme_font_size_override("font_size",
        CombatRules.result_details_font_size(get_viewport_rect().size))
    restart_button.position = restart_rect.position
    restart_button.size = restart_rect.size
    change_fighter_button.position = change_rect.position
    change_fighter_button.size = change_rect.size
    _layout_accuracy_hud()

# On narrow Android screens keep the combat area free of a large two-line
# desktop statistics panel. Full details are still visible after the round.
func _layout_accuracy_hud() -> void:
    if accuracy_label == null:
        return
    var viewport := get_viewport_rect().size
    accuracy_label.visible = viewport.x >= 480.0
    if viewport.x < 900.0:
        accuracy_label.position = Vector2(viewport.x * 0.30, maxf(0.0, viewport.y - 52.0))
        accuracy_label.size = Vector2(viewport.x * 0.64, 42.0)
        accuracy_label.add_theme_font_size_override("font_size", 12)
    else:
        accuracy_label.position = Vector2(400, 663)
        accuracy_label.size = Vector2(570, 54)
        accuracy_label.add_theme_font_size_override("font_size", 15)

# Warn before the opponent has enough energy for a special attack.
# The text as well as the color changes, so the warning is accessible on mobile.
func update_enemy_energy_label() -> void:
    var ready := enemy_energy >= skill_cost
    enemy_energy_label.text = ("СПЕЦ ВРАГА ГОТОВ: %d/100" if ready else "ЭНЕРГИЯ ВРАГА: %d/100") % int(enemy_energy)
    enemy_energy_label.add_theme_color_override("font_color",
        Color("#ff737e") if ready else Color("#fff0d7"))

# Keep the exact HP visible alongside the colored bars on both platforms.
func update_health_labels() -> void:
    hp_advantage_label.text = CombatRules.health_advantage_label(hp_left, hp_right)
    hp_advantage_label.add_theme_color_override("font_color",
        Color("#ff737e") if hp_left < hp_right else Color("#80d9ff"))
    player_name_label.text = "%s  •  %d HP" % [fighter_names[selected_fighter], hp_left]
    enemy_name_label.text = "%s  •  %d HP" % [fighter_names[enemy_fighter], hp_right]
    # Low-health warnings are visible without relying on the HP bar alone.
    # Reset the color at the start of every new round.
    player_name_label.add_theme_color_override("font_color",
        Color("#ff737e") if hp_left <= 25 else Color("#e7f0ff"))
    enemy_name_label.add_theme_color_override("font_color",
        Color("#ff737e") if hp_right <= 25 else Color("#e7f0ff"))

func update_accuracy_label() -> void:
    if get_viewport_rect().size.x < 900.0:
        accuracy_label.text = CombatRules.compact_accuracy_caption(
            hits_landed, attacks_attempted, combo_hits, best_combo, blocked_hits)
        accuracy_label.add_theme_color_override("font_color",
            Color("#ffd47d") if combo_hits > 1 else Color("#80d9ff"))
        return
    var accuracy := 0
    if attacks_attempted > 0:
        accuracy = roundi(float(hits_landed) * 100.0 / float(attacks_attempted))
    if attacks_attempted == 0:
        accuracy_label.text = "ТОЧНОСТЬ: — (нет атак)"
    else:
        accuracy_label.text = "ТОЧНОСТЬ: %d/%d (%d%%)  •  ПРОМАХИ: %d" % [hits_landed, attacks_attempted, accuracy, maxi(0, attacks_attempted - hits_landed)]
    # Make an active combo visible without permanently changing HUD colors.
    accuracy_label.add_theme_color_override("font_color",
        Color("#ffd47d") if combo_hits > 1 else Color("#80d9ff"))
    if combo_hits > 1:
        accuracy_label.text += "\nКОМБО x%d  •  РЕКОРД x%d" % [combo_hits, best_combo]
    elif best_combo > 1:
        accuracy_label.text += "\nРЕКОРД КОМБО x%d" % best_combo
    # Keep stats within two lines even when the current combo has ended.
    if blocked_hits > 0:
        accuracy_label.text += ("%sБЛОКИ: %d" % ["  •  " if combo_hits > 1 or best_combo > 1 else "\n", blocked_hits])


func restart_round() -> void:
    # The rematch action starts a fresh score only after a finished match.
    # Ordinary round restarts retain the score, including drawn rounds.
    if match_finished:
        player_wins = 0
        enemy_wins = 0
        draws = 0
        match_round_history.clear()
        match_finished = false
        score_label.text = "ИГРОК 0 : 0 ПРОТИВНИК  •  НИЧЬИХ: 0"
    controls_help_label.visible = false
    manual_paused = false
    pause_overlay.visible = false
    pause_toggle_button.text = "ПАУЗА" if OS.has_feature("mobile") else "ПАУЗА (P)"
    # A new round must never inherit held attacks or a captured joystick touch.
    _clear_combat_input()
    hp_left = 100
    hp_right = 100
    update_health_labels()
    x_right = 900.0
    x_left = x_right - TRAINING_SPACINGS[training_spacing_index] if training_mode else 300.0
    training_target_direction = 1.0
    training_attack_timer = training_attack_interval()
    training_attack_windup = 0.0
    _sync_training_single_button()
    y_left = 610.0
    velocity_y = 0.0
    player_crouching = false
    player_attack_level = 0
    enemy_attack_level = 0
    attack_cooldown = 0.0
    enemy_cooldown = 0.0
    enemy_windup = 0.0
    enemy_hitstun = 0.0
    player_hitstun = 0.0
    enemy_pending_special = false
    combo_hits = 0
    best_combo = 0
    damage_dealt = 0
    training_guarded_hits = 0
    training_attack_attempts = 0
    training_dodges = 0
    damage_taken = 0
    hits_landed = 0
    attacks_attempted = 0
    hits_received = 0
    blocked_hits = 0
    guard_breaks = 0
    guard_break_flash = 0.0
    parry_window = 0.0
    parry_cooldown = 0.0
    guard_was_pressed = false
    successful_parries = 0
    update_accuracy_label()
    combo_timer = 0.0
    block_timer = 0.0
    guard_stamina = 100.0
    guard_recovery_delay = 0.0
    guard_exhausted = false
    guard_status_label.text = CombatRules.guard_readiness_label(guard_stamina, false)
    dash_cooldown = 0.0
    dash_invulnerable = 0.0
    dash_queued = false
    skill_energy = 0.0
    enemy_energy = 0.0
    enemy_skill_fx = 0.0
    # Reset HUD immediately; never show stale cooldown/combo from last round.
    skill_label.text = "ЭНЕРГИЯ 0/100"
    update_enemy_energy_label()
    cooldown_label.text = "ГОТОВО"
    round_seconds = round_duration
    round_timer_label.text = "∞" if training_mode else str(int(round_duration))
    timer_warning_active = false
    final_countdown_active = false
    round_timer_label.add_theme_color_override("font_color", Color.WHITE)
    round_number_label.text = "ТРЕНИРОВКА • МИШЕНЕЙ: %d" % training_knockouts if training_mode else "РАУНД %d" % (player_wins + enemy_wins + draws + 1)
    round_over = false
    sync_pause_overlay()
    player_attack_fx = 0.0
    enemy_attack_fx = 0.0
    player_hit_fx = 0.0
    enemy_hit_fx = 0.0
    ai_timer = 0.0
    ai_retreat = false
    enemy_guarding = false
    enemy_guard_stamina = 100.0
    enemy_guard_exhausted = false
    enemy_crouching = false
    result_panel.visible = false
    if not in_menu:
        for key in controls.keys():
            controls[key].visible = true
        dash_button.visible = true
        cooldown_label.visible = true
        accuracy_label.visible = true
        skill_label.visible = true
        enemy_energy_label.visible = true
        guard_status_label.visible = true
        hp_advantage_label.visible = true
    restart_button.visible = false
    change_fighter_button.visible = false
    queue_redraw()

# outcome: 1 = victory, -1 = defeat, 0 = draw (equal HP at timeout).
func finish_round(outcome: int) -> void:
    if round_over:
        return
    round_over = true
    _clear_combat_input()
    update_health_labels()
    if outcome > 0:
        play_sound("victory")
        player_wins += 1
        result_label.text = "ПОБЕДА!"
    elif outcome < 0:
        play_sound("defeat")
        enemy_wins += 1
        result_label.text = "ПОРАЖЕНИЕ!"
    else:
        play_sound("menu")
        draws += 1
        result_label.text = "НИЧЬЯ!"
    # Distinguish a time-limit decision from a knockout for both platforms.
    var decision := ""
    if round_seconds <= 0.0:
        decision = "ПО ВРЕМЕНИ"
    elif hp_left <= 0 or hp_right <= 0:
        decision = "НОКАУТ"
    if not decision.is_empty():
        result_label.text += "\n" + decision
    var short_outcome := "Победа" if outcome > 0 else ("Поражение" if outcome < 0 else "Ничья")
    var round_entry := "%d. %s" % [player_wins + enemy_wins + draws, short_outcome]
    if not decision.is_empty():
        round_entry += " · " + decision.to_lower()
    match_round_history.append(round_entry)
    if match_round_history.size() > ROUND_HISTORY_LIMIT:
        match_round_history.remove_at(0)
    # Explain timeout victories and narrow defeats with exact remaining HP.
    # Time spent in active combat excludes pauses and background interruptions.
    # A knockout and a time-limit decision now show comparable durations.
    var elapsed_seconds := clampi(ceili(round_duration - round_seconds), 0, int(round_duration))
    result_label.text += "\nВРЕМЯ БОЯ: %d / %d сек" % [elapsed_seconds, int(round_duration)]
    result_label.text += "\nHP: %d / %d" % [hp_left, hp_right]
    result_label.text += "\nУРОН: %d нанесено / %d получено" % [damage_dealt, damage_taken]
    result_label.text += "\nПОПАДАНИЯ: %d / %d  •  БЛОК: %d  •  ПРОБОЕВ: %d  •  ПАРИРОВАНИЙ: %d" % [hits_landed, hits_received, blocked_hits, guard_breaks, successful_parries]
    # Accuracy is based on actual attacks, not key presses during cooldown.
    # No attacks means no accuracy measurement, not a 0% miss rate.
    if attacks_attempted == 0:
        result_label.text += "\nТОЧНОСТЬ: — (нет атак)"
    else:
        var accuracy := roundi(float(hits_landed) * 100.0 / float(attacks_attempted))
        result_label.text += "\nТОЧНОСТЬ: %d%% (%d из %d)" % [accuracy, hits_landed, attacks_attempted]
    if best_combo > 1:
        result_label.text += "\nКОМБО: %d  •  ЛИЧНЫЙ РЕКОРД: %d" % [best_combo, personal_best_combo]
    # A match-only rating is visible on both Android and Windows, never
    # mixed with saved career wins or the training challenge.
    var performance := CombatRules.round_performance_score(outcome,
        hits_landed, attacks_attempted, damage_dealt, damage_taken, successful_parries)
    var grade := CombatRules.round_performance_grade(outcome,
        hits_landed, attacks_attempted, damage_dealt, damage_taken, successful_parries)
    result_label.text += "\n✦ РЕЙТИНГ БОЯ: %s  •  %d/100" % [grade, performance]
    result_label.text += "\n" + CombatRules.round_training_tip(
        hits_landed, attacks_attempted, damage_dealt, damage_taken, successful_parries)
    result_label.add_theme_color_override("font_color",
        Color("#ffe08c") if grade in ["S", "A"] else Color("#c3dcff"))
    # Ranked career stats persist between sessions, but training never
    # enters finish_round. Save once at the end, not after each hit.
    career_record = CombatRules.next_career_record(career_record, outcome)
    result_label.text += "\nКАРЬЕРА: %d побед / %d поражений / %d ничьих • %d%% побед" % [
        career_record.x, career_record.y, career_record.z,
        CombatRules.career_win_rate(career_record)]
    var record_settings := ConfigFile.new()
    var settings_read_error := record_settings.load("user://settings.cfg")
    record_settings.set_value("records", "best_combo", personal_best_combo)
    record_settings.set_value("records", "career_wins", career_record.x)
    record_settings.set_value("records", "career_losses", career_record.y)
    record_settings.set_value("records", "career_draws", career_record.z)
    _save_settings_if_readable(record_settings, settings_read_error)
    score_label.text = "ИГРОК %d : %d ПРОТИВНИК  •  НИЧЬИХ: %d" % [player_wins, enemy_wins, draws]
    match_finished = match_target_wins > 0 and (player_wins >= match_target_wins or enemy_wins >= match_target_wins)
    if match_finished:
        result_label.text = ("МАТЧ ВЫИГРАН!\n" if player_wins >= match_target_wins else "МАТЧ ПРОИГРАН!\n") + result_label.text
        restart_button.text = "НОВЫЙ МАТЧ" if OS.has_feature("mobile") else "НОВЫЙ МАТЧ (R)"
    else:
        restart_button.text = "СЛЕД. РАУНД" if OS.has_feature("mobile") else "СЛЕД. РАУНД (R)"
    # Keep the first mobile result readable: show the headline, remaining HP,
    # damage and rank. Full stats remain available through the panel button.
    result_label.text += "\nРАУНДЫ ЭТОГО МАТЧА (до %d последних):\n" % ROUND_HISTORY_LIMIT
    result_label.text += "\n".join(match_round_history)
    result_full_text = result_label.text
    result_details_expanded = false
    result_label.text = CombatRules.compact_result_summary(result_full_text)
    result_details_button.text = CombatRules.result_details_caption(false, get_viewport_rect().size)
    # Each new result starts at its headline, not at the scroll offset
    # left behind by the previous match.
    result_scroll.scroll_vertical = 0
    result_panel.visible = true
    for key in controls.keys():
        controls[key].visible = false
    dash_button.visible = false
    cooldown_label.visible = false
    accuracy_label.visible = false
    # Remove nonessential HUD text behind the scrollable result card.
    # Exact HP and damage remain available inside the result statistics.
    skill_label.visible = false
    enemy_energy_label.visible = false
    guard_status_label.visible = false
    hp_advantage_label.visible = false
    restart_button.visible = true
    change_fighter_button.visible = true

func make_rig() -> Dictionary:
    var anchors := {}
    for name in ["head", "torso", "pelvis", "chest_left", "chest_right", "glute_left", "glute_right", "arm_left", "arm_right", "leg_left", "leg_right", "hair", "pelvic_attachment", "pelvic_secondary_left", "pelvic_secondary_right"]:
        anchors[name] = Vector2.ZERO
    return anchors

# Releasing focus must also release held touch/attack inputs. Otherwise
# returning from Android notifications or desktop Alt-Tab can resume a
# stuck movement, block or attack without a fresh press.
# Native Android Back is separate from the desktop Escape shortcuts.
func _handle_system_back() -> void:
    if menu_layer == null:
        return
    if menu_controls_page.visible:
        _close_menu_controls()
    elif selection_layer.visible:
        show_menu()
    elif controls_help_label.visible:
        toggle_controls_help()
    elif not in_menu and not round_over:
        if not manual_paused:
            toggle_pause()
        # A repeated gesture must not unpause or abandon the active bout.
    elif not in_menu:
        show_menu()
    elif menu_layer.visible:
        get_tree().quit()

func _notification(what: int) -> void:
    if what == NOTIFICATION_WM_GO_BACK_REQUEST:
        _handle_system_back()
        return
    if what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
        has_game_focus = true
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
        has_game_focus = false
        stop_active_sounds()
        _clear_combat_input()
    sync_pause_overlay()

func _unhandled_key_input(event: InputEvent) -> void:
    if not (event is InputEventKey) or not event.pressed or event.echo:
        return
    # Desktop-only fullscreen shortcut works in menus and during combat.
    if not OS.has_feature("mobile") and event.keycode == KEY_F11:
        var mode := DisplayServer.window_get_mode()
        var next_mode := DisplayServer.WINDOW_MODE_FULLSCREEN
        if mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
            next_mode = DisplayServer.WINDOW_MODE_WINDOWED
        DisplayServer.window_set_mode(next_mode)
        # Save only the display setting, preserving audio and fighter choices.
        var display_settings := ConfigFile.new()
        var settings_read_error := display_settings.load("user://settings.cfg")
        display_settings.set_value("display", "fullscreen", next_mode == DisplayServer.WINDOW_MODE_FULLSCREEN)
        _save_settings_if_readable(display_settings, settings_read_error)
        get_viewport().set_input_as_handled()
        return
    # F3 keeps the optional desktop FPS counter across restarts.
    if not OS.has_feature("mobile") and event.keycode == KEY_F3:
        fps_enabled = not fps_label.visible
        fps_label.visible = fps_enabled
        fps_elapsed = 1.0
        var fps_settings := ConfigFile.new()
        var settings_read_error := fps_settings.load("user://settings.cfg")
        fps_settings.set_value("display", "show_fps", fps_enabled)
        _save_settings_if_readable(fps_settings, settings_read_error)
        get_viewport().set_input_as_handled()
        return
    # Audio can be toggled even during combat or character selection.
    if not OS.has_feature("mobile") and event.keycode == KEY_M:
        toggle_sound()
        get_viewport().set_input_as_handled()
        return
    if not OS.has_feature("mobile") and event.keycode == KEY_F1 and not in_menu:
        toggle_controls_help()
        get_viewport().set_input_as_handled()
        return
    # Escape closes the help overlay first, instead of accidentally
    # abandoning the match while the player is reading controls.
    if controls_help_label.visible:
        if event.keycode == KEY_ESCAPE:
            toggle_controls_help()
        get_viewport().set_input_as_handled()
        return
    if not has_game_focus:
        return
    # The selection screen is a menu too, but Escape should go back.
    if event.keycode == KEY_ESCAPE and selection_layer.visible:
        show_menu()
        get_viewport().set_input_as_handled()
        return
    if in_menu:
        return
    if event.keycode == KEY_R and training_mode and not manual_paused and not round_over:
        reset_training_session()
        get_viewport().set_input_as_handled()
        return
    if event.keycode == KEY_T and training_mode and not manual_paused and not round_over:
        toggle_training_target()
        get_viewport().set_input_as_handled()
        return
    if event.keycode == KEY_G and training_mode and not manual_paused and not round_over:
        toggle_training_guard()
        get_viewport().set_input_as_handled()
        return
    if event.keycode == KEY_B and training_mode and not manual_paused and not round_over:
        cycle_training_attack_pace()
        get_viewport().set_input_as_handled()
        return
    if event.keycode == KEY_SHIFT and not manual_paused and not round_over:
        dash_queued = true
        get_viewport().set_input_as_handled()
        return
    if event.keycode == KEY_P:
        toggle_pause()
        get_viewport().set_input_as_handled()
        return
    if event.keycode == KEY_ESCAPE:
        show_menu()
        get_viewport().set_input_as_handled()
    elif round_over and event.keycode == KEY_Q:
        show_selection()
        get_viewport().set_input_as_handled()
    elif round_over and event.keycode in [KEY_R, KEY_ENTER, KEY_KP_ENTER]:
        restart_round()
        get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
    if menu_controls_page != null and event is InputEventKey and event.pressed and not event.echo:
        var desktop_help: bool = not OS.has_feature("mobile") and event.keycode == KEY_F1
        if menu_controls_page.visible and (event.keycode == KEY_ESCAPE or desktop_help):
            _close_menu_controls()
            get_viewport().set_input_as_handled()
            return
        if menu_layer.visible and desktop_help:
            _open_menu_controls()
            get_viewport().set_input_as_handled()
            return
    # Capture selection shortcuts before UI buttons consume arrow/Enter keys.
    if selection_layer.visible and event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_LEFT:
                preview_fighter((selection_choice + fighter_names.size() - 1) % fighter_names.size())
            KEY_RIGHT:
                preview_fighter((selection_choice + 1) % fighter_names.size())
            KEY_C:
                cycle_costume()
            KEY_O:
                cycle_opponent()
            KEY_ENTER, KEY_KP_ENTER:
                select_fighter(selection_choice)
            KEY_ESCAPE:
                show_menu()
            _:
                return
        get_viewport().set_input_as_handled()
        return
    # START toggles pause on the button press edge, including resume while
    # paused. This runs before the paused input gate, unlike combat actions.
    if event is InputEventJoypadButton and CombatRules.gamepad_pause_requested(
            event.pressed, event.button_index, in_menu, round_over):
        toggle_pause()
        get_viewport().set_input_as_handled()
        return
    # Godot emulates the first finger as a mouse so ordinary menu buttons
    # work. Combat owns the native touch instead; do not trigger it twice.
    if event is InputEventMouseButton and event.pressed and event.device == InputEvent.DEVICE_ID_EMULATION:
        if not _touch_action_at(event.position).is_empty():
            get_viewport().set_input_as_handled()
        return
    if not _combat_input_enabled() or event.device == InputEvent.DEVICE_ID_EMULATION:
        return
    if event is InputEventScreenTouch:
        if not event.pressed or event.canceled:
            if event.index == joystick_touch:
                joystick_touch = -1
                joystick_axis = Vector2.ZERO
                jump_was_pressed = false
                get_viewport().set_input_as_handled()
            elif touch_actions.erase(event.index):
                get_viewport().set_input_as_handled()
        elif not touch_actions.has(event.index) and event.index != joystick_touch:
            var action := _touch_action_at(event.position)
            if not action.is_empty():
                touch_actions[event.index] = action
                if action == "DASH":
                    dash_queued = true
                get_viewport().set_input_as_handled()
            elif event.position.distance_to(joystick_center) < 105.0 and joystick_touch == -1:
                joystick_touch = event.index
                joystick_axis = CombatRules.touch_direction(event.position, joystick_center)
                get_viewport().set_input_as_handled()
    elif event is InputEventScreenDrag:
        if event.index == joystick_touch:
            joystick_axis = CombatRules.touch_direction(event.position, joystick_center)
            get_viewport().set_input_as_handled()
        elif touch_actions.has(event.index):
            # A finger owns the original control until release or cancellation.
            get_viewport().set_input_as_handled()

func _combat_input_enabled() -> bool:
    return controls_help_label != null and CombatRules.combat_touch_enabled(in_menu, round_over,
        manual_paused, controls_help_label.visible, has_game_focus)

func _touch_action_at(position: Vector2) -> String:
    for action in controls:
        var button: Button = controls[action]
        if button.is_visible_in_tree() and not button.disabled and button.get_global_rect().has_point(position):
            return action
    if dash_button != null and dash_button.is_visible_in_tree() and not dash_button.disabled and dash_button.get_global_rect().has_point(position):
        return "DASH"
    return ""

func _action_held(action: String) -> bool:
    return held[action] or action in touch_actions.values()

func _clear_combat_input() -> void:
    joystick_touch = -1
    joystick_axis = Vector2.ZERO
    jump_was_pressed = false
    dash_queued = false
    guard_was_pressed = false
    parry_window = 0.0
    touch_actions.clear()
    for key in held:
        held[key] = false

func _refresh_training_score_label() -> void:
    # The damage total survives dummy respawns but resets with the
    # training session; no training stats affect ranked records.
    var average_dps := 0.0 if training_elapsed <= 0.0 else float(damage_dealt) / training_elapsed
    score_label.text = "МИШЕНЕЙ: %d • УРОН: %d • DPS: %.1f • БЛОК: %d • ПАРИР: %d/%d • УКЛ: %d" % [training_knockouts, damage_dealt, average_dps, training_guarded_hits, successful_parries, training_attack_attempts, training_dodges]
    if training_challenge_running:
        # Live scoring helps players adjust timing during the 60s
        # drill. Count only attacks actually attempted by the dummy.
        var accuracy := CombatRules.defense_accuracy(
            successful_parries, training_dodges, training_attack_attempts)
        score_label.text += " • ОЧКИ: %d • ЗАЩИТА: %d%% • СЕРИЯ: %d" % [
            CombatRules.defense_challenge_score(successful_parries, training_dodges),
            accuracy, training_defense_streak]

func _process(delta: float) -> void:
    if fps_label.visible:
        fps_elapsed += delta
        if fps_elapsed >= 0.5:
            var current_fps := Engine.get_frames_per_second()
            fps_label.text = "FPS: %d" % current_fps
            # Readable performance warning without a permanent overlay.
            # Red: under 30 FPS; amber: under 50; blue: smooth gameplay.
            fps_label.add_theme_color_override("font_color",
                Color("#ff737e") if current_fps < 30 else
                Color("#ffd17a") if current_fps < 50 else Color("#58c9ff"))
            fps_elapsed = 0.0
    # Do not let the round timer or opponent advance during Alt-Tab or
    # Android notification interruptions.
    if round_over or in_menu or manual_paused or controls_help_label.visible or not has_game_focus:
        return
    if training_mode:
        if training_challenge_running:
            training_challenge_remaining = maxf(0.0, training_challenge_remaining - delta)
            if training_challenge_remaining <= 0.0:
                finish_training_challenge(true)
            else:
                var remaining := ceili(training_challenge_remaining)
                round_timer_label.text = "! %d !" % remaining if remaining <= 3 else str(remaining)
        training_elapsed += delta
        if training_elapsed - training_hud_last >= 0.5:
            training_hud_last = training_elapsed
            _refresh_training_score_label()
            update_training_range()
    animation_clock += delta
    if not training_mode:
        round_seconds = maxf(0.0, round_seconds - delta)
        # A text marker supplements the red final countdown for color-blind
        # players and low-contrast mobile displays. Reset happens each round.
        if round_seconds <= 3.0:
            round_timer_label.text = "! %d !" % ceili(round_seconds)
        else:
            round_timer_label.text = str(ceili(round_seconds))
        # Make the last ten seconds unmistakable without changing the timer rules.
        if round_seconds <= 10.0 and not timer_warning_active:
            timer_warning_active = true
            round_timer_label.add_theme_color_override("font_color", Color("#ff8b9e"))
            # If a long frame skips directly into the last three seconds,
            # avoid playing two warning sounds in the same frame.
            if round_seconds > 3.0:
                play_sound("countdown")
        if round_seconds <= 3.0 and not final_countdown_active:
            final_countdown_active = true
            round_timer_label.add_theme_color_override("font_color", Color("#ff4d6d"))
            play_sound("countdown")
        if round_seconds <= 0.0:
            var outcome := 0
            if hp_left > hp_right:
                outcome = 1
            elif hp_left < hp_right:
                outcome = -1
            finish_round(outcome)
            return
    impact_flash = maxf(0.0, impact_flash - delta)
    combo_timer = maxf(0.0, combo_timer - delta)
    block_timer = maxf(0.0, block_timer - delta)
    guard_break_flash = maxf(0.0, guard_break_flash - delta)
    parry_window = maxf(0.0, parry_window - delta)
    parry_cooldown = maxf(0.0, parry_cooldown - delta)
    if combo_timer <= 0.0 and combo_hits != 0:
        combo_hits = 0
        update_accuracy_label()
    player_motion = 0.0
    enemy_motion = 0.0
    player_attack_fx = maxf(0.0, player_attack_fx - delta)
    enemy_attack_fx = maxf(0.0, enemy_attack_fx - delta)
    enemy_skill_fx = maxf(0.0, enemy_skill_fx - delta)
    player_hit_fx = maxf(0.0, player_hit_fx - delta)
    enemy_hit_fx = maxf(0.0, enemy_hit_fx - delta)
    ai_timer -= delta
    attack_cooldown = maxf(0, attack_cooldown - delta)
    dash_cooldown = maxf(0.0, dash_cooldown - delta)
    dash_invulnerable = maxf(0.0, dash_invulnerable - delta)
    enemy_cooldown = maxf(0, enemy_cooldown - delta)
    enemy_hitstun = maxf(0.0, enemy_hitstun - delta)
    player_hitstun = maxf(0.0, player_hitstun - delta)
    # One connected gamepad can play the entire match. Touch retains
    # priority while a finger owns the virtual joystick; keyboard still works.
    var pads := Input.get_connected_joypads()
    var gamepad_id := -1
    var gamepad_axis := Vector2.ZERO
    if not pads.is_empty():
        gamepad_id = pads[0]
        gamepad_axis = CombatRules.gamepad_direction(Vector2(
            Input.get_joy_axis(gamepad_id, JOY_AXIS_LEFT_X),
            Input.get_joy_axis(gamepad_id, JOY_AXIS_LEFT_Y)))
        # Controller D-pad works as a complete movement/attack-height input,
        # not just as menu navigation. The analog stick takes precedence.
        if gamepad_axis == Vector2.ZERO:
            gamepad_axis = CombatRules.dpad_direction(
                Input.is_joy_button_pressed(gamepad_id, JOY_BUTTON_DPAD_LEFT),
                Input.is_joy_button_pressed(gamepad_id, JOY_BUTTON_DPAD_RIGHT),
                Input.is_joy_button_pressed(gamepad_id, JOY_BUTTON_DPAD_UP),
                Input.is_joy_button_pressed(gamepad_id, JOY_BUTTON_DPAD_DOWN))
    var active_axis := joystick_axis if joystick_touch >= 0 else gamepad_axis
    var left_pressed: bool = Input.is_key_pressed(KEY_A) or active_axis.x < -0.2
    var right_pressed: bool = Input.is_key_pressed(KEY_D) or active_axis.x > 0.2
    var vertical_input := active_axis.y
    if Input.is_key_pressed(KEY_W):
        vertical_input = -1.0
    elif Input.is_key_pressed(KEY_S):
        vertical_input = 1.0
    var hit_pressed: bool = Input.is_key_pressed(KEY_J) or _action_held("HIT") or (gamepad_id >= 0 and Input.is_joy_button_pressed(gamepad_id, JOY_BUTTON_X))
    var jump_pressed: bool = CombatRules.directional_jump_requested(
        Input.is_key_pressed(KEY_W) or active_axis.y < -0.55, hit_pressed,
        Input.is_key_pressed(KEY_SPACE) or _action_held("JUMP") or
        (gamepad_id >= 0 and Input.is_joy_button_pressed(gamepad_id, JOY_BUTTON_A)))
    player_crouching = vertical_input > 0.55 and y_left >= 610.0 and player_hitstun <= 0.0
    player_motion = CombatRules.horizontal_motion(active_axis.x, float(right_pressed) - float(left_pressed))
    if player_crouching:
        player_motion *= 0.45
    # Clean AI hits briefly interrupt player movement and attacks too.
    # Holding an input through stun does not create a free immediate jump.
    if player_hitstun > 0.0:
        player_motion = 0.0
        dash_queued = false
    var guard_requested: bool = (_action_held("BLOCK") or Input.is_key_pressed(KEY_K) or (gamepad_id >= 0 and Input.is_joy_button_pressed(gamepad_id, JOY_BUTTON_B))) and player_hitstun <= 0.0
    if guard_requested and not guard_was_pressed and not guard_exhausted and parry_cooldown <= 0.0:
        parry_window = 0.20
        parry_cooldown = 0.85
    if not guard_requested:
        parry_window = 0.0
    guard_was_pressed = guard_requested
    guard_recovery_delay = maxf(0.0, guard_recovery_delay - delta)
    if guard_requested and not guard_exhausted:
        guard_stamina = maxf(0.0, guard_stamina - 24.0 * delta)
        if guard_stamina <= 0.0:
            guard_exhausted = true
            block_timer = 0.0
        else:
            block_timer = 0.15
            player_motion *= 0.35
    elif not guard_requested:
        guard_stamina = minf(100.0, guard_stamina +
            CombatRules.guard_regen_per_second(guard_recovery_delay, guard_exhausted) * delta)
        if guard_exhausted and guard_stamina >= 35.0:
            guard_exhausted = false
    else:
        block_timer = 0.0
    block_timer = CombatRules.active_guard_timer(
        guard_requested, guard_exhausted, block_timer)
    x_left += player_motion * 330 * delta
    if dash_queued:
        dash_queued = false
        if dash_cooldown <= 0.0 and guard_stamina >= 30.0 and not guard_exhausted:
            var dash_direction := signf(player_motion)
            if dash_direction == 0.0:
                dash_direction = 1.0 if x_left <= x_right else -1.0
            x_left += dash_direction * 145.0
            guard_stamina -= 30.0
            dash_cooldown = 1.8
            dash_invulnerable = 0.22
            play_sound("jump")
    x_left = clampf(x_left, 50, 1230)
    var start_jump := player_hitstun <= 0.0 and CombatRules.should_start_jump(
        jump_pressed, jump_was_pressed, y_left >= 610.0, player_crouching)
    jump_was_pressed = jump_pressed
    if start_jump:
        velocity_y = -740
        play_sound("jump")
    velocity_y += 1700 * delta
    y_left = minf(610, y_left + velocity_y * delta)
    if y_left >= 610:
        velocity_y = 0
    # A reversible training drill: practice timing against a moving target
    # without enabling AI attacks, a timer, or ranked combo records.
    if training_mode and training_target_moves:
        x_right += training_target_direction * (240.0 if training_target_speed == 2 else 90.0) * delta
        if x_right >= 1060.0:
            x_right = 1060.0
            training_target_direction = -1.0
        elif x_right <= 470.0:
            x_right = 470.0
            training_target_direction = 1.0
        enemy_motion = training_target_direction
    # Optional sparring drill: the dummy telegraphs low-damage attacks so
    # parry, guard and dash can be practiced without losing a ranked round.
    if training_mode and (training_attack_enabled or training_attack_windup > 0.0):
        if training_attack_windup > 0.0:
            training_attack_windup = maxf(0.0, training_attack_windup - delta)
            training_attack_label.text = "ЗАМАХ: %s %.1fс" % [CombatRules.attack_level_label(training_attack_level), training_attack_windup]
            if training_attack_windup <= 0.0:
                _sync_training_single_button()
                enemy_attack_fx = 0.3
                training_attack_timer = training_attack_interval()
                training_attack_label.text = "УДАР МИШЕНИ"
                if absf(x_left - x_right) < 150.0 and absf(y_left - 610.0) < 120.0:
                    training_attack_attempts += 1
                    var outcome := CombatRules.training_defense_outcome(
                        training_attack_level, player_crouching,
                        y_left < 580.0, dash_invulnerable > 0.0,
                        block_timer > 0.0, parry_window > 0.0)
                    var defended := outcome == "dodge" or outcome == "parry"
                    if outcome == "dodge":
                        training_dodges += 1
                        training_attack_label.text = "УКЛОНЕНИЕ ОТ %s: %d" % [
                            CombatRules.attack_level_label(training_attack_level),
                            training_dodges]
                    elif outcome == "parry":
                        parry_window = 0.0
                        successful_parries += 1
                        guard_stamina = maxf(0.0, guard_stamina - 12.0)
                        guard_recovery_delay = maxf(guard_recovery_delay, 0.30)
                        skill_energy = minf(100.0, skill_energy + 15.0)
                        training_attack_label.text = "ПАРИРОВАНО: %d" % successful_parries
                        play_sound("menu")
                    else:
                        var damage := 2 if outcome == "block" else 6
                        hp_left = maxi(1, hp_left - damage)
                        damage_taken += damage
                        hits_received += 1
                        player_hit_fx = 0.2
                        training_attack_label.text = ("БЛОК: " if outcome == "block" else "ПОПАДАНИЕ: ") + CombatRules.attack_level_label(training_attack_level)
                        play_sound("hit")
                        update_health_labels()
                    training_defense_streak = CombatRules.next_defense_streak(
                        training_defense_streak, defended)
                    training_best_defense_streak = maxi(
                        training_best_defense_streak, training_defense_streak)
        elif training_attack_enabled:
            training_attack_timer -= delta
            if training_challenge_result.is_empty():
                training_attack_label.text = "АТАКА ЧЕРЕЗ: %.1f с" % maxf(0.0, training_attack_timer)
            if training_attack_timer <= 0.0 and absf(x_left - x_right) < 195.0:
                _begin_training_strike()
    var skill_pressed: bool = _action_held("SKILL") or Input.is_key_pressed(KEY_L) or (gamepad_id >= 0 and Input.is_joy_button_pressed(gamepad_id, JOY_BUTTON_Y))
    var can_skill: bool = skill_pressed and skill_energy >= skill_cost
    if (hit_pressed or can_skill) and player_hitstun <= 0.0 and attack_cooldown <= 0 and block_timer <= 0.0:
        player_attack_level = 0 if can_skill else CombatRules.attack_level(vertical_input)
        if can_skill:
            skill_energy -= skill_cost
        attack_cooldown = CombatRules.attack_cooldown_for_level(player_attack_level, can_skill)
        attacks_attempted += 1
        update_accuracy_label()
        player_attack_fx = 0.18
        play_sound("swing")
        var attack_height_range := 265.0 if player_attack_level > 0 else 115.0
        if absf(x_left - x_right) < (195.0 if can_skill else 155.0) and absf(y_left - 610.0) < attack_height_range and CombatRules.attack_connects(player_attack_level, enemy_crouching, false):
            combo_hits += 1
            hits_landed += 1
            best_combo = maxi(best_combo, combo_hits)
            if not training_mode:
                personal_best_combo = maxi(personal_best_combo, combo_hits)
            update_accuracy_label()
            skill_energy = minf(100.0, skill_energy + (0.0 if can_skill else 11.0))
            combo_timer = 1.3
            var hp_before_hit := hp_right
            # Same tested damage rule for touch and keyboard combat.
            var guarding_target := (training_mode and training_target_guarding) or (not training_mode and enemy_guarding and CombatRules.guard_covers_level(enemy_crouching, player_attack_level))
            # The AI now has a finite guard resource just like the player.
            # Breaking its guard turns the current hit into a clean strike,
            # opens a counterattack window and prevents infinite blocking.
            var guard_broken_by_player := false
            if guarding_target and not training_mode and not can_skill:
                enemy_guard_stamina = maxf(0.0, enemy_guard_stamina -
                    CombatRules.guard_impact_cost(player_attack_level, false))
                if enemy_guard_stamina <= 0.0:
                    enemy_guard_exhausted = true
                    enemy_guarding = false
                    guard_broken_by_player = true
            var effective_guard := guarding_target and not guard_broken_by_player
            var attack_damage := CombatRules.level_damage(
                CombatRules.player_attack_damage(combo_hits, can_skill, effective_guard),
                player_attack_level)
            if guarding_target and not can_skill:
                training_guarded_hits += 1
            hp_right = maxi(0, hp_right - attack_damage)
            damage_dealt += hp_before_hit - hp_right
            if not training_mode and not effective_guard:
                enemy_hitstun = CombatRules.hitstun_seconds(
                    player_attack_level, can_skill, false) + (0.12 if guard_broken_by_player else 0.0)
                # Interrupt an attack being telegraphed. The enemy cannot
                # deliver a hit while visibly recoiling from a clean strike.
                enemy_windup = 0.0
                enemy_pending_special = false
                enemy_cooldown = maxf(enemy_cooldown, enemy_hitstun)
            enemy_hit_fx = 0.22
            enemy_energy = minf(100.0, enemy_energy + 5.0)
            impact_flash = 0.15
            play_sound("hit")
            if hp_right == 0:
                if training_mode:
                    training_knockouts += 1
                    hp_right = 100
                    enemy_energy = 0.0
                    round_number_label.text = "ТРЕНИРОВКА • МИШЕНЕЙ: %d" % training_knockouts
                    score_label.text = "МИШЕНЕЙ: %d • УРОН: %d • DPS: %.1f • БЛОК: %d • ПАРИР: %d/%d • УКЛ: %d" % [training_knockouts, damage_dealt, float(damage_dealt) / maxf(0.1, training_elapsed), training_guarded_hits, successful_parries, training_attack_attempts, training_dodges]
                else:
                    finish_round(1)
                    return
    if not training_mode and hp_left > 0 and hp_right > 0:
        # Recover stamina between AI decisions. Exhaustion clears only after
        # a meaningful recovery, avoiding a one-frame guard flicker.
        enemy_guard_stamina = CombatRules.ai_guard_stamina_step(
            enemy_guard_stamina, enemy_guarding, delta)
        if enemy_guard_stamina <= 0.0:
            enemy_guard_exhausted = true
            enemy_guarding = false
        elif enemy_guard_exhausted and enemy_guard_stamina >= 35.0:
            enemy_guard_exhausted = false
        var distance: float = absf(x_left - x_right)
        if ai_timer <= 0.0 and enemy_hitstun <= 0.0:
            ai_timer = [1.8, 1.1, 0.6][ai_difficulty]
            ai_retreat = distance < 185.0 and randf() < [0.18, 0.35, 0.50][ai_difficulty]
            # Experienced rivals defend at different heights. The guard is
            # sampled per decision, never randomly per frame.
            enemy_guarding = CombatRules.ai_guard_can_start(
                enemy_guard_stamina, enemy_guard_exhausted) and distance < 190.0 and randf() < [0.10, 0.32, 0.52][ai_difficulty]
            enemy_crouching = enemy_guarding and randf() < 0.48
        if enemy_hitstun > 0.0:
            enemy_guarding = false
            enemy_crouching = false
            enemy_motion = 0.0
        elif enemy_windup > 0.0:
            enemy_guarding = false
            enemy_crouching = false
            enemy_motion = 0.0
        elif ai_retreat and distance < 240.0:
            enemy_motion = -signf(x_left - x_right)
            x_right += enemy_motion * [85.0, 110.0, 145.0][ai_difficulty] * delta
        elif distance > 110.0:
            enemy_motion = signf(x_left - x_right)
            x_right += enemy_motion * [125.0, 170.0, 210.0][ai_difficulty] * delta
        x_right = clampf(x_right, 50.0, 1230.0)
        if absf(x_left - x_right) < 84.0 and absf(y_left - 610.0) < 115.0:
            var separation: float = 1.0 if x_left <= x_right else -1.0
            var midpoint: float = (x_left + x_right) * 0.5
            x_left = clampf(midpoint - separation * 42.0, 50.0, 1230.0)
            x_right = clampf(midpoint + separation * 42.0, 50.0, 1230.0)
        # Telegraph each attack so the player has time to dodge or block.
        # Resolve damage only after the windup, not at the first AI decision.
        if enemy_hitstun > 0.0:
            enemy_windup = 0.0
        elif enemy_windup > 0.0:
            enemy_windup = maxf(0.0, enemy_windup - delta)
            if enemy_windup <= 0.0:
                enemy_attack_fx = 0.3 if enemy_pending_special else 0.18
                play_sound("swing")
                if dash_invulnerable <= 0.0 and absf(x_left - x_right) < 145.0 and absf(y_left - 610.0) < 120.0 and CombatRules.attack_connects(enemy_attack_level, player_crouching, y_left < 580.0):
                    if block_timer > 0.0 and parry_window > 0.0 and CombatRules.guard_covers_level(player_crouching, enemy_attack_level):
                        # A well-timed fresh block cancels the telegraphed hit.
                        # The cooldown prevents rapidly tapping block for free.
                        parry_window = 0.0
                        successful_parries += 1
                        guard_stamina = maxf(0.0, guard_stamina - 12.0)
                        skill_energy = minf(100.0, skill_energy + 15.0)
                        enemy_cooldown = maxf(enemy_cooldown, 0.9)
                        impact_flash = 0.12
                        play_sound("menu")
                    else:
                        player_hit_fx = 0.22
                        impact_flash = 0.15
                        play_sound("hit")
                        var hp_before_enemy_hit := hp_left
                        var was_blocking := block_timer > 0.0 and CombatRules.guard_covers_level(player_crouching, enemy_attack_level)
                        var guard_broken := false
                        if was_blocking:
                            blocked_hits += 1
                            # Blocking a real hit costs additional stamina. A
                            # special attack is much harder to absorb than a jab.
                            guard_stamina = maxf(0.0, guard_stamina -
                                CombatRules.guard_impact_cost(enemy_attack_level, enemy_pending_special))
                            guard_recovery_delay = maxf(guard_recovery_delay, 0.65)
                            if guard_stamina <= 0.0:
                                guard_exhausted = true
                                guard_broken = true
                                guard_breaks += 1
                                guard_break_flash = 1.25
                                block_timer = 0.0
                        var enemy_damage := CombatRules.level_damage(
                            15 if enemy_pending_special else 7, enemy_attack_level)
                        if was_blocking:
                            enemy_damage = (10 if enemy_pending_special else 5) if guard_broken else (4 if enemy_pending_special else 2)
                        hp_left = maxi(0, hp_left - enemy_damage)
                        # A depleted guard was broken: it must interrupt
                        # movement and attacks just like an unguarded hit.
                        player_hitstun = CombatRules.player_hitstun_on_hit(
                            enemy_attack_level, enemy_pending_special,
                            was_blocking, guard_broken)
                        if player_hitstun > 0.0:
                            attack_cooldown = maxf(attack_cooldown, player_hitstun)
                        damage_taken += hp_before_enemy_hit - hp_left
                        hits_received += 1
                        combo_hits = 0
                        combo_timer = 0.0
                        update_accuracy_label()
                        enemy_energy = minf(100.0, enemy_energy + (0.0 if enemy_pending_special else 9.0))
                        skill_energy = minf(100.0, skill_energy + 4.0)
                        if hp_left == 0:
                            finish_round(-1)
                            return
                enemy_pending_special = false
        elif absf(x_left - x_right) < 140.0 and absf(y_left - 610.0) < 120.0 and enemy_cooldown <= 0.0:
            enemy_guarding = false
            enemy_crouching = false
            enemy_pending_special = enemy_energy >= skill_cost and randf() < 0.55
            enemy_attack_level = 0 if enemy_pending_special else randi_range(-1, 1)
            if enemy_pending_special:
                enemy_energy -= skill_cost
            # Telegraph timing reflects both difficulty and attack height.
            # A head strike now gives slightly more reaction time than a jab.
            enemy_windup = CombatRules.ai_windup_seconds(
                enemy_attack_level, enemy_pending_special, ai_difficulty)
            enemy_cooldown = CombatRules.ai_attack_cooldown(
                enemy_attack_level, enemy_pending_special, ai_difficulty)
    # Communicate when the special attack is usable and when blocking is active.
    skill_label.text = ("СПЕЦ ГОТОВ %d/100" if skill_energy >= skill_cost else "ЭНЕРГИЯ %d/100") % int(skill_energy)
    guard_status_label.text = CombatRules.guard_readiness_label(guard_stamina, guard_exhausted)
    guard_status_label.add_theme_color_override("font_color",
        Color("#ff737e") if guard_exhausted or guard_stamina < 20.0 else Color("#80d9ff"))
    update_enemy_energy_label()
    cooldown_label.text = CombatRules.compact_combat_cue(enemy_windup,
        enemy_attack_level, guard_break_flash, parry_window,
        attack_cooldown, dash_cooldown, combo_hits, player_hitstun, hp_left,
        vertical_input)
    update_health_labels()
    queue_redraw()

func _draw() -> void:
    draw_rect(Rect2(0, 0, 1280, 720), Color("#10152e"))
    for i in range(8):
        var px := float(i * 195 - 80)
        draw_colored_polygon(PackedVector2Array([Vector2(px, 610), Vector2(px + 110, 280 + (i % 3) * 42), Vector2(px + 210, 610)]), Color("#1c1a3b"))
    # A layered red eclipse behind the fighters anchors the arena's identity.
    draw_circle(Vector2(640, 180), 132, Color("#512443", 0.45))
    draw_circle(Vector2(640, 180), 112, Color("#c64d65", 0.65))
    draw_circle(Vector2(640, 180), 94, Color("#151b35"))
    draw_arc(Vector2(640, 180), 116, 0.0, TAU, 80, Color("#ff8a9d", 0.72), 4.0)
    draw_rect(Rect2(0, 610, 1280, 110), Color("#2a2544"))
    draw_line(Vector2(0, 610), Vector2(1280, 610), Color("#8e84be"), 4)
    # Floor contact shadows ground the enlarged fighters during jumps,
    # crouches and melee without hiding the arena or controls.
    draw_circle(Vector2(x_left, 603), 65.0, Color("#0a1228", 0.58))
    draw_circle(Vector2(x_right, 603), 65.0, Color("#0a1228", 0.58))
    if round_over:
        # Dim the busy arena behind the compact results panel; fighter sprites
        # remain bright because they are drawn after this backdrop.
        draw_rect(Rect2(0, 125, 1280, 485), Color("#061026", 0.32))
    if not in_menu and not round_over:
        draw_circle(joystick_center, 72.0, Color("#3b3558", 0.78))
        draw_arc(joystick_center, 72.0, 0.0, TAU, 48, Color("#aa9bcf"), 3.0)
        draw_circle(joystick_center + joystick_axis * 43.0, 32.0, Color("#9788c2", 0.9))
    draw_sprite_fighter(Vector2(x_left, y_left), selected_fighter, x_right >= x_left, player_motion, player_attack_fx, player_hit_fx, hp_left, player_crouching, player_attack_level)
    draw_sprite_fighter(Vector2(x_right, 610), enemy_fighter, x_left >= x_right, enemy_motion, enemy_attack_fx, enemy_hit_fx, hp_right, enemy_crouching, enemy_attack_level)
    if enemy_guarding and not training_mode:
        draw_arc(Vector2(x_right, 610 - (82.0 if enemy_crouching else 168.0)), 65.0, -2.3, 0.4, 28, Color("#85caff", 0.8), 5.0)
    elif enemy_guard_exhausted and not training_mode:
        # Red broken-guard cue near the rival, not another HUD text panel.
        draw_arc(Vector2(x_right, 465), 72.0, -2.2, 0.2, 28,
            Color("#ff677d", 0.9), 5.0)
    if parry_window > 0.0:
        draw_arc(Vector2(x_left, y_left - 115.0), 92.0, 0.0, TAU, 40,
            Color("#8ef2d6", 0.95), 7.0)
    if dash_invulnerable > 0.0:
        draw_arc(Vector2(x_left, y_left - 115.0), 85.0, 0.0, TAU, 40,
            Color("#5be7ff", 0.85), 6.0)
    if enemy_windup > 0.0:
        # Red windup ring is a visual dodge/block cue on touch and keyboard.
        draw_arc(Vector2(x_right, 485), 88.0, 0.0, TAU, 48,
            Color("#ff6a80", 0.85), 5.0)
    if enemy_skill_fx > 0.0:
        draw_arc(Vector2(x_right, 480), 115.0 + 25.0 * enemy_skill_fx, 0.0, TAU, 56, Color("#ff9f75", enemy_skill_fx * 2.0), 8.0)
    if enemy_hit_fx > 0.0:
        draw_circle(Vector2(x_right, 470), 12.0 + enemy_hit_fx * 55.0, Color("#ffd56c", enemy_hit_fx * 3.0))
    if player_hit_fx > 0.0:
        draw_circle(Vector2(x_left, y_left - 140.0), 12.0 + player_hit_fx * 55.0, Color("#ffd56c", player_hit_fx * 3.0))
    var flash_opacity := _arena_flash_opacity()
    if flash_opacity > 0.0:
        draw_rect(Rect2(0, 0, 1280, 610), Color(1.0, 0.9, 0.96, flash_opacity))
    # Верхняя панель: здоровье, энергия, таймер и текущий раунд.
    draw_rect(Rect2(0, 0, 1280, 125), Color("#0c0c20", 0.89))
    draw_rect(Rect2(35, 39, 460, 30), Color("#172947"))
    draw_rect(Rect2(785, 39, 460, 30), Color("#172947"))
    draw_rect(Rect2(35, 39, 460, 30), Color("#5589bf"), false, 2.0)
    draw_rect(Rect2(785, 39, 460, 30), Color("#bd6787"), false, 2.0)
    # Highlight critical HP for both fighters without changing damage rules.
    var player_hp_color := Color("#ffb36c") if hp_left <= 25 else Color("#64e5ae")
    var enemy_hp_color := Color("#ff556e") if hp_right <= 25 else Color("#f27d98")
    draw_rect(Rect2(40, 44, float(hp_left) * 4.5, 20), player_hp_color)
    draw_rect(Rect2(1240 - float(hp_right) * 4.5, 44, float(hp_right) * 4.5, 20), enemy_hp_color)
    # Quarter markers and critical-state outlines remain legible on small screens.
    for step in range(1, 4):
        var marker := float(step) * 112.5
        draw_line(Vector2(40.0 + marker, 44), Vector2(40.0 + marker, 64), Color("#0b1830", 0.7), 2.0)
        draw_line(Vector2(790.0 + marker, 44), Vector2(790.0 + marker, 64), Color("#0b1830", 0.7), 2.0)
    if hp_left <= 25:
        draw_rect(Rect2(35, 39, 460, 30), Color("#ff637d", _critical_outline_opacity()), false, 3.0)
    if hp_right <= 25:
        draw_rect(Rect2(785, 39, 460, 30), Color("#ff637d", _critical_outline_opacity()), false, 3.0)
    draw_rect(Rect2(35, 78, 460, 14), Color("#29253f"))
    draw_rect(Rect2(785, 78, 460, 14), Color("#29253f"))
    draw_rect(Rect2(40, 81, skill_energy * 4.5, 8), Color("#b49aff"))
    # Separate guard bar: releasing block restores stamina, holding drains it.
    draw_rect(Rect2(35, 104, 460, 8), Color("#29253f"))
    draw_rect(Rect2(40, 106, guard_stamina * 4.5, 4),
        Color("#ff737e") if guard_exhausted else Color("#71d7ff"))
    draw_rect(Rect2(1240 - enemy_energy * 4.5, 81, enemy_energy * 4.5, 8), Color("#ffb184"))
    draw_line(Vector2(35, 100), Vector2(495, 100), Color("#8173b0"), 2)
    draw_line(Vector2(785, 100), Vector2(1245, 100), Color("#8173b0"), 2)
    draw_rect(Rect2(525, 5, 230, 115), Color("#211b39", 0.92))
    draw_arc(Vector2(640, 62), 49, 0.0, TAU, 48, Color("#b49aff"), 3)
    # A visual countdown helps on small screens and respects 60/99/120s rounds.
    # The bar freezes with the existing pause/focus/help logic.
    draw_rect(Rect2(570, 110, 140, 6), Color("#39314f"))
    var time_fraction: float = clampf(round_seconds / maxf(round_duration, 1.0), 0.0, 1.0)
    var time_color := Color("#ff8b9e") if round_seconds <= 10.0 else Color("#71d7ff")
    draw_rect(Rect2(570, 110, 140.0 * time_fraction, 6), time_color)

func draw_sprite_fighter(origin: Vector2, fighter_id: int, face_right: bool, motion: float, attack_fx: float, hit_fx: float, health: int, crouched: bool, strike_level: int) -> void:
    if fighter_id >= fighter_textures.size() or fighter_textures[fighter_id] == null:
        return
    var bob := sin(animation_clock * 12.0) * 3.0 if absf(motion) > 0.1 else sin(animation_clock * 2.0) * 1.7
    var direction := 1.0 if face_right else -1.0
    var sprite_size := CombatRules.fighter_sprite_size(crouched)
    var body_height := sprite_size.y
    var body_width := sprite_size.x
    var lean := attack_fx * 95.0 * direction - hit_fx * 80.0 * direction
    var squash := 1.0 + 0.035 * sin(animation_clock * 9.0) if absf(motion) > 0.1 else 1.0
    body_height *= squash
    var destination := Rect2(origin.x - body_width * 0.5 + lean, origin.y - body_height - bob, body_width, body_height)
    var costume_tint := Color.WHITE
    if fighter_id == selected_fighter and origin.x == x_left:
        if selected_costume == 1:
            costume_tint = Color("#d5ddff")
        elif selected_costume == 2:
            costume_tint = Color("#ffcedb")
    draw_texture_rect(fighter_textures[fighter_id], destination, false, Color("#ffd6d6") if hit_fx > 0.0 else costume_tint)
    if attack_fx > 0.0:
        var glow := Color("#9eeaff") if fighter_id == 0 else Color("#ff9da7") if fighter_id == 1 else Color("#f9d799") if fighter_id == 2 else Color("#caa1ff")
        var strike_height := -220.0 if strike_level > 0 else -75.0 if strike_level < 0 else -140.0
        var hand := origin + Vector2(42.0 * direction, strike_height)
        var tip := hand + Vector2(110.0 * direction, -22.0 if strike_level > 0 else 28.0 if strike_level < 0 else -5.0)
        draw_line(hand, tip, glow, 9.0)
        draw_line(hand, tip, Color.WHITE, 2.0)
        draw_arc(tip, 35.0, 0.0, TAU, 24, Color(glow, 0.45), 5.0)
        draw_arc(hand, 70.0, -1.0, 1.0, 28, Color(glow, attack_fx * 3.0), 5.0)
    if health < 60:
        draw_line(origin + Vector2(-12, -91), origin + Vector2(9, -72), Color("#7e334b"), 3.0)
    if health < 30:
        draw_line(origin + Vector2(18, -129), origin + Vector2(33, -109), Color("#a9545d"), 4.0)

func draw_fighter(origin: Vector2, color: Color, attacking: bool, face_right: bool, motion: float, is_player: bool) -> void:
    var facing: float = 1.0 if face_right else -1.0
    var step: float = sin(animation_clock * 12.0) * 10.0 if absf(motion) > 0.1 else 0.0
    var bob: float = absf(sin(animation_clock * 12.0)) * 3.0 if absf(motion) > 0.1 else sin(animation_clock * 2.0) * 2.0
    var body: Vector2 = origin + Vector2(0, -bob)
    var fighter_id: int = selected_fighter if is_player else enemy_fighter
    var hair: Color = fighter_hair[fighter_id]
    var trim: Color = Color("#a2efff") if fighter_id == 0 else Color("#f3c574") if fighter_id == 2 else Color("#ffd4df")
    var boot: Color = Color("#38304c")
    draw_line(body + Vector2(-13, -48), body + Vector2(-17 + step, -5), boot, 20.0)
    draw_line(body + Vector2(13, -48), body + Vector2(17 - step, -5), boot, 20.0)
    draw_colored_polygon(PackedVector2Array([body + Vector2(-25, -123), body + Vector2(25, -123), body + Vector2(30, -53), body + Vector2(-30, -53)]), color)
    draw_line(body + Vector2(-22, -108), body + Vector2(-37, -72 + step * 0.35), color, 17.0)
    if attacking:
        draw_line(body + Vector2(20 * facing, -110), body + Vector2(83 * facing, -105), color, 18.0)
        draw_circle(body + Vector2(86 * facing, -105), 11.0, trim)
    else:
        draw_line(body + Vector2(22, -108), body + Vector2(37, -73 - step * 0.35), color, 17.0)
    draw_line(body + Vector2(-22, -72), body + Vector2(22, -72), trim, 5.0)
    draw_colored_polygon(PackedVector2Array([body + Vector2(-27, -76), body + Vector2(27, -76), body + Vector2(36, -45), body + Vector2(-36, -45)]), color.darkened(0.12))
    if attacking:
        var weapon_color := Color("#bdeeff") if fighter_id == 0 else Color("#ffb1bb") if fighter_id == 1 else Color("#f4d6a0") if fighter_id == 2 else Color("#d4a3ff")
        draw_line(body + Vector2(84 * facing, -105), body + Vector2(140 * facing, -154), weapon_color, 9.0)
        draw_line(body + Vector2(135 * facing, -150), body + Vector2(151 * facing, -165), Color.WHITE, 4.0)
    draw_circle(body + Vector2(0, -159), 26.0, Color("#f2d0b3"))
    var remaining_hp: int = hp_left if is_player else hp_right
    if remaining_hp < 60:
        draw_line(body + Vector2(-15,-113), body + Vector2(5,-97), Color("#5d2d49"), 3.0)
    if remaining_hp < 30:
        draw_line(body + Vector2(8,-87), body + Vector2(24,-77), Color("#b35c65"), 3.0)
    draw_arc(body + Vector2(0, -164), 27.0, PI, TAU, 18, hair, 12.0)
    if fighter_id == 0:
        draw_line(body + Vector2(-19, -182), body + Vector2(-29, -215), Color("#b83b37"), 11.0)
        draw_line(body + Vector2(19, -182), body + Vector2(29, -215), Color("#b83b37"), 11.0)
        draw_line(body + Vector2(15, -181), body + Vector2(37, -100), Color("#68d5db"), 12.0)
    elif fighter_id == 2:
        draw_colored_polygon(PackedVector2Array([body + Vector2(-24,-165), body + Vector2(-48,-172), body + Vector2(-25,-151)]), Color("#efc3a4"))
        draw_colored_polygon(PackedVector2Array([body + Vector2(24,-165), body + Vector2(48,-172), body + Vector2(25,-151)]), Color("#efc3a4"))
    elif fighter_id == 1:
        draw_line(body + Vector2(18,-180), body + Vector2(28,-102), hair, 15.0)
    elif fighter_id == 3:
        draw_line(body + Vector2(-20,-180), body + Vector2(-35,-100), hair, 16.0)
        draw_line(body + Vector2(20,-180), body + Vector2(35,-100), hair, 16.0)
    draw_circle(body + Vector2(-13 * facing, -160), 4.0, hair)
    draw_circle(body + Vector2(9 * facing, -158), 3.0, Color("#29243d"))
    draw_line(body + Vector2(4 * facing, -146), body + Vector2(12 * facing, -146), Color("#a45e69"), 2.0)
    draw_line(body + Vector2(-17, -128), body + Vector2(17, -128), trim, 5.0)
