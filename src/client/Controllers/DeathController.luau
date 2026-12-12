local Players = game:GetService "Players"
local Run = game:GetService "RunService"
local Input = game:GetService "UserInputService"
local Tags = game:GetService "CollectionService"
local Storage = game:GetService "ReplicatedStorage"
local Vide = require(Storage.Packages.vide)
local timing = require(Storage.Shared.DeathTiming)
local Packets = require(Storage.Shared.Packets)
local Killcam = require(Storage.Shared.Components.GameplayHud.Killcam)
local Hud = require(script.Parent.GameplayHudController)
local player = Players.LocalPlayer
local Controller = {}
local function newOrbit(root)
	-- Capture the opening angle once so turns by the target don't spin the camera.
	local opening = root.CFrame:VectorToWorldSpace(Vector3.new(-4.8, 4.8, -9.6))
	local distance = opening.Magnitude
	local yaw = math.atan2(opening.X, opening.Z)
	local pitch = math.asin(opening.Unit.Y)
	return function(focus, delta, dt, params)
		yaw -= delta.X
		pitch = math.clamp(pitch + delta.Y, math.rad(-80), math.rad(80))
		local offset = CFrame.fromOrientation(-pitch, yaw, 0).ZVector * opening.Magnitude
		local hit = workspace:Spherecast(focus, 0.35, offset, params)
		local limit = if hit then math.max(0.1, hit.Distance - 0.1) else offset.Magnitude
		-- Pull in immediately at walls and ease back out when the view clears.
		distance = math.min(limit, distance + (limit - distance) * (1 - math.exp(-8 * dt)))
		return offset.Unit * distance
	end
end

local function fighters()
	local list = {}
	for _, model in Tags:GetTagged "ArenaFighter" do
		if
			model:GetAttribute "ArenaOwner" == player.UserId
			and model:FindFirstChild "HumanoidRootPart"
			and model:IsDescendantOf(workspace)
		then
			table.insert(list, model)
		end
	end
	table.sort(list, function(a, b)
		return a.Name < b.Name
	end)
	return list
end

local function start(character, camera)
	local target = Vide.source(nil)
	local elapsed = Vide.source(0)
	local originalFov = camera.FieldOfView
	local originalType = camera.CameraType
	local originalMouse = Input.MouseBehavior
	local originalIcon = Input.MouseIconEnabled
	local direction = camera.CFrame.LookVector
	local spectating = false
	local started = workspace:GetServerTimeNow()
	local previousOutline, previousFill
	local orbit
	local touch
	local dragging = false
	local lastPosition
	local mouseDelta = Vector2.zero
	local swipe = Vector2.zero
	local function selectModel(model)
		orbit = nil
		if previousOutline and previousOutline.Parent then
			previousOutline.FillTransparency = previousFill
		end
		previousOutline = model and model:FindFirstChild "TeamOutline"
		if previousOutline then
			previousFill = previousOutline.FillTransparency
			previousOutline.FillTransparency = 1
		end
		target(model)
	end
	local function cycle(delta)
		local list = fighters()
		if #list == 0 then
			selectModel(nil)
			return
		end
		local index = table.find(list, target())
		if index then
			selectModel(list[(index - 1 + delta) % #list + 1])
			return
		end
		for _, model in list do
			if model.Name == character:GetAttribute "SpectateName" then
				selectModel(model)
				return
			end
		end
		selectModel(list[1])
	end
	local function respawn()
		if spectating and elapsed() >= timing.lock then
			Packets.ArenaRespawn:Fire()
		end
	end
	local moved = Input.InputChanged:Connect(function(key)
		if dragging and key.UserInputType == Enum.UserInputType.MouseMovement then
			local motion = key.Delta
			if motion == Vector3.zero then
				motion = key.Position - lastPosition
			end
			lastPosition = key.Position
			mouseDelta += Vector2.new(motion.X, motion.Y)
		elseif key == touch then
			swipe += Vector2.new(key.Delta.X, key.Delta.Y)
		end
	end)
	local ended = Input.InputEnded:Connect(function(key)
		if key.UserInputType == Enum.UserInputType.MouseButton2 then
			dragging = false
		elseif key == touch then
			touch = nil
		end
	end)
	local input = Input.InputBegan:Connect(function(key, processed)
		if not spectating or Input:GetFocusedTextBox() then
			return
		end
		if key.UserInputType == Enum.UserInputType.MouseButton2 then
			dragging = true
			lastPosition = key.Position
		elseif key.UserInputType == Enum.UserInputType.Touch and not processed and not touch then
			touch = key
		elseif key.KeyCode == Enum.KeyCode.Space or key.KeyCode == Enum.KeyCode.ButtonA then
			respawn()
		elseif not processed and key.KeyCode == Enum.KeyCode.Left then
			cycle(-1)
		elseif not processed and key.KeyCode == Enum.KeyCode.Right then
			cycle(1)
		end
	end)
	local gui = Instance.new "ScreenGui"
	gui.Name = "DeathCamera"
	gui.DisplayOrder = 8
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	gui.ResetOnSpawn = false
	gui.Parent = player.PlayerGui
	local visor = player.PlayerGui:FindFirstChild "BotVisor"
	local restoreVisor = visor and visor.Enabled
	if restoreVisor then
		visor.Enabled = false
	end
	local edges = {}
	for i = 0, 3 do
		local edge = Instance.new "Frame"
		edge.BorderSizePixel = 0
		edge.BackgroundColor3 = Color3.fromRGB(224, 35, 24)
		edge.Size = UDim2.fromScale(if i % 2 == 0 then 1 else 0.15, if i % 2 == 0 then 0.21 else 1)
		edge.Position = UDim2.fromScale(if i == 3 then 0.85 else 0, if i == 2 then 0.79 else 0)
		local gradient = Instance.new("UIGradient", edge)
		gradient.Rotation = 90 - i * 90
		gradient.Transparency = NumberSequence.new(0, 1)
		edge.Parent = gui
		table.insert(edges, edge)
	end
	local highlight = Instance.new "Highlight"
	highlight.FillColor = Color3.fromRGB(195, 255, 100)
	highlight.FillTransparency = 0.48
	highlight.OutlineTransparency = 0.9
	highlight.Parent = character
	Hud.SetPhase "dead"
	local dispose
	local params = RaycastParams.new()
	params.RespectCanCollide = true
	local function render(dt)
		local age = workspace:GetServerTimeNow() - (character:GetAttribute "DeathTime" or started)
		for _, edge in edges do
			edge.BackgroundTransparency = 1 - 0.31 * math.clamp(1 - age / 1.1, 0, 1)
		end
		camera.CameraType = Enum.CameraType.Scriptable
		camera.FieldOfView = 70
		if age >= timing.follow then
			elapsed(age - timing.follow)
			if not spectating then
				spectating = true
				Hud.SetPhase "spectating"
				cycle(1)
				dispose = Vide.mount(function()
					return Killcam(target, elapsed, cycle, respawn)
				end, gui)
			end
			Input.MouseBehavior = if dragging
				then Enum.MouseBehavior.LockCurrentPosition
				else Enum.MouseBehavior.Default
			Input.MouseIconEnabled = not dragging
			if not target() or not target():HasTag "ArenaFighter" or not target():IsDescendantOf(workspace) then
				cycle(1)
			end
		end
		local subject = target() or character
		local root = if target()
			then subject:FindFirstChild "HumanoidRootPart"
			else subject:FindFirstChild "UpperTorso"
				or subject:FindFirstChild "Torso"
				or subject:FindFirstChild "HumanoidRootPart"
		if not root then
			return
		end
		local focus = root.Position
		local offset = -direction * math.min(12, 2 + math.max(age, 0) * 65)
		params.FilterDescendantsInstances = { character, subject }
		if target() then
			focus += Vector3.yAxis * 1.3
			local delta = swipe * (math.pi / math.max(1, camera.ViewportSize.Y))
			swipe = Vector2.zero
			delta += mouseDelta * math.rad(0.25)
			mouseDelta = Vector2.zero
			orbit = orbit or newOrbit(root)
			offset = orbit(focus, delta, dt, params)
		else
			local hit = workspace:Spherecast(focus, 0.35, offset, params)
			if hit then
				offset = offset.Unit * math.max(0.1, hit.Distance - 0.1)
			end
		end
		camera.CFrame = CFrame.lookAt(focus + offset, focus)
		camera.Focus = CFrame.new(focus)
		for _, part in character:GetDescendants() do
			if part:IsA "BasePart" or part:IsA "Decal" then
				part.LocalTransparencyModifier = 0
			end
		end
	end
	local function stop()
		input:Disconnect()
		moved:Disconnect()
		ended:Disconnect()
		if dispose then
			dispose()
		end
		selectModel(nil)
		gui:Destroy()
		if restoreVisor and visor.Parent then
			visor.Enabled = true
		end
		highlight:Destroy()
		camera.CameraType = originalType
		camera.FieldOfView = originalFov
		Input.MouseBehavior = originalMouse
		Input.MouseIconEnabled = originalIcon
		Hud.SetPhase "alive"
	end
	return render, stop
end

function Controller.Start()
	local active, render, stop
	local restoring = false
	Run:BindToRenderStep("ArenaDeathCamera", Enum.RenderPriority.Camera.Value + 5, function(dt)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass "Humanoid"
		local dead = humanoid and humanoid.Health <= 0 and character:IsDescendantOf(workspace)
		if active and (active ~= character or not dead) then
			stop()
			active = nil
			restoring = true
		end
		-- CharacterRemoving can run before the new humanoid exists.
		if
			restoring
			and humanoid
			and humanoid.Health > 0
			and character:IsDescendantOf(workspace)
			and workspace.CurrentCamera
		then
			workspace.CurrentCamera.CameraSubject = humanoid
			restoring = false
		end
		if dead and not active and workspace.CurrentCamera then
			render, stop = start(character, workspace.CurrentCamera)
			active = character
		end
		if active then
			render(dt)
		end
	end)
end
return Controller
