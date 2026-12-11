"""Export Shooting ADS with root motion baked into its child bones, without saving the blend."""
import bpy
import sys
from pathlib import Path

arm = bpy.data.objects["Roblox_Viewmodel"]
if bpy.context.object and bpy.context.object.mode != "OBJECT":
    bpy.ops.object.mode_set(mode="OBJECT")
action = bpy.data.actions["Shooting ADS"]
arm.animation_data.action = action
scene = bpy.context.scene
frames = range(round(action.frame_range[0]), round(action.frame_range[1]) + 1)
children = [p.name for p in arm.pose.bones if p.parent and p.parent.name == "HumanoidRootPart"]
samples = {}
for frame in frames:
    scene.frame_set(frame)
    samples[frame] = {p.name: p.matrix.copy() for p in arm.pose.bones}

# Work on an action copy; each sampled pose is reconstructed with an unmoving root.
copy = action.copy()
copy.name = "Shooting ADS Export"
arm.animation_data.action = copy
for frame in frames:
    scene.frame_set(frame)
    root = arm.pose.bones["HumanoidRootPart"]
    root.matrix_basis.identity()
    for path in ("location", "rotation_quaternion" if root.rotation_mode == "QUATERNION" else "rotation_euler", "scale"):
        root.keyframe_insert(data_path=path, frame=frame, group=root.name)
    bpy.context.view_layer.update()
    for name in children:
        bone = arm.pose.bones[name]
        bone.matrix = samples[frame][name]
        for path in ("location", "rotation_quaternion" if bone.rotation_mode == "QUATERNION" else "rotation_euler", "scale"):
            bone.keyframe_insert(data_path=path, frame=frame, group=name)
    bpy.context.view_layer.update()

worst = 0.0
for frame in frames:
    scene.frame_set(frame)
    for bone in arm.pose.bones:
        if bone.name == "HumanoidRootPart":
            continue
        expected = samples[frame][bone.name]
        worst = max(worst, max(abs(bone.matrix[i][j] - expected[i][j]) for i in range(4) for j in range(4)))
print("Maximum sampled bone matrix error:", worst)
assert worst < 1e-4

# Reuse the neutral-name exporter with the temporary action selected.
sys.argv = sys.argv[:sys.argv.index("--") + 1] + ["--out", sys.argv[sys.argv.index("--") + 1], "--actions", copy.name]
exec(compile((Path(__file__).parent / "export_viewmodel_anims.py").read_text(), "export_viewmodel_anims.py", "exec"))
