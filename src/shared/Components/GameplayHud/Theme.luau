local Vide = require(game:GetService("ReplicatedStorage").Packages.vide)
local create = Vide.create
local rgb = Color3.fromRGB

local Theme = {
	ink = rgb(13, 16, 18),
	white = rgb(233, 235, 236),
	slate = rgb(93, 94, 103),
	silver = rgb(237, 237, 237),
	blue = rgb(25, 96, 200),
	red = rgb(201, 41, 61),
	mint = rgb(77, 201, 12),
}

function Theme.frame(props)
	return create "Frame" { BackgroundTransparency = 1, BorderSizePixel = 0, props }
end

function Theme.text(text, size, x, y, w, h, options, thickness, outline)
	return create "TextLabel" {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		FontFace = Font.fromEnum(Enum.Font.FredokaOne),
		Text = text,
		TextSize = size,
		TextColor3 = Theme.white,
		TextTruncate = Enum.TextTruncate.AtEnd,
		if thickness == 0
			then nil
			else create "UIStroke" {
				Color = outline or Theme.ink,
				Thickness = thickness or 4.5,
			},
		options or {},
	}
end

local function gradient(top, bottom)
	return create "UIGradient" {
		Rotation = 90,
		Color = ColorSequence.new(top, bottom),
	}
end

local function sheen()
	local dots = {}
	for row = 0, 9 do
		for column = 0, math.floor(row * 0.65) do
			table.insert(
				dots,
				create "Frame" {
					AnchorPoint = Vector2.new(1, 1),
					Position = UDim2.new(1, -4 - column * 5 - row % 2 * 2, 1, -4 - (9 - row) * 5),
					Size = UDim2.fromOffset(2, 2),
					BackgroundColor3 = Theme.ink,
					BackgroundTransparency = 0.85 - row * 0.022,
					BorderSizePixel = 0,
				}
			)
		end
	end
	return create "Frame" {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		dots,
		BorderSizePixel = 0,
		create "UICorner" { CornerRadius = UDim.new(0, 3) },
		create "UIGradient" {
			Rotation = 29,
			Transparency = NumberSequence.new {
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.680, 1),
				NumberSequenceKeypoint.new(0.686, 0.87),
				NumberSequenceKeypoint.new(0.739, 0.87),
				NumberSequenceKeypoint.new(0.744, 1),
				NumberSequenceKeypoint.new(0.760, 1),
				NumberSequenceKeypoint.new(0.766, 0.90),
				NumberSequenceKeypoint.new(0.789, 0.90),
				NumberSequenceKeypoint.new(0.795, 1),
				NumberSequenceKeypoint.new(1, 1),
			},
		},
	}
end

local function resolve(color)
	return if type(color) == "function" then color() else color
end

function Theme.panel(color, props, border, striped, bottomColor)
	local spectrum = typeof(color) == "ColorSequence"
	return create "Frame" {
		BackgroundColor3 = border or Theme.ink,
		BorderSizePixel = 0,
		create "UICorner" { CornerRadius = UDim.new(0, 8) },
		create "Frame" {
			Position = UDim2.fromOffset(3, 3),
			Size = UDim2.new(1, -6, 1, -6),
			BackgroundColor3 = Theme.white,
			BorderSizePixel = 0,
			create "UICorner" { CornerRadius = UDim.new(0, 5) },
			gradient(rgb(233, 233, 233), rgb(161, 161, 162)),
			create "Frame" {
				Position = UDim2.fromOffset(3, 3),
				Size = UDim2.new(1, -6, 1, -6),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				create "UICorner" { CornerRadius = UDim.new(0, 3) },
				create "UIGradient" {
					Rotation = if spectrum then 0 else 90,
					Color = if spectrum
						then color
						else function()
							local top = resolve(color)
							return ColorSequence.new(top, resolve(bottomColor) or top:Lerp(Color3.new(0, 0, 0), 0.28))
						end,
				},
				if spectrum
					then create "Frame" {
						Size = UDim2.fromScale(1, 1),
						BorderSizePixel = 0,
						BackgroundColor3 = bottomColor,
						create "UIGradient" { Rotation = 90, Transparency = NumberSequence.new(0.34, 1) },
					}
					else nil,
				if striped then sheen() else nil,
			},
		},
		props,
	}
end

function Theme.image(getImage, x, y, width, height)
	return create "ImageLabel" {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(width, height),
		BackgroundTransparency = 1,
		Image = function()
			return getImage() or ""
		end,
		ScaleType = Enum.ScaleType.Fit,
	}
end

function Theme.key(label, x, y, width, height, mouseButton)
	local faceHeight = height - 12
	return create "Frame" {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(width, height),
		BackgroundColor3 = Theme.ink,
		BorderSizePixel = 0,
		create "UICorner" { CornerRadius = UDim.new(0, 8) },
		create "Frame" {
			Position = UDim2.fromOffset(3, 3),
			Size = UDim2.new(1, -6, 1, -6),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			create "UICorner" { CornerRadius = UDim.new(0, 5) },
			gradient(rgb(149, 156, 162), rgb(98, 107, 116)),
		},
		create "Frame" {
			Position = UDim2.fromOffset(3, 3),
			Size = UDim2.new(1, -6, 0, faceHeight),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			create "UICorner" { CornerRadius = UDim.new(0, 5) },
			gradient(Theme.silver, rgb(201, 207, 210)),
		},
		if mouseButton
			then Theme.frame {
				Position = UDim2.fromOffset((width - 23) / 2, 6),
				Size = UDim2.fromOffset(23, faceHeight - 5),
				create "UICorner" { CornerRadius = UDim.new(0, 9) },
				create "UIStroke" { Color = Theme.ink, Thickness = 2 },
				create "Frame" {
					Position = UDim2.fromOffset(if mouseButton == 1 then 6 else 13, 2),
					Size = UDim2.fromOffset(4, 9),
					BackgroundColor3 = Theme.ink,
					BorderSizePixel = 0,
					create "UICorner" { CornerRadius = UDim.new(1, 0) },
				},
			}
			else Theme.text(label, 21, 0, 2, width, faceHeight, { TextColor3 = Theme.ink }, 0),
	}
end

function Theme.meter(fraction, color, x, y, w, h, rounded, bottomColor)
	return create "Frame" {
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		BorderSizePixel = 0,
		BackgroundColor3 = rgb(34, 33, 33),
		ClipsDescendants = true,
		if rounded then create "UICorner" { CornerRadius = UDim.new(0, 4) } else nil,
		if rounded then create "UIStroke" { Color = rgb(36, 76, 21), Thickness = 3 } else nil,
		gradient(rgb(208, 208, 208), rgb(255, 255, 255)),
		create "Frame" {
			Size = function()
				return UDim2.fromScale(math.clamp(fraction(), 0, 1), 1)
			end,
			BorderSizePixel = 0,
			BackgroundColor3 = Color3.new(1, 1, 1),
			gradient(color, bottomColor or color:Lerp(Color3.new(0, 0, 0), 0.25)),
		},
	}
end

return Theme
