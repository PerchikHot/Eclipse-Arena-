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
    game.training_challenge_button.pressed.emit()
    if not require(game.training_challenge_running, "Challenge fixture failed"):
        return
    var guarding: bool = game.training_target_guarding
    game.training_guard_button.pressed.emit()
    if not require(game.training_guard_button.disabled and game.training_target_guarding == guarding, "Target guard changed during ranked drill"):
        return
    game.training_challenge_button.pressed.emit()
    if not require(not game.training_guard_button.disabled, "Target guard stayed locked after challenge"):
        return
    game.training_guard_button.pressed.emit()
    if not require(game.training_target_guarding != guarding, "Ordinary training did not let target guard"):
        return
    game.queue_free()
    await process_frame
    print("ECLIPSE_GUARD_CHALLENGE_OK")
    quit()
