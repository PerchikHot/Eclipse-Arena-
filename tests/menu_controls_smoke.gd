extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func click(button: Button) -> void:
    for down in [true, false]:
        var event := InputEventMouseButton.new()
        event.button_index = MOUSE_BUTTON_LEFT
        event.pressed = down
        event.position = button.get_global_rect().get_center()
        event.global_position = event.position
        root.push_input(event, true)

func key(code: Key) -> void:
    var event := InputEventKey.new()
    event.pressed = true
    event.keycode = code
    root.push_input(event)

func run() -> void:
    var game = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
    game.sound_muted = true
    root.add_child(game)
    game.set_process(false)
    var entry := game.find_child("MenuControls", true, false) as Button
    var page := game.find_child("ControlsPage", true, false) as Control
    var back := game.find_child("ControlsBack", true, false) as Button
    if entry == null or page == null or back == null or not entry.is_visible_in_tree() or page.visible:
        push_error("A new player must find a controls guide before starting combat")
        game.free()
        quit(1)
        return
    var failures := PackedStringArray()
    # Seed in-memory values only. Returning from help must not rebuild/reset menu,
    # rerun fighter selection or reset any existing match/training preferences.
    game.selected_fighter = 2
    game.training_mode = true
    game.round_duration = 60.0
    game.career_record = Vector3i(2, 1, 0)
    var before := [game.selected_fighter, game.training_mode, game.round_duration, game.career_record,
        game.round_seconds, game.hp_left]
    click(entry)
    if not page.visible or game.menu_layer.visible or game.selection_layer.visible or not game.in_menu:
        failures.append("The actual menu pointer route did not show a standalone guide")
    for section in ["TouchGuide", "KeyboardGuide"]:
        var copy := page.find_child(section, true, false) as Label
        var tokens := ["ДЖОЙСТИК", "ПРЫЖОК", "УДАР", "БЛОК", "СПЕЦ", "РЫВОК"] if section == "TouchGuide" else ["A / D", "W / ПРОБЕЛ", "W + J", "S + J", "K", "L", "SHIFT"]
        if copy == null or not copy.is_visible_in_tree():
            failures.append(section + " is not visible")
            continue
        for token in tokens:
            if not token in copy.text.to_upper():
                failures.append(section + " missing " + token)
    var view := Rect2(Vector2.ZERO, Vector2(1280, 720))
    var back_box := back.get_global_rect()
    if not view.encloses(back_box) or back_box.size.y * 414.0 / 720.0 < 40.0:
        failures.append("Back is outside a compact landscape viewport or too short to tap")
    click(back)
    if page.visible or not game.menu_layer.visible or not entry.has_focus():
        failures.append("The actual Back button did not restore the same menu with keyboard focus")
    key(KEY_F1)
    if not page.visible:
        failures.append("F1 should open the menu guide on desktop")
    key(KEY_ESCAPE)
    if page.visible or not game.menu_layer.visible:
        failures.append("Escape should close the guide without leaving the menu")
    if before != [game.selected_fighter, game.training_mode, game.round_duration, game.career_record,
        game.round_seconds, game.hp_left]:
        failures.append("Guide changed fighter, mode, settings or combat state")
    game.free()
    for failure in failures:
        push_error(failure)
    if failures.is_empty():
        print("Main menu guide: real pointer open/back, F1/Escape, actual bindings, compact Back and unchanged preferences")
    quit(0 if failures.is_empty() else 1)
