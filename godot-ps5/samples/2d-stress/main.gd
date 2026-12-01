extends Node2D

# 2D stress test: many sprites to validate PS5 2D throughput.
# Use MultiMeshInstance2D for identical sprites to reduce draw calls.

const ENTITY_COUNT := 2000

func _ready() -> void:
    print("PS5_2D_STRESS_BOOT entities=", ENTITY_COUNT)
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_2D
    mm.mesh = QuadMesh.new()
    mm.use_colors = true
    mm.instance_count = ENTITY_COUNT
    var tex := GradientTexture2D.new()
    var g := Gradient.new()
    g.add_point(0.0, Color(1, 0.3, 0.3))
    g.add_point(1.0, Color(0.3, 0.3, 1.0))
    tex.gradient = g
    tex.width = 16
    tex.height = 16
    var img_tex := tex
    for i in range(ENTITY_COUNT):
        var t := Transform2D()
        t.origin = Vector2(randf() * 1920.0, randf() * 1080.0)
        mm.set_instance_transform_2d(i, t)
        mm.set_instance_color(i, Color(randf(), randf(), randf()))
    var mmi := MultiMeshInstance2D.new()
    mmi.multimesh = mm
    mmi.texture = img_tex
    add_child(mmi)
    print("PS5_2D_STRESS_READY")

func _process(delta: float) -> void:
    pass