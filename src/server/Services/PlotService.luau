local PlotService = {}

local PS = game:GetService("Players")
local CS = game:GetService("CollectionService")

PlotService.PlayerPlots = {}

local function TpToPlot(Player: Player)
    local PlotInstance = PlotService.PlayerPlots[Player]
    if not PlotInstance or not PlotInstance:IsA("Model") then
        return
    end

    local PlayerSpawn = PlotInstance:FindFirstChild("PlayerSpawn")
    if not PlayerSpawn or not PlayerSpawn:IsA("BasePart") then
        return
    end

    local character = Player.Character or Player.CharacterAdded:Wait()
    if character then
        character:PivotTo(PlayerSpawn.CFrame)
    end
end

local function AssignPlot(PlotInstance: Instance, Player: Player)
    if not PlotInstance:IsA("Model") then
        return
    end

    PlotInstance:SetAttribute("Owner", Player.UserId)
    PlotService.PlayerPlots[Player] = PlotInstance

    Player.CharacterAdded:Connect(function()
        TpToPlot(Player)
    end)

    if Player.Character then
        TpToPlot(Player)
    end
end

local function OnPlayerAdded(Player: Player)
    for _, PlotInstance in CS:GetTagged(".Plot") do
        if not PlotInstance:IsA("Model") then
            continue
        end

        local owner = PlotInstance:GetAttribute("Owner")
        if not owner then
            AssignPlot(PlotInstance, Player)
            return
        end
    end
end

local function OnPlayerRemoving(Player: Player)
    local assignedPlot = PlotService.PlayerPlots[Player]

    if assignedPlot then
        assignedPlot:SetAttribute("Owner", nil)
        PlotService.PlayerPlots[Player] = nil
    end
end

PlotService.Start = function()
    PS.PlayerAdded:Connect(OnPlayerAdded)
    PS.PlayerRemoving:Connect(OnPlayerRemoving)

    for _, Player in PS:GetPlayers() do
        OnPlayerAdded(Player)
    end
end

return PlotService
