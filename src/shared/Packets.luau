local Packet = require(game.ReplicatedStorage.Shared.Packet)

local Packets = {}

-- Charm Sync Packets
Packets.RequestSignals = Packet "RequestSignals"
Packets.SyncSignals = Packet("SyncSignals", Packet.Any)

-- Messages
Packets.ShowMessage = Packet("ShowMessage", Packet.String, Packet.Color3)

return Packets
