local GuiService = game:GetService "GuiService"
local Players = game:GetService "Players"
local ReplicatedStorage = game:GetService "ReplicatedStorage"
local RunService = game:GetService "RunService"
local UserInputService = game:GetService "UserInputService"

local SlideController = {}

local MIN_SPEED = 8
local SLIDE_DURATION = 0.65
local SLIDE_COOLDOWN = 0.9
local CROUCH_DEPTH = 0.8
local CAMERA_DROP = 0.35
local JOINT_OFFSETS = {
	Waist = CFrame.Angles(math.rad(17), 0, math.rad(-6)),
	RightHip = CFrame.Angles(math.rad(72), 0, math.rad(6)),
	LeftHip = CFrame.Angles(math.rad(48), 0, math.rad(-8)),
	RightKnee = CFrame.Angles(math.rad(-32), 0, 0),
	LeftKnee = CFrame.Angles(math.rad(-65), 0, 0),
}

local function planarVelocity(root)
	local velocity = root.AssemblyLinearVelocity
	return Vector2.new(velocity.X, velocity.Z)
end

function SlideController.Start()
	local player = Players.LocalPlayer
	local slide
	local nextSlideAt = 0
	local cameraHumanoid
	local cameraOffset = Vector3.zero
	local crouchDepth = 0
	local slideAlpha = 0
	local joints = {}
	local unposedTransforms = {}

	local function restoreJointTransforms()
		for joint, transform in pairs(unposedTransforms) do
			if joint.Parent then
				joint.Transform = transform
			end
		end
		table.clear(unposedTransforms)
	end

	local function setCrouchAlpha(alpha)
		local fullDepth = math.min(CROUCH_DEPTH, cameraHumanoid.HipHeight + crouchDepth)
		local depth = fullDepth * alpha
		local offset = Vector3.new(0, -(CAMERA_DROP + CROUCH_DEPTH - fullDepth) * alpha, 0)
		cameraHumanoid.HipHeight += crouchDepth - depth
		cameraHumanoid.CameraOffset += offset - cameraOffset
		crouchDepth = depth
		cameraOffset = offset
		slideAlpha = alpha
		cameraHumanoid.Parent:SetAttribute("SlidePoseAlpha", alpha)
	end

	local function stopSlide()
		if not slide then
			return
		end
		slide.drive:Destroy()
		slide.attachment:Destroy()
		slide.character:SetAttribute("IsSliding", false)
		slide = nil
	end

	local context = Instance.new "InputContext"
	context.Name = "SlideInput"
	local action = Instance.new "InputAction"
	action.Name = "Slide"
	action.Parent = context
	local binding = Instance.new "InputBinding"
	binding.KeyCode = Enum.KeyCode.C
	binding.Parent = action

	action.Pressed:Connect(function()
		local now = os.clock()
		if slide or now < nextSlideAt or GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() then
			return
		end

		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass "Humanoid"
		local root = humanoid and humanoid.RootPart
		if not root or humanoid.Health <= 0 or humanoid.Sit or humanoid.FloorMaterial == Enum.Material.Air then
			return
		end

		local velocity = planarVelocity(root)
		if velocity.Magnitude < MIN_SPEED or humanoid.MoveDirection.Magnitude == 0 then
			return
		end

		local direction = velocity.Unit
		local speed = math.max(velocity.Magnitude, humanoid.WalkSpeed * 2)
		local attachment = Instance.new "Attachment"
		attachment.Name = "SlideAttachment"
		attachment.Parent = root

		local drive = Instance.new "LinearVelocity"
		drive.Name = "SlideDrive"
		drive.Attachment0 = attachment
		drive.RelativeTo = Enum.ActuatorRelativeTo.World
		drive.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
		drive.PrimaryTangentAxis = Vector3.xAxis
		drive.SecondaryTangentAxis = Vector3.zAxis
		drive.MaxForce = root.AssemblyMass * 500
		drive.PlaneVelocity = direction * speed
		drive.Parent = root
		local launchVelocity = direction * (speed - velocity.Magnitude)
		root:ApplyImpulse(Vector3.new(launchVelocity.X, 0, launchVelocity.Y) * root.AssemblyMass)

		slide = {
			character = character,
			humanoid = humanoid,
			root = root,
			attachment = attachment,
			drive = drive,
			direction = direction,
			speed = speed,
			startedAt = now,
		}
		nextSlideAt = now + SLIDE_COOLDOWN
		cameraHumanoid = humanoid
		table.clear(joints)
		for _, joint in ipairs(character:GetDescendants()) do
			local offset = JOINT_OFFSETS[joint.Name]
			if offset and (joint:IsA "Motor6D" or joint:IsA "AnimationConstraint") then
				joints[joint] = offset
			end
		end
		character:SetAttribute("IsSliding", true)
	end)
	context.Parent = ReplicatedStorage

	player.CharacterRemoving:Connect(function()
		stopSlide()
		nextSlideAt = 0
		if cameraHumanoid and cameraHumanoid.Parent then
			setCrouchAlpha(0)
		end
		cameraHumanoid = nil
		cameraOffset = Vector3.zero
		crouchDepth = 0
		slideAlpha = 0
		restoreJointTransforms()
		table.clear(joints)
	end)

	RunService.PreAnimation:Connect(restoreJointTransforms)
	RunService.PreSimulation:Connect(function()
		if slideAlpha > 0 and cameraHumanoid and cameraHumanoid.Health > 0 then
			for joint, offset in pairs(joints) do
				if joint.Parent then
					unposedTransforms[joint] = joint.Transform
					joint.Transform = joint.Transform:Lerp(offset, slideAlpha)
				end
			end
		end
		if not slide then
			return
		end

		local humanoid = slide.humanoid
		local age = os.clock() - slide.startedAt
		local blocked = age > 0.1 and planarVelocity(slide.root):Dot(slide.direction) < MIN_SPEED
		if
			age >= SLIDE_DURATION
			or blocked
			or not slide.root.Parent
			or humanoid.Health <= 0
			or humanoid.Sit
			or humanoid.Jump
			or humanoid.FloorMaterial == Enum.Material.Air
		then
			stopSlide()
			return
		end

		local remaining = 1 - age / SLIDE_DURATION
		local exitSpeed = math.min(slide.speed, humanoid.WalkSpeed)
		slide.drive.PlaneVelocity = slide.direction * math.lerp(exitSpeed, slide.speed, remaining * remaining)
	end)

	RunService:BindToRenderStep("SlideCamera", Enum.RenderPriority.Camera.Value - 1, function(deltaTime)
		if not cameraHumanoid or not cameraHumanoid.Parent then
			return
		end

		local target = if slide then 1 else 0
		local alpha = math.lerp(slideAlpha, target, 1 - math.exp(-20 * deltaTime))
		if not slide and alpha < 0.01 then
			alpha = 0
		end
		setCrouchAlpha(alpha)
		if not slide and alpha == 0 then
			cameraHumanoid = nil
			table.clear(joints)
		end
	end)
end

return SlideController
