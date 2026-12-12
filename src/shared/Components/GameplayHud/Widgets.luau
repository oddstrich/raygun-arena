local Vide = require(game:GetService("ReplicatedStorage").Packages.vide)
local T = require(script.Parent.Theme)
local ScoreTile = require(script.Parent.ScoreTile)
local create = Vide.create
local offset = UDim2.fromOffset
local rgb = Color3.fromRGB
local left = { TextXAlignment = Enum.TextXAlignment.Left }
local right = { TextXAlignment = Enum.TextXAlignment.Right }

local Widgets = {}

local function compact(amount)
	if amount >= 1000 then
		local value = string.format("%.2f", amount / 1000):gsub("0+$", ""):gsub("%.$", "")
		return value .. "K"
	end
	return tostring(math.floor(amount))
end

local function tag(letter, owner, x, y, size)
	return create "Frame" {
		Position = offset(x, y),
		Size = offset(size, size),
		BackgroundColor3 = function()
			local team = owner()
			return if team == "Blue"
				then rgb(113, 169, 236)
				elseif team == "Red" then rgb(234, 103, 111)
				else rgb(123, 159, 203)
		end,
		BorderSizePixel = 0,
		create "UICorner" { CornerRadius = UDim.new(1, 0) },
		create "UIStroke" { Color = rgb(37, 44, 65), Thickness = 2.5 },
		T.text(letter, math.round(size * 0.55), 0, -1, size, size, nil, 3),
	}
end

local function clockIcon()
	return T.frame {
		Position = offset(58, 22),
		Size = offset(35, 35),
		ZIndex = 6,
		create "UICorner" { CornerRadius = UDim.new(1, 0) },
		create "UIStroke" { Color = T.ink, Thickness = 4 },
		create "Frame" {
			Position = offset(16, 6),
			Size = offset(4, 13),
			BackgroundColor3 = T.ink,
			BorderSizePixel = 0,
			ZIndex = 7,
		},
		create "Frame" {
			Position = offset(17, 18),
			Size = offset(10, 4),
			Rotation = 29,
			BackgroundColor3 = T.ink,
			BorderSizePixel = 0,
			ZIndex = 7,
		},
	}
end

function Widgets.Scoreboard(get)
	local points = {}
	for index, letter in { "A", "B", "C" } do
		table.insert(
			points,
			tag(letter, function()
				return get().objectives[letter]
			end, 225 + (index - 1) * 44, 131, 35)
		)
	end

	local blueOutline = rgb(40, 76, 160)
	local redOutline = rgb(156, 25, 38)
	return T.frame {
		Size = offset(574, 168),
		ScoreTile(
			"Blue",
			0,
			rgb(143, 178, 218),
			T.blue,
			blueOutline,
			T.text(function()
				return tostring(get().blue)
			end, 57, 0, -2, 156, 79, { ZIndex = 6 }, 7, rgb(30, 45, 96))
		),
		ScoreTile("Time", 155, rgb(220, 219, 219), rgb(186, 196, 194), T.ink, {
			clockIcon(),
			T.text(function()
				local seconds = math.max(0, math.ceil(get().seconds))
				return string.format("%d:%02d", seconds // 60, seconds % 60)
			end, 57, 103, -2, 116, 79, { TextColor3 = T.ink, ZIndex = 6 }, 0),
		}),
		ScoreTile(
			"Red",
			408,
			rgb(222, 150, 145),
			T.red,
			redOutline,
			T.text(function()
				return tostring(get().red)
			end, 57, 8, -2, 153, 79, { ZIndex = 6 }, 7, rgb(109, 22, 28))
		),
		T.text(function()
			return get().mode
		end, 33, 0, 91, 574, 38),
		Vide.show(function()
			return next(get().objectives) ~= nil
		end, function()
			return T.frame { Size = offset(574, 168), points }
		end),
	}
end

function Widgets.CaptureProgress(get)
	return T.panel(T.slate, {
		Size = offset(508, 33),
		T.meter(function()
			return get().progress
		end, T.blue, 5, 5, 498, 23),
		T.text(function()
			return get().label
		end, 21, 0, 0, 508, 33, nil, 3),
	})
end

function Widgets.ObjectiveMarker(get)
	return T.frame {
		Size = offset(128, 65),
		tag(function()
			return get().letter
		end, function()
			return get().owner
		end, 42, 0, 44),
		T.text(function()
			return get().label
		end, 17, 0, 45, 128, 20, nil, 3.5),
	}
end

function Widgets.Reticle()
	return create "Frame" {
		Size = offset(4, 4),
		BackgroundColor3 = T.white,
		BorderSizePixel = 0,
		create "UICorner" { CornerRadius = UDim.new(1, 0) },
		create "UIStroke" { Color = T.ink, Thickness = 1 },
	}
end

local function pop(read)
	return create "UIScale" {
		Vide.action(function(scale)
			local tween
			Vide.effect(function()
				read()
				if tween then
					tween:Cancel()
				end
				scale.Scale = 0.78
				tween = game:GetService("TweenService")
					:Create(scale, TweenInfo.new(0.29, Enum.EasingStyle.Back), { Scale = 1 })
				tween:Play()
			end)
		end),
	}
end

function Widgets.KillStreak(get)
	local brown = rgb(102, 48, 9)
	return T.frame {
		Size = offset(180, 169),
		pop(Vide.derive(function()
			return get().streak
		end)),
		T.text(function()
			return if get().streakImage then "" else "🔥"
		end, 105, 27, 0, 126, 140, nil, 2),
		T.image(function()
			return get().streakImage
		end, 27, 0, 126, 140),
		T.text(function()
			return tostring(get().streak)
		end, 67, 0, 44, 180, 79, nil, 8, brown),
		T.text("KILL STREAK", 27, 0, 138, 180, 29, { TextColor3 = rgb(255, 227, 108) }, 4.5, brown),
	}
end

function Widgets.Abilities(get)
	return T.frame {
		Size = offset(188, 389),
		Vide.indexes(function()
			return get().abilities
		end, function(read, index)
			return T.frame {
				Position = offset(0, (index - 1) * 135),
				Size = offset(188, 119),
				T.key(function()
					return read().key
				end, 0, 35, 48, 47),
				T.panel(
					function()
						return if read().ready then rgb(147, 206, 142) else rgb(189, 193, 196)
					end,
					{
						Position = offset(60, 0),
						Size = offset(128, 119),
						T.image(function()
							return read().image
						end, 26, 10, 72, 73),
						T.text(function()
							return read().icon or ""
						end, 54, 22, 6, 80, 72, nil, 2),
						T.text(function()
							return read().name
						end, 28, 0, 76, 128, 37, nil, 5.5),
						T.text(function()
							local count = read().count
							return if count and count > 0 then "x" .. count else ""
						end, 27, 74, 6, 47, 35, nil, 5),
					},
					function()
						return if read().ready then rgb(21, 131, 52) else rgb(62, 62, 63)
					end,
					true,
					function()
						return if read().ready then rgb(62, 170, 64) else rgb(119, 129, 139)
					end
				),
			}
		end),
	}
end

function Widgets.Loadout(get)
	return T.frame {
		Size = offset(384, 176),
		Vide.indexes(function()
			return get().loadout
		end, function(read, index)
			local function selected()
				return read().selected
			end
			local function edge()
				return if selected() then 0 else 49
			end
			return T.panel(
				function()
					return if selected() then rgb(230, 203, 78) else rgb(101, 104, 109)
				end,
				{
					Position = function()
						return offset(edge(), if index == 1 then 0 else 99 + (index - 2) * 87)
					end,
					Size = function()
						return offset(384 - edge(), if selected() then 90 else 77)
					end,
					T.key(tostring(index), 12, 14, 53, 51),
					T.text(function()
						return read().name
					end, 29, 80, 10, 195, 36, left, 4.5),
					T.meter(function()
						return read().charge
					end, T.mint, 81, 56, 137, 13, true, rgb(58, 147, 0)),
					T.image(function()
						return read().image
					end, 263, 10, 64, 61),
				},
				function()
					return if selected() then rgb(160, 101, 21) else T.ink
				end,
				true,
				function()
					return if selected() then rgb(214, 168, 0) else rgb(41, 46, 44)
				end
			)
		end),
	}
end

function Widgets.Controls(get)
	local widths = { Shoot = 166, Aim = 138, Slide = 177, Inspect = 178 }
	return T.frame {
		Size = offset(692, 62),
		create "UIListLayout" {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 10),
		},
		Vide.indexes(function()
			return get().controls
		end, function(read, index)
			local control = read()
			local width = widths[control.name] or 167
			local mouse = if control.key == "LMB" then 1 elseif control.key == "RMB" then 2 else nil
			local keyWidth = if #control.key > 3 then 73 else 46
			return T.panel(T.slate, {
				Size = offset(width, 62),
				LayoutOrder = index,
				T.key(function()
					return read().key
				end, 9, 8, keyWidth, 46, mouse),
				T.text(function()
					return read().name
				end, 28, keyWidth + 16, 0, width - keyWidth - 20, 59, left, 4.5),
			})
		end),
	}
end

function Widgets.Experience(get)
	return T.panel(rgb(59, 59, 59), {
		Size = offset(768, 56),
		T.meter(function()
			local xp = get()
			return xp.current / math.max(1, xp.target)
		end, rgb(215, 214, 187), 7, 7, 754, 42, false, rgb(216, 175, 15)),
		T.text(function()
			return "Lvl " .. get().level
		end, 32, 18, -1, 112, 56, left, 5.5),
		T.text(function()
			local xp = get()
			return compact(xp.current) .. " / " .. compact(xp.target)
		end, 32, 145, -1, 478, 56, nil, 5),
		T.text(function()
			return "Lvl " .. (get().level + 1)
		end, 32, 638, -1, 111, 56, right, 5.5),
	})
end

function Widgets.Currency(get)
	local green = rgb(136, 206, 135)
	local outline = rgb(16, 92, 54)
	return T.frame {
		Size = offset(298, 71),
		T.panel(green, {
			Position = offset(0, 12),
			Size = offset(229, 59),
			T.text(function()
				return if get().currencyImage then "" else "💵"
			end, 52, -3, -4, 79, 65, nil, 2),
			T.image(function()
				return get().currencyImage
			end, -3, -4, 79, 65),
			T.text(function()
				return compact(get().currency or 0)
			end, 38, 64, 0, 153, 59, nil, 5.5, outline),
		}, outline, false, rgb(45, 150, 100)),
		T.panel(green, {
			Position = offset(239, 12),
			Size = offset(59, 59),
			T.text("+", 43, 0, -2, 59, 59, nil, 4, outline),
		}, outline, false, rgb(88, 175, 87)),
		T.text(function()
			local reward = get().reward
			return if reward then "+$" .. compact(reward) else ""
		end, 24, 66, -7, 100, 26, { TextColor3 = T.mint }, 3, outline),
	}
end

function Widgets.KillFeed(get)
	return T.frame {
		Size = offset(321, 151),
		Vide.indexes(function()
			return get().feed
		end, function(read, index)
			return T.panel(T.slate, {
				Position = offset(0, (index - 1) * 53),
				Size = offset(321, 48),
				T.text(
					function()
						return read().attacker
					end,
					22,
					12,
					-1,
					118,
					48,
					{
						TextColor3 = function()
							return if read().localElimination then rgb(243, 223, 87) else T.white
						end,
						TextXAlignment = Enum.TextXAlignment.Right,
					},
					4
				),
				T.text(function()
					return if read().image then "" else "☠"
				end, 26, 133, 8, 30, 32, nil, 2),
				T.image(function()
					return read().image
				end, 133, 8, 30, 32),
				T.text(
					function()
						return read().target
					end,
					22,
					167,
					-1,
					142,
					48,
					{
						TextXAlignment = Enum.TextXAlignment.Left,
						TextColor3 = function()
							return if read().localDeath then rgb(243, 223, 87) else T.white
						end,
					},
					4
				),
			})
		end),
	}
end

function Widgets.Elimination(get)
	return T.panel(T.slate, {
		Size = offset(542, 62),
		pop(Vide.derive(function()
			return get().target
		end)),
		T.text(function()
			return if get().image then "" else "☠"
		end, 37, 23, 9, 45, 44, nil, 2),
		T.image(function()
			return get().image
		end, 23, 9, 45, 44),
		T.text("Eliminated", 29, 80, 0, 147, 62, {
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = rgb(225, 27, 4),
		}, 4.5, rgb(76, 27, 18)),
		T.text(function()
			return get().target
		end, 29, 227, 0, 205, 62, left, 5),
		T.text(
			function()
				return "(+$" .. compact(get().reward) .. ")"
			end,
			28,
			431,
			0,
			94,
			62,
			{
				TextXAlignment = Enum.TextXAlignment.Right,
				TextColor3 = T.mint,
			},
			5
		),
	})
end

return Widgets
