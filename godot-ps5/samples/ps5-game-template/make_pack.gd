@tool
extends SceneTree

const PACK_NAME := "game.pck"

func _init() -> void:
    var args := OS.get_cmdline_args()
    var out := "game.pck"
    for a in args:
        if a.begins_with("--out="):
            out = a.substr(6)
    var pck := PCKPacker.new()
    pck.pck_start(out)
    # Pack everything under res://
    _pack_dir(pck, "res://", "")
    if pck.flush() == OK:
        print("PS5_GAME_PCK_WRITTEN path=", out)
    else:
        print("PS5_GAME_PCK_FAILED")
    quit()

func _pack_dir(pck: PCKPacker, res_path: String, rel: String) -> void:
    var dir := DirAccess.open(res_path)
    if dir == null:
        return
    dir.list_dir_begin()
    var name := dir.get_next()
    while name != "":
        if name.begins_with("."):
            name = dir.get_next()
            continue
        var full := res_path.path_join(name)
        var r := rel.path_join(name) if rel != "" else name
        if dir.current_is_dir():
            _pack_dir(pck, full, r)
        else:
            pck.add_file("res://" + r, full)
        name = dir.get_next()
    dir.list_dir_end()