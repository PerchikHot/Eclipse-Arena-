extends SceneTree

# Godot may export an APK even when main.gd has a parse error, producing
# a package that installs but cannot start a playable fight. Fail CI first.
func _initialize() -> void:
    var game_script := load("res://scripts/main.gd")
    if game_script == null or not (game_script is Script):
        push_error("Main combat script failed to parse")
        quit(1)
        return
    var scene := load("res://scenes/Main.tscn") as PackedScene
    if scene == null:
        push_error("Main combat scene failed to load")
        quit(1)
        return
    var instance := scene.instantiate()
    if instance == null or instance.get_script() == null:
        push_error("Main scene is missing a valid combat script")
        if instance != null:
            instance.free()
        quit(1)
        return
    _test_touch_combat.call_deferred(instance)


func touch(index: int, position: Vector2, pressed: bool, canceled: bool = false) -> void:
    var event := InputEventScreenTouch.new()
    event.index = index
    event.position = position
    event.pressed = pressed
    event.canceled = canceled
    root.push_input(event, true)


func _test_touch_combat(game) -> void:
    game.sound_muted = true
    root.add_child(game)
    game.set_process(false)
    game.sound_muted = true
    game.has_game_focus = true
    game.show_selection()
    var confirm := InputEventKey.new()
    confirm.keycode = KEY_ENTER
    confirm.pressed = true
    root.push_input(confirm)
    if game.in_menu:
        push_error("Fighter confirmation did not start combat")
        game.free()
        quit(1)
        return
    var stick: Vector2 = game.joystick_center + Vector2(70, 0)
    var block: Vector2 = game.controls["BLOCK"].get_global_rect().get_center()
    var hit: Vector2 = game.controls["HIT"].get_global_rect().get_center()
    var dash: Vector2 = game.dash_button.get_global_rect().get_center()
    var failures := PackedStringArray()
    touch(0, stick, true)
    touch(1, hit, true)
    game._process(0.016)
    if game.x_left <= 300.0 or game.attacks_attempted != 1:
        failures.append("The second finger must attack while the first finger moves")
    touch(1, Vector2.ZERO, false)
    touch(2, block, true)
    game._process(0.016)
    if game.block_timer <= 0.0 or game.joystick_touch != 0:
        failures.append("Guard must be active without releasing the joystick")
    # A platform cancellation can land outside the original control.
    touch(2, Vector2.ZERO, false, true)
    game._process(0.016)
    if game.block_timer > 0.0 or game.joystick_touch != 0:
        failures.append("Canceling guard must release only its own finger")
    touch(3, dash, true)
    if not game.dash_queued:
        failures.append("Dash must also accept an independent finger")
    game.toggle_pause()
    game.toggle_pause()
    game._process(0.016)
    if game.joystick_touch >= 0 or game.dash_queued or game.dash_cooldown > 0.0:
        failures.append("Pausing must discard outstanding touch input")
    touch(4, block, true)
    game.restart_round()
    game._process(0.016)
    if game.block_timer > 0.0:
        failures.append("Restarting must not inherit held guard")
    failures.append_array(_test_training_drills(game))
    game.stop_active_sounds()
    game.queue_free()
    await create_timer(0.2).timeout
    for failure in failures:
        push_error(failure)
    if failures.is_empty():
        print("Main scene touch combat and training drills smoke passed")
    quit(0 if failures.is_empty() else 1)


func _test_training_drills(game) -> PackedStringArray:
    var failures := PackedStringArray()
    game.show_menu()
    var training_button: Button
    for child in game.menu_layer.get_children():
        if child is Button and child.text.begins_with("ТРЕНИРОВКА"):
            training_button = child
            break
    if training_button == null:
        return PackedStringArray(["Training must be available from the main menu"])
    training_button.pressed.emit()
    var confirm := InputEventKey.new()
    confirm.keycode = KEY_ENTER
    confirm.pressed = true
    root.push_input(confirm)
    var spacing := game.get("training_spacing_button") as Button
    var attack_height := game.get("training_height_button") as Button
    if spacing == null or attack_height == null or not spacing.visible or not attack_height.visible:
        return PackedStringArray(["Training lacks reset spacing or attack height controls"])
    var ranked_record: Vector3i = game.career_record
    spacing.pressed.emit()
    game.training_reset_button.pressed.emit()
    if game.x_right - game.x_left != 105.0 or game.round_timer_label.text != "∞":
        failures.append("Close reset should spawn inside range without a round timer")
    var hit: Vector2 = game.controls["HIT"].get_global_rect().get_center()
    touch(5, hit, true)
    game._process(0.016)
    touch(5, hit, false)
    if game.hp_right >= 100:
        failures.append("Close reset must make the dummy immediately hittable")
    attack_height.pressed.emit()
    game.training_attack_button.pressed.emit()
    var duck: Vector2 = game.joystick_center + Vector2(0, 68)
    touch(6, duck, true)
    for repeat in range(2):
        game.training_attack_timer = 0.0
        game._process(0.016)
        if game.training_attack_level != 1 or game.training_attack_windup <= 0.0:
            failures.append("Fixed high attack must drive actual dummy wind-ups")
        game._process(1.1)
    touch(6, duck, false)
    if game.hp_left != 100 or game.training_dodges != 2:
        failures.append("Ducking must evade repeated high strikes in live training")
    spacing.pressed.emit()
    game.training_reset_button.pressed.emit()
    if game.x_right - game.x_left != 175.0:
        failures.append("Mid-distance reset must place the dummy at the special-only range")
    game.training_challenge_button.pressed.emit()
    if not spacing.disabled or not attack_height.disabled or game.x_right - game.x_left != 600.0:
        failures.append("Timed defense must be protected from assist presets")
    game.training_challenge_button.pressed.emit()
    if spacing.disabled or attack_height.disabled:
        failures.append("Practice controls must unlock once the challenge ends")
    game.show_menu()
    game.training_mode = false
    game.show_selection()
    root.push_input(confirm)
    if spacing.visible or attack_height.visible or game.x_right - game.x_left != 600.0 or game.career_record != ranked_record:
        failures.append("Practice options or records must not leak into ranked combat")
    var before: float = game.round_seconds
    game._process(0.016)
    if game.round_seconds >= before:
        failures.append("Ranked round timer must still count down")
    return failures
