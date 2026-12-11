local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local ViewmodelController = {}

local HIP_POSE = CFrame.new(0.14, -1.18, -4.5) * CFrame.Angles(math.rad(-7), math.rad(43), math.rad(4))
local SIGHT_CENTER = Vector3.new(0, 0.49, -0.4)
local ADS_POSE = CFrame.new(0, 0, -1.95) * CFrame.new(-SIGHT_CENTER)
local AIM_DURATION = 0.2
local RIGHT_WRIST = Vector3.new(0.16, -0.43, 0.04)
local LEFT_WRIST = Vector3.new(-0.17, -0.42, -0.23)
local HIP_RIGHT_ELBOW = Vector3.new(2.65, -1.35, -1.5)
local HIP_LEFT_ELBOW = Vector3.new(-0.36, -1.55, -1.55)
local ADS_RIGHT_ELBOW = Vector3.new(1.9, -0.78, -1)
local ADS_LEFT_ELBOW = Vector3.new(-1.75, -1.08, -1)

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

local function poseViewmodel(model, rightArm, leftArm, cameraPose, aimAlpha)
	local gunPose = cameraPose * HIP_POSE:Lerp(ADS_POSE, aimAlpha)
	local sleeveThickness = math.lerp(0.62, 0.43, aimAlpha)
	model:PivotTo(gunPose)
	poseForearm(rightArm, cameraPose * HIP_RIGHT_ELBOW:Lerp(ADS_RIGHT_ELBOW, aimAlpha), gunPose * RIGHT_WRIST, sleeveThickness)
	poseForearm(leftArm, cameraPose * HIP_LEFT_ELBOW:Lerp(ADS_LEFT_ELBOW, aimAlpha), gunPose * LEFT_WRIST, sleeveThickness)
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

	local aimAlpha = 0
	local aiming = false
	local activeCharacter
	local activeCamera
	local viewmodel
	local rightArm
	local leftArm

	aimAction.Pressed:Connect(function()
		if viewmodel and not GuiService.MenuIsOpen and not UserInputService:GetFocusedTextBox() then
			aiming = true
		end
	end)
	aimAction.Released:Connect(function()
		aiming = false
	end)
	UserInputService.WindowFocusReleased:Connect(function()
		aiming = false
	end)
	inputContext.Parent = ReplicatedStorage

	RunService:BindToRenderStep("FirstPersonViewmodel", Enum.RenderPriority.Camera.Value + 1, function(deltaTime)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if character ~= activeCharacter or not humanoid or humanoid.Health <= 0 then
			activeCharacter = character
			aimAlpha = 0
			aiming = false
			if viewmodel then
				viewmodel:Destroy()
				viewmodel = nil
			end
		end

		local camera = workspace.CurrentCamera
		if camera ~= activeCamera then
			activeCamera = camera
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
		local easedAlpha = aimAlpha * aimAlpha * (3 - 2 * aimAlpha)
		if not viewmodel then
			viewmodel, rightArm, leftArm = buildViewmodel()
			viewmodel.Parent = camera
		end
		poseViewmodel(viewmodel, rightArm, leftArm, camera.CFrame, easedAlpha)
	end)
end

return ViewmodelController
