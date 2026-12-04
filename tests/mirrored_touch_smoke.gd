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

func open_layout(game) -> Button:
    click(game.find_child("MenuControls", true, false) as Button)
    return game.find_child("TouchLayout", true, false) as Button

func run() -> void:
    var scene := load("res://scenes/Main.tscn") as PackedScene
    var game = begin(scene)
    if game.mirrored_touch:
        failures.append("Fresh install should start with the standard layout")
    var old_stick: Vector2 = game.joystick_center
    var normal_positions := {}
    for action in game.controls:
        normal_positions[action] = game.controls[action].position
    normal_positions["DASH"] = game.dash_button.position

    var layout := open_layout(game)
    if layout == null or not layout.is_visible_in_tree():
        push_error("The actual menu must offer a touch layout selector")
        game.free()
        quit(1)
        return
    click(layout)
    if not game.mirrored_touch or not "СПРАВА" in layout.text:
        failures.append("Menu did not turn on mirrored controls")
    if not is_equal_approx(game.joystick_center.x + old_stick.x, game.get_viewport_rect().size.x):
        failures.append("Joystick did not move to the opposite side")
    for action in normal_positions:
        var button: Button = game.dash_button if action == "DASH" else game.controls[action]
        var original: Vector2 = normal_positions[action]
        if not is_equal_approx(button.position.x + button.size.x + original.x, 1280.0) or button.position.y != original.y:
            failures.append("Wrong mirror coordinates: " + action)

    click(game.find_child("ControlsBack", true, false) as Button)
    game.show_selection()
    var confirm := InputEventKey.new()
    confirm.keycode = KEY_ENTER
    confirm.pressed = true
    root.push_input(confirm)
    if game.in_menu:
        failures.append("Combat did not start from the keyboard as before")
    var stick: Vector2 = game.joystick_center + Vector2(70, 0)
    var hit: Vector2 = game.controls["HIT"].get_global_rect().get_center()
    touch(17, stick, true)
    touch(18, hit, true)
    if game.joystick_touch != 17 or game.joystick_axis.x <= 0.0 or game.touch_actions.get(18, "") != "HIT":
        failures.append("Mirrored movement and action did not route to two simultaneous touches")
    touch(18, hit, false)
    touch(17, stick, false)
    if game.joystick_touch != -1 or not game.touch_actions.is_empty():
        failures.append("Touch release left combat input stuck")
    game.free()

    var reopened = begin(scene)
    if not reopened.mirrored_touch:
        failures.append("Mirrored setting was not restored after relaunch")
    layout = open_layout(reopened)
    click(layout)
    if reopened.mirrored_touch or reopened.controls["HIT"].position != normal_positions["HIT"]:
        failures.append("Standard layout could not be restored")
    reopened.free()
    for message in failures:
        push_error(message)
    if failures.is_empty():
        print("Mirrored touch: real menu selection, hit locations, two independent touches, release, and saved preference verified")
    quit(0 if failures.is_empty() else 1)
