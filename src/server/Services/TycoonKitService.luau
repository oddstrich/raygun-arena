local TycoonKitService = {}

local CS = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

TycoonKitService.Init = function()
    local tycoonKit = Workspace:FindFirstChild("TycoonKit")
    if not tycoonKit or not tycoonKit:IsA("Model") then
        return
    end

    tycoonKit.Parent = ServerStorage

    for _, PlotInstance in CS:GetTagged(".Plot") do
        if not PlotInstance:IsA("Model") then
            continue
        end

        local tycoonClone = tycoonKit:Clone()
        tycoonClone:PivotTo(PlotInstance:GetPivot())
        tycoonClone.Parent = PlotInstance
    end
end

return TycoonKitService
