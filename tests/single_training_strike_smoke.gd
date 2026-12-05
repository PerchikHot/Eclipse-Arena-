extends SceneTree

var failures := PackedStringArray()

func _initialize() -> void:
    run.call_deferred()

func click(button: Button) -> void:
    for down in [true, false]:
        var event := InputEventMouseButton.new()
        event.button_index = MOUSE_BUTTON_LEFT
        event.pressed = down
        event.position = button.get_global_rect().get_center()
        event.global_position = event.position
        root.push_input(event, true)

func check(condition: bool, message: String) -> void:
    if not condition:
        failures.append(message)

func run() -> void:
    var scene := load("res://scenes/Main.tscn") as PackedScene
    var game = scene.instantiate()
    root.add_child(game)
    game.set_process(false)
    game.has_game_focus = true
    game.sound_muted = true
    game._choose_new_bout(true)
    game.select_fighter(0)
    var strike := game.find_child("SingleTrainingStrike", true, false) as Button
    if strike == null:
        push_error("Single training strike button missing")
        game.free()
        quit(1)
        return
    check(strike.is_visible_in_tree() and not strike.disabled, "Free practice exposes the manual strike")
    for control in game.controls.values():
        check(not strike.get_global_rect().intersects(control.get_global_rect()),
            "Manual drill button must not cover a combat control")
    check(not strike.get_global_rect().intersects(game.dash_button.get_global_rect()),
        "Manual drill button must not cover dash")
    click(strike)
    check(is_zero_approx(game.training_attack_windup) and "БЛИЖЕ" in game.training_attack_label.text,
        "Out-of-range manual strike shows how to get closer")
    game.x_left = game.x_right - 100.0
    game.training_height_index = 3 # low
    var timer_before: float = game.round_seconds
    click(strike)
    check(game.training_attack_level == -1 and game.training_attack_windup > 0.0
        and strike.disabled and not game.training_attack_enabled,
        "A single tap should use the selected height without enabling autoplay")
    var telegraph: float = game.training_attack_windup
    game.toggle_pause()
    game._process(0.25)
    check(is_equal_approx(game.training_attack_windup, telegraph),
        "A paused drill must not advance the telegraph")
    game.toggle_pause()
    for i in range(12):
        game._process(0.1)
    check(game.training_attack_attempts == 1 and game.hp_left < 100 and not strike.disabled,
        "The actual training reaction resolves one strike, then enables the button")
    for i in range(50):
        game._process(0.1)
    check(game.training_attack_attempts == 1 and is_equal_approx(game.round_seconds, timer_before),
        "No automatic follow-up or ranked timer should start")
    click(strike)
    check(game.training_attack_windup > 0.0, "The drill is repeatable")
    game.reset_training_session()
    check(game.training_attack_attempts == 0 and is_zero_approx(game.training_attack_windup),
        "Reset clears a queued manual attack")
    game.toggle_training_attacks()
    check(strike.disabled, "The manual button is locked while auto-attack is enabled")
    game.toggle_training_attacks()
    game.toggle_training_challenge()
    check(strike.disabled and game.training_challenge_running,
        "The 60-second challenge cannot use manual attacks")
    game.show_menu()
    check(not strike.is_visible_in_tree() and not game.training_challenge_running,
        "The button must be hidden in the menu")
    game._choose_new_bout(false)
    game.select_fighter(0)
    check(not strike.is_visible_in_tree() and is_zero_approx(game.training_attack_windup),
        "Ranked mode never inherits a manual strike")
    game.stop_active_sounds()
    game.free()
    for failure in failures:
        push_error(failure)
    if failures.is_empty():
        print("Single strike: actual button, height, pause, one resolution, reset, auto, timed and ranked isolation verified")
    quit(0 if failures.is_empty() else 1)
