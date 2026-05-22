local Atoms = require(game.ReplicatedStorage.Shared.Atoms)
local Packets = require(game.ReplicatedStorage.Shared.Packets)
local CharmSync = require(game.ReplicatedStorage.Packages.charmSync)

local AtomSyncController = {}

local syncer = CharmSync.client { atoms = Atoms }

function AtomSyncController.Start()
	-- Handle state updates from server
	Packets.SyncAtoms.OnClientEvent:Connect(function(payload)
		syncer:sync(payload)
		print("Synced atoms", payload)
	end)

	-- Request initial state from server
	Packets.RequestAtoms:Fire()
end

return AtomSyncController
