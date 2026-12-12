export type Control = { key: string, name: string }
export type Ability = { icon: string?, key: string, name: string, image: string?, ready: boolean?, count: number? }
export type Slot = { name: string, image: string?, charge: number, selected: boolean }
export type Marker = { letter: string, label: string, owner: string?, position: Vector2 }
export type FeedEntry = {
	attacker: string,
	target: string,
	image: string?,
	localElimination: boolean?,
	localDeath: boolean?,
}
export type Match = { blue: number, red: number, seconds: number, mode: string, objectives: { [string]: string } }
export type Progress = { level: number, current: number, target: number }
export type Capture = { label: string, progress: number }
export type Elimination = { target: string, reward: number, image: string? }

export type State = {
	match: Match?,
	capture: Capture?,
	markers: { Marker },
	reticle: boolean,
	dead: boolean?,
	spectating: boolean?,
	streak: number,
	streakImage: string?,
	abilities: { Ability },
	loadout: { Slot },
	controls: { Control },
	xp: Progress?,
	currency: number?,
	currencyImage: string?,
	reward: number?,
	feed: { FeedEntry },
	elimination: Elimination?,
}

local desktopControls: { Control } = {
	{ key = "LMB", name = "Shoot" },
	{ key = "RMB", name = "Aim" },
	{ key = "C", name = "Slide" },
}

local function new(): State
	return {
		markers = {},
		reticle = true,
		streak = 0,
		abilities = {},
		loadout = { { name = "RAYGUN", charge = 1, selected = true } },
		controls = desktopControls,
		feed = {},
	}
end

return { new = new, desktopControls = desktopControls }
