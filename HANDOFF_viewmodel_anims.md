# Handoff: Raygun Arena viewmodel — Blender → Roblox animation pipeline

## What the user wants
First-person viewmodel arms (animated in Blender) that import into Roblox Studio and play
correctly, and a pipeline where future animations are "just exported" from the .blend.
Then: wire the viewmodel into the game (`ViewmodelController`) with Animation Graphs.

## Hard rules from the user
- **Never change how the animations look.** They were hand-authored; motion must stay identical.
  Verify numerically after any rig change (vertex / skin-matrix comparison across every frame).
- **The rig bends to the Roblox importer**, not the other way round. No Studio-side
  KeyframeSequence generation / hand-built tracks — assets come from Blender GLB exports.
- GLB only (FBX was abandoned). Names don't matter; it's an animated mesh, not an R15 humanoid.
- Assets are uploaded to group **Oddstrich (11564133)**. Commit only when the user asks.
- User is very frustrated with slow progress: act, verify, report briefly. Look at the result
  visually (screen_capture) — numbers alone already missed one broken state.

## Files
| What | Where |
|---|---|
| Live .blend (Blender 5.3) | `C:\Users\basil\Assets\Roblox\Raygun_Arena_Viewmodel1.blend` |
| Backups | same folder, `..._backup_before_rotate/_bone_axes/_bone_flip/_join/_roll.blend` (`_before_rotate` = original) |
| Export script (uncommitted) | `tools/blender/export_viewmodel_anims.py` (this repo) |
| Exported GLBs | `C:\Users\basil\Assets\Roblox\Raygun Arena\` (MCP-approved upload folder). `test_flip\` there = junk tests, deletable |
| Game controller (uncommitted edits, still targets OLD rig) | `src/client/Controllers/ViewmodelController.luau` |

Export command (headless, never saves the .blend):
```
"/c/Program Files/Blender Foundation/Blender 5.3/blender.exe" -b "C:/Users/basil/Assets/Roblox/Raygun_Arena_Viewmodel1.blend" --factory-startup --python tools/blender/export_viewmodel_anims.py -- --out "C:/Users/basil/Assets/Roblox/Raygun Arena"
```
Writes `Viewmodel_Rig.glb` + one GLB per action, and prints `verify <action>: worst skin-matrix error` (asserts < 1e-4).

## The .blend now
- Armature `Roblox_Viewmodel` (object at identity). Bones: HumanoidRootPart → Left/Right UpperArm → LowerArm → Hand; RightHand → Gun → Slide.
  All bones rolled 180° (glTF rest rotations now identity); pose rotation_mode XZY. Actions are Blender 5 *layered* actions
  (fcurves live in `action.layers[].strips[].channelbags[].fcurves`).
- `Arms`: ONE skinned mesh (6 box pieces, each 100% weighted to its bone, Armature modifier). Material `Arm_Skin`.
- `BoneAnchors`: hidden skinned mesh (2 cubes weighted to HumanoidRootPart and Gun). **Required** — Roblox drops bones with no
  weights (Slide has none → absent in Roblox; fine unless needed).
- `RayGun_Root` (empty) has COPY_TRANSFORMS → Gun bone; RayGun_* meshes + `Weapon_GunAnchor` are its children (matrix_parent_inverse compensated). Weapon is NOT part of the export.
- Actions: ADS, Falling, Idle, Jumping, Shooting, Sliding, Walking. Gun faces Blender +Y; Blender→Roblox axis map is (x, y, z) → (x, z, −y).

## What the Roblox glTF importer actually does (empirically established — don't re-derive)
1. Separate rigid meshes import as MeshParts + Motor6Ds and their animation gets a bogus per-joint 180° → unusable. **Use one skinned mesh** → imports as `RootPart` (Part) + Bone tree; `Arms`/`BoneAnchors` MeshParts are Motor6D'd to RootPart.
2. It turns the scene 180° about Y (glTF front +Z vs Roblox −Z). It applies that turn to the **mesh and rest pose but not to the animation keys**.
   With normal rest positions each skinned piece swings 180° around its own joint (arms look scattered). Bone positions still look right,
   so checking only bone/Gun positions is NOT sufficient.
3. Fix used by the export script, on a temporary copy only: (a) sample each bone's skin matrix `S = pose @ rest⁻¹` for every frame,
   (b) move every bone's rest head to the origin (disconnected, orientation kept), (c) re-bake each action per frame with
   `basis = rest⁻¹ · S_parent⁻¹ · S · rest` (quaternions), (d) pre-turn the **meshes only** 180° about Z (the importer undoes it).
   Bones/keys get no turn. Verified: Roblox skin transforms match Blender for all 7 clips (start + end frames, ≤ 3e-4) and it looks right.
4. Consequence: in Roblox every Bone's rest CFrame is at the RootPart origin. `Bone.TransformedWorldCFrame` = RootPart.CFrame * S (the skin
   transform), not the joint position. To place something at the gun: `root.CFrame * gunBone.Transform-chain…` — simplest is
   `gunBone.TransformedWorldCFrame * GUN_REST`, where `GUN_REST` = the Gun bone's ORIGINAL rest in Roblox space
   (Blender rest head (0.60, 1.32, −0.56) → Roblox (0.60, −0.56, −1.32), rotation from the bone matrix via the axis map) — compute it in
   Blender (`arm.data.bones["Gun"].matrix_local` converted with C = [[1,0,0],[0,0,1],[0,−1,0]]) and verify visually.
5. Open Cloud Animation upload of a GLB produces the same KeyframeSequence as the Animation Editor import, so testing needs no user.
   (The user's own Animation Editor import used Rig Type Custom, Rest Pose Source "Imported Rig" — not re-tested with the new GLBs.)

## Current Roblox assets (group 11564133)
- Rig model **131403690367553** (in Studio at `ServerStorage.Viewmodel_Rig`; a posed copy is `workspace.VM_SHOT` at (0,300,0)).
- Animations: Idle **83999902632573**, Walking **97132601577611**, Sliding **99885296436916**, Jumping **101625012298411**,
  Falling **112549326611782**, ADS **132198584295313**, Shooting **92818434171998**.
- Everything else uploaded today (dozens of earlier rig/anim/test IDs) is obsolete; tell the user they can archive them.
- Expected skin transforms per clip (for verification): Blender-side snippet = for each pose bone
  `S = C @ pb.matrix @ pb.bone.matrix_local.inverted() @ C⁻¹`; Roblox-side = `root.CFrame:ToObjectSpace(bone.TransformedWorldCFrame) * restCF⁻¹`
  where restCF is measured with no animation playing. Compare position + LookVector.

## Verify pattern in Studio (execute_luau, Edit datamodel)
Clone rig → PivotTo somewhere → anchor parts → `Animator:LoadAnimation` → wait `Length > 0` → `Play(0)` → `animator:StepAnimations(0.0001)`.
For end frames set `Looped=false` and `TimePosition = Length − 0.0005` (Length exactly wraps to frame 0). Then **screen_capture** from the
RootPart looking −Z, and compare with Blender `look` (mode angles / camera).

## Remaining work
1. Confirm visually with the user that the arms look right in-game (send them a capture of `workspace.VM_SHOT`).
2. Arms import grey (no material colour carried over) — set `Arms.Color` (match `Arm_Skin` base colour) in Studio or code; hide `BoneAnchors` (Transparency 1).
3. Replace the old viewmodel (`ReplicatedStorage.Viewmodel`, part-based with `GunAnchor`) with the new rig; clean up test models
   in workspace/ServerStorage (`Viewmodel_New*`, `Viewmodel_Skinned*`, `ViewmodelRig_v*_Backup`, etc. — ask before deleting user backups).
   Note: user imported their own copy at `workspace.Viewmodel_Rig` (has AnimSaves) — leave it alone.
4. Update `ViewmodelController.luau`: follow camera with RootPart, weapon attached via `GunBone.TransformedWorldCFrame * GUN_REST * weaponOffset`
   (see point 4 above), new animation IDs, and drive clips with Animation Graphs / `AnimationTrack:SetParameter`
   (call `get_best_practices` + load relevant Roblox skills first).
5. Commit only when asked.

## Gotchas
- Live Blender (blender MCP) has the .blend open; saving throws a harmless ImagePaste add-on TypeError — the save still happens.
- Blender `look` + Roblox `screen_capture` work; Roblox viewport sometimes renders blank if a script tab is focused.
- Open Cloud upload: POST `/assets/v1/assets` (assetType Model/Animation, `creationContext.creator.groupId = 11564133`, file field
  `fileContent`), poll `/assets/v1/operations/{id}` (~10–25 s), then `insert_asset`.
