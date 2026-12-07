extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func require(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error(message)
    quit(1)
    return false

func key(game: Node, code: Key) -> void:
    var input := InputEventKey.new()
    input.keycode = code
    input.pressed = true
    game._unhandled_key_input(input)

func start(game: Node) -> void:
    var input := InputEventJoypadButton.new()
    input.button_index = JOY_BUTTON_START
    input.pressed = true
    game._input(input)

func run() -> void:
    var game = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
    root.add_child(game)
    await process_frame
    game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
    game._choose_new_bout(true)
    game.select_fighter(game.selection_choice)
    if not require(game.training_mode and not game.in_menu, "Training fixture failed"):
        return

    game.toggle_controls_help()
    if not require(game.controls_help_label.visible, "Help fixture failed"):
        return
    var pace: int = game.training_attack_pace
    var guarding: bool = game.training_target_guarding
    var remaining: float = game.round_seconds
    key(game, KEY_SHIFT)
    if not require(not game.dash_queued, "HELP_DASH_INPUT_LEAK"):
        return
    key(game, KEY_G)
    key(game, KEY_B)
    key(game, KEY_P)
    start(game)
    game.pause_toggle_button.pressed.emit()
    game._process(0.25)
    if not require(not game.manual_paused and game.training_attack_pace == pace and
            game.training_target_guarding == guarding and is_equal_approx(remaining, game.round_seconds),
            "Help leaked pause, settings, or match time"):
        return
    key(game, KEY_ESCAPE)
    if not require(not game.controls_help_label.visible and not game.in_menu, "Escape did not restore the fight"):
        return
    key(game, KEY_SHIFT)
    if not require(game.dash_queued, "Fresh combat shortcut was blocked"):
        return
    key(game, KEY_G)
    if not require(game.training_target_guarding != guarding, "Fresh training shortcut was blocked"):
        return
    start(game)
    if not require(game.manual_paused and not game.dash_queued, "Start did not pause and clear input"):
        return
    game.toggle_controls_help()
    key(game, KEY_P)
    start(game)
    game.pause_toggle_button.pressed.emit()
    if not require(game.manual_paused, "Existing manual pause did not survive the guide"):
        return
    key(game, KEY_ESCAPE)
    start(game)
    if not require(not game.manual_paused, "Start did not resume after the guide closed"):
        return
    game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    key(game, KEY_SHIFT)
    start(game)
    if not require(not game.dash_queued and not game.manual_paused, "Unfocused combat shortcuts leaked"):
        return
    game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
    start(game)
    if not require(game.manual_paused, "Start did not work after regaining focus"):
        return
    game.queue_free()
    await process_frame
    print("ECLIPSE_GUIDE_INPUT_ISOLATION_OK")
    quit()
