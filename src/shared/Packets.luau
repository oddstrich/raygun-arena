local Packet = require(game.ReplicatedStorage.Shared.Packet)

local Packets = {}

-- Charm Sync Packets
Packets.RequestAtoms = Packet "RequestAtoms"
Packets.SyncAtoms = Packet("SyncAtoms", Packet.Any)

return Packets
