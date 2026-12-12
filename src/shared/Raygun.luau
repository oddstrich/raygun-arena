local Debris = game:GetService "Debris"
local FIRE_INTERVAL = 50 / 60
local SHOT_RANGE = 500
local PULSE_DURATION = 0.045
-- Front of RayGun_Body, relative to the weapon's GunAnchor.
local MUZZLE_OFFSET = Vector3.new(0, 0.11, -1.66)
local PULSE_COLOR = Color3.fromRGB(92, 226, 255)
local FLASH_COLOR = Color3.fromRGB(255, 224, 149)
local function addEffectPart(parent, name, size, pose, color)
	local part = Instance.new "Part"
	part.Name = name
	part.Size = size
	part.CFrame = pose
	part.Color = color
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

local Raygun = { Interval = FIRE_INTERVAL, Range = SHOT_RANGE, Offset = MUZZLE_OFFSET }
function Raygun.trace(origin, direction, muzzle, ignore)
	local params = RaycastParams.new()
	params.CollisionGroup = "ArenaShot"
	params.FilterDescendantsInstances = ignore
	local aim = workspace:Raycast(origin, direction.Unit * SHOT_RANGE, params)
	local point = if aim then aim.Position else origin + direction.Unit * SHOT_RANGE
	local hit = workspace:Raycast(muzzle, point - muzzle, params) or aim
	return if hit then hit.Position else point, hit
end
function Raygun.pulse(camera, muzzlePosition, endPoint)
	local distance = (endPoint - muzzlePosition).Magnitude

	local flashPose =
		CFrame.lookAlong(muzzlePosition, if distance > 0 then endPoint - muzzlePosition else Vector3.zAxis)
	local flash = addEffectPart(camera, "RaygunMuzzleFlash", Vector3.new(0.27, 0.27, 0.48), flashPose, FLASH_COLOR)
	flash.Shape = Enum.PartType.Ball
	local light = Instance.new "PointLight"
	light.Color = FLASH_COLOR
	light.Brightness = 3
	light.Range = 7
	light.Parent = flash
	Debris:AddItem(flash, PULSE_DURATION)

	if distance >= 0.05 then
		local tracerPose = CFrame.lookAt(muzzlePosition:Lerp(endPoint, 0.5), endPoint)
		local tracer =
			addEffectPart(camera, "RaygunPulse", Vector3.new(0.055, 0.055, distance), tracerPose, PULSE_COLOR)
		Debris:AddItem(tracer, PULSE_DURATION)
	end
end

return Raygun
