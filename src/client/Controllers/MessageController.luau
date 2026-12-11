--- Holds the notification lines currently on screen.
---
--- The server decides what is worth saying; this controller only owns how long
--- a line stays. MessageList renders whatever is in the table, so expiring an
--- entry here is what starts its fade.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Charm = require(ReplicatedStorage.Packages.charm)
local Packets = require(ReplicatedStorage.Shared.Packets)
local Vide = require(ReplicatedStorage.Packages.vide)
local MessageList = require(ReplicatedStorage.Shared.Components.MessageList)

--- How long a message sits at full opacity before it is dropped.
local LIFETIME = 3
--- Beyond this the oldest lines are dropped early, so a burst cannot push the
--- stack off the top of the screen.
local MAXIMUM_SHOWN = 4

local MessageController = {}

local getMessages, setMessages = Charm.signal({} :: { [string]: MessageList.Message })
local nextOrder = 0

MessageController.getMessages = getMessages

local function remove(key: string)
	local current = getMessages()
	if current[key] == nil then
		return
	end

	local remaining = table.clone(current)
	remaining[key] = nil
	setMessages(remaining)
end

--- Drops the oldest entries until at most `MAXIMUM_SHOWN` remain. They fade out
--- the same way an expiring message does.
local function trim(entries: { [string]: MessageList.Message })
	local keys = {}
	for key in entries do
		table.insert(keys, key)
	end

	if #keys <= MAXIMUM_SHOWN then
		return entries
	end

	table.sort(keys, function(a, b)
		return entries[a].order < entries[b].order
	end)

	for index = 1, #keys - MAXIMUM_SHOWN do
		entries[keys[index]] = nil
	end
	return entries
end

--- Puts a line on screen for `LIFETIME` seconds. Public so client-side systems
--- can surface something without a round trip to the server. `color` defaults
--- to white, matching what the server sends when it does not pick one.
function MessageController.show(text: string, color: Color3?)
	nextOrder += 1
	local key = tostring(nextOrder)

	local updated = table.clone(getMessages())
	updated[key] = {
		order = nextOrder,
		text = text,
		color = color or Color3.fromRGB(255, 255, 255),
	}
	setMessages(trim(updated))

	task.delay(LIFETIME, function()
		remove(key)
	end)
end

function MessageController.Start()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	Vide.mount(function()
		return Vide.create "ScreenGui" {
			Name = "Messages",
			ResetOnSpawn = false,
			IgnoreGuiInset = true,

			MessageList { getMessages = getMessages },
		}
	end, playerGui)

	Packets.ShowMessage.OnClientEvent:Connect(function(text: string, color: Color3)
		MessageController.show(text, color)
	end)
end

return MessageController
