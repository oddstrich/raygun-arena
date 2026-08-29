local Players = game:GetService("Players")

local Atoms = require(game.ReplicatedStorage.Shared.Atoms)
local Charm = require(game.ReplicatedStorage.Packages.charm)
local CharmSync = require(game.ReplicatedStorage.Packages.charmSync)
local Packets = require(game.ReplicatedStorage.Shared.Packets)

local server = CharmSync.server

local AtomsSyncService = {}

-- Packet serializes tables key-by-key, so Charm doesn't need to work around
-- RemoteEvent's sparse-array limitations.
CharmSync.config.fixArrays = false

-- Every shared atom, plus a computed view of the player's own entry in each
-- player atom. Only the player's entry is ever sent to them.
--
-- Built once per player: charm-sync identifies a subscription by key *and*
-- signal, so re-requesting must hand back the same computeds.
local playerSignals: { [Player]: { [string]: () -> any } } = {}

local function signalsForPlayer(player: Player): { [string]: () -> any }
	local signals = playerSignals[player]
	if signals then
		return signals
	end

	signals = table.clone(Atoms.Shared)

	for name, playerAtom in Atoms.Player do
		signals[Atoms.playerKey(name, player)] = Charm.computed(function()
			return playerAtom()[player]
		end)
	end

	playerSignals[player] = signals
	return signals
end

-- Drop a player's entry from every player atom once they leave
local function clearPlayer(player: Player)
	Charm.batch(function()
		for _, playerAtom in Atoms.Player do
			playerAtom(function(map)
				if map[player] == nil then
					return map
				end
				local copy = table.clone(map)
				copy[player] = nil
				return copy
			end)
		end
	end)
end

function AtomsSyncService.Start()
	-- Clients ask for state once they're ready. The next sync sends them a
	-- full snapshot, then only deltas.
	Packets.RequestAtoms.OnServerEvent:Connect(function(player)
		server.addSignalsToClient(player, signalsForPlayer(player))
	end)

	Players.PlayerRemoving:Connect(function(player)
		server.removeClient(player)
		playerSignals[player] = nil
		clearPlayer(player)
	end)

	server.connect(function(player, payloads)
		Packets.SyncAtoms:FireClient(player, payloads)
	end)
end

return AtomsSyncService
