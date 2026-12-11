local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local GameplayAudioController = require(script.Parent.GameplayAudioController)
local GameplayHudController = require(script.Parent.GameplayHudController)

local ViewmodelController = {}

local POSE_FOV = 70
local CAMERA_FOV = 94
local VIEWMODEL_DEPTH_SCALE = math.tan(math.rad(POSE_FOV / 2)) / math.tan(math.rad(CAMERA_FOV / 2))
local READY_POSE = CFrame.new(1.40, -1.04, -3.64) * CFrame.Angles(math.rad(6), math.rad(20), math.rad(-4))
local RUN_POSE = CFrame.new(0.16, -1.12, -4.15) * CFrame.Angles(math.rad(-4), math.rad(60), math.rad(3))
local SLIDE_POSE = CFrame.new(0.95, -1.24, -3.65) * CFrame.Angles(math.rad(11), math.rad(28), math.rad(-11))
local SIGHT_CENTER = Vector3.new(0, 0.49, -0.4)
local ADS_POSE = CFrame.new(0, 0, -2.24) * CFrame.new(-SIGHT_CENTER)
local AIM_DURATION = 0.2
local REFERENCE_FRAME = 1 / 60
local RECOIL_ATTACK = 3 * REFERENCE_FRAME
local RECOIL_HOLD_END = 17 * REFERENCE_FRAME
local FIRE_INTERVAL = 50 * REFERENCE_FRAME
local SHOT_RANGE = 500
local PULSE_DURATION = 0.045
local RECOIL_POSE = CFrame.new(1.42, -1.00, -2.83) * CFrame.Angles(math.rad(55), math.rad(26), math.rad(8))
local RECOIL_HOLD_POSE = CFrame.new(1.38, -1.07, -2.94) * CFrame.Angles(math.rad(52), math.rad(25), math.rad(7))
local MUZZLE_OFFSET = Vector3.new(0, 0.03, -1.35)
local PULSE_COLOR = Color3.fromRGB(92, 226, 255)
local FLASH_COLOR = Color3.fromRGB(255, 224, 149)
local RIGHT_WRIST = Vector3.new(0.16, -0.43, 0.04)
local LEFT_WRIST = Vector3.new(-0.17, -0.42, -0.23)
local READY_RIGHT_ELBOW = Vector3.new(2.22, -1.67, -1.28)
local READY_LEFT_ELBOW = Vector3.new(-0.28, -1.88, -1.28)
local RUN_RIGHT_ELBOW = Vector3.new(2.8, -1.33, -1.56)
local RUN_LEFT_ELBOW = Vector3.new(-0.7, -1.83, -1.52)
local FIRE_RIGHT_ELBOW = Vector3.new(2.16, -1.69, -1.37)
local FIRE_LEFT_ELBOW = Vector3.new(0.13, -1.77, -1.34)
local ADS_RIGHT_ELBOW = Vector3.new(1.9, -0.98, -1)
local ADS_LEFT_ELBOW = Vector3.new(-1.75, -1.2, -1)

local SLIDE_COLOR = Color3.fromRGB(188, 203, 209)
local FRAME_COLOR = Color3.fromRGB(47, 64, 70)
local SIGHT_COLOR = Color3.fromRGB(28, 35, 40)
local SLEEVE_COLOR = Color3.fromRGB(102, 117, 95)
local GLOVE_COLOR = Color3.fromRGB(57, 62, 54)

local function addPart(model, name, size, offset, color)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = offset
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = model
	return part
end

local function poseForearm(part, elbow, wrist, thickness)
	local midpoint = (elbow + wrist) / 2
	part.Size = Vector3.new(0.56, thickness, (wrist - elbow).Magnitude)
	part.CFrame = CFrame.lookAt(midpoint, wrist)
end

local function buildViewmodel()
	local model = Instance.new("Model")
	model.Name = "FirstPersonViewmodel"
	model.WorldPivot = CFrame.identity

	-- The origin sits at the rear of the slide. The front points down local -Z.
	addPart(model, "Slide", Vector3.new(0.46, 0.36, 1.45), CFrame.new(0, -0.02, -0.5), SLIDE_COLOR)
	addPart(model, "LowerFrame", Vector3.new(0.46, 0.17, 1.28), CFrame.new(0, -0.2, -0.44), FRAME_COLOR)
	local gripPose = CFrame.new(0, -0.53, 0.02) * CFrame.Angles(math.rad(-14), 0, 0)
	addPart(model, "Grip", Vector3.new(0.37, 0.62, 0.43), gripPose, FRAME_COLOR)
	addPart(model, "GripBase", Vector3.new(0.41, 0.08, 0.48), gripPose * CFrame.new(0, -0.31, 0), SIGHT_COLOR)
	addPart(model, "FrontInset", Vector3.new(0.24, 0.17, 0.025), CFrame.new(0, 0.03, -1.23), SIGHT_COLOR)
	addPart(model, "RearInset", Vector3.new(0.14, 0.19, 0.025), CFrame.new(0, -0.03, 0.23), FRAME_COLOR)
	addPart(model, "GuardFront", Vector3.new(0.12, 0.22, 0.07), CFrame.new(0, -0.36, -0.58), FRAME_COLOR)
	addPart(model, "GuardBottom", Vector3.new(0.14, 0.075, 0.47), CFrame.new(0, -0.47, -0.37), FRAME_COLOR)

	addPart(model, "OpticBase", Vector3.new(0.41, 0.15, 0.34), CFrame.new(0, 0.23, SIGHT_CENTER.Z + 0.09), SIGHT_COLOR)
	local optic = CFrame.new(SIGHT_CENTER)
	local railSize = Vector3.new(0.035, 0.19, 0.055)
	for _, side in ipairs({ -1, 1 }) do
		local name = if side < 0 then "OpticLeft" else "OpticRight"
		local railAngle = math.rad(24 * side)
		addPart(model, name .. "Upper", railSize, optic * CFrame.new(side * 0.22, 0.082, 0) * CFrame.Angles(0, 0, railAngle), SIGHT_COLOR)
		addPart(model, name .. "Lower", railSize, optic * CFrame.new(side * 0.22, -0.082, 0) * CFrame.Angles(0, 0, -railAngle), SIGHT_COLOR)
	end
	addPart(model, "OpticTop", Vector3.new(0.39, 0.036, 0.055), optic * CFrame.new(0, 0.163, 0), SIGHT_COLOR)
	addPart(model, "OpticBottom", Vector3.new(0.39, 0.045, 0.055), optic * CFrame.new(0, -0.163, 0), SIGHT_COLOR)

	addPart(model, "RightHand", Vector3.new(0.33, 0.37, 0.38), CFrame.new(RIGHT_WRIST), GLOVE_COLOR)
	addPart(model, "LeftHand", Vector3.new(0.32, 0.34, 0.43), CFrame.new(LEFT_WRIST), GLOVE_COLOR)

	local rightArm = addPart(model, "RightForearm", Vector3.one, CFrame.new(RIGHT_WRIST), SLEEVE_COLOR)
	local leftArm = addPart(model, "LeftForearm", Vector3.one, CFrame.new(LEFT_WRIST), SLEEVE_COLOR)
	return model, rightArm, leftArm
end

local function smoothStep(alpha)
	return alpha * alpha * (3 - 2 * alpha)
end

local function sampleShot(shotAge)
	if shotAge >= FIRE_INTERVAL then
		return 0, CFrame.identity
	end

	local attack = math.clamp(shotAge / RECOIL_ATTACK, 0, 1)
	local hold = math.clamp((shotAge - RECOIL_ATTACK) / (RECOIL_HOLD_END - RECOIL_ATTACK), 0, 1)
	local recovery = math.clamp((shotAge - RECOIL_HOLD_END) / (FIRE_INTERVAL - RECOIL_HOLD_END), 0, 1)
	local followThrough = math.sin(recovery * math.pi) ^ 2
	local twist = CFrame.Angles(0, math.rad(5) * followThrough, math.rad(-14) * followThrough)
	local weight = (1 - (1 - attack) ^ 2) * (1 - smoothStep(recovery))
	return weight, RECOIL_POSE:Lerp(RECOIL_HOLD_POSE, smoothStep(hold)) * twist
end

local function adjustViewmodelDepth(position)
	return Vector3.new(position.X, position.Y, position.Z * VIEWMODEL_DEPTH_SCALE)
end

local function poseViewmodel(model, rightArm, leftArm, cameraPose, aimAlpha, runAlpha, slideAlpha, movementPose, shotWeight, shotPose)
	local hipPose = READY_POSE:Lerp(RUN_POSE, runAlpha):Lerp(SLIDE_POSE, slideAlpha)
	local basePose = movementPose * hipPose:Lerp(ADS_POSE, aimAlpha)
	local localPose = basePose:Lerp(shotPose, shotWeight)
	-- Use the sight as the framing anchor while keeping the raygun rigid.
	local sightPosition = localPose * SIGHT_CENTER
	local depthOffset = adjustViewmodelDepth(sightPosition) - sightPosition
	local gunPose = cameraPose * (localPose + depthOffset)
	local armTravel = movementPose.Position * 0.45
	local rightElbow = READY_RIGHT_ELBOW:Lerp(RUN_RIGHT_ELBOW, runAlpha):Lerp(ADS_RIGHT_ELBOW, aimAlpha) + armTravel
	local leftElbow = READY_LEFT_ELBOW:Lerp(RUN_LEFT_ELBOW, runAlpha):Lerp(ADS_LEFT_ELBOW, aimAlpha) + armTravel
	rightElbow = rightElbow:Lerp(FIRE_RIGHT_ELBOW, shotWeight)
	leftElbow = leftElbow:Lerp(FIRE_LEFT_ELBOW, shotWeight)
	local sleeveThickness = math.lerp(0.62, 0.43, aimAlpha * (1 - shotWeight))
	model:PivotTo(gunPose)
	poseForearm(rightArm, cameraPose * adjustViewmodelDepth(rightElbow), gunPose * RIGHT_WRIST, sleeveThickness)
	poseForearm(leftArm, cameraPose * adjustViewmodelDepth(leftElbow), gunPose * LEFT_WRIST, sleeveThickness)
end

local function fireRaygun(camera, character, viewmodel)
	GameplayAudioController.PlayRaygun()
	local cameraPose = camera.CFrame
	local raycastParams = RaycastParams.new()
	raycastParams.FilterType = Enum.RaycastFilterType.Exclude
	raycastParams.FilterDescendantsInstances = { character, camera }

	local aimDirection = cameraPose.LookVector * SHOT_RANGE
	local aimHit = workspace:Raycast(cameraPose.Position, aimDirection, raycastParams)
	local aimPoint = if aimHit then aimHit.Position else cameraPose.Position + aimDirection

	local gunPose = viewmodel:GetPivot()
	local muzzlePosition = gunPose * MUZZLE_OFFSET
	-- Check the muzzle path too so nearby cover can stop the visible pulse.
	local muzzleHit = workspace:Raycast(muzzlePosition, aimPoint - muzzlePosition, raycastParams)
	local endPoint = if muzzleHit then muzzleHit.Position else aimPoint
	local distance = (endPoint - muzzlePosition).Magnitude

	local flashPose = CFrame.lookAlong(muzzlePosition, gunPose.LookVector)
	local flash = addPart(viewmodel, "RaygunMuzzleFlash", Vector3.new(0.27, 0.27, 0.48), flashPose, FLASH_COLOR)
	flash.Shape = Enum.PartType.Ball
	flash.Material = Enum.Material.Neon
	local light = Instance.new("PointLight")
	light.Color = FLASH_COLOR
	light.Brightness = 3
	light.Range = 7
	light.Parent = flash
	Debris:AddItem(flash, PULSE_DURATION)

	if distance >= 0.05 then
		local tracerPose = CFrame.lookAt(muzzlePosition:Lerp(endPoint, 0.5), endPoint)
		local tracer = addPart(camera, "RaygunPulse", Vector3.new(0.055, 0.055, distance), tracerPose, PULSE_COLOR)
		tracer.Material = Enum.Material.Neon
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

	local aimAlpha = 0
	local aiming = false
	local function setAiming(value)
		aiming = value
		GameplayHudController.SetAiming(value)
	end
	local activeCharacter
	local activeCamera
	local previousFieldOfView
	local viewmodel
	local rightArm
	local leftArm
	local nextShotAt = 0
	local shotAt = -math.huge
	local runAlpha = 0
	local strideAlpha = 0
	local stridePhase = 0
	local airOffset = 0
	local landingOffset = 0
	local lastAirVelocity = 0
	local previousCameraRotation
	local turnLag = Vector2.zero

	aimAction.Pressed:Connect(function()
		if viewmodel and not GuiService.MenuIsOpen and not UserInputService:GetFocusedTextBox() then
			setAiming(true)
		end
	end)
	aimAction.Released:Connect(function()
		setAiming(false)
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
			GameplayHudController.SetCharge(0)
			fireRaygun(activeCamera, character, viewmodel)
		end
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		setAiming(false)
	end)
	inputContext.Parent = ReplicatedStorage

	RunService:BindToRenderStep("FirstPersonViewmodel", Enum.RenderPriority.Camera.Value + 1, function(deltaTime)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if character ~= activeCharacter or not humanoid or humanoid.Health <= 0 then
			activeCharacter = character
			aimAlpha = 0
			setAiming(false)
			nextShotAt = 0
			shotAt = -math.huge
			GameplayHudController.SetCharge(1)
			runAlpha = 0
			strideAlpha = 0
			stridePhase = 0
			airOffset = 0
			landingOffset = 0
			lastAirVelocity = 0
			previousCameraRotation = nil
			turnLag = Vector2.zero
			if viewmodel then
				viewmodel:Destroy()
				viewmodel = nil
			end
		end

		local camera = workspace.CurrentCamera
		if camera ~= activeCamera then
			if activeCamera then
				activeCamera.FieldOfView = previousFieldOfView
			end
			activeCamera = camera
			previousCameraRotation = nil
			turnLag = Vector2.zero
			if camera then
				previousFieldOfView = camera.FieldOfView
				camera.FieldOfView = CAMERA_FOV
			end
			if viewmodel then
				viewmodel:Destroy()
				viewmodel = nil
			end
		end

		if not camera or not humanoid or humanoid.Health <= 0 then
			return
		end

		local step = deltaTime / AIM_DURATION
		aimAlpha = math.clamp(aimAlpha + (if aiming then step else -step), 0, 1)
		local shotAge = os.clock() - shotAt
		GameplayHudController.SetCharge(math.min(shotAge / FIRE_INTERVAL, 1))
		local shotWeight, shotPose = sampleShot(shotAge)
		local easedAimAlpha = smoothStep(aimAlpha)
		if not viewmodel then
			viewmodel, rightArm, leftArm = buildViewmodel()
			viewmodel.Parent = camera
		end
		local root = humanoid.RootPart
		local velocity = if root then root.AssemblyLinearVelocity else Vector3.zero
		local grounded = root ~= nil and humanoid.FloorMaterial ~= Enum.Material.Air
		local moveDirection = humanoid.MoveDirection
		local cameraForward = Vector3.yAxis:Cross(camera.CFrame.RightVector)
		local forwardInput = moveDirection:Dot(cameraForward)
		local planarSpeed = Vector3.new(velocity.X, 0, velocity.Z):Dot(moveDirection)
		local strideTarget = if grounded then math.clamp((planarSpeed - 1) / 15, 0, 1) else 0
		local runTarget = strideTarget * math.clamp((forwardInput + 0.5) / 1.25, 0, 1)
		local blend = 1 - math.exp(-16 * deltaTime)
		runAlpha = math.lerp(runAlpha, runTarget, blend)
		strideAlpha = math.lerp(strideAlpha, strideTarget, blend)
		local sliding = character:GetAttribute("IsSliding") == true
		if grounded and not sliding and not humanoid.Sit and planarSpeed > 2 then
			local nextPhase = stridePhase + deltaTime * planarSpeed * 0.42
			-- The vertical bob reaches its low point at pi/2 and 3pi/2.
			if math.floor(nextPhase / math.pi + 0.5) > math.floor(stridePhase / math.pi + 0.5) then
				GameplayAudioController.PlayFootstep(root)
			end
			stridePhase = nextPhase % (2 * math.pi)
		elseif strideAlpha < 0.05 then
			stridePhase = 0
		end

		landingOffset *= math.exp(-15 * deltaTime)
		if grounded then
			landingOffset = math.max(landingOffset, math.clamp(-lastAirVelocity * 0.0035, 0, 0.23))
			lastAirVelocity = 0
		else
			lastAirVelocity = velocity.Y
		end
		airOffset = math.lerp(airOffset, math.clamp(-lastAirVelocity * 0.004, -0.13, 0.15), blend)

		local cameraRotation = camera.CFrame.Rotation
		turnLag *= math.exp(-10 * deltaTime)
		if previousCameraRotation then
			local pitch, yaw = previousCameraRotation:ToObjectSpace(cameraRotation):ToOrientation()
			turnLag = Vector2.new(
				math.clamp(turnLag.X + 1.25 * yaw, -0.45, 0.45),
				math.clamp(turnLag.Y - 0.48 * pitch, -0.15, 0.15)
			)
		end
		previousCameraRotation = cameraRotation

		local swing = math.sin(stridePhase) * strideAlpha
		local footfall = (math.cos(2 * stridePhase) - 1) * 0.5 * strideAlpha
		local sideTravel = math.lerp(0.09, 0.14, runAlpha) * swing + turnLag.X
		local verticalTravel = 0.075 * footfall + airOffset - landingOffset + turnLag.Y
		local slideAlpha = character:GetAttribute("SlidePoseAlpha") or 0
		local movementPose = CFrame.new(sideTravel, verticalTravel, 0.065 * footfall)
			* CFrame.Angles(0.023 * footfall - 0.25 * airOffset, 0.006 * swing, 0.013 * swing)
		movementPose = CFrame.identity:Lerp(movementPose, (1 - easedAimAlpha) * (1 - slideAlpha))

		poseViewmodel(viewmodel, rightArm, leftArm, camera.CFrame, easedAimAlpha, runAlpha, slideAlpha, movementPose, shotWeight, shotPose)
	end)
end

return ViewmodelController
