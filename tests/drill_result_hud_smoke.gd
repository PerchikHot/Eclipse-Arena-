extends SceneTree

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    var g = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
    root.add_child(g)
    await process_frame
    g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
    g._choose_new_bout(true)
    g.select_fighter(g.selection_choice)
    g.toggle_training_challenge()
    g._process(0.5)
    if not g.score_label.text.contains("ОЧКИ:"):
        push_error("No live score to clear")
        quit(1)
        return
    g.finish_training_challenge(false)
    if g.score_label.text.contains("ОЧКИ:") or not g.training_attack_label.text.begins_with("ПРЕРВАНО"):
        push_error("Result still displays the active drill score")
        quit(1)
        return
    print("DRILL_RESULT_HUD_OK")
    quit()
