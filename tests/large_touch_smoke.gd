extends SceneTree

var failures := PackedStringArray()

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

func touch(index: int, pos: Vector2, down: bool) -> void:
    var event := InputEventScreenTouch.new()
    event.index = index
    event.position = pos
    event.pressed = down
    root.push_input(event, true)

func begin(scene: PackedScene):
    var game = scene.instantiate()
    root.add_child(game)
    game.set_process(false)
    game.sound_muted = true
    game.has_game_focus = true
    return game

func check(condition: bool, message: String) -> void:
    if not condition:
        failures.append(message)

func open_controls(game) -> void:
    click(game.find_child("MenuControls", true, false) as Button)

func rects(game) -> Dictionary:
    var boxes := {}
    for action in game.controls:
        boxes[action] = game.controls[action].get_global_rect()
    boxes["DASH"] = game.dash_button.get_global_rect()
    return boxes

func run() -> void:
    var scene := load("res://scenes/Main.tscn") as PackedScene
    var game = begin(scene)
    await process_frame
    var initial := rects(game)
    open_controls(game)
    var size_button := game.find_child("TouchButtonSize", true, false) as Button
    if size_button == null:
        push_error("Missing real touch-button size setting")
        game.free()
        quit(1)
        return
    check(not game.large_touch_buttons and size_button.is_visible_in_tree(), "Default stays standard")
    click(size_button)
    var larger := rects(game)
    check(game.large_touch_buttons and "КРУПНЫЕ" in size_button.text,
        "Menu can opt in to larger controls")
    var viewport: Rect2 = game.get_viewport_rect()
    for action in larger:
        var size: Vector2 = larger[action].size
        var original_size: Vector2 = initial[action].size
        check(size.x > original_size.x and size.y > original_size.y,
            "Each action gains actual touch area: " + action)
        check(viewport.encloses(larger[action]), "Hitbox stays inside the arena: " + action)
        for other in larger:
            if action != other:
                check(not larger[action].intersects(larger[other]),
                    "Hitboxes remain separate: " + action + " / " + other)
    click(game.find_child("TouchLayout", true, false) as Button)
    var mirrored := rects(game)
    for action in larger:
        var original: Rect2 = larger[action]
        var mirror: Rect2 = mirrored[action]
        check(mirror.size == original.size and mirror.position.y == original.position.y
            and is_equal_approx(mirror.position.x + mirror.size.x + original.position.x, viewport.size.x),
            "Large hitboxes mirror without changing size: " + action)
    click(game.find_child("ControlsBack", true, false) as Button)
    game._choose_new_bout(false)
    game.select_fighter(0)
    var hit_box: Rect2 = mirrored["HIT"]
    var edge := hit_box.position + Vector2(3.0, hit_box.size.y / 2.0)
    touch(4, game.joystick_center + Vector2(-70, 0), true)
    touch(5, edge, true)
    check(game.joystick_touch == 4 and game.touch_actions.get(5, "") == "HIT",
        "Native touch uses the full new hitbox without stealing the stick")
    touch(5, edge, false)
    touch(4, game.joystick_center, false)
    check(game.touch_actions.is_empty() and game.joystick_touch == -1, "Releasing both fingers clears input")
    game.free()

    var reopened = begin(scene)
    await process_frame
    check(reopened.large_touch_buttons and reopened.mirrored_touch,
        "Both options survive a restart")
    open_controls(reopened)
    click(reopened.find_child("TouchButtonSize", true, false) as Button)
    click(reopened.find_child("TouchLayout", true, false) as Button)
    await process_frame
    check(not reopened.large_touch_buttons and not reopened.mirrored_touch,
        "Real controls menu turns off both settings")
    var restored := rects(reopened)
    check(restored.size() == initial.size(), "All five standard hitboxes are present")
    for action in initial:
        var expected: Rect2 = initial[action]
        var actual: Rect2 = restored.get(action, Rect2())
        check(actual.is_equal_approx(expected),
            "Standard hitbox %s restores %s, got %s" % [action, expected, actual])
    reopened.free()
    for message in failures:
        push_error(message)
    if failures.is_empty():
        print("Large touch controls: real menu, separate hitboxes, mirrored multitouch, release and persistence passed")
    quit(0 if failures.is_empty() else 1)
