extends SceneTree

var failures := PackedStringArray()

func _initialize() -> void:
    run.call_deferred()

func check(condition: bool, message: String) -> void:
    if not condition:
        failures.append(message)

func open_training() -> Node:
    var scene := load("res://scenes/Main.tscn") as PackedScene
    var game = scene.instantiate()
    root.add_child(game)
    game.set_process(false)
    game.sound_muted = true
    game.has_game_focus = true
    game._choose_new_bout(true)
    game.select_fighter(0)
    return game

func run() -> void:
    var config := ConfigFile.new()
    config.set_value("training", "best_defense_60s", 60)
    config.set_value("training", "attack_pace", 0)
    config.set_value("training", "defense_60s_pace_1", "corrupt")
    config.save("user://settings.cfg")
    var game = open_training()
    check(game.training_pace_bests == [0, 0, 0] and game.training_challenge_best == 60,
        "Historic best has unknown pace and is not applied to any pace")
    check(game.round_timer_label.text == "∞", "Free training starts without a time limit")
    game._process(0.2)
    check(game.round_timer_label.text == "∞", "Free training keeps the infinity label")
    game.training_challenge_button.pressed.emit()
    check(game.round_timer_label.text == "60", "Challenge HUD starts immediately at 60")
    game._process(1.2)
    check(game.round_timer_label.text == "59", "Actual process no longer overwrites the live countdown")
    var seconds: float = game.training_challenge_remaining
    game.toggle_pause()
    game._process(2.0)
    check(game.round_timer_label.text == "59" and game.training_challenge_remaining == seconds,
        "Paused training keeps the same countdown")
    game.toggle_pause()
    game.has_game_focus = false
    game._process(1.0)
    check(game.round_timer_label.text == "59" and game.training_challenge_remaining == seconds,
        "Focus loss keeps the same countdown")
    game.has_game_focus = true
    game.training_challenge_remaining = 3.2
    game._process(0.25)
    check(game.round_timer_label.text == "! 3 !", "Last three seconds get a visible text cue")
    check(game.training_challenge_running and game.training_pace_button.disabled,
        "Actual challenge button locks pace changes")
    game.training_pace_button.pressed.emit()
    check(game.training_attack_pace == 0, "Pace cannot switch during challenge")
    game.successful_parries = 4
    game.training_attack_attempts = 5
    game.training_best_defense_streak = 3
    game.training_challenge_remaining = 0.01
    game._process(0.1)
    check(game.round_timer_label.text == "∞", "Natural finish restores the free-training HUD")
    check(not game.training_challenge_running and not game.training_pace_button.disabled
        and game.training_pace_bests == [12, 0, 0]
        and "МЕДЛЕННЫЙ • РЕКОРД 12" in game.training_attack_label.text,
        "Natural finish shows and saves the slow pace result")
    game.training_pace_button.pressed.emit()
    game.training_challenge_button.pressed.emit()
    game.successful_parries = 9
    game.training_attack_attempts = 9
    game.training_best_defense_streak = 9
    game.training_challenge_button.pressed.emit()
    check(game.training_pace_bests == [12, 0, 0],
        "Stopping early does not set a record")
    check(game.round_timer_label.text == "∞", "Cancel restores the free-training HUD")
    game.training_pace_button.pressed.emit()
    game.training_challenge_button.pressed.emit()
    game.successful_parries = 1
    game.training_dodges = 1
    game.training_attack_attempts = 3
    game.training_best_defense_streak = 2
    game.training_challenge_remaining = 0.01
    game._process(0.1)
    check(game.training_pace_bests == [12, 0, 5]
        and "БЫСТРЫЙ • РЕКОРД 5" in game.training_attack_label.text,
        "Fast pace record is independent even when below the slow pace record")
    game.free()
    game = open_training()
    check(game.training_pace_bests == [12, 0, 5]
        and game.training_pace_streaks == [3, 0, 2]
        and game.training_challenge_best == 60,
        "Each pace and its streak survive reopening; historic best survives too")
    game._choose_new_bout(false)
    game.select_fighter(0)
    game.round_seconds = 30.2
    game._process(1.25)
    check(game.round_timer_label.text == "29", "Ranked countdown remains independent")
    game.free()
    if not failures.is_empty():
        for message in failures:
            push_error(message)
        quit(1)
        return
    print("Defense countdown and pace records: live HUD, pause, focus, final cue, finish, cancellation and persistence passed")
    quit()
