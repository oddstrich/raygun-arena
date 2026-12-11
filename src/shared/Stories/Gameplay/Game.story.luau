local ReplicatedStorage = game:GetService "ReplicatedStorage"
local Vide = require(ReplicatedStorage.Packages.vide)
local Game = require(ReplicatedStorage.Shared.Components.GameplayHud)
local Fixture = require(script.Parent.Fixture)

return {
	vide = Vide,
	story = function()
		return Vide.create "Frame" {
			Name = "GamePreview",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(52, 61, 87),
			Game(function()
				return Fixture.demo
			end),
		}
	end,
}
