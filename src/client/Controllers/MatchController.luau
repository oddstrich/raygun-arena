local Storage = game:GetService "ReplicatedStorage"
local TweenService = game:GetService "TweenService"
local Debris = game:GetService "Debris"
local Packets = require(Storage.Shared.Packets)
local Raygun = require(Storage.Shared.Raygun)
local Hud = require(script.Parent.GameplayHudController)
local Audio = require(script.Parent.GameplayAudioController)
local State = require(Storage.Shared.Components.GameplayHud.State)
local Controller = {}
local state = State.new()
local overlay
local generation = 0

local function publish()
	local snapshot = table.clone(state)
	snapshot.feed = table.clone(state.feed)
	Hud.SetState(snapshot)
end

local function tween(object, duration, properties, delayTime, style)
	local info =
		TweenInfo.new(duration, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, delayTime or 0)
	TweenService:Create(object, info, properties):Play()
end

local function burst()
	local size = overlay.AbsoluteSize
	local scale = math.min(size.X / 1920, size.Y / 1080)
	local wallet = Vector2.new(68, 192) * scale
	local center = Vector2.new(size.X * 0.237, 314 * scale)
	for i = 1, 17 do
		local note = Instance.new "TextLabel"
		note.BackgroundTransparency = 1
		note.AnchorPoint = Vector2.one * 0.5
		note.Size = UDim2.fromOffset(90 * scale, 80 * scale)
		note.TextScaled = true
		note.Text = "💵"
		note.Rotation = math.random(-35, 35)
		note.Position = UDim2.fromOffset(center.X, center.Y)
		note.Parent = overlay
		local spread = center + Vector2.new(math.random(-175, 255), math.random(-120, 90)) * scale
		tween(note, 0.23, { Position = UDim2.fromOffset(spread.X, spread.Y) }, i * 0.009, Enum.EasingStyle.Back)
		task.delay(0.36 + i * 0.018, function()
			tween(note, 0.34, {
				Position = UDim2.fromOffset(wallet.X, wallet.Y),
				Rotation = 0,
				Size = UDim2.fromOffset(36 * scale, 30 * scale),
			})
		end)
		Debris:AddItem(note, 0.71 + i * 0.018)
	end
	for i = 0, 3 do
		local edge = Instance.new "Frame"
		edge.BorderSizePixel = 0
		edge.BackgroundColor3 = Color3.fromRGB(153, 255, 76)
		edge.BackgroundTransparency = 0.66
		edge.Size = UDim2.fromScale(if i % 2 == 0 then 1 else 0.13, if i % 2 == 0 then 0.16 else 1)
		edge.Position = UDim2.fromScale(if i == 3 then 0.87 else 0, if i == 2 then 0.84 else 0)
		local gradient = Instance.new "UIGradient"
		gradient.Rotation = 90 * (i + 1)
		gradient.Transparency = NumberSequence.new(0, 1)
		gradient.Parent = edge
		edge.Parent = overlay
		tween(edge, 0.65, { BackgroundTransparency = 1 })
		Debris:AddItem(edge, 0.7)
	end
end

local function reward(message)
	generation += 1
	local id = generation
	state.elimination = { target = message.target, reward = message.reward }
	state.currency = message.coins - message.reward
	state.reward = nil
	burst()
	task.spawn(function()
		for i = 1, 20 do
			task.wait(0.035)
			if generation ~= id then
				return
			end
			state.currency = message.coins - math.floor(message.reward * (1 - i / 20))
			if i >= 6 then
				state.reward = message.reward
			end
			publish()
		end
	end)
	task.delay(1.45, function()
		if generation == id then
			state.elimination = nil
			state.reward = nil
			publish()
		end
	end)
	task.delay(2.15, function()
		if generation == id then
			state.currency = nil
			publish()
		end
	end)
end

local function highlightActor(model)
	if model:GetAttribute "ArenaOwner" ~= game.Players.LocalPlayer.UserId or model:FindFirstChild "TeamOutline" then
		return
	end
	local highlight = Instance.new "Highlight"
	highlight.Name = "TeamOutline"
	local friendly = model:GetAttribute "Friendly"
	highlight.FillColor = if friendly then Color3.fromRGB(146, 232, 95) else Color3.fromRGB(255, 72, 48)
	highlight.OutlineColor = if friendly then Color3.fromRGB(221, 255, 159) else Color3.fromRGB(255, 150, 87)
	highlight.FillTransparency = if friendly then 0.42 else 0.52
	highlight.DepthMode = if friendly then Enum.HighlightDepthMode.AlwaysOnTop else Enum.HighlightDepthMode.Occluded
	highlight.Parent = model
end

function Controller.Start()
	if game:GetService("RunService"):IsStudio() then
		task.spawn(require(script.Parent.Parent.StudioVisor))
	end
	local tags = game:GetService "CollectionService"
	tags:GetInstanceAddedSignal("ArenaFighter"):Connect(highlightActor)
	tags:GetInstanceRemovedSignal("ArenaFighter"):Connect(function(model)
		local outline = model:FindFirstChild "TeamOutline"
		if outline then
			outline:Destroy()
		end
	end)
	for _, model in tags:GetTagged "ArenaFighter" do
		highlightActor(model)
	end
	overlay = Instance.new "ScreenGui"
	overlay.Name = "MatchRewards"
	overlay.DisplayOrder = 6
	overlay.ResetOnSpawn = false
	overlay.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	overlay.Parent = game.Players.LocalPlayer:WaitForChild "PlayerGui"
	Packets.ArenaPulse.OnClientEvent:Connect(function(origin, point)
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		Raygun.pulse(camera, origin, point)
		Audio.PlayDistantRaygun(origin)
	end)
	Packets.ArenaUpdate.OnClientEvent:Connect(function(message)
		state.match = {
			blue = message.blue,
			red = message.red,
			seconds = message.seconds,
			mode = message.result or "Team Deathmatch",
			objectives = {},
		}
		state.streak = message.streak
		if message.attacker then
			local row = {
				attacker = message.attacker,
				target = message.target,
				localElimination = message.mine,
				localDeath = message.target == game.Players.LocalPlayer.Name,
			}
			table.insert(state.feed, 1, row)
			if #state.feed > 3 then
				table.remove(state.feed)
			end
			task.delay(3.1, function()
				local index = table.find(state.feed, row)
				if index then
					table.remove(state.feed, index)
					publish()
				end
			end)
			if message.mine then
				reward(message)
			end
		end
		publish()
	end)
end
return Controller
