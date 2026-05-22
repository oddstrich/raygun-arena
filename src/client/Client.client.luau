if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Loader = require(game.ReplicatedStorage.Shared.Loader)
local Controllers = script.Parent.Controllers

Loader.Start {
	Controllers.AtomSyncController,
}
