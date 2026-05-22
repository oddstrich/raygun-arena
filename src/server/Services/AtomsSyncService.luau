local Atoms = require(game.ReplicatedStorage.Shared.Atoms)
local CharmSync = require(game.ReplicatedStorage.Packages.charmSync)
local Packets = require(game.ReplicatedStorage.Shared.Packets)

local AtomsSyncService = {}

local syncer = CharmSync.server({ atoms = Atoms })

-- Atoms that are private to the player
-- This is used to remove data for other players for private player atoms
local PRIVATE_PLAYER_ATOMS = {}

-- Filter data for a specific player
local function filterForPlayer(player: Player, playerValues)
	if type(playerValues) ~= "table" then
		return playerValues
	end

	local filteredValues = {}
	for iteratedPlayer, value in playerValues do
		if iteratedPlayer == player then
			filteredValues[iteratedPlayer] = value
		end
	end

	return filteredValues
end

-- Remove data for other players for private player atoms
local function sanitizePayloadForPlayer(player: Player, payload)
	local sanitizedPayload = table.clone(payload)
	local sanitizedData = table.clone(payload.data)

	for key, value in sanitizedData do
		if PRIVATE_PLAYER_ATOMS[key] then
			sanitizedData[key] = filterForPlayer(player, value)
		end
	end

	sanitizedPayload.data = sanitizedData

	return sanitizedPayload
end

function AtomsSyncService.Start()
	-- Send state updates to clients when a synced atom changes
	syncer:connect(function(player, ...)
		local payloads = { ... }
		for _, payload in payloads do
			Packets.SyncAtoms:FireClient(player, sanitizePayloadForPlayer(player, payload))
		end
	end)

	-- Send initial state to clients when they request it
	Packets.RequestAtoms.OnServerEvent:Connect(function(player)
		syncer:hydrate(player)
	end)
end

return AtomsSyncService
