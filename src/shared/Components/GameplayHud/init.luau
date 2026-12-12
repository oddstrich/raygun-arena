local Vide = require(game:GetService("ReplicatedStorage").Packages.vide)
local T = require(script.Theme)
local State = require(script.State)
local W = require(script.Widgets)
local create = Vide.create

type State = State.State

local function useScale()
	local scale = Vide.source(1)
	local measure = Vide.action(function(frame)
		local function resize()
			local size = frame.AbsoluteSize
			if size.X > 0 and size.Y > 0 then
				scale(math.min(size.X / 1920, size.Y / 1080))
			end
		end
		local connection = frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
		Vide.cleanup(function()
			connection:Disconnect()
		end)
		resize()
	end)
	return scale, measure
end

local function place(name, scale, position, child)
	-- The unscaled wrapper anchors to the viewport. The centered inner frame
	-- scales around that anchor, including the reference-pixel offset.
	return T.frame {
		Name = name,
		Size = UDim2.fromOffset(0, 0),
		Position = position,
		T.frame {
			Size = child.Size,
			AnchorPoint = Vector2.new(0.5, 0.5),
			create "UIScale" { Scale = scale },
			child,
		},
	}
end

local function Game(get: () -> State)
	local scale, measure = useScale()
	local function region(name, anchorX, anchorY, x, y, child)
		return place(name, scale, function()
			return UDim2.new(anchorX, x * scale(), anchorY, y * scale())
		end, child)
	end

	return T.frame {
		Name = "Game",
		Size = UDim2.fromScale(1, 1),
		measure,
		Vide.show(function()
			return get().match
		end, function(read)
			return region("Scoreboard", 0.5, 0, 7, 98, W.Scoreboard(read))
		end),
		Vide.show(function()
			return get().capture
		end, function(read)
			return region("CaptureProgress", 0.5, 0, 7, 203, W.CaptureProgress(read))
		end),
		Vide.indexes(function()
			return get().markers
		end, function(read, index)
			return place("ObjectiveMarker" .. index, scale, function()
				local position = read().position
				return UDim2.fromScale(position.X, position.Y)
			end, W.ObjectiveMarker(read))
		end),
		Vide.show(function()
			return get().reticle
		end, function()
			return region("Reticle", 0.5, 0.5, 0, 0, W.Reticle())
		end),
		Vide.show(function()
			return not get().dead and get().streak > 0
		end, function()
			return region("KillStreak", 0.237, 0, 0, 314, W.KillStreak(get))
		end),
		region("Abilities", 1, 0.525, -110, 2, W.Abilities(get)),
		Vide.show(function()
			return not get().dead
		end, function()
			return region("Loadout", 1, 1, -208, -167, W.Loadout(get))
		end),
		Vide.show(function()
			return not get().spectating
		end, function()
			return region("Controls", 0.5, 1, 7, -116, W.Controls(get))
		end),
		Vide.show(function()
			return if get().spectating then nil else get().xp
		end, function(read)
			return region("Experience", 0.5, 1, 7, -42, W.Experience(read))
		end),
		Vide.show(function()
			return get().currency ~= nil
		end, function()
			return region("Currency", 0, 0, 177, 190, W.Currency(get))
		end),
		region("KillFeed", 1, 0, -176, 187, W.KillFeed(get)),
		Vide.show(function()
			return get().elimination
		end, function(read)
			return region("Elimination", 0.5, 0.732, 7, 0, W.Elimination(read))
		end),
	}
end

return Game
