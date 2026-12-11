--- Owns the saved player profile: the data template, the one DataService
--- init, and the `DataLoaded` attribute other systems wait on.
---
--- DataService only allows a single `onPlayerInit`, so services hook in through
--- `onLoaded` / `onRemoving` here instead of overriding it themselves. Reads and
--- writes go straight through the package (`DataService:get` / `:set`).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataService = require(ReplicatedStorage.Packages.DataService).server

--- Bump the version to start every player on a fresh save.
local PROFILE_STORE_INDEX = "PlayerData_v1"

export type PlayerData = {
	coins: number,
}

local function createTemplate(): PlayerData
	return {
		coins = 0,
	}
end

type Callback = (player: Player, data: PlayerData) -> ()

local loadedCallbacks: { Callback } = {}
local removingCallbacks: { Callback } = {}

local PlayerDataService = {}

--- Runs once a player's data has loaded, before `DataLoaded` is set. Mutating
--- `data` here changes what is saved. Must not yield.
function PlayerDataService.onLoaded(callback: Callback)
	table.insert(loadedCallbacks, callback)
end

--- Runs as a player leaves, before their profile's final save. Write any
--- in-memory state back into `data` here. Must not yield.
function PlayerDataService.onRemoving(callback: Callback)
	table.insert(removingCallbacks, callback)
end

function PlayerDataService.Init()
	function DataService:onPlayerInit(player: Player, data: PlayerData)
		for _, callback in loadedCallbacks do
			callback(player, data)
		end
		player:SetAttribute("DataLoaded", true)
	end

	DataService:addPlayerRemovingCallback(function(player: Player, data: PlayerData)
		for _, callback in removingCallbacks do
			callback(player, data)
		end
	end)
end

--- Deferred to Start so every service's Init has registered its callbacks
--- before the first profile can load.
function PlayerDataService.Start()
	DataService:init({
		template = createTemplate(),
		profileStoreIndex = PROFILE_STORE_INDEX,
	})
end

return PlayerDataService
