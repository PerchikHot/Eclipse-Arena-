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
    if not check(g.training_attack_button.disabled, "DRILL_ATTACK_CONTROL_LOOKS_ENABLED"):
        return
    g.training_attack_button.pressed.emit()
    if not check(g.training_attack_enabled, "Challenge attack pattern changed"):
        return
    g.finish_training_challenge(false)
    if not check(not g.training_attack_button.disabled and not g.training_attack_enabled, "Cancel did not restore normal controls"):
        return
    g.training_attack_button.pressed.emit()
    if not check(g.training_attack_enabled, "Normal attack toggle broken"):
        return
    g.toggle_training_challenge()
    g.finish_training_challenge(true)
    if not check(not g.training_attack_button.disabled, "Completion did not restore normal controls"):
        return
    print("DRILL_ATTACK_CONTROL_LOCK_OK")
    quit()
