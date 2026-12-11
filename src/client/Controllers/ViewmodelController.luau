local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local GameplayAudioController = require(script.Parent.GameplayAudioController)
local GameplayHudController = require(script.Parent.GameplayHudController)

local ViewmodelController = {}

-- The rig's animations were authored for this vertical field of view.
local CAMERA_FOV = 94
local CLIP_IDS = {
	Idle = "rbxassetid://121802589991332",
	ADS = "rbxassetid://120685544689869",
	Shooting = "rbxassetid://127851433691085",
	ShootingADS = "rbxassetid://114019369232785",
	ShootingWalking = "rbxassetid://128276596507881",
	Sliding = "rbxassetid://87813053859121",
	Walking = "rbxassetid://114900138568753",
}
local GUN_BONE = "VmJ05"
-- The GLB importer puts the viewmodel's front on +Z. The camera looks down -Z.
local CAMERA_TO_RIG = CFrame.Angles(0, math.pi, 0)
local TRANSITION_TIME = 0.08
local FIRE_INTERVAL = 50 / 60
local SHOT_RANGE = 500
local PULSE_DURATION = 0.045
-- Front of RayGun_Body, relative to the weapon's GunAnchor.
local MUZZLE_OFFSET = Vector3.new(0, 0.11, -1.66)
local PULSE_COLOR = Color3.fromRGB(92, 226, 255)
local FLASH_COLOR = Color3.fromRGB(255, 224, 149)
-- Helper parts that exist only to carry joints.
local HIDDEN_PARTS = { RootPart = true, BoneAnchors = true, GunAnchor = true }

local function addEffectPart(parent, name, size, pose, color)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = pose
	part.Color = color
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

local function prepareParts(model)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.CastShadow = false
			part.Massless = true
			if HIDDEN_PARTS[part.Name] then
				part.Transparency = 1
			end
		end
	end
end

local function buildViewmodel()
	local model = ReplicatedStorage:WaitForChild("Viewmodel_SkinnedRuntime"):Clone()
	model.Name = "FirstPersonViewmodel"
	local weapon = ReplicatedStorage:WaitForChild("RayGun_Weapon"):Clone()
	prepareParts(model)
	prepareParts(weapon)

	local root = model:WaitForChild("RootPart")
	root.Anchored = true
	local gunBone = root:FindFirstChild(GUN_BONE, true)
	local weaponAnchor = weapon:FindFirstChild("GunAnchor", true)
	local anchorToPivot = weaponAnchor.CFrame:ToObjectSpace(weapon:GetPivot())

	-- The weapon is a separate, rigid model. Position it using the animated bone
	-- after the Animator has evaluated the pose for this frame.
	for _, part in weapon:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
		end
	end
	weapon.Parent = model

	local controller = model:FindFirstChildOfClass("AnimationController") or Instance.new("AnimationController")
	controller.Parent = model
	local animator = controller:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = controller
	return model, root, weapon, weaponAnchor, anchorToPivot, gunBone, animator
end

local function loadTracks(animator)
	local tracks = {}
	for name, id in CLIP_IDS do
		local animation = Instance.new("Animation")
		animation.Name = name
		animation.AnimationId = id
		animation.Parent = animator
		local track = animator:LoadAnimation(animation)
		local isShot = string.sub(name, 1, #"Shooting") == "Shooting"
		track.Priority = if isShot then Enum.AnimationPriority.Action2 else Enum.AnimationPriority.Action
		-- Loop held poses so an animation step cannot stop them before we pause.
		track.Looped = not isShot
		tracks[name] = track
	end
	return tracks
end

local function fireRaygun(camera, character, muzzleAnchor)
	GameplayAudioController.PlayRaygun()
	local cameraPose = camera.CFrame
	local raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	raycastParams.FilterDescendantsInstances = { character, camera }

	local aimDirection = cameraPose.LookVector * SHOT_RANGE
	local aimHit = workspace:Raycast(cameraPose.Position, aimDirection, raycastParams)
	local aimPoint = if aimHit then aimHit.Position else cameraPose.Position + aimDirection

	local anchorPose = muzzleAnchor.CFrame
	local muzzlePosition = anchorPose * MUZZLE_OFFSET
	-- Check the muzzle path too so nearby cover can stop the visible pulse.
	local muzzleHit = workspace:Raycast(muzzlePosition, aimPoint - muzzlePosition, raycastParams)
	local endPoint = if muzzleHit then muzzleHit.Position else aimPoint
	local distance = (endPoint - muzzlePosition).Magnitude

	local flashPose = CFrame.lookAlong(muzzlePosition, anchorPose.LookVector)
	local flash = addEffectPart(camera, "RaygunMuzzleFlash", Vector3.new(0.27, 0.27, 0.48), flashPose, FLASH_COLOR)
	flash.Shape = Enum.PartType.Ball
	local light = Instance.new("PointLight")
	light.Color = FLASH_COLOR
	light.Brightness = 3
	light.Range = 7
	light.Parent = flash
	Debris:AddItem(flash, PULSE_DURATION)

	if distance >= 0.05 then
		local tracerPose = CFrame.lookAt(muzzlePosition:Lerp(endPoint, 0.5), endPoint)
		local tracer = addEffectPart(camera, "RaygunPulse", Vector3.new(0.055, 0.055, distance), tracerPose, PULSE_COLOR)
		Debris:AddItem(tracer, PULSE_DURATION)
	end
end

function ViewmodelController.Start()
	local player = Players.LocalPlayer
	player.CameraMode = Enum.CameraMode.LockFirstPerson

	local inputContext = Instance.new("InputContext")
	inputContext.Name = "ViewmodelInput"
	local aimAction = Instance.new("InputAction")
	aimAction.Name = "Aim"
	aimAction.Parent = inputContext
	local mouseBinding = Instance.new("InputBinding")
	mouseBinding.KeyCode = Enum.KeyCode.MouseRightButton
	mouseBinding.Parent = aimAction
	local fireAction = Instance.new("InputAction")
	fireAction.Name = "Fire"
	fireAction.Parent = inputContext
	local fireBinding = Instance.new("InputBinding")
	fireBinding.KeyCode = Enum.KeyCode.MouseLeftButton
	fireBinding.Parent = fireAction

	local activeCharacter
	local activeCamera
	local previousFieldOfView
	local viewmodel
	local viewmodelRoot
	local weapon
	local muzzleAnchor
	local anchorToPivot
	local gunBone
	local tracks
	local activeTrack
	local shotTrack
	local airborneOffset = 0
	local aimHeld = false
	local walking = false
	local nextShotAt = 0
	local shotAt = -math.huge
	local stridePhase = 0

	local function destroyViewmodel()
		if viewmodel then
			viewmodel:Destroy()
			viewmodel = nil
			viewmodelRoot = nil
			weapon = nil
			muzzleAnchor = nil
			anchorToPivot = nil
			gunBone = nil
			tracks = nil
			activeTrack = nil
			shotTrack = nil
			walking = false
			airborneOffset = 0
		end
	end

	aimAction.Pressed:Connect(function()
		if viewmodel and not GuiService.MenuIsOpen and not UserInputService:GetFocusedTextBox() then
			aimHeld = true
		end
	end)
	aimAction.Released:Connect(function()
		aimHeld = false
	end)
	fireAction.Pressed:Connect(function()
		if not viewmodel or GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() then
			return
		end

		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if character ~= activeCharacter or workspace.CurrentCamera ~= activeCamera then
			return
		end
		if not humanoid or humanoid.Health <= 0 then
			return
		end

		local now = os.clock()
		if now >= nextShotAt then
			nextShotAt = now + FIRE_INTERVAL
			shotAt = now
			if shotTrack then
				shotTrack:Stop(0)
			end
			local aiming = aimHeld and character:GetAttribute("IsSliding") ~= true
			shotTrack = if aiming then tracks.ShootingADS elseif walking then tracks.ShootingWalking else tracks.Shooting
			shotTrack:Play(0)
			shotTrack.TimePosition = 0
			GameplayHudController.SetAiming(aiming)
			GameplayHudController.SetCharge(0)
			fireRaygun(activeCamera, character, muzzleAnchor)
		end
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		aimHeld = false
	end)
	inputContext.Parent = ReplicatedStorage

	RunService:BindToRenderStep("FirstPersonViewmodel", Enum.RenderPriority.Camera.Value + 1, function(deltaTime)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if character ~= activeCharacter or not humanoid or humanoid.Health <= 0 then
			activeCharacter = character
			aimHeld = false
			GameplayHudController.SetAiming(false)
			nextShotAt = 0
			shotAt = -math.huge
			GameplayHudController.SetCharge(1)
			stridePhase = 0
			destroyViewmodel()
		end

		local camera = workspace.CurrentCamera
		if camera ~= activeCamera then
			if activeCamera then
				activeCamera.FieldOfView = previousFieldOfView
			end
			activeCamera = camera
			if camera then
				previousFieldOfView = camera.FieldOfView
				camera.FieldOfView = CAMERA_FOV
			end
			destroyViewmodel()
		end

		if not camera or not humanoid or humanoid.Health <= 0 then
			return
		end

		GameplayHudController.SetCharge(math.min((os.clock() - shotAt) / FIRE_INTERVAL, 1))
		if not viewmodel then
			local animator
			viewmodel, viewmodelRoot, weapon, muzzleAnchor, anchorToPivot, gunBone, animator = buildViewmodel()
			viewmodel.Parent = camera
			tracks = loadTracks(animator)
		end
		local root = humanoid.RootPart
		local velocity = if root then root.AssemblyLinearVelocity else Vector3.zero
		local grounded = root ~= nil and humanoid.FloorMaterial ~= Enum.Material.Air
		local planarSpeed = Vector3.new(velocity.X, 0, velocity.Z):Dot(humanoid.MoveDirection)
		local sliding = character:GetAttribute("IsSliding") == true
		walking = grounded and not sliding and not humanoid.Sit and planarSpeed > 2
		local state = humanoid:GetState()
		local airborne = not grounded and (state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall)
		-- Let the arms lag behind vertical movement and settle smoothly on landing.
		local targetOffset = if airborne then math.clamp(-velocity.Y * 0.012, -0.28, 0.28) else 0
		airborneOffset += (targetOffset - airborneOffset) * (1 - math.exp(-deltaTime * 15))
		viewmodelRoot.CFrame = camera.CFrame * CFrame.new(0, airborneOffset, 0)
			* CFrame.Angles(airborneOffset * 0.12, 0, 0) * CAMERA_TO_RIG
		weapon:PivotTo(gunBone.TransformedWorldCFrame * anchorToPivot)

		local clip = "Idle"
		if sliding then
			clip = "Sliding"
		elseif aimHeld and (not (shotTrack and shotTrack.IsPlaying) or shotTrack == tracks.ShootingADS) then
			clip = "ADS"
		elseif walking then
			clip = "Walking"
		end
		local track = tracks[clip]
		if track ~= activeTrack then
			GameplayHudController.SetAiming(clip == "ADS")
			if activeTrack then
				activeTrack:Stop(TRANSITION_TIME)
			end
			track:Play(if activeTrack then TRANSITION_TIME else 0, 1, 1)
			activeTrack = track
		end
		if (clip == "ADS" or clip == "Sliding") and track.Length > 0 and track.TimePosition + deltaTime >= track.Length then
			-- Hold the final pose while the gameplay state is still active.
			track.TimePosition = math.max(track.Length - 0.0001, 0)
			track:AdjustSpeed(0)
		end
		if walking then
			local nextPhase = stridePhase + deltaTime * planarSpeed * 0.42
			-- A footstep lands each time the stride passes pi/2 or 3pi/2.
			if math.floor(nextPhase / math.pi + 0.5) > math.floor(stridePhase / math.pi + 0.5) then
				GameplayAudioController.PlayFootstep(root)
			end
			stridePhase = nextPhase % (2 * math.pi)
		else
			stridePhase = 0
		end
	end)
end

return ViewmodelController
