local vide = require(game.ReplicatedStorage.Packages.vide)
local create  = vide.create
local source = vide.source
local action = vide.action

local textStyling = function()
    return {
        TextSize = 24,
        AutomaticSize = Enum.AutomaticSize.XY,
        create "UIPadding" {
            PaddingLeft = UDim.new(0, 10),
            PaddingRight = UDim.new(0, 10),
            PaddingTop = UDim.new(0, 5),
            PaddingBottom = UDim.new(0, 5),
        }
    }
end

return {
    vide = vide,
    story = function()
        local seed = source(51)

        local textBox = create "TextBox" {
            Text = function()
                return seed()
            end,
            textStyling()
        }

        return create "Frame" {
            AutomaticSize = Enum.AutomaticSize.XY,
            BackgroundTransparency = 1,

            create "UIListLayout" {
                FillDirection = Enum.FillDirection.Horizontal,
                Padding = UDim.new(0, 10),
            },

            action(function()
                textBox:GetPropertyChangedSignal("Text"):Connect(function()
                    local newSeed = tonumber(textBox.Text)
                    if newSeed then
                        seed(newSeed)
                    end
                end)
            end),

            textBox,

            create "TextLabel" {
                Text = function()
                    return seed()
                end,
                textStyling(),
                BackgroundTransparency = 0.5
            },
        }
    end
}