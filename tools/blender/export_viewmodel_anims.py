"""Export the viewmodel with stable, neutral joint names for Roblox.

Run with Blender in background mode and pass --out after Blender's -- separator.
The source file is never saved. Only the GLB joint labels are rewritten.
"""

import argparse
import json
import struct
import sys
from pathlib import Path

import bpy

ARMATURE = "Roblox_Viewmodel"
JOINT_NAMES = {
    "LeftHand": "VmJ01",
    "LeftLowerArm": "VmJ02",
    "LeftUpperArm": "VmJ03",
    "Slide": "VmJ04",
    "Gun": "VmJ05",
    "RightHand": "VmJ06",
    "RightLowerArm": "VmJ07",
    "RightUpperArm": "VmJ08",
    "HumanoidRootPart": "VmJ09",
}


def rename_glb_joints(path):
    data = path.read_bytes()
    magic, version, length, json_size, chunk_type = struct.unpack_from("<4sIII4s", data)
    assert (magic, version, length, chunk_type) == (b"glTF", 2, len(data), b"JSON")
    document = json.loads(data[20 : 20 + json_size])
    joints = {i for skin in document["skins"] for i in skin["joints"]}
    assert {document["nodes"][i]["name"] for i in joints} == JOINT_NAMES.keys()
    for i in joints:
        node = document["nodes"][i]
        node["name"] = JOINT_NAMES[node["name"]]

    encoded = json.dumps(document, separators=(",", ":")).encode()
    encoded += b" " * (-len(encoded) % 4)
    binary = data[20 + json_size :]
    header = struct.pack("<4sIII4s", magic, version, 20 + len(encoded) + len(binary), len(encoded), chunk_type)
    path.write_bytes(header + encoded + binary)


def select_rig(arm):
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    for child in arm.children:
        if child.type == "MESH":
            child.select_set(True)
    bpy.context.view_layer.objects.active = arm


def export(path, animate):
    bpy.ops.export_scene.gltf(
        filepath=str(path),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=False,
        export_animations=animate,
        export_animation_mode="ACTIVE_ACTIONS",
        export_force_sampling=True,
        export_optimize_animation_size=False,
        export_frame_range=True,
        export_def_bones=False,
        export_cameras=False,
        export_lights=False,
    )
    rename_glb_joints(path)
    print("exported", path)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", required=True, type=Path)
    parser.add_argument("--actions", nargs="*")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
    args.out.mkdir(parents=True, exist_ok=True)

    scene = bpy.context.scene
    arm = bpy.data.objects[ARMATURE]
    arm.animation_data_create()
    select_rig(arm)
    arm.animation_data.action = None
    for bone in arm.pose.bones:
        bone.matrix_basis.identity()
    bpy.context.view_layer.update()
    export(args.out / "Viewmodel_Rig.glb", animate=False)

    actions = sorted(bpy.data.actions, key=lambda action: action.name)
    for action in actions:
        if args.actions and action.name not in args.actions:
            continue
        arm.animation_data.action = action
        scene.frame_start, scene.frame_end = (round(frame) for frame in action.frame_range)
        scene.frame_set(scene.frame_start)
        export(args.out / f"{action.name}.glb", animate=True)


main()
