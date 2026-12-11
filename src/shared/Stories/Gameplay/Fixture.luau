local ReplicatedStorage = game:GetService "ReplicatedStorage"
local Hud = ReplicatedStorage.Shared.Components.GameplayHud
local State = require(Hud.State)
local Widgets = require(Hud.Widgets)
local Vide = require(ReplicatedStorage.Packages.vide)

local demo = State.new()
demo.match =
	{ blue = 31, red = 9, seconds = 256, mode = "Domination", objectives = { A = "Blue", B = "Red", C = "Blue" } }
demo.capture = { label = "CAPTURING POINT C", progress = 0.64 }
demo.markers = {
	{ letter = "A", label = "DEFEND", owner = "Blue", position = Vector2.new(0.58, 0.43) },
	{ letter = "B", label = "CAPTURE", owner = "Red", position = Vector2.new(0.71, 0.54) },
	{ letter = "C", label = "DEFEND", owner = "Blue", position = Vector2.new(0.35, 0.59) },
}
demo.streak = 8
demo.abilities = {
	{ key = "F", name = "NUKE" },
	{ key = "E", name = "X-RAY", ready = true, count = 2 },
	{ key = "T", name = "FLY" },
}
demo.loadout = {
	{ name = "DEFAULT", selected = true, charge = 1 },
	{ name = "BAYONET", selected = false, charge = 1 },
}
demo.controls = table.clone(State.desktopControls)
demo.controls[3] = { key = "CTRL", name = "Slide" }
table.insert(demo.controls, { key = "V", name = "Inspect" })
demo.xp = { level = 5, current = 183, target = 1000 }
demo.currency = 33110
demo.reward = 50
demo.feed = {
	{ attacker = "PulsePilot", target = "OrbitRunner" },
	{ attacker = "IonSpark", target = "VoltDash", localElimination = true },
}
demo.elimination = { target = "OrbitRunner", reward = 50 }

local function story(name, get)
	return {
		vide = Vide,
		story = function()
			local widget = Widgets[name](get or function()
				return demo
			end)
			local size = widget.Size
			local scale = Vide.source(1)
			return Vide.create "Frame" {
				Name = name,
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Color3.fromRGB(52, 61, 87),
				Vide.action(function(frame)
					local function resize()
						local bounds = frame.AbsoluteSize
						if bounds.X > 0 and bounds.Y > 0 then
							scale(math.min(1, 0.9 * bounds.X / size.X.Offset, 0.9 * bounds.Y / size.Y.Offset))
						end
					end
					local connection = frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
					Vide.cleanup(function()
						connection:Disconnect()
					end)
					resize()
				end),
				Vide.create "Frame" {
					Size = size,
					Position = UDim2.fromScale(0.5, 0.5),
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundTransparency = 1,
					Vide.create "UIScale" { Scale = scale },
					widget,
				},
			}
		end,
	}
end

return { demo = demo, story = story }
