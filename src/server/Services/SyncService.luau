local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Charm = require(ReplicatedStorage.Packages.charm)
local CharmSync = require(ReplicatedStorage.Packages.charmSync)

local Packets = require(ReplicatedStorage.Shared.Packets)
local Signals = require(ReplicatedStorage.Shared.Signals)

local server = CharmSync.server
local computed = Charm.computed

local SyncService = {}

SyncService.Start = function()
	Players.PlayerRemoving:Connect(function(player)
		server.removeClient(player)
	end)

	server.connect(function(player, updates)
		Packets.SyncSignals:FireClient(player, updates)
	end)

	-- Keys must match the ones SyncController registers.
	Packets.RequestSignals.OnServerEvent:Connect(function(player)
		server.addSignalsToClient(player, {
			[`player-{player.UserId}`] = computed(function()
				return Signals.getPlayerStates()[player.UserId] or Signals.createDefaultPlayerState()
			end),
			-- Server-wide, so it is not keyed by UserId: every client gets the
			-- same value under the same key.
			seed = Signals.getSeed,
		})
	end)
end

return SyncService
