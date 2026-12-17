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
    g.training_challenge_button.pressed.emit()
    if not check(g.training_challenge_running and g.training_challenge_button.is_visible_in_tree(), "Fixture did not start drill"):
        return
    var best: int = g.training_challenge_best
    g.pause_button.pressed.emit()
    if not check(g.menu_layer.visible and not g.training_challenge_running, "Menu button did not abandon drill"):
        return
    if not check(not g.training_challenge_button.is_visible_in_tree(), "DEFENSE_BUTTON_LEAKS_ON_HOME"):
        return
    if not check(g.training_challenge_best == best, "Abandoned drill saved a record"):
        return
    g._choose_new_bout(false)
    g.select_fighter(g.selection_choice)
    if not check(not g.training_challenge_button.is_visible_in_tree(), "Defense button shown in ordinary fight"):
        return
    g.pause_button.pressed.emit()
    g._choose_new_bout(true)
    g.select_fighter(g.selection_choice)
    if not check(g.training_challenge_button.is_visible_in_tree() and not g.training_challenge_running, "New training did not restore fresh button"):
        return
    print("DEFENSE_BUTTON_HOME_VISIBILITY_OK")
    quit()
