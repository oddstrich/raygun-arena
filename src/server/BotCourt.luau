-- Static spatial facts. Distances approximate travel, never substitute for the
-- pathfinder's actual waypoints. Positions are at character root height.
local Court = {}
local up = Vector3.yAxis
local V = Vector3.new

function Court.nearest(nodes, point)
	local best, distance = nil, math.huge
	for _, node in nodes do
		local d = (node.pos - point).Magnitude
		if d < distance then
			best, distance = node, d
		end
	end
	return best
end

function Court.build(center, params)
	local nodes = {}
	local function sample(x, z)
		local hit = workspace:Raycast(center + V(x, 32, z), -up * 36, params)
		if hit and hit.Normal.Y > 0.65 and hit.Position.Y <= center.Y + 9 then
			table.insert(
				nodes,
				{ pos = hit.Position + up * 3, travel = {}, views = {}, height = hit.Position.Y - center.Y }
			)
		end
	end
	for x = -80, 80, 20 do
		for z = -48, 48, 24 do
			sample(x, z)
		end
	end
	-- Connect the aisles between the central pillar, short walls and ramps.
	for _, sign in { -1, 1 } do
		sample(0, sign * 28)
		sample(sign * 52, -sign * 24)
		sample(sign * 28, sign * 24)
	end
	for i, a in nodes do
		a.travel[a] = 0
		for j = 1, i - 1 do
			local b = nodes[j]
			local delta = b.pos - a.pos
			local d = delta.Magnitude
			local clear = d <= 92 and not workspace:Raycast(a.pos + up, delta, params)
			if clear then
				a.views[b] = d
				b.views[a] = d
			end
			-- A view off a ledge isn't a walkable ascent. Check the slope
			-- against the floor along each prospective connection.
			if clear and d <= 33 then
				for k = 1, 4 do
					local floor = workspace:Raycast(a.pos + delta * (k / 5) + up * 2, -up * 7, params)
					if not floor or math.abs(floor.Distance - 5) > 1.95 then
						clear = false
						break
					end
				end
				if clear then
					a.travel[b] = d
					b.travel[a] = d
				end
			end
		end
	end
	for _, via in nodes do
		for a, first in via.travel do
			for b, second in via.travel do
				if first + second < (a.travel[b] or math.huge) then
					a.travel[b] = first + second
					b.travel[a] = first + second
				end
			end
		end
	end
	return nodes
end
return Court
