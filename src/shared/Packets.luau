local Packet = require(game.ReplicatedStorage.Shared.Packet)

local Packets = {}

-- Charm Sync Packets
Packets.RequestSignals = Packet "RequestSignals"
Packets.SyncSignals = Packet("SyncSignals", Packet.Any)

-- Messages
Packets.ShowMessage = Packet("ShowMessage", Packet.String, Packet.Color3)

Packets.ArenaShot = Packet("ArenaShot", Packet.Vector3F32, Packet.Vector3F32, Packet.Vector3F32)
Packets.ArenaPulse = Packet("ArenaPulse", Packet.Vector3F32, Packet.Vector3F32)
Packets.ArenaUpdate = Packet("ArenaUpdate", Packet.Any)

Packets.ArenaRespawn = Packet "ArenaRespawn"
return Packets
