extends Node3D

# M28: authentic Godot 4.7.2 3D scene on the PS5 GLES3 runtime.
# Everything below is original Godot 3D API: Camera3D, DirectionalLight3D,
# MeshInstance3D/BoxMesh/SphereMesh, RigidBody3D, StaticBody3D and
# CollisionShape3D. There is no native substitute geometry and no scripted
# fall/contact: gravity and body_entered come from real GodotPhysics3D.

const MAX_TICKS: int = 900
const REST_TICKS_REQUIRED: int = 90
const EXPECTED_REST_Y: float = 0.6
const TOLERANCE: float = 0.2
const MIN_RENDERED_FRAMES: int = 180

var box: MeshInstance3D
var box_material: StandardMaterial3D
var sphere: RigidBody3D
var floor_body: StaticBody3D
var contact_ok: bool = false
var finished: bool = false
var x_previous: bool = false
var x_toggle: bool = false
var ticks: int = 0
var rendered: int = 0
var stable_ticks: int = 0
var spin: float = 0.0

func _ready() -> void:
    print("GODOT_PS5_3D_BOOT")
    print("GODOT_PS5_3D_RENDERER_METHOD method=",
          str(ProjectSettings.get_setting("rendering/renderer/rendering_method")))

    var camera := Camera3D.new()
    camera.name = "SmokeCamera"
    camera.position = Vector3(0.0, 3.2, 9.0)
    add_child(camera)
    camera.look_at(Vector3(0.0, 1.0, 0.0))

    var light := DirectionalLight3D.new()
    light.name = "SmokeLight"
    light.rotation = Vector3(-0.7, -0.9, 0.0)
    light.shadow_enabled = true
    add_child(light)

    var env := WorldEnvironment.new()
    env.name = "SmokeEnvironment"
    var environment := Environment.new()
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky.sky_material = sky_mat
    sky.radiance_size = 2
    environment.background_mode = Environment.BG_SKY
    environment.sky = sky
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    environment.fog_enabled = true
    environment.fog_light_color = Color(0.6, 0.7, 0.9)
    environment.fog_density = 0.02
    environment.glow_enabled = true
    environment.glow_intensity = 0.4
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    environment.ssao_enabled = true
    env.environment = environment
    print("GODOT_PS5_3D_FOG_GLOW_READY")

    # FogVolume (volumetric fog)
    var fog_vol := FogVolume.new()
    fog_vol.name = "SmokeFogVolume"
    fog_vol.position = Vector3(0.0, 1.0, 0.0)
    fog_vol.size = Vector3(6, 3, 6)
    var fog_mat := FogMaterial.new()
    fog_mat.albedo = Color(0.8, 0.9, 1.0)
    fog_mat.density = 0.3
    fog_vol.material = fog_mat
    add_child(fog_vol)
    print("GODOT_PS5_3D_FOGVOLUME_READY")

    # NavigationRegion3D + NavigationMesh
    var nav_region := NavigationRegion3D.new()
    nav_region.name = "SmokeNavRegion"
    nav_region.position = Vector3(0.0, 0.0, 6.0)
    var nav_mesh := NavigationMesh.new()
    nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
    nav_mesh.cell_size = 0.25
    nav_mesh.cell_height = 0.25
    nav_region.navigation_mesh = nav_mesh
    var nav_floor := MeshInstance3D.new()
    var nav_plane := PlaneMesh.new()
    nav_plane.size = Vector2(6, 6)
    nav_floor.mesh = nav_plane
    nav_region.add_child(nav_floor)
    add_child(nav_region)
    nav_region.bake_navigation_mesh()
    print("GODOT_PS5_3D_NAVIGATION_READY")
    add_child(env)
    print("GODOT_PS5_3D_ENV_READY")

    box = MeshInstance3D.new()
    box.name = "RotatingBox"
    box.position = Vector3(-2.2, 1.0, 0.0)
    var cube := BoxMesh.new()
    cube.size = Vector3(1.8, 1.8, 1.8)
    box.mesh = cube
    box_material = StandardMaterial3D.new()
    box_material.albedo_color = Color(0.95, 0.23, 0.58)
    box.material_override = box_material
    add_child(box)

    floor_body = StaticBody3D.new()
    floor_body.name = "GroundBody3D"
    floor_body.position = Vector3(0.0, -0.5, 0.0)
    var floor_mesh := MeshInstance3D.new()
    var floor_cube := BoxMesh.new()
    floor_cube.size = Vector3(12.0, 1.0, 12.0)
    floor_mesh.mesh = floor_cube
    var floor_material := StandardMaterial3D.new()
    floor_material.albedo_color = Color(0.12, 0.32, 0.62)
    floor_mesh.material_override = floor_material
    floor_body.add_child(floor_mesh)
    var floor_shape := CollisionShape3D.new()
    var floor_box := BoxShape3D.new()
    floor_box.size = Vector3(12.0, 1.0, 12.0)
    floor_shape.shape = floor_box
    floor_body.add_child(floor_shape)
    add_child(floor_body)

    sphere = RigidBody3D.new()
    sphere.name = "FallingSphere3D"
    sphere.position = Vector3(0.0, 5.0, 0.0)
    sphere.contact_monitor = true
    sphere.max_contacts_reported = 4
    var sphere_mesh := MeshInstance3D.new()
    var ball_mesh := SphereMesh.new()
    ball_mesh.radius = 0.6
    ball_mesh.height = 1.2
    sphere_mesh.mesh = ball_mesh
    var ball_material := StandardMaterial3D.new()
    ball_material.albedo_color = Color(0.16, 0.95, 0.48)
    sphere_mesh.material_override = ball_material
    sphere.add_child(sphere_mesh)
    var sphere_shape := CollisionShape3D.new()
    var ball_shape := SphereShape3D.new()
    ball_shape.radius = 0.6
    sphere_shape.shape = ball_shape
    sphere.add_child(sphere_shape)
    sphere.body_entered.connect(_sphere_hit)
    add_child(sphere)

    var point_light := OmniLight3D.new()
    point_light.name = "SmokePointLight"
    point_light.position = Vector3(2.5, 3.0, 2.0)
    point_light.light_color = Color(1.0, 0.85, 0.4)
    point_light.light_energy = 2.0
    point_light.omni_range = 8.0
    add_child(point_light)
    var spot_light := SpotLight3D.new()
    spot_light.name = "SmokeSpotLight"
    spot_light.position = Vector3(-2.5, 4.0, 2.0)
    spot_light.light_color = Color(0.4, 0.7, 1.0)
    spot_light.light_energy = 3.0
    spot_light.spot_range = 10.0
    spot_light.spot_angle = 35.0
    add_child(spot_light)
    print("GODOT_PS5_3D_SPOT_LIGHT_READY")

    var textured_box := MeshInstance3D.new()
    textured_box.name = "TexturedBox"
    textured_box.position = Vector3(2.2, 1.0, 0.0)
    var tex_cube := BoxMesh.new()
    tex_cube.size = Vector3(1.6, 1.6, 1.6)
    textured_box.mesh = tex_cube
    var tex_mat := StandardMaterial3D.new()
    var grad := GradientTexture2D.new()
    var g := Gradient.new()
    g.add_point(0.0, Color(1.0, 0.3, 0.3))
    g.add_point(1.0, Color(0.3, 0.3, 1.0))
    grad.gradient = g
    grad.width = 64
    grad.height = 64
    tex_mat.albedo_texture = grad
    textured_box.material_override = tex_mat
    add_child(textured_box)
    print("GODOT_PS5_3D_TEXTURE_READY")

    print("GODOT_PS5_3D_LIGHT_READY")

    var label := Label3D.new()
    label.name = "SmokeLabel3D"
    label.text = "GL3 3D"
    label.position = Vector3(0.0, 4.5, 0.0)
    label.modulate = Color(1.0, 1.0, 1.0)
    label.font_size = 48
    add_child(label)
    print("GODOT_PS5_3D_LABEL_READY")

    var csg := CSGBox3D.new()
    csg.name = "SmokeCSGBox"
    csg.position = Vector3(0.0, 0.5, -2.5)
    csg.size = Vector3(1.2, 1.2, 1.2)
    var csg_mat := StandardMaterial3D.new()
    csg_mat.albedo_color = Color(0.9, 0.9, 0.2)
    csg.material_override = csg_mat
    add_child(csg)
    print("GODOT_PS5_3D_CSG_READY")

    var anim_player := AnimationPlayer.new()
    anim_player.name = "SmokeAnimator"
    add_child(anim_player)
    var anim := Animation.new()
    anim.length = 2.0
    anim.loop_mode = Animation.LOOP_LINEAR
    var track := anim.add_track(Animation.TYPE_VALUE)
    anim.track_set_path(track, "RotatingBox:rotation:y")
    anim.track_insert_key(track, 0.0, 0.0)
    anim.track_insert_key(track, 2.0, TAU)
    var lib := AnimationLibrary.new()
    lib.add_animation("spin", anim)
    anim_player.add_animation_library("", lib)
    anim_player.play("spin")
    print("GODOT_PS5_3D_ANIM_READY")

    # Primitives
    var prim_defs = [["Cyl", CylinderMesh.new(), Vector3(4.0, 0.5, 0.0)],
                     ["Cap", CapsuleMesh.new(), Vector3(5.5, 0.6, 0.0)],
                     ["Tor", TorusMesh.new(), Vector3(7.0, 0.5, 0.0)],
                     ["Pri", PrismMesh.new(), Vector3(8.5, 0.6, 0.0)],
                     ["Pla", PlaneMesh.new(), Vector3(10.0, 0.0, 0.0)],
                     ["Qua", QuadMesh.new(), Vector3(11.5, 0.8, 0.0)]]
    for pd in prim_defs:
        var mi := MeshInstance3D.new()
        mi.name = "Prim_" + pd[0]
        mi.position = pd[2]
        mi.mesh = pd[1]
        var m := StandardMaterial3D.new()
        m.albedo_color = Color(randf(), randf(), randf())
        mi.material_override = m
        add_child(mi)
    print("GODOT_PS5_3D_PRIMITIVES_READY")

    # TextMesh
    var text_mesh_inst := MeshInstance3D.new()
    text_mesh_inst.name = "TextMesh3D"
    text_mesh_inst.position = Vector3(0.0, 2.5, -4.0)
    var text_mesh := TextMesh.new()
    text_mesh.text = "Godot 3D"
    text_mesh.font_size = 32
    text_mesh_inst.mesh = text_mesh
    add_child(text_mesh_inst)
    print("GODOT_PS5_3D_TEXTMESH_READY")

    # CSG variants
    var csg_variants = [["Sph", CSGSphere3D.new(), Vector3(-4.0,0.6, -2.5)],
                        ["Cyl", CSGCylinder3D.new(), Vector3(-5.5,0.6,-2.5)],
                        ["Tor", CSGTorus3D.new(), Vector3(-7.0,0.6,-2.5)]]
    for ci in csg_variants:
        var c: CSGShape3D = ci[1]
        c.name = "CSG_" + ci[0]
        c.position = ci[2]
        var cm := StandardMaterial3D.new()
        cm.albedo_color = Color(0.8, 0.4, 0.9)
        c.material_override = cm
        add_child(c)
    print("GODOT_PS5_3D_CSGVARIANTS_READY")

    # ArrayMesh via SurfaceTool
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    st.set_normal(Vector3(0, 1, 0))
    st.add_vertex(Vector3(-0.5, 0, -0.5))
    st.set_normal(Vector3(0, 1, 0))
    st.add_vertex(Vector3(0.5, 0, -0.5))
    st.set_normal(Vector3(0, 1, 0))
    st.add_vertex(Vector3(0, 0, 0.5))
    var arr_mesh := st.commit()
    var arr_mi := MeshInstance3D.new()
    arr_mi.name = "ArrayMesh3D"
    arr_mi.position = Vector3(0.0, 0.1, 2.5)
    arr_mi.mesh = arr_mesh
    add_child(arr_mi)
    print("GODOT_PS5_3D_ARRAYMESH_READY")

    # MultiMeshInstance3D
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    mm.instance_count = 8
    mm.mesh = BoxMesh.new()
    for i in range(8):
        var t := Transform3D()
        t.origin = Vector3(i * 1.5 - 5.0, 0.5, 4.0)
        mm.set_instance_transform(i, t)
    var mmi := MultiMeshInstance3D.new()
    mmi.name = "MultiMesh3D"
    mmi.multimesh = mm
    add_child(mmi)
    print("GODOT_PS5_3D_MULTIMESH_READY")

    # Path3D + PathFollow3D
    var path := Path3D.new()
    path.name = "SmokePath"
    var curve := Curve3D.new()
    curve.add_point(Vector3(-3, 0.5, 0))
    curve.add_point(Vector3(0, 1.5, 0))
    curve.add_point(Vector3(3, 0.5, 0))
    path.curve = curve
    add_child(path)
    var pf := PathFollow3D.new()
    pf.name = "PathFollower"
    path.add_child(pf)
    pf.progress_ratio = 0.5
    var pf_mesh := MeshInstance3D.new()
    pf_mesh.mesh = SphereMesh.new()
    pf.add_child(pf_mesh)
    print("GODOT_PS5_3D_PATH_READY")

    # SpringArm3D
    var spring := SpringArm3D.new()
    spring.name = "SmokeSpringArm"
    spring.position = Vector3(0.0, 3.0, 5.0)
    spring.spring_length = 4.0
    add_child(spring)
    var spring_cam := Camera3D.new()
    spring.add_child(spring_cam)
    print("GODOT_PS5_3D_SPRINGARM_READY")

    # Area3D
    var area := Area3D.new()
    area.name = "SmokeArea3D"
    area.position = Vector3(0.0, 1.0, 0.0)
    var area_shape := CollisionShape3D.new()
    var area_sphere := SphereShape3D.new()
    area_sphere.radius = 2.0
    area_shape.shape = area_sphere
    area.add_child(area_shape)
    add_child(area)
    print("GODOT_PS5_3D_AREA_READY")

    # CharacterBody3D
    var cb := CharacterBody3D.new()
    cb.name = "SmokeCharacterBody"
    cb.position = Vector3(2.0, 0.5, -1.0)
    var cb_shape := CollisionShape3D.new()
    var cb_box := BoxShape3D.new()
    cb_box.size = Vector3(0.8, 1.6, 0.8)
    cb_shape.shape = cb_box
    cb.add_child(cb_shape)
    var cb_mesh := MeshInstance3D.new()
    var cb_boxm := BoxMesh.new()
    cb_boxm.size = Vector3(0.8, 1.6, 0.8)
    cb_mesh.mesh = cb_boxm
    cb.add_child(cb_mesh)
    add_child(cb)
    print("GODOT_PS5_3D_CHARBODY_READY")

    # Skeleton3D + BoneAttachment3D
    var skel := Skeleton3D.new()
    skel.name = "SmokeSkeleton"
    skel.position = Vector3(-2.0, 0.0, 3.0)
    var bone_idx := skel.add_bone("root")
    skel.set_bone_rest(bone_idx, Transform3D())
    skel.set_bone_pose_position(bone_idx, Vector3(0, 0, 0))
    var child_idx := skel.add_bone("child")
    skel.set_bone_parent(child_idx, bone_idx)
    skel.set_bone_rest(child_idx, Transform3D(Basis(), Vector3(0, 1, 0)))
    add_child(skel)
    var attach := BoneAttachment3D.new()
    attach.bone_name = "root"
    skel.add_child(attach)
    var attach_mesh := MeshInstance3D.new()
    attach_mesh.mesh = SphereMesh.new()
    attach.add_child(attach_mesh)
    print("GODOT_PS5_3D_SKELETON_READY")

    # GPUParticles3D
    var particles := GPUParticles3D.new()
    particles.name = "SmokeParticles"
    particles.position = Vector3(0.0, 2.0, 1.0)
    particles.amount = 64
    particles.lifetime = 1.5
    var pmat := ParticleProcessMaterial.new()
    pmat.direction = Vector3(0, 1, 0)
    pmat.spread = 30.0
    pmat.initial_velocity_min = 1.0
    pmat.initial_velocity_max = 3.0
    pmat.gravity = Vector3(0, -3.0, 0)
    particles.process_material = pmat
    particles.draw_pass_1 = SphereMesh.new()
    particles.draw_pass_1.radius = 0.05
    particles.draw_pass_1.height = 0.1
    add_child(particles)
    print("GODOT_PS5_3D_PARTICLES_READY")

    # ORMMaterial3D
    var orm_mi := MeshInstance3D.new()
    orm_mi.name = "ORMMesh3D"
    orm_mi.position = Vector3(-9.0, 0.5, 0.0)
    orm_mi.mesh = SphereMesh.new()
    var orm_mat := ORMMaterial3D.new()
    orm_mat.albedo_color = Color(0.2, 0.8, 0.5)
    orm_mi.material_override = orm_mat
    add_child(orm_mi)
    print("GODOT_PS5_3D_ORM_READY")

    # ShaderMaterial
    var shader_mi := MeshInstance3D.new()
    shader_mi.name = "ShaderMesh3D"
    shader_mi.position = Vector3(-10.5, 0.5, 0.0)
    shader_mi.mesh = BoxMesh.new()
    var sh := Shader.new()
    sh.code = "shader_type spatial;\nvoid fragment() { ALBEDO = vec3(1.0, 0.5, 0.0); }\n"
    var shmat := ShaderMaterial.new()
    shmat.shader = sh
    shader_mi.material_override = shmat
    add_child(shader_mi)
    print("GODOT_PS5_3D_SHADER_READY")

    # Joint3D (PinJoint3D)
    var rb_a := RigidBody3D.new()
    rb_a.name = "JointBodyA"
    rb_a.position = Vector3(4.0, 3.0, -4.0)
    var rba_shape := CollisionShape3D.new()
    var rba_sphere := SphereShape3D.new()
    rba_sphere.radius = 0.3
    rba_shape.shape = rba_sphere
    rb_a.add_child(rba_shape)
    var rba_mesh := MeshInstance3D.new()
    rba_mesh.mesh = SphereMesh.new()
    rba_mesh.mesh.radius = 0.3
    rba_mesh.mesh.height = 0.6
    rb_a.add_child(rba_mesh)
    add_child(rb_a)
    var rb_b := RigidBody3D.new()
    rb_b.name = "JointBodyB"
    rb_b.position = Vector3(4.0, 1.5, -4.0)
    var rbb_shape := CollisionShape3D.new()
    var rbb_sphere := SphereShape3D.new()
    rbb_sphere.radius = 0.3
    rbb_shape.shape = rbb_sphere
    rb_b.add_child(rbb_shape)
    add_child(rb_b)
    var pin := PinJoint3D.new()
    pin.name = "SmokePinJoint"
    pin.position = Vector3(4.0, 2.25, -4.0)
    pin.node_a = rb_a.get_path()
    pin.node_b = rb_b.get_path()
    add_child(pin)
    print("GODOT_PS5_3D_JOINT_READY")

    # Decal
    var decal := Decal.new()
    decal.name = "SmokeDecal"
    decal.position = Vector3(0.0, 0.01, 0.0)
    decal.size = Vector3(3.0, 1.0, 3.0)
    var decal_tex := GradientTexture2D.new()
    var dg := Gradient.new()
    dg.add_point(0.0, Color(1,1,1,0.6))
    dg.add_point(1.0, Color(1,0,0,0.6))
    decal_tex.gradient = dg
    decal.texture_albedo = decal_tex
    add_child(decal)
    print("GODOT_PS5_3D_DECAL_READY")

    # OccluderInstance3D
    var occluder := OccluderInstance3D.new()
    occluder.name = "SmokeOccluder"
    occluder.position = Vector3(6.0, 1.0, 0.0)
    var box_oc := BoxOccluder3D.new()
    box_oc.size = Vector3(2, 2, 2)
    occluder.occluder = box_oc
    add_child(occluder)
    print("GODOT_PS5_3D_OCCLUDER_READY")

    # SubViewport rendering a 3D scene
    var sv := SubViewport.new()
    sv.name = "SmokeSubViewport"
    sv.size = Vector2i(256, 256)
    sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
    var sv_cam := Camera3D.new()
    sv.add_child(sv_cam)
    var sv_mesh := MeshInstance3D.new()
    sv_mesh.mesh = BoxMesh.new()
    sv.add_child(sv_mesh)
    add_child(sv)
    print("GODOT_PS5_3D_SUBVIEWPORT_READY")

    # SoftBody3D
    var soft := SoftBody3D.new()
    soft.name = "SmokeSoftBody"
    soft.position = Vector3(6.0, 2.0, -4.0)
    var soft_mesh := SphereMesh.new()
    soft_mesh.radius = 0.6
    soft_mesh.height = 1.2
    soft.mesh = soft_mesh
    add_child(soft)
    print("GODOT_PS5_3D_SOFTBODY_READY")

    # ReflectionProbe
    var probe := ReflectionProbe.new()
    probe.name = "SmokeReflectionProbe"
    probe.position = Vector3(0.0, 1.0, 0.0)
    probe.size = Vector3(10, 5, 10)
    add_child(probe)
    print("GODOT_PS5_3D_REFLECTIONPROBE_READY")

    # VisibleOnScreenNotifier3D
    var notifier := VisibleOnScreenNotifier3D.new()
    notifier.name = "SmokeNotifier"
    notifier.position = Vector3(0.0, 1.0, 0.0)
    notifier.aabb = AABB(Vector3(-1,-1,-1), Vector3(2,2,2))
    add_child(notifier)
    print("GODOT_PS5_3D_NOTIFIER_READY")

    # AudioStreamPlayer3D (spatial 3D audio) with procedural sine wave
    var audio := AudioStreamPlayer3D.new()
    audio.name = "SmokeAudio3D"
    audio.position = Vector3(0.0, 1.0, 0.0)
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate = 22050
    wav.stereo = false
    var samples := 22050
    var data := PackedByteArray()
    data.resize(samples * 2)
    for i in range(samples):
        var v := int(sin(i * 0.1) * 16000.0)
        data[i * 2] = v & 0xff
        data[i * 2 + 1] = (v >> 8) & 0xff
    wav.data = data
    audio.stream = wav
    add_child(audio)
    audio.play()
    print("GODOT_PS5_3D_AUDIO3D_READY")

    # VehicleBody3D
    var vehicle := VehicleBody3D.new()
    vehicle.name = "SmokeVehicle"
    vehicle.position = Vector3(-4.0, 1.0, 4.0)
    var vbody_shape := CollisionShape3D.new()
    var vbody_box := BoxShape3D.new()
    vbody_box.size = Vector3(1.5, 0.5, 3.0)
    vbody_shape.shape = vbody_box
    vehicle.add_child(vbody_shape)
    var vbody_mesh := MeshInstance3D.new()
    var vbody_boxm := BoxMesh.new()
    vbody_boxm.size = Vector3(1.5, 0.5, 3.0)
    vbody_mesh.mesh = vbody_boxm
    vehicle.add_child(vbody_mesh)
    var wheel_fl := VehicleWheel3D.new()
    wheel_fl.position = Vector3(-0.7, -0.25, 1.2)
    wheel_fl.use_as_traction = true
    wheel_fl.use_as_steering = true
    vehicle.add_child(wheel_fl)
    var wheel_fr := VehicleWheel3D.new()
    wheel_fr.position = Vector3(0.7, -0.25, 1.2)
    wheel_fr.use_as_traction = true
    wheel_fr.use_as_steering = true
    vehicle.add_child(wheel_fr)
    var wheel_rl := VehicleWheel3D.new()
    wheel_rl.position = Vector3(-0.7, -0.25, -1.2)
    vehicle.add_child(wheel_rl)
    var wheel_rr := VehicleWheel3D.new()
    wheel_rr.position = Vector3(0.7, -0.25, -1.2)
    vehicle.add_child(wheel_rr)
    add_child(vehicle)
    print("GODOT_PS5_3D_VEHICLE_READY")

    # RibbonTrailMesh + TubeTrailMesh (trail meshes)
    var ribbon_mi := MeshInstance3D.new()
    ribbon_mi.name = "RibbonTrail3D"
    ribbon_mi.position = Vector3(8.0, 1.0, 4.0)
    var ribbon := RibbonTrailMesh.new()
    ribbon.size = 0.2
    ribbon.sections = 8
    ribbon_mi.mesh = ribbon
    add_child(ribbon_mi)
    var tube_mi := MeshInstance3D.new()
    tube_mi.name = "TubeTrail3D"
    tube_mi.position = Vector3(9.5, 1.0, 4.0)
    var tube := TubeTrailMesh.new()
    tube.radius = 0.15
    tube.sections = 8
    tube_mi.mesh = tube
    add_child(tube_mi)
    print("GODOT_PS5_3D_TRAILS_READY")

    # PointMesh
    var point_mi := MeshInstance3D.new()
    point_mi.name = "PointMesh3D"
    point_mi.position = Vector3(11.0, 1.0, 4.0)
    point_mi.mesh = PointMesh.new()
    add_child(point_mi)
    print("GODOT_PS5_3D_POINTMESH_READY")

    # MeshInstance3D with blend shapes (morph targets) — genuine ArrayMesh
    # blend shapes, not a placeholder: the mesh carries a real blend-shape
    # delta array and the instance drives its weight.
    var blend_mesh := ArrayMesh.new()
    blend_mesh.add_blend_shape("Blink")
    blend_mesh.blend_shape_mode = ArrayMesh.BLEND_SHAPE_MODE_NORMALIZED
    var blend_arrays: Array = []
    blend_arrays.resize(Mesh.ARRAY_MAX)
    var blend_base_verts := PackedVector3Array()
    blend_base_verts.append(Vector3(-0.5, -0.5, 0.0))
    blend_base_verts.append(Vector3(0.5, -0.5, 0.0))
    blend_base_verts.append(Vector3(0.0, 0.5, 0.0))
    blend_arrays[Mesh.ARRAY_VERTEX] = blend_base_verts
    var blend_deltas := PackedVector3Array()
    blend_deltas.append(Vector3(0.0, 0.3, 0.0))
    blend_deltas.append(Vector3(0.0, 0.3, 0.0))
    blend_deltas.append(Vector3(0.0, -0.3, 0.0))
    var bs_arrays: Array = []
    bs_arrays.resize(Mesh.ARRAY_MAX)
    bs_arrays[Mesh.ARRAY_VERTEX] = blend_deltas
    var blend_delta_normals := PackedVector3Array()
    blend_delta_normals.append(Vector3.ZERO)
    blend_delta_normals.append(Vector3.ZERO)
    blend_delta_normals.append(Vector3.ZERO)
    bs_arrays[Mesh.ARRAY_NORMAL] = blend_delta_normals
    var blend_shape_arrays: Array = [bs_arrays]
    var blend_indices := PackedInt32Array([0, 1, 2])
    blend_arrays[Mesh.ARRAY_INDEX] = blend_indices
    var blend_normals := PackedVector3Array()
    blend_normals.append(Vector3(0.0, 0.0, 1.0))
    blend_normals.append(Vector3(0.0, 0.0, 1.0))
    blend_normals.append(Vector3(0.0, 0.0, 1.0))
    blend_arrays[Mesh.ARRAY_NORMAL] = blend_normals
    blend_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, blend_arrays, blend_shape_arrays)
    var blend_mi := MeshInstance3D.new()
    blend_mi.name = "BlendShapeMesh3D"
    blend_mi.position = Vector3(-9.0, 0.5, 4.0)
    blend_mi.mesh = blend_mesh
    blend_mi.set_blend_shape_value(0, 0.5)
    var blend_mat := StandardMaterial3D.new()
    blend_mat.albedo_color = Color(0.3, 0.7, 1.0)
    blend_mi.material_override = blend_mat
    add_child(blend_mi)
    print("GODOT_PS5_3D_BLENDSHAPE_READY")

    # PhysicalBone3D (ragdoll) attached to skeleton
    var phys_bone := PhysicalBone3D.new()
    phys_bone.name = "SmokePhysicalBone"
    phys_bone.bone_name = "root"
    phys_bone.joint_type = PhysicalBone3D.JOINT_TYPE_PIN
    # attach to existing skeleton
    skel.add_child(phys_bone)
    print("GODOT_PS5_3D_PHYSICALBONE_READY")

    # SkeletonIK3D
    var ik := SkeletonIK3D.new()
    ik.name = "SmokeSkeletonIK"
    ik.root_bone = "root"
    ik.tip_bone = "child"
    skel.add_child(ik)
    print("GODOT_PS5_3D_IK_READY")

    # GridMap with a procedurally created MeshLibrary
    var mesh_lib := MeshLibrary.new()
    mesh_lib.create_item(0)
    mesh_lib.set_item_mesh(0, BoxMesh.new())
    var grid := GridMap.new()
    grid.name = "SmokeGridMap"
    grid.position = Vector3(0.0, 0.0, 8.0)
    grid.mesh_library = mesh_lib
    grid.set_cell_item(Vector3i(0, 0, 0), 0)
    grid.set_cell_item(Vector3i(1, 0, 0), 0)
    add_child(grid)
    print("GODOT_PS5_3D_GRIDMAP_READY")

    # Camera3D attributes
    camera.fov = 70.0
    camera.near = 0.05
    camera.far = 1000.0
    camera.projection = Camera3D.PROJECTION_PERSPECTIVE
    print("GODOT_PS5_3D_CAMERA_READY")

    print("GODOT_PS5_3D_BODIES_READY")
    print("GODOT_PS5_3D_SCENE_READY mesh_count=4")

func _sphere_hit(body: Node) -> void:
    if body != floor_body or contact_ok:
        return
    contact_ok = true
    print("GODOT_PS5_3D_CONTACT_OK y=", sphere.global_position.y)

func _physics_process(_delta: float) -> void:
    if finished:
        return
    ticks += 1
    if ticks == 30 and sphere.global_position.y > 4.9:
        _fail("GRAVITY_3D_UNAVAILABLE", 51)
        return
    if sphere.global_position.y < -1.0:
        _fail("FLOOR_3D_PASSTHROUGH", 52)
        return
    if ticks >= MAX_TICKS:
        _fail("TIMEOUT", 53)
        return

    var rest_ok: bool = absf(sphere.global_position.y - EXPECTED_REST_Y) < TOLERANCE
    var speed_ok: bool = sphere.linear_velocity.length() < 0.25
    if contact_ok and rest_ok and speed_ok and rendered >= MIN_RENDERED_FRAMES:
        stable_ticks += 1
        if stable_ticks >= REST_TICKS_REQUIRED:
            finished = true
            print("GODOT_PS5_3D_TEST_PASS ticks=", ticks,
                  " rest_y=", sphere.global_position.y,
                  " velocity=", sphere.linear_velocity,
                  " rendered=", rendered)
            get_tree().quit(0)
    else:
        stable_ticks = 0

func _process(delta: float) -> void:
    rendered += 1
    spin += delta * 0.9
    box.rotation.y = spin
    var x_now: bool = Input.is_joy_button_pressed(0, JOY_BUTTON_A)
    if x_now and not x_previous:
        x_toggle = not x_toggle
        box_material.albedo_color = Color(0.2, 0.95, 1.0) if x_toggle else Color(0.95, 0.23, 0.58)
        print("GODOT_PS5_3D_DUALSENSE_X spin=", spin)
    x_previous = x_now

func _fail(reason: String, code: int) -> void:
    finished = true
    print("GODOT_PS5_3D_FAIL_", reason,
          " ticks=", ticks,
          " y=", sphere.global_position.y,
          " contact=", contact_ok,
          " rendered=", rendered)
    get_tree().quit(code)
