# Viewmodel animations

## Why the GLB joint names matter

Roblox imported different Idle poses from two GLB files whose only differences were the nine joint names. Both imports had identical bone rest transforms. The original labels included `LeftUpperArm` and `HumanoidRootPart`. The neutral labels `VmJ01` through `VmJ09` produced the Idle playback confirmed visually in Studio. An earlier test renamed only the root and kept the recognizable limb names. The exact importer heuristic is unknown. [Roblox DevForum report](https://devforum.roblox.com/t/gltfglb-import-settings-bone-rotation-issues/4692042)

Use the neutral-name pipeline with the original joint offsets. The older centered-rest-pose and mesh-rotation export workaround predates the name test.

## Export from Blender

The authoring file is `Raygun_Arena_Viewmodel1.blend` in the team's Roblox asset folder. Run Blender 5.3 in background mode from the repository root:

```text
blender -b <source.blend> --factory-startup --python-exit-code 1 --python tools/blender/export_viewmodel_anims.py -- --out <output-folder>
```

The [exporter](../tools/blender/export_viewmodel_anims.py) writes `Viewmodel_Rig.glb` and one GLB per action. It rewrites only the GLB joint names after export and keeps geometry, weights, inverse bind matrices, and animation samples byte-for-byte. It leaves the source `.blend` unsaved. Use the same mapping across the rig and every clip. Publish replacement animation assets under Oddstrich (group `11564133`) and update the IDs in the controller.

Keep `Arms` as a single skinned mesh and retain `BoneAnchors`. Roblox drops unweighted joints on the rig import. `BoneAnchors` carries weights for the root and gun. `Slide` currently has no weights and is absent from the runtime rig.

## Update animations through Roblox Studio MCP

The agent can do the entire export, asset upload, and Studio playtest through Blender's CLI, the repo, and Roblox Studio MCP. This path was used for the seven clips currently in the controller. It requires a connected Raygun Arena Studio session, the source `.blend`, and the existing MCP grants `asset:read`, `asset:write`, and an approved output folder. On the original workstation that folder was `C:/Users/basil/Assets/Roblox/Raygun Arena`.

1. Call `list_roblox_studios` and select the Raygun Arena session. Load the Roblox `rbx-import-asset`, `rbx-open-cloud-usage`, and `rbx-permissions` skills. Probe the scopes with `open_cloud_invoke` using `GET /cloud/v2/universes/<universeId>`. Check that the universe belongs to Oddstrich before uploading.
2. Run the headless export into a new subfolder of the approved output directory. Pass `--actions ADS Walking`, for example, when updating only those clips. Omit `--actions` for a full export. Keep the existing runtime rig when only the animation changes.
3. For each changed clip, call `open_cloud_invoke` with `POST /assets/v1/assets`, scopes `asset:read` and `asset:write`, and the corresponding GLB in the multipart `fileContent` field. The JSON body has a `request` object with `assetType: "Animation"`, a descriptive `displayName`, and `creationContext: { "creator": { "groupId": "11564133" } }`. A rig change uses the same request with `assetType: "Model"` and `Viewmodel_Rig.glb`.
4. Poll `GET /assets/v1/operations/<operationId>` until each upload finishes. Record the approved `response.assetId`. If an operation is still pending moderation, poll the existing asset. A second upload creates another asset.
5. Update `CLIP_IDS` in `ViewmodelController.luau` with the new animation IDs and let Rojo sync the controller into Studio. Gameplay loads the assets from the IDs, so animation clips need no Explorer instances. For an optional editor copy, `insert_asset` with `assetType: "Animation"` can insert the published `KeyframeSequence` under a test rig. When the rig changes, use `insert_asset` with `assetType: "Model"` to stage it, then use `execute_luau` in Edit mode to verify the bone names, mesh parts, and gun bone before installing the runtime model in `ReplicatedStorage`.
6. Use `execute_luau` on a test copy of the rig to load each new clip and check that its track length is nonzero. Compare evaluated transforms to Blender at the exported frames. Use `start_stop_play` and `screen_capture` to verify the controller and weapon attachment in first person. The Studio session can be left ready for the user to play. Asset upload creates group assets, while making the changes live also requires publishing the place.

If MCP reports a missing scope or an unapproved path, report the specific grant Studio asks for. With the existing grants in place, the normal update requires no Animation Editor imports, manual uploads, or asset ID entry by the user.

## Studio and gameplay

- `ReplicatedStorage.Viewmodel_SkinnedRuntime` comes from the verified B rig, model asset `132051675527963`. This is a place dependency outside the Rojo source tree. When setting up another place, insert that model under ReplicatedStorage with the exact runtime name. The controller hides `BoneAnchors` and `RootPart` on the runtime clone.
- `ReplicatedStorage.RayGun_Weapon` is the separate weapon model. The [controller](../src/client/Controllers/ViewmodelController.luau) follows the first-person camera with `RootPart` and positions the weapon from `VmJ05.TransformedWorldCFrame`.
- The controller owns the IDs and gameplay selection for Idle, Walking, Sliding, Jumping, Falling, ADS, and Shooting. In Studio Play, use WASD, Space, C, right mouse, and left mouse to exercise them. The controller currently loads clips directly through `Animator`. Animation Graph integration remains open.
- All seven assets loaded successfully on the renamed rig. Idle was confirmed visually in Animation Editor, and the arms and weapon were seen together in a first-person Studio playtest. Full frame-by-frame comparison of the other six imported clips against Blender remains open.

When debugging another import regression, compare GLBs that differ only in joint names and import them with identical settings. Compare evaluated skin transforms or vertices across frames and inspect playback from the actual first-person camera. Bone positions alone can miss rotation errors that scatter the skinned arms.
