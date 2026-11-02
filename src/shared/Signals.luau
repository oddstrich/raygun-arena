local Charm = require(game.ReplicatedStorage.Packages.charm)

local signal = Charm.signal

export type PlayerState = {
	coins: number,
}

local function createDefaultPlayerState(): PlayerState
	return {
		coins = 0,
	}
end

--- Server-wide: every client receives it under the same key (see SyncService).
local getSeed, setSeed = signal(51)

--- Server-only map of every player's state, keyed by UserId. Whoever writes an
--- entry also clears it on PlayerRemoving. Each client only receives its own
--- entry, into `Personal.getState`.
local getPlayerStates, setPlayerStates = signal({} :: { [number]: PlayerState })

--- Client-side copy of the local player's entry in `getPlayerStates`.
local getPersonalState, setPersonalState = signal(createDefaultPlayerState())

return {
	createDefaultPlayerState = createDefaultPlayerState,

	getSeed = getSeed,
	setSeed = setSeed,
	getPlayerStates = getPlayerStates,
	setPlayerStates = setPlayerStates,

	Personal = {
		getState = getPersonalState,
		setState = setPersonalState,
	},
}
