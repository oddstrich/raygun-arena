local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CharmSync = require(ReplicatedStorage.Packages.charmSync)

local Flags = require(ReplicatedStorage.Shared.Flags)
local Packets = require(ReplicatedStorage.Shared.Packets)
local Signals = require(ReplicatedStorage.Shared.Signals)

local client = CharmSync.client
local player = Players.LocalPlayer

local SyncController = {}

SyncController.Start = function()
	-- Keys must match the ones SyncService sends.
	client.addSignals({
		[`player-{player.UserId}`] = Signals.Personal.setState,
		seed = Signals.setSeed,
	})

	Packets.SyncSignals.OnClientEvent:Connect(function(updates)
		client.patch(updates)
		if Flags.Development and Flags.LogSignalSync then
			print("Synced signals", updates)
		end
	end)

	Packets.RequestSignals:Fire()
end

return SyncController
