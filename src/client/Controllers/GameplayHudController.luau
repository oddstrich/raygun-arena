local Players = game:GetService "Players"
local ReplicatedStorage = game:GetService "ReplicatedStorage"
local UserInputService = game:GetService "UserInputService"

local Hud = ReplicatedStorage.Shared.Components.GameplayHud
local State = require(Hud.State)
local Game = require(Hud)
local Vide = require(ReplicatedStorage.Packages.vide)
local Charm = require(ReplicatedStorage.Packages.charm)
local VideCharm = require(ReplicatedStorage.Packages.videCharm)

local Controller = {}
local getState, setState = Charm.signal(State.new())
local getAiming, setAiming = Charm.signal(false)
-- Reference display until the match supplies progression and ability data.
local deathAbilities = {
	{ key = "F", name = "NUKE", icon = "☢" },
	{ key = "E", name = "X-RAY", icon = "🏃", ready = true, count = 2 },
	{ key = "T", name = "FLY", icon = "🪁" },
}
local phase, setPhase = Charm.signal "alive"
Controller.SetPhase = setPhase
local getCharge, setCharge = Charm.signal(1)

-- Match systems can publish a fresh HUD snapshot without owning the view.
Controller.SetState = setState
Controller.SetAiming = setAiming
Controller.SetCharge = setCharge

function Controller.Start()
	local playerGui = Players.LocalPlayer:WaitForChild "PlayerGui"

	Vide.mount(function()
		local state = VideCharm.useSignalState(getState)
		local aiming = VideCharm.useSignalState(getAiming)
		local charge = VideCharm.useSignalState(getCharge)
		local deathPhase = VideCharm.useSignalState(phase)
		local keyboard = Vide.source(false)
		local function updateInput()
			keyboard(UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse)
		end
		local inputConnection = UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateInput)
		Vide.cleanup(function()
			inputConnection:Disconnect()
		end)
		updateInput()

		local renderedState = Vide.derive(function()
			local current = table.clone(state())
			current.dead = deathPhase() ~= "alive"
			if current.dead then
				if #current.abilities == 0 then
					current.abilities = deathAbilities
				end
				current.xp = current.xp or { level = 5, current = 510, target = 1000 }
			end
			current.spectating = deathPhase() == "spectating"
			current.reticle = not current.dead and current.reticle and not aiming()
			if not keyboard() then
				current.controls = {}
			end
			if state().loadout[1] and state().loadout[1].name == "RAYGUN" then
				local slot = table.clone(state().loadout[1])
				slot.charge = charge()
				current.loadout = table.clone(current.loadout)
				current.loadout[1] = slot
			end
			return current
		end)

		return Vide.create "ScreenGui" {
			Name = "GameplayHud",
			DisplayOrder = 5,
			ResetOnSpawn = false,
			ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
			Game(renderedState),
		}
	end, playerGui)
end

return Controller
