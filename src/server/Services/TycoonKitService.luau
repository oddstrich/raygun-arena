local TycoonKitService = {}

local CS = game:GetService("CollectionService")
local ServerStorage = game.ServerStorage
local tycoonKit: Model

TycoonKitService.Init = function()
    tycoonKit = game.Workspace.TycoonKit
    tycoonKit.Parent = ServerStorage

    local plots = CS:CreateCollection(".Plot")
    plots:ForEach(function(PlotInstance:Instance)
        local plot = PlotInstance :: Model
        local tycoonClone = tycoonKit:Clone()
        tycoonClone:PivotTo(plot:GetPivot())
        tycoonClone.Parent = plot
    end)
end

return TycoonKitService
