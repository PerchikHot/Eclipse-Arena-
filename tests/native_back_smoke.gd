extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func require(condition: bool, message: String) -> bool:
    if condition:
        return true
    push_error(message)
    quit(1)
    return false

func back(game: Node) -> void:
    # Exercise the same notification entry point Godot uses on Android.
    game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)

func run() -> void:
    var game = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
    root.add_child(game)
    await process_frame
    game.menu_controls_button.pressed.emit()
    back(game)
    if not require(game.menu_layer.visible and not game.menu_controls_page.visible,
            "NATIVE_BACK_CONTROL_PAGE_NOT_CLOSED"):
        return
    if not require(not quit_on_go_back, "ENGINE_AUTO_QUIT_STILL_ENABLED"):
        return

    game._choose_new_bout(false)
    if not require(game.selection_layer.visible, "Selection fixture failed"):
        return
    back(game)
    if not require(game.menu_layer.visible and not game.selection_layer.visible, "Back did not exit fighter selection"):
        return

    game._choose_new_bout(false)
    game.select_fighter(game.selection_choice)
    game.controls_help_button.pressed.emit()
    back(game)
    if not require(not game.manual_paused and not game.controls_help_label.visible and not game.in_menu,
            "Back did not close combat help before acting on the fight"):
        return
    game.joystick_touch = 7
    game.joystick_axis = Vector2.RIGHT
    game.dash_queued = true
    var remaining: float = game.round_seconds
    back(game)
    if not require(game.manual_paused and not game.in_menu and game.pause_overlay.visible and
            game.joystick_touch == -1 and game.joystick_axis == Vector2.ZERO and not game.dash_queued,
            "Back did not safely pause combat and release inputs"):
        return
    back(game)
    game._process(0.2)
    if not require(game.manual_paused and is_equal_approx(game.round_seconds, remaining),
            "A repeated Back resumed or advanced the bout"):
        return
    game.pause_toggle_button.pressed.emit()
    if not require(not game.manual_paused and not game.in_menu, "Resume button no longer resumes the same bout"):
        return
    game.finish_round(1)
    if not require(game.round_over and game.result_panel.visible, "Result fixture failed"):
        return
    back(game)
    if not require(game.menu_layer.visible and not game.result_panel.visible, "Back did not exit results"):
        return
    print("ECLIPSE_NATIVE_BACK_ROUTES_OK")
    back(game)
    await create_timer(0.35).timeout
    require(false, "Back did not exit from home")
