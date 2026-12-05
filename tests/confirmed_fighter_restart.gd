extends SceneTree

const SETTINGS := "user://settings.cfg"
var failures := PackedStringArray()

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, label: String) -> void:
    if not condition:
        failures.append(label)

func open_game() -> Node:
    var scene := load("res://scenes/Main.tscn") as PackedScene
    var game = scene.instantiate()
    root.add_child(game)
    game.set_process(false)
    game._choose_new_bout(false)
    return game

func run() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size() != 1:
        quit(2)
        return
    var phase := args[0]
    if phase == "commit":
        var config := ConfigFile.new()
        config.set_value("audio", "muted", true)
        config.set_value("controls", "mirror_touch", true)
        config.set_value("match", "duration", 60)
        config.set_value("future", "keep_me", "unchanged")
        check(config.save(SETTINGS) == OK, "Synthetic config was written")
        var game = open_game()
        game.selection_buttons[2].pressed.emit()
        check(game.selection_name.text == game.fighter_names[2], "Selection visibly highlights fighter 2")
        var confirm: Button
        for child in game.selection_layer.get_children():
            if child is Button and child.text == "В БОЙ":
                confirm = child as Button
                break
        check(is_instance_valid(confirm), "The real start button is present")
        if is_instance_valid(confirm):
            confirm.pressed.emit()
        check(game.selected_fighter == 2 and not game.in_menu, "The real button starts the chosen fighter")
        game.show_menu()
        game._choose_new_bout(false)
        game.selection_buttons[1].pressed.emit()
        game.costume_button.pressed.emit()
        game.opponent_button.pressed.emit()
        check(game.selection_choice == 1 and game.selected_fighter == 2, "Preview does not enter battle")
        check(config.load(SETTINGS) == OK, "Options file is readable")
        check(config.get_value("selection", "fighter", -1) == 2, "Unconfirmed preview must not become the saved fighter")
        check(config.get_value("selection", "costume", -1) == 1
            and config.get_value("selection", "opponent", -1) == 0, "Costume and opponent changes still save")
        game.free()
    elif phase == "reopen":
        var game = open_game()
        check(game.selection_choice == 2 and game.selected_fighter == 2, "A new process restores confirmed fighter 2")
        check(game.selection_name.text == game.fighter_names[2]
            and game.selection_buttons[2].modulate == Color("#ffffff"), "The visible selection matches the saved fighter")
        check(game.selected_costume == 1 and game.selected_opponent == 0, "A new process restores two selection options")
        check(game.sound_muted and game.mirrored_touch and game.round_duration == 60.0,
            "Audio, control layout and round duration survive other writes")
        var config := ConfigFile.new()
        check(config.load(SETTINGS) == OK
            and config.get_value("future", "keep_me", "") == "unchanged", "Unknown settings survive writes")
        game.free()
        config.set_value("selection", "fighter", "not-an-index")
        config.set_value("selection", "costume", "bad")
        config.set_value("selection", "opponent", 999)
        check(config.save(SETTINGS) == OK, "Synthetic malformed values written")
    elif phase == "defaults":
        var game = open_game()
        check(game.selection_choice == 0 and game.selected_fighter == 0 and game.selected_costume == 0
            and game.selected_opponent == -1, "Bad values cannot cause an invalid selection")
        game.free()
    else:
        quit(2)
        return
    if not failures.is_empty():
        for failure in failures:
            push_error(failure)
        quit(1)
        return
    print("Fighter settings cold-process phase passed: ", phase)
    quit(0)
