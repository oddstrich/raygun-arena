local Arena = {}
local V = Vector3.new
local template

-- Keep the editable court in Workspace in Studio. At server startup it
-- becomes the source for private copies, with the floor as their origin.
function Arena.Init()
	local court = workspace:FindFirstChild "TeamDeathmatch"
	if court and court:GetAttribute "ArenaTemplate" and court.PrimaryPart then
		template = court
		template.Parent = game:GetService "ServerStorage"
	end
end

-- Each player gets an enclosed court and a private roster.
function Arena.build(slot)
	local center = V(slot % 5 * 350, 40, math.floor(slot / 5) * 350)
	if template then
		local copy = template:Clone()
		copy:PivotTo(CFrame.new(center - V(0, copy.PrimaryPart.Size.Y / 2, 0)))
		copy.Parent = workspace
		return copy, center
	end
	local model = Instance.new "Model"
	model.Name = "TeamDeathmatch"
	local violet = Color3.fromRGB(135, 141, 196)
	local amber = Color3.fromRGB(243, 149, 68)
	local gold = Color3.fromRGB(255, 220, 93)
	local function block(x, z, w, h, d, color, base, className)
		local part = Instance.new(className or "Part")
		part.Size = V(w, h, d)
		part.Position = center + V(x, (base or 0) + h / 2, z)
		part.Color = color
		part.Anchored = true
		part.Material = Enum.Material.SmoothPlastic
		part.Parent = model
		return part
	end
	local floor = block(0, 0, 184, 2, 128, Color3.fromRGB(170, 180, 215), -2)
	floor.Name = "Floor"
	model.PrimaryPart = floor
	model:SetAttribute("ArenaTemplate", true)
	for _, sign in { -1, 1 } do
		block(90 * sign, 0, 4, 34, 128, violet)
		block(0, 62 * sign, 180, 34, 4, violet)
		block(0, 62 * sign, 180, 2, 5, gold, 31)
		block(68 * sign, 0, 6, 13, 32, violet)
		block(37 * sign, 31 * sign, 12, 18, 22, amber)
		block(40 * sign, -23 * sign, 14, 8, 26, violet)
		local ramp = block(23 * sign, -23 * sign, 14, 8, 20, gold, 0, "WedgePart")
		ramp.CFrame *= CFrame.Angles(0, sign * math.pi / 2, 0)
		block(10 * sign, 39 * sign, 24, 6, 6, gold)
	end
	local column = block(0, 0, 18, 24, 18, amber)
	column.Shape = Enum.PartType.Cylinder
	column.Size = V(24, 18, 18)
	column.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
	model.Parent = workspace
	return model, center
end

-- Both ends have the same clear lanes. Prefer home unless enemy pressure
-- outweighs that bias. Face inward even when switching ends.
function Arena.spawnPoint(match, actor)
	local best, facing, bestCost = nil, nil, math.huge
	for _, side in { actor.side, -actor.side } do
		for _, lane in { -48, -25, -9, 9, 25, 48 } do
			local point = match.center + V(side * 78, 3.5, lane)
			local cost = if side == actor.side then 0 else 12
			for _, other in match.roster do
				if other == actor or not other.alive then
					continue
				end
				local delta = other.root.Position - point
				local distance = math.sqrt(delta.X ^ 2 + delta.Z ^ 2)
				if distance < 8 then
					cost = math.huge
					break
				end
				if other.side == actor.side then
					cost += math.max(0, 26 - distance)
				else
					-- Sum pressure from the whole team, with a steep penalty
					-- for even one enemy within immediate engagement range.
					cost += 100 * math.max(0, 1 - distance / 125) ^ 2
					cost += 5 * math.max(0, 32 - distance)
				end
			end
			cost += math.random() * 3
			if cost < bestCost then
				best, facing, bestCost = point, V(-side, 0, 0), cost
			end
		end
	end
	return CFrame.lookAlong(best, facing)
end
return Arena
