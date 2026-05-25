local Atoms = require(game.ReplicatedStorage.Shared.Atoms)
local Flags = require(game.ReplicatedStorage.Shared.Flags)
local Packets = require(game.ReplicatedStorage.Shared.Packets)
local CharmSync = require(game.ReplicatedStorage.Packages.charmSync)

local AtomSyncController = {}

local syncer = CharmSync.client { atoms = Atoms }

function AtomSyncController.Start()
	-- Handle state updates from server
	Packets.SyncAtoms.OnClientEvent:Connect(function(payload)
		syncer:sync(payload)
		if Flags.Development and Flags.LogAtomSync then
			print("Synced atoms", payload)
		end
	end)

	-- Request initial state from server
	Packets.RequestAtoms:Fire()
end

return AtomSyncController
