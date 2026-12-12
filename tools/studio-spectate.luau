-- Run this file with Studio execute_luau in Server, then Client, while playing solo.
-- Run it again in both contexts to restore play, or stop the Studio session.
local run = game:GetService "RunService"
assert(run:IsStudio() and run:IsRunning(), "Start a Studio playtest first")
local players = game:GetService "Players"
local player = players.LocalPlayer or players:GetPlayers()[1]
assert(player, "No test player")
local character = player.Character
local root = character and character:FindFirstChild "HumanoidRootPart"
local session = _G.RaygunStudioSpectator
if session then
	session()
	_G.RaygunStudioSpectator = nil
	return "Returned to play"
end

local floor
for _, fighter in game:GetService("CollectionService"):GetTagged "ArenaFighter" do
	if fighter:GetAttribute "ArenaOwner" == player.UserId and fighter.Parent:IsA "Model" then
		floor = fighter.Parent.PrimaryPart
		break
	end
end
assert(floor, "Wait for the arena bots to spawn")

if not players.LocalPlayer then
	assert(root and character:FindFirstChildOfClass("Humanoid").Health > 0, "Wait for the test avatar to respawn")
	local pivot, anchored, focus = character:GetPivot(), root.Anchored, player.ReplicationFocus
	local parking = CFrame.new(floor.Position + Vector3.yAxis * 600)
	root.Anchored = true
	player.ReplicationFocus = floor
	character:PivotTo(parking)
	-- The round reset can move the anchored avatar back to a spawn point.
	local keepParked = root:GetPropertyChangedSignal("CFrame"):Connect(function()
		if (root.Position - parking.Position).Magnitude > 8 then
			character:PivotTo(parking)
		end
	end)
	_G.RaygunStudioSpectator = function()
		keepParked:Disconnect()
		player.ReplicationFocus = focus
		if player.Character == character and root.Parent then
			character:PivotTo(pivot)
			root.Anchored = anchored
		end
	end
	return "Test avatar parked"
end

local camera = workspace.CurrentCamera
local cameraType, fieldOfView = camera.CameraType, camera.FieldOfView
local target = floor.Position + Vector3.yAxis * 3
local offset = Vector3.new(0, 104, 57) * (math.max(floor.Size.X, floor.Size.Z) / 184)
local hidden = {}
run:BindToRenderStep("RaygunStudioSpectator", Enum.RenderPriority.Last.Value, function()
	if camera.CameraType ~= Enum.CameraType.Scriptable then
		camera.CameraType = Enum.CameraType.Scriptable
	end
	camera.CFrame = CFrame.lookAt(target + offset, target)
	camera.Focus = CFrame.new(target)
	camera.FieldOfView = 63
	local viewmodel = camera:FindFirstChild "FirstPersonViewmodel"
	if viewmodel then
		for _, part in viewmodel:GetDescendants() do
			if part:IsA "BasePart" then
				hidden[part] = hidden[part] or part.LocalTransparencyModifier
				part.LocalTransparencyModifier = 1
			end
		end
	end
end)
_G.RaygunStudioSpectator = function()
	run:UnbindFromRenderStep "RaygunStudioSpectator"
	for part, transparency in hidden do
		if part.Parent then
			part.LocalTransparencyModifier = transparency
		end
	end
	camera.FieldOfView = fieldOfView
	camera.CameraType = cameraType
end
return "Watching the arena from above"
