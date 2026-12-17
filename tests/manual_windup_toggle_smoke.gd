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
    g.x_left = g.x_right - 100.0
    g.training_single_button.pressed.emit()
    var before: float = g.training_attack_windup
    if not check(before > 0.0 and not g.training_attack_enabled, "Manual strike fixture failed"):
        return
    var correctly_disabled: bool = g.training_attack_button.disabled
    g.training_attack_button.pressed.emit()
    if not check(not g.training_attack_enabled and is_equal_approx(g.training_attack_windup, before), "MANUAL_STRIKE_CANCELLED_BY_AUTO"):
        return
    if not check(correctly_disabled, "Automatic toggle still looks available"):
        return
    g._process(before + 0.01)
    if not check(g.training_attack_attempts == 1 and not g.training_attack_button.disabled, "Strike did not resolve exactly once or auto toggle stayed locked"):
        return
    g.training_attack_button.pressed.emit()
    if not check(g.training_attack_enabled, "Auto toggle not restored"):
        return
    g._begin_training_strike()
    g.training_attack_button.pressed.emit()
    if not check(not g.training_attack_enabled and g.training_attack_windup == 0.0, "Auto attack could not be turned off"):
        return
    print("MANUAL_STRIKE_AUTO_LOCK_OK")
    quit()
