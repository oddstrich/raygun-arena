local Vide = require(game.ReplicatedStorage.Packages.vide)
local T = require(script.Parent.Theme)
local timing = require(game.ReplicatedStorage.Shared.DeathTiming)
local create = Vide.create
local offset = UDim2.fromOffset
local rgb = Color3.fromRGB
local gold = rgb(228, 203, 8)
local left = { TextColor3 = gold, TextXAlignment = Enum.TextXAlignment.Left }

local point = ColorSequenceKeypoint.new
local lime = ColorSequence.new {
	point(0, rgb(38, 195, 5)),
	point(0.3, rgb(177, 208, 0)),
	point(0.65, rgb(25, 194, 0)),
	point(1, rgb(190, 210, 0)),
}
local crimson = ColorSequence.new {
	point(0, rgb(195, 67, 49)),
	point(0.55, rgb(182, 10, 40)),
	point(1, rgb(177, 16, 46)),
}
local amber = ColorSequence.new {
	point(0, rgb(212, 169, 12)),
	point(0.55, rgb(211, 103, 5)),
	point(1, rgb(216, 188, 0)),
}
local function panel(x, y, w, h, color, children, activate, bottom, border)
	if color == T.slate then
		color, bottom = rgb(108, 109, 111), rgb(38, 39, 43)
	end
	return T.panel(color, {
		Position = offset(x, y),
		Size = offset(w, h),
		children,
		if activate
			then create "TextButton" {
				Text = "",
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				Activated = activate,
				ZIndex = 5,
			}
			else nil,
	}, border, true, bottom)
end

local function portrait(target)
	return create "ViewportFrame" {
		Position = offset(6, 6),
		Size = offset(78, 78),
		BackgroundTransparency = 1,
		Ambient = rgb(220, 220, 220),
		Vide.action(function(view)
			local camera = Instance.new("Camera", view)
			camera.CFrame = CFrame.lookAt(Vector3.new(0, -0.24, -2.65), Vector3.new(0, -0.24, 0))
			camera.FieldOfView = 43
			view.CurrentCamera = camera
			Vide.effect(function()
				local model = target()
				local head = model and model:FindFirstChild "Head"
				if not head then
					return
				end
				local copy = head:Clone()
				copy.Anchored = true
				copy.CFrame = CFrame.identity
				copy.Parent = view
				local torso = model:FindFirstChild "Torso" or model:FindFirstChild "UpperTorso"
				if torso then
					local shoulders = Instance.new "Part"
					shoulders.Size = torso.Size
					shoulders.Color = torso.Color
					shoulders.Anchored = true
					shoulders.Position = Vector3.new(0, -(torso.Size.Y + head.Size.Y) / 2, 0)
					shoulders.Parent = copy
				end
				Vide.cleanup(function()
					copy:Destroy()
				end)
			end)
		end),
	}
end

return function(target, elapsed, cycle, respawn)
	local scale = Vide.source(1)
	return T.frame {
		Size = UDim2.fromScale(1, 1),
		Vide.action(function(frame)
			local function resize()
				local size = frame.AbsoluteSize
				scale(math.min(size.X / 1920, size.Y / 1080))
			end
			local connection = frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
			Vide.cleanup(function()
				connection:Disconnect()
			end)
			resize()
		end),
		T.frame {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 1),
			Size = offset(960, 448),
			create "UIScale" { Scale = scale },
			T.text(function()
				return string.format("Auto Respawning in: %.2f", math.max(0, timing.auto - elapsed()))
			end, 32, 7, 4, 960, 48),
			panel(18, 81, 84, 84, T.slate, { T.text("◀", 36, 0, 0, 84, 84, nil, 2) }, function()
				cycle(-1)
			end),
			panel(872, 81, 84, 84, T.slate, { T.text("▶", 36, 0, 0, 84, 84, nil, 2) }, function()
				cycle(1)
			end),
			panel(123, 65, 728, 116, T.slate, {
				panel(25, 13, 90, 90, T.slate, { portrait(target) }),
				T.text(function()
					return if target() then target().Name else "Spectating"
				end, 39, 128, 9, 395, 56, left, 5),
				T.text("★ 15   🏅 Gold I", 30, 128, 60, 380, 43, left, 4),
				panel(
					534,
					-14,
					160,
					38,
					rgb(220, 95, 75),
					{ T.text("SPECTATING", 21, 0, 0, 160, 38, nil, 3) },
					nil,
					rgb(190, 5, 35),
					rgb(52, 10, 16)
				),
			}),
			panel(
				123,
				200,
				357,
				82,
				crimson,
				{ T.text("💀  REVENGE NUKE", 28, 0, 0, 357, 82) },
				nil,
				rgb(232, 123, 97),
				rgb(101, 30, 37)
			),
			panel(
				495,
				200,
				356,
				82,
				amber,
				{ T.text("💣  NUKE ALL", 28, 0, 0, 356, 82) },
				nil,
				rgb(235, 232, 147),
				rgb(53, 33, 12)
			),
			panel(123, 302, 728, 112, lime, {
				T.key("SPACE", 28, 26, 136, 60),
				T.text(function()
					local remaining = timing.lock - elapsed()
					return if remaining > 0 then string.format("%.2f", remaining) else "RESPAWN"
				end, 70, 172, 0, 384, 112, nil, 7, rgb(22, 43, 12)),
			}, respawn, rgb(187, 230, 174), rgb(36, 58, 19)),
			panel(872, 302, 249, 112, T.slate, { T.key("L", 22, 30, 54, 52), T.text("LOBBY", 39, 80, 0, 153, 112) }),
		},
	}
end
