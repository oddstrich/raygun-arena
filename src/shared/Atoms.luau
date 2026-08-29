--[[
	Reactive state shared between the server and clients.

	- `Shared` atoms are replicated to every client under the same key.
	- `Player` atoms hold a `{ [Player]: T }` map. Each client only receives
	  its own entry, and reads it the same way the server does:
	  `Atoms.Player.Data()[player]`.

	Replication is handled by AtomsSyncService (server) and
	AtomSyncController (client); adding an atom here is enough to sync it.
]]
local Charm = require(game.ReplicatedStorage.Packages.charm)

local atom = Charm.atom

export type Atom<T> = Charm.Atom<T>

export type PlayerData = {
	Coins: number,
}

local Atoms = {
	Shared = {
		Seed = atom(51),
	},

	Player = {
		Data = atom({} :: { [Player]: PlayerData }),
	},
}

-- Key a player atom is synced under. Per-player signals need a key unique to
-- that player so they don't collide across clients.
function Atoms.playerKey(name: string, player: Player): string
	return `{name}@{player.UserId}`
end

return Atoms
