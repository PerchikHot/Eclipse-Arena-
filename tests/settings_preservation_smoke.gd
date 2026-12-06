extends SceneTree

const SETTINGS := "user://settings.cfg"
const CORRUPT := "[audio]\nmuted=true\nbroken=@@@\n\n[records]\ncareer_wins=87\n"
var failures := PackedStringArray()

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, label: String) -> void:
    if not condition:
        failures.append(label)

func run() -> void:
    if OS.get_cmdline_user_args() != PackedStringArray(["synthetic-settings-only"]):
        quit(2)
        return
    var path_marker := OS.get_user_data_dir().to_lower().replace(" ", "-")
    if not path_marker.contains("eclipse-settings-preservation") and not path_marker.contains("eclipse-arena-settings-preservation-test"):
        push_error("Refusing to mutate a non-test settings profile")
        quit(2)
        return
    var scene := load("res://scenes/Main.tscn") as PackedScene
    var game = scene.instantiate()
    root.add_child(game)
    game.set_process(false)
    game._choose_new_bout(false)

    var original := ConfigFile.new()
    original.set_value("records", "career_wins", 87)
    original.set_value("future", "keep_me", "retained")
    check(original.save(SETTINGS) == OK, "Could not write clean test profile")
    var old_duration: float = game.round_duration
    game.duration_button.pressed.emit()
    var normal := ConfigFile.new()
    check(game.round_duration != old_duration, "Actual round timer button did not change duration")
    check(normal.load(SETTINGS) == OK, "Clean update must be readable")
    check(normal.get_value("match", "duration", -1) == int(game.round_duration), "Duration should persist")
    check(normal.get_value("records", "career_wins", 0) == 87, "Existing record should survive")
    check(normal.get_value("future", "keep_me", "") == "retained", "Unknown keys should survive")

    var f := FileAccess.open(SETTINGS, FileAccess.WRITE)
    if f == null:
        push_error("Could not write damaged test profile")
        quit(1)
        return
    f.store_string(CORRUPT)
    f.close()
    var before := FileAccess.get_file_as_bytes(SETTINGS)
    var duration_before_error: float = game.round_duration
    game.duration_button.pressed.emit()
    check(game.round_duration != duration_before_error, "Timer should remain usable during this session")
    check(FileAccess.get_file_as_bytes(SETTINGS) == before, "Timer must not overwrite a damaged file")
    game.costume_button.pressed.emit()
    check(FileAccess.get_file_as_bytes(SETTINGS) == before, "Costume must not overwrite a damaged file")
    game.free()
    check(original.save(SETTINGS) == OK, "Could not restore clean CI profile")
    for problem in failures:
        push_error(problem)
    if failures.is_empty():
        print("SETTINGS_PRESERVATION_OK")
    quit(0 if failures.is_empty() else 1)
