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

func start_game(scene: PackedScene):
    var game = scene.instantiate()
    root.add_child(game)
    game.set_process(false)
    game.sound_muted = true
    return game

func open_effects(game) -> Button:
    click(game.find_child("MenuControls", true, false) as Button)
    return game.find_child("ReducedEffects", true, false) as Button

func run() -> void:
    var seed := ConfigFile.new()
    seed.set_value("match", "duration", 60)
    if seed.save("user://settings.cfg") != OK:
        push_error("Could not write isolated test settings")
        quit(1)
        return
    var scene := load("res://scenes/Main.tscn") as PackedScene
    var game = start_game(scene)
    game.impact_flash = 0.15
    game.animation_clock = 0.0
    var normal_alpha: float = game._critical_outline_opacity()
    game.animation_clock = 0.15
    if game.reduced_effects or not is_equal_approx(game._arena_flash_opacity(), 0.15) or is_equal_approx(normal_alpha, game._critical_outline_opacity()):
        failures.append("Standard visual cues changed for older settings")
    var toggle := open_effects(game)
    if toggle == null or not toggle.is_visible_in_tree():
        push_error("Controls menu does not expose the effects toggle")
        game.free()
        quit(1)
        return
    click(toggle)
    var calm_alpha: float = game._critical_outline_opacity()
    game.animation_clock = 0.40
    if not game.reduced_effects or not "СПОКОЙНЫЕ" in toggle.text:
        failures.append("Could not enable reduced effects through the menu")
    if not is_zero_approx(game._arena_flash_opacity()) or not is_equal_approx(calm_alpha, game._critical_outline_opacity()) or calm_alpha <= 0.0:
        failures.append("Reduced effects must suppress the arena flash and keep a steady visible outline")
    if not is_equal_approx(game.impact_flash, 0.15) or not is_equal_approx(game.round_duration, 60.0):
        failures.append("Reduced effects changed combat state or unrelated match settings")
    game.free()

    game = start_game(scene)
    if not game.reduced_effects or not is_equal_approx(game.round_duration, 60.0):
        failures.append("Saved effects preference or existing match setting not restored")
    toggle = open_effects(game)
    click(toggle)
    if game.reduced_effects or not "ОБЫЧНЫЕ" in toggle.text:
        failures.append("Could not restore standard effects")
    var persisted := ConfigFile.new()
    if persisted.load("user://settings.cfg") != OK or persisted.get_value("display", "reduced_effects", true) != false:
        failures.append("Restored visual preference was not saved")
    game.free()
    for failure in failures:
        push_error(failure)
    if failures.is_empty():
        print("Reduced effects: actual controls menu, draw opacity, match state and persisted setting verified")
    quit(0 if failures.is_empty() else 1)
