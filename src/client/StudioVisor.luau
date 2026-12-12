return function()
	local player = game.Players.LocalPlayer
	local storage = game:GetService "ReplicatedStorage"
	local input = game:GetService "UserInputService"
	local run = game:GetService "RunService"
	local remote = storage:WaitForChild "StudioBotVisor"
	local context = storage:WaitForChild "ViewmodelInput"
	local gui = Instance.new "ScreenGui"
	gui.Name = "BotVisor"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 100
	gui.Parent = player.PlayerGui
	local mint = Color3.fromRGB(79, 245, 184)
	local function box(class, y, h)
		local label = Instance.new(class)
		label.AnchorPoint = Vector2.new(1, 0)
		label.Position = UDim2.new(1, -18, 0, y)
		label.Size = UDim2.fromOffset(265, h)
		label.BackgroundColor3 = Color3.fromRGB(11, 20, 34)
		label.BackgroundTransparency = 0.12
		label.TextColor3 = Color3.new(1, 1, 1)
		label.Font = Enum.Font.GothamMedium
		label.TextSize = 14
		label.LineHeight = 1.2
		label.Text = ""
		label.Parent = gui
		Instance.new("UICorner", label)
		return label
	end
	local button = box("TextButton", 86, 36)
	local hint = box("TextLabel", 128, 36)
	local panel = box("TextLabel", 170, 260)
	panel.Font = Enum.Font.Code
	panel.TextSize = 15
	local highlight = Instance.new "Highlight"
	highlight.FillTransparency = 0.86
	highlight.FillColor = mint
	highlight.OutlineColor = mint
	highlight.Parent = gui
	local markers = Instance.new "Folder"
	markers.Name = "VisorMarkers"
	markers.Parent = workspace
	local function dot(pos, color, size)
		local part = Instance.new "Part"
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Material = Enum.Material.Neon
		part.Shape = Enum.PartType.Ball
		part.Size = Vector3.one * size
		part.Position = pos
		part.Color = color
		part.Parent = markers
	end
	local active, alt = false, false
	local selected, hover
	local hidden = {}
	local function restore()
		for part, value in hidden do
			if part.Parent then
				part.LocalTransparencyModifier = value
			end
		end
		table.clear(hidden)
	end
	local function selectBot(name)
		selected = name
		markers:ClearAllChildren()
		panel.Visible = name ~= nil
		panel.Text = name and (name .. "   /   CONNECTING") or ""
	end
	local previousMouse
	local function update()
		if alt and not previousMouse then
			previousMouse = input.MouseBehavior
		elseif not alt and previousMouse then
			input.MouseBehavior = previousMouse
			previousMouse = nil
		end
		button.Modal = alt
		context.Enabled = not (active or alt)
		button.Text = active and "[ V ]   RETURN TO GUN" or "[ V ]   BOT VISOR     •     ALT + CLICK"
		button.TextColor3 = active and mint or Color3.new(1, 1, 1)
		hint.Visible = active
		if not active then
			selectBot(nil)
			highlight.Adornee = nil
			restore()
		end
	end
	local function toggle()
		active = not active
		update()
	end
	button.Activated:Connect(toggle)
	input.InputBegan:Connect(function(key, processed)
		if processed or input:GetFocusedTextBox() then
			return
		end
		if key.KeyCode == Enum.KeyCode.V then
			toggle()
		elseif key.KeyCode == Enum.KeyCode.LeftAlt then
			alt = true
			update()
		elseif active and not alt and key.UserInputType == Enum.UserInputType.MouseButton1 then
			if hover then
				selectBot(if selected == hover.Name then nil else hover.Name)
			end
		end
	end)
	input.InputEnded:Connect(function(key)
		if key.KeyCode == Enum.KeyCode.LeftAlt then
			alt = false
			update()
		end
	end)
	input.WindowFocusReleased:Connect(function()
		alt = false
		update()
	end)
	update()
	local vm
	run:BindToRenderStep("StudioVisor", Enum.RenderPriority.Last.Value, function()
		if alt then
			input.MouseBehavior = Enum.MouseBehavior.Default
		end
		if not active then
			return
		end
		local camera = workspace.CurrentCamera
		if not camera then
			return
		end
		local model = camera:FindFirstChild "FirstPersonViewmodel"
		if model ~= vm or not next(hidden) then
			restore()
			vm = model
			if vm then
				for _, part in vm:GetDescendants() do
					if part:IsA "BasePart" then
						hidden[part] = part.LocalTransparencyModifier
						part.LocalTransparencyModifier = 1
					end
				end
			end
		end
		hover = nil
		local best = math.cos(math.rad(4))
		local locked
		for _, bot in game:GetService("CollectionService"):GetTagged "ArenaFighter" do
			if bot:GetAttribute "ArenaOwner" ~= player.UserId or bot == player.Character or not bot:IsA "Model" then
				continue
			end
			if bot.Name == selected then
				locked = bot
			end
			local delta = bot:GetPivot().Position + Vector3.yAxis - camera.CFrame.Position
			local alignment = camera.CFrame.LookVector:Dot(delta.Unit)
			if alignment > best then
				hover = bot
				best = alignment
			end
		end
		highlight.Adornee = locked or hover
		hint.Text = if hover
			then "Click to " .. (if selected == hover.Name then "release " else "inspect ") .. hover.Name
			else "Aim at a bot  /  Left click to inspect"
	end)
	while task.wait(0.22) do
		local name = selected
		if not name then
			continue
		end
		local ok, data = pcall(remote.InvokeServer, remote, name)
		if selected ~= name then
			continue
		end
		markers:ClearAllChildren()
		if not ok or not data then
			panel.Text = name .. "   /   WAITING FOR RESPAWN"
			continue
		end
		for _, cell in data.cells do
			local color = Color3.fromRGB(55, 138, 216)
				:Lerp(Color3.fromRGB(255, 207, 68), cell[2])
				:Lerp(Color3.fromRGB(255, 49, 79), math.min(1, cell[3] * 1.6))
			dot(cell[1] - Vector3.yAxis * 2, color, 1.35)
		end
		for _, pos in data.route do
			dot(pos + Vector3.yAxis, mint, 0.6)
		end
		if data.goal then
			dot(data.goal, mint, 2)
		end
		local lines = { name .. "   /   " .. data.mode, "" }
		if data.state then
			local m = data.state
			table.insert(lines, string.format("Urgency %d%%   Suspicion %d%%", m.urgency * 100, m.suspicion * 100))
			table.insert(lines, "LAST PLAN   /   TOP FACTORS")
			local keys = {}
			for k in data.points do
				table.insert(keys, k)
			end
			table.sort(keys, function(a, b)
				return math.abs(data.points[a]) > math.abs(data.points[b])
			end)
			for i = 1, math.min(5, #keys) do
				local k = keys[i]
				table.insert(lines, string.format("%-15s %+6.1f", k, data.points[k]))
			end
		end
		table.insert(lines, "\nBlue checked  /  Gold unknown\nRed contact  /  Mint route")
		panel.Text = table.concat(lines, "\n")
	end
end
