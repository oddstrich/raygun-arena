local Vide = require(game:GetService("ReplicatedStorage").Packages.vide)
local create = Vide.create

-- The three scoreboard plates have different angled edges. Draw horizontal
-- spans so the contour and the inset bevel stay native Roblox UI.
local HEIGHT = 79
local geometry = {
	Blue = { width = 165, left = { 14, 0, 0, 12 }, right = { 143, 148, 162, 165 } },
	Time = { width = 264, left = { 0, 5, 18, 22 }, right = { 264, 259, 246, 242 } },
	Red = { width = 165, left = { 22, 17, 3, 0 }, right = { 151, 165, 165, 153 } },
}
local heights = { 0, 13, 66, HEIGHT }

local function edge(points, y)
	for i = 2, #heights do
		if y <= heights[i] then
			local alpha = (y - heights[i - 1]) / (heights[i] - heights[i - 1])
			return math.round(math.lerp(points[i - 1], points[i], alpha))
		end
	end
	return points[#points]
end

local function span(x1, x2, y, height, color, z)
	return create "Frame" {
		Position = UDim2.fromOffset(x1, y),
		Size = UDim2.fromOffset(x2 - x1, height),
		BorderSizePixel = 0,
		BackgroundColor3 = color,
		ZIndex = z,
	}
end

return function(kind, x, top, bottom, outline, content)
	local shape = geometry[kind]
	local rows = {}
	for y = 0, HEIGHT - 1, 2 do
		local h = math.min(2, HEIGHT - y)
		local l, r = edge(shape.left, y), edge(shape.right, y)
		table.insert(rows, span(l, r, y, h, outline, 1))
		if y >= 4 and y < HEIGHT - 4 then
			local t = y / HEIGHT
			local shade = top:Lerp(bottom, t)
			table.insert(rows, span(l + 4, r - 4, y, h, shade:Lerp(Color3.new(1, 1, 1), 0.36), 2))
			if y >= 7 and y < HEIGHT - 7 then
				table.insert(rows, span(l + 7, r - 7, y, h, shade, 3))
			end
			if kind ~= "Time" and y >= 7 and y < HEIGHT - 7 then
				local stripe = shape.width - 16 - 0.56 * y
				local sheen = shade:Lerp(Color3.new(1, 1, 1), 0.26)
				for _, shift in { 0, 16 } do
					local a, b = math.max(l + 7, stripe + shift), math.min(r - 7, stripe + shift + 8)
					if b > a then
						table.insert(rows, span(a, b, y, h, sheen, 4))
					end
				end
				if y >= 32 and y % 4 == 0 then
					local start = math.max(math.ceil(stripe + 27), l + 7)
					local dotColor = shade:Lerp(outline, 0.38)
					for dx = start + y % 8 / 2, r - 10, 4 do
						table.insert(rows, span(dx, dx + 2, y, h, dotColor, 4))
					end
				end
			end
		end
	end
	return create "Frame" {
		Position = UDim2.fromOffset(x, 0),
		Size = UDim2.fromOffset(shape.width, HEIGHT),
		BackgroundTransparency = 1,
		rows,
		create "Frame" {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = 5,
			content,
		},
	}
end
