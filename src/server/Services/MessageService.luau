--- Sends short notification lines to a player's on-screen message list.
---
--- Deliberately thin: the server decides *when* something is worth saying and
--- what it says, the client owns stacking, timing and fade. Other services
--- reach this through `_G.MessageService`.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Packets = require(ReplicatedStorage.Shared.Packets)

local MessageService = {}

--- Plain white, for lines that are not reporting success or failure.
local DEFAULT_COLOR = Color3.fromRGB(255, 255, 255)

--- Handy shared tints so callers agree on what good and bad news look like.
MessageService.Colors = {
	Default = DEFAULT_COLOR,
	Good = Color3.fromRGB(90, 235, 130),
	Bad = Color3.fromRGB(255, 120, 110),
}

--- Lines sent from more than one place, kept here so the wording stays in step.
MessageService.Text = {
	CannotAfford = "Not enough money!",
}

--- Shows `text` to a single player, tinted `color` (white by default). Empty
--- text is ignored so a caller that builds a line from missing data cannot
--- flash a blank banner.
function MessageService.send(player: Player, text: string, color: Color3?)
	if text == "" then
		return
	end

	Packets.ShowMessage:FireClient(player, text, color or DEFAULT_COLOR)
end

return MessageService
