local PlotService = {}

local PS = game:GetService("Players")
local CS = game:GetService("CollectionService")
local plots = CS:CreateCollection ".Plot"

PlotService.PlayerPlots = {}

local function TpToPlot(Player:Player)
    local PlotInstance = PlotService.PlayerPlots[Player]
    local PlayerSpawn = PlotInstance:FindFirstChild("PlayerSpawn")
    if PlayerSpawn then
        local character = Player.Character or Player.CharacterAdded:Wait()
        character:PivotTo(PlayerSpawn.CFrame)
    end
end

local function AssignPlot(PlotInstance:Instance, Player:Player)
    PlotInstance:SetAttribute("Owner", Player.UserId)
    PlotService.PlayerPlots[Player] = PlotInstance

    Player.CharacterAdded:Connect(function()
        TpToPlot(Player)
    end)

    if Player.Character then
        TpToPlot(Player)
    end
end

local function OnPlayerAdded(Player:Player)
    local assigned = false
    plots:ForEach(function(PlotInstance: Instance)
        if assigned then return end
        local owner = PlotInstance:GetAttribute("Owner")
        if not owner then
            AssignPlot(PlotInstance, Player)
            assigned = true
        end
    end)
end

local function OnPlayerRemoving(Player:Player)
    local assignedPlot = PlotService.PlayerPlots[Player]

    if assignedPlot then
        assignedPlot:SetAttribute("Owner", nil)
        PlotService.PlayerPlots[Player] = nil
    end
end

PlotService.Start = function()
    PS.PlayerAdded:Connect(OnPlayerAdded)
    PS.PlayerRemoving:Connect(OnPlayerRemoving)
end


return PlotService
