local Packet = require(game.ReplicatedStorage.Shared.Packet)

local Packets = {}

-- Charm Sync: client asks for state, server replies with `{ SyncPayload }`
Packets.RequestAtoms = Packet "RequestAtoms"
Packets.SyncAtoms = Packet("SyncAtoms", Packet.Any)

return Packets
