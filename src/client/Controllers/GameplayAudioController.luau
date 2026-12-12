local Players = game:GetService "Players"
local RunService = game:GetService "RunService"
local SoundService = game:GetService "SoundService"

local GameplayAudioController = {}

local FOOTSTEP_ASSET = "rbxassetid://87061775498714"
local SLIDE_ASSET = "rbxassetid://134781979035978"
local RAYGUN_ASSET = "rbxassetid://9118792735"
local SLIDE_VOLUME = 0.4
local random = Random.new()
local raygunSound
local footstep

local function makeSound(parent, name, asset, volume)
	local sound = Instance.new "Sound"
	sound.Name = name
	sound.SoundId = asset
	sound.Volume = volume
	sound.Parent = parent
	return sound
end

local function muteDefaultFootstep(child)
	if child.Name == "Running" and (child:IsA "Sound" or child:IsA "AudioPlayer") then
		child.Volume = 0
	end
end

function GameplayAudioController.PlayRaygun()
	raygunSound.PlaybackSpeed = random:NextNumber(1.1, 1.17)
	raygunSound:Stop()
	raygunSound:Play()
end

function GameplayAudioController.PlayDistantRaygun(origin)
	local source = Instance.new "Attachment"
	source.Parent = workspace.Terrain
	source.WorldPosition = origin
	local sound = makeSound(source, "ArenaPulse", RAYGUN_ASSET, 0.23)
	sound.RollOffMinDistance = 12
	sound.RollOffMaxDistance = 125
	sound.PlaybackSpeed = random:NextNumber(1.03, 1.17)
	sound:Play()
	game:GetService("Debris"):AddItem(source, 2)
end

function GameplayAudioController.PlayFootstep(root)
	if footstep and footstep.Parent == root then
		footstep.PlaybackSpeed = random:NextNumber(0.94, 1.08)
		footstep:Stop()
		footstep:Play()
	end
end

function GameplayAudioController.Start()
	raygunSound = makeSound(SoundService, "RaygunFire", RAYGUN_ASSET, 0.42)
	local player = Players.LocalPlayer
	local activeRoot
	local rootChildAdded
	local slideScrape
	local wasSliding = false

	RunService.Heartbeat:Connect(function()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass "Humanoid"
		local root = humanoid and humanoid.RootPart
		if root ~= activeRoot then
			if rootChildAdded then
				rootChildAdded:Disconnect()
				rootChildAdded = nil
				footstep:Destroy()
				footstep = nil
				slideScrape:Destroy()
			end

			activeRoot = root
			wasSliding = false
			if root then
				rootChildAdded = root.ChildAdded:Connect(muteDefaultFootstep)
				for _, child in ipairs(root:GetChildren()) do
					muteDefaultFootstep(child)
				end
				footstep = makeSound(root, "TimedFootstep", FOOTSTEP_ASSET, 0.28)
				slideScrape = makeSound(root, "SlideScrape", SLIDE_ASSET, SLIDE_VOLUME)
				slideScrape.Looped = true
			end
		end

		if not root then
			return
		end

		local grounded = humanoid.Health > 0 and not humanoid.Sit and humanoid.FloorMaterial ~= Enum.Material.Air
		local sliding = grounded and character:GetAttribute "IsSliding" == true
		if sliding then
			if not wasSliding then
				footstep:Stop()
				slideScrape:Play()
				wasSliding = true
			end
			local velocity = root.AssemblyLinearVelocity
			local speed = Vector2.new(velocity.X, velocity.Z).Magnitude
			slideScrape.Volume = SLIDE_VOLUME * math.clamp(speed / 28, 0, 1)
			return
		end

		if wasSliding then
			slideScrape:Stop()
			wasSliding = false
		end
	end)
end

return GameplayAudioController
