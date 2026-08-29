local Players = game:GetService("Players")

local Atoms = require(game.ReplicatedStorage.Shared.Atoms)
local CharmSync = require(game.ReplicatedStorage.Packages.charmSync)
local Flags = require(game.ReplicatedStorage.Shared.Flags)
local Packets = require(game.ReplicatedStorage.Shared.Packets)

local client = CharmSync.client
local localPlayer = Players.LocalPlayer

local AtomSyncController = {}

-- The server only sends this client's entry of a player atom. Store it under
-- the local player so it's read the same way as on the server.
local function playerAtomSetter<T>(playerAtom: Atoms.Atom<{ [Player]: T }>)
	return function(update: T | (T) -> T)
		return playerAtom(function(map)
			local copy = table.clone(map)
			copy[localPlayer] = if type(update) == "function" then update(map[localPlayer]) else update
			return copy
		end)
	end
end

local function signalsToReceive(): { [string]: (any) -> any }
	local signals: { [string]: (any) -> any } = table.clone(Atoms.Shared)

	for name, playerAtom in Atoms.Player do
		signals[Atoms.playerKey(name, localPlayer)] = playerAtomSetter(playerAtom)
	end

	return signals
end

function AtomSyncController.Init()
	client.addSignals(signalsToReceive())
end

function AtomSyncController.Start()
	Packets.SyncAtoms.OnClientEvent:Connect(function(payloads)
		client.patch(payloads)

		if Flags.Development and Flags.LogAtomSync then
			print("Synced atoms", payloads)
		end
	end)

	Packets.RequestAtoms:Fire()
end

return AtomSyncController
