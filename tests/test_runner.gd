extends Node
func _ready() -> void:
    var ok := true
    # T5: score increment
    GameManager.score = [0, 0]
    var dummy = Node.new(); add_child(dummy)
    GameManager.register_kill(0, dummy) # friendly? team_of default RED=1 != BLUE -> +1
    if GameManager.score[0] != 1: ok = false; printerr("T5 FAIL")
    # T8: InputManager touch queue
    InputManager.set_move(Vector2(0.5, -0.5))
    assert(InputManager.move_input() == Vector2(0.5, -0.5))
    print("TESTS PASS" if ok else "TESTS FAIL"); get_tree().quit(0 if ok else 1)
