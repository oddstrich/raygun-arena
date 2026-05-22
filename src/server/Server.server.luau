local Loader = require(game.ReplicatedStorage.Shared.Loader)
local Services = script.Parent.Services

Loader.Start {
	Services.AtomsSyncService,
}
