"""Export the authored Idle pose with duration for Roblox, without saving the source."""
import bpy
import sys
from pathlib import Path

arm = bpy.data.objects["Roblox_Viewmodel"]
if bpy.context.object and bpy.context.object.mode != "OBJECT":
    bpy.ops.object.mode_set(mode="OBJECT")
action = bpy.data.actions["Idle"]
arm.animation_data.action = action
scene = bpy.context.scene
scene.frame_set(round(action.frame_range[0]))
pose = {bone.name: bone.matrix.copy() for bone in arm.pose.bones}
basis = {bone.name: bone.matrix_basis.copy() for bone in arm.pose.bones}
arm.animation_data.action = None
for frame in (1, 13):
    scene.frame_set(frame)
    for bone in arm.pose.bones:
        bone.matrix_basis = basis[bone.name]
        rotation = "rotation_quaternion" if bone.rotation_mode == "QUATERNION" else "rotation_euler"
        for path in ("location", rotation, "scale"):
            bone.keyframe_insert(data_path=path, frame=frame, group=bone.name)
    bpy.context.view_layer.update()
    error = max(abs(bone.matrix[i][j] - pose[bone.name][i][j]) for bone in arm.pose.bones for i in range(4) for j in range(4))
    print("Idle pose matrix error at frame", frame, error)
    assert error < 1e-4
copy = arm.animation_data.action
copy.name = "Idle Pose Export"
copy.use_frame_range = True
copy.frame_start, copy.frame_end = 1, 13
out = sys.argv[sys.argv.index("--") + 1]
sys.argv = sys.argv[:sys.argv.index("--") + 1] + ["--out", out, "--actions", copy.name]
exec(compile((Path(__file__).parent / "export_viewmodel_anims.py").read_text(), "export_viewmodel_anims.py", "exec"))
