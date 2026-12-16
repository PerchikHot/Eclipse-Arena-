extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func require(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error(message)
    quit(1)
    return false

func run() -> void:
    var game = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
    root.add_child(game)
    await process_frame
    game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
    game._choose_new_bout(true)
    game.select_fighter(game.selection_choice)
    if not require(game.training_mode and not game.in_menu, "Training fixture failed"):
        return

    game.x_left = game.x_right - 100.0
    game.training_single_button.pressed.emit()
    var windup: float = game.training_attack_windup
    var height: int = game.training_attack_level
    var choice: int = game.training_attack_pace
    if not require(windup > 0.0, "Training strike fixture failed"):
        return
    game.training_pace_button.pressed.emit()
    if not require(game.training_attack_pace != choice and game.training_attack_level == height and
            is_equal_approx(game.training_attack_windup, windup) and game.training_single_button.disabled,
            "Changing training pace cancelled the telegraphed strike"):
        return

    game._process(windup + 0.01)
    if not require(game.training_attack_windup <= 0.0 and game.training_attack_attempts == 1,
            "The original strike did not resolve exactly once"):
        return
    game.training_single_button.pressed.emit()
    if not require(game.training_attack_windup > 0.0 and
            is_equal_approx(game.training_attack_windup, game.training_attack_telegraph()),
            "The next strike did not use the newly selected pace"):
        return
    game.queue_free()
    await process_frame
    print("ECLIPSE_TRAINING_PACE_WINDUP_OK")
    quit()
