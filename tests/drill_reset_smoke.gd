extends SceneTree
func _initialize() -> void:
    run.call_deferred()
func check(ok: bool, message: String) -> bool:
    if not ok:
        push_error(message)
        quit(1)
    return ok
func run() -> void:
    var g = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
    root.add_child(g)
    await process_frame
    g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
    g._choose_new_bout(true)
    g.select_fighter(g.selection_choice)
    g.toggle_training_challenge()
    if not check(g.training_challenge_running, "Fixture failed"):
        return
    var timer: float = g.training_challenge_remaining
    var event := InputEventKey.new()
    event.keycode = KEY_R
    event.pressed = true
    g._unhandled_key_input(event)
    if not check(g.training_challenge_running and g.training_challenge_remaining == timer, "DRILL_RESET_LEAK"):
        return
    g.training_reset_button.pressed.emit()
    if not check(g.training_reset_button.disabled and g.training_challenge_running and g.training_challenge_remaining == timer, "Reset button leaked"):
        return
    g.toggle_training_challenge()
    if not check(not g.training_challenge_running and not g.training_reset_button.disabled, "Cancel did not unlock reset"):
        return
    g.training_knockouts = 4
    g._unhandled_key_input(event)
    if not check(g.training_knockouts == 0, "Ordinary reset broken"):
        return
    print("DRILL_RESET_GUARD_OK")
    quit()
