extends SceneTree

var failures := PackedStringArray()

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, message: String) -> void:
    if not ok:
        failures.append(message)

func open_training() -> Node:
    var scene := load("res://scenes/Main.tscn") as PackedScene
    var g = scene.instantiate()
    root.add_child(g)
    g.set_process(false)
    g.sound_muted = true
    g.has_game_focus = true
    g._choose_new_bout(true)
    g.select_fighter(0)
    return g

func run() -> void:
    for prior in [false, true]:
        for ends_by_countdown in [false, true]:
            var g = open_training()
            if prior:
                g.training_attack_button.pressed.emit()
            check(g.training_attack_enabled == prior, "Bad free-training setup")
            g.training_challenge_button.pressed.emit()
            check(g.training_challenge_running and g.training_attack_enabled and g.training_attack_button.disabled, "Challenge did not enable and lock attacks")
            g.training_attack_windup = 0.3
            if ends_by_countdown:
                g.training_challenge_remaining = 0.01
                g._process(0.1)
            else:
                g.training_challenge_button.pressed.emit()
            check(not g.training_challenge_running and not g.training_attack_button.disabled, "Challenge did not return to free training")
            check(g.training_attack_enabled == prior, "FREE_TRAINING_AUTO_SETTING_LOST")
            check(g.training_attack_button.text == ("МИШЕНЬ АТАКУЕТ: ДА" if prior else "МИШЕНЬ АТАКУЕТ: НЕТ"), "Attack control label must match restored setting")
            check(g.training_single_button.disabled == prior, "Single strike control must match restored setting")
            check(g.training_attack_windup == 0.0, "A challenge strike leaked back into free training")
            check(g.training_attack_label.text == g.training_challenge_result and not g.training_challenge_result.is_empty(), "Drill result must stay readable")
            if prior:
                check(g.training_attack_timer >= 1.0, "Returning to free training needs a fresh strike interval")
                g._process(0.1)
                check(g.training_attack_label.text == g.training_challenge_result, "Free countdown covered the result")
                g.x_left = g.x_right - 90.0
                g.training_attack_timer = 0.01
                g._process(0.1)
                check(g.training_attack_windup > 0.0 and g.training_challenge_result.is_empty(), "Next real windup did not resume free training")
            g.free()
    if not failures.is_empty():
        for message in failures:
            push_error(message)
        quit(1)
        return
    print("FREE_TRAINING_AUTO_SETTING_RESTORED 4/4")
    quit()
