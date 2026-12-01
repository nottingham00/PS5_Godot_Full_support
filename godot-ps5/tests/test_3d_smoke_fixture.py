#!/usr/bin/env python3
"""M28 regression: 3D sample uses real Godot APIs and bundles a valid PCK."""
import struct
import sys
import tempfile
import zipfile
from pathlib import Path

root = Path(__file__).resolve().parents[1]
sample = root / 'samples/3d-smoke'
for name in ('project.godot', 'main.tscn', 'main.gd', 'make_pack.gd',
             'make_ps5_test_bundle.py', 'README.md'):
    assert (sample / name).is_file(), name

project = (sample / 'project.godot').read_text()
assert 'config_version=5' in project
assert 'renderer/rendering_method="gl_compatibility"' in project
assert '3d/default_gravity=9.8' in project
assert 'run/main_scene="res://main.tscn"' in project

script = (sample / 'main.gd').read_text()
for api in ('Camera3D', 'DirectionalLight3D', 'MeshInstance3D', 'BoxMesh',
            'SphereMesh', 'RigidBody3D', 'StaticBody3D', 'CollisionShape3D',
            'body_entered', 'linear_velocity', 'OmniLight3D', 'Label3D',
            'SpotLight3D', 'GradientTexture2D', 'StandardMaterial3D',
            'WorldEnvironment', 'Environment', 'Sky', 'ProceduralSkyMaterial',
            'CSGBox3D', 'CSGSphere3D', 'CSGCylinder3D', 'CSGTorus3D',
            'CSGShape3D', 'AnimationPlayer', 'Animation', 'AnimationLibrary',
            'CylinderMesh', 'CapsuleMesh', 'TorusMesh', 'PrismMesh',
            'PlaneMesh', 'QuadMesh', 'TextMesh', 'SurfaceTool',
            'MultiMesh', 'MultiMeshInstance3D', 'Path3D', 'Curve3D',
            'PathFollow3D', 'SpringArm3D', 'Area3D', 'CharacterBody3D',
            'Skeleton3D', 'BoneAttachment3D', 'GPUParticles3D',
            'ParticleProcessMaterial', 'Decal', 'OccluderInstance3D',
            'BoxOccluder3D', 'VisibleOnScreenNotifier3D', 'SubViewport',
            'ORMMaterial3D', 'Shader', 'ShaderMaterial', 'PinJoint3D',
            'SoftBody3D', 'ReflectionProbe', 'AudioStreamPlayer3D',
            'AudioStreamWAV', 'FogVolume', 'FogMaterial', 'NavigationRegion3D',
            'NavigationMesh', 'VehicleBody3D', 'VehicleWheel3D', 'RibbonTrailMesh',
            'TubeTrailMesh', 'PointMesh', 'PhysicalBone3D', 'SkeletonIK3D',
            'GridMap', 'MeshLibrary', 'ArrayMesh', 'add_blend_shape',
             'add_surface_from_arrays', 'set_blend_shape_value'):
    assert api in script, api
for marker in ('GODOT_PS5_3D_BOOT', 'GODOT_PS5_3D_SCENE_READY',
               'GODOT_PS5_3D_BODIES_READY', 'GODOT_PS5_3D_CONTACT_OK',
               'GODOT_PS5_3D_TEST_PASS', 'GODOT_PS5_3D_FAIL_',
               'GODOT_PS5_3D_DUALSENSE_X', 'GODOT_PS5_3D_LIGHT_READY',
               'GODOT_PS5_3D_LABEL_READY', 'GODOT_PS5_3D_SPOT_LIGHT_READY',
               'GODOT_PS5_3D_TEXTURE_READY', 'GODOT_PS5_3D_ENV_READY',
               'GODOT_PS5_3D_CSG_READY', 'GODOT_PS5_3D_ANIM_READY',
               'GODOT_PS5_3D_FOG_GLOW_READY', 'GODOT_PS5_3D_PRIMITIVES_READY',
               'GODOT_PS5_3D_TEXTMESH_READY', 'GODOT_PS5_3D_CSGVARIANTS_READY',
               'GODOT_PS5_3D_ARRAYMESH_READY', 'GODOT_PS5_3D_MULTIMESH_READY',
               'GODOT_PS5_3D_PATH_READY', 'GODOT_PS5_3D_SPRINGARM_READY',
               'GODOT_PS5_3D_AREA_READY', 'GODOT_PS5_3D_CHARBODY_READY',
               'GODOT_PS5_3D_SKELETON_READY', 'GODOT_PS5_3D_PARTICLES_READY',
               'GODOT_PS5_3D_DECAL_READY', 'GODOT_PS5_3D_OCCLUDER_READY',
               'GODOT_PS5_3D_SUBVIEWPORT_READY', 'GODOT_PS5_3D_ORM_READY',
               'GODOT_PS5_3D_SHADER_READY', 'GODOT_PS5_3D_JOINT_READY',
               'GODOT_PS5_3D_SOFTBODY_READY', 'GODOT_PS5_3D_REFLECTIONPROBE_READY',
               'GODOT_PS5_3D_NOTIFIER_READY', 'GODOT_PS5_3D_AUDIO3D_READY',
               'GODOT_PS5_3D_FOGVOLUME_READY', 'GODOT_PS5_3D_NAVIGATION_READY',
               'GODOT_PS5_3D_VEHICLE_READY', 'GODOT_PS5_3D_TRAILS_READY',
               'GODOT_PS5_3D_POINTMESH_READY', 'GODOT_PS5_3D_BLENDSHAPE_READY',
               'GODOT_PS5_3D_PHYSICALBONE_READY', 'GODOT_PS5_3D_IK_READY',
               'GODOT_PS5_3D_GRIDMAP_READY', 'GODOT_PS5_3D_CAMERA_READY'):
    assert marker in script, marker
assert 'position.y' in script  # physics-driven position, not a scripted fall

packer = (sample / 'make_pack.gd').read_text()
assert '3d-smoke.pck' in packer
assert 'GODOT_PS5_3D_PCK_WRITTEN' in packer

sys.path.insert(0, str(sample))
from make_ps5_test_bundle import bundle  # noqa: E402

with tempfile.TemporaryDirectory() as tmp:
    work = Path(tmp)
    pack = work / '3d-smoke.pck'
    # Minimal valid Godot 4.7 PCK header; bundling must not need the editor.
    pack.write_bytes(b'GDPC' + struct.pack('<III', 2, 4, 7) + b'\0' * 48)
    result, digest = bundle(pack, work / 'release')
    assert result.name == 'GodotPS5-3D-SMOKE-TEST.zip'
    assert len(digest) == 64
    with zipfile.ZipFile(result) as z:
        assert z.testzip() is None
        assert z.read('GodotPS5/games/3d-smoke.pck') == pack.read_bytes()
        assert z.read('GodotPS5/launch.txt') == b'3d-smoke.pck\n'
        assert 'GodotPS5/3d-smoke.sha256' in z.namelist()
        assert b'3D TESTBUILD' in z.read('GodotPS5/M28-3D-README.txt')

print('PASS: M28 3D fixture is a genuine Godot scene and packages cleanly')
