--- The stack of transient notification lines near the bottom of the screen.
---
--- Each message is a GradientBanner sized by its text. The banner has automatic
--- Y sizing, so scaling a message's text up from nothing grows its banner from
--- nothing too: a new entry pushes the older ones upward instead of appearing
--- on top of them. Newest sits at the bottom.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local vide = require(ReplicatedStorage.Packages.vide)
local videCharm = require(ReplicatedStorage.Packages.videCharm)
local videRipple = require(ReplicatedStorage.Packages["vide-ripple"])
local GradientBanner = require(ReplicatedStorage.Shared.Components.GradientBanner)

local create = vide.create
local indexes = vide.indexes
local effect = vide.effect
local useSpring = videRipple.useSpring

export type Message = {
	--- Rising per message. Doubles as the layout order, so the newest line sits
	--- at the bottom of the stack.
	order: number,
	text: string,
	--- Tint for the line's text. Set by whoever sent the message.
	color: Color3?,
}

--- How wide the stack is allowed to get before text wraps.
local LIST_WIDTH = 620
--- Bottom of the stack, measured from the bottom of the screen. Keeps the list
--- inside the lower third without colliding with the money display.
local BOTTOM_INSET = 0.1
local TEXT_SIZE = 30
--- Used when a message arrives without a colour of its own.
local DEFAULT_TEXT_COLOR = Color3.fromRGB(255, 255, 255)
--- Vertical breathing room inside a banner at full size.
local PADDING = 6
--- Space between stacked banners, so the gradients read as separate lines.
--- Carried by each entry's own wrapper rather than by the layout, so it scales
--- in and out along with the banner it belongs to.
local GAP = 8
--- Banners never go fully opaque; the world stays readable behind them.
local MINIMUM_TRANSPARENCY = 0.5

local ENTER_SPRING = { frequency = 4, dampingRatio = 0.85 }
local EXIT_SPRING = { frequency = 3.5, dampingRatio = 1 }
--- Long enough for the exit spring to settle before the entry is dropped.
local EXIT_DURATION = 0.5

export type Props = {
	--- Keyed by a stable id rather than an array, so expiring an older message
	--- does not re-key the newer ones and restart their animations.
	getMessages: () -> { [string]: Message },
}

local function MessageEntry(getMessage: () -> Message, isPresent: () -> boolean)
	local visibility, spring = useSpring(0, ENTER_SPRING)

	effect(function()
		if isPresent() then
			spring:setGoal(1, ENTER_SPRING)
		else
			spring:setGoal(0, EXIT_SPRING)
		end
	end)

	local message = getMessage()

	local banner = GradientBanner {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		-- Padding scales with the entry too, so the banner grows from genuinely
		-- nothing instead of popping in at its padded minimum height.
		PaddingTop = function()
			return UDim.new(0, math.round(PADDING * visibility()))
		end,
		PaddingBottom = function()
			return UDim.new(0, math.round(PADDING * visibility()))
		end,
		Transparency = function()
			-- Fades between invisible and the floor rather than to 0, so a
			-- settled banner still lets the game show through.
			return 1 - (1 - MINIMUM_TRANSPARENCY) * visibility()
		end,

		create "TextLabel" {
			Name = "Message",
			-- The label carries the height the banner sizes itself to, so the
			-- text scaling up from zero is what makes the banner grow.
			Size = function()
				return UDim2.new(1, 0, 0, math.round(TEXT_SIZE * visibility()))
			end,
			BackgroundTransparency = 1,
			FontFace = Font.fromName("FredokaOne"),
			Text = message.text,
			TextColor3 = message.color or DEFAULT_TEXT_COLOR,
			TextScaled = true,
			TextTransparency = function()
				return 1 - visibility()
			end,

			create "UIStroke" {
				Color = Color3.fromRGB(0, 0, 0),
				Thickness = 2,
				Transparency = function()
					return 1 - visibility()
				end,
			},
		},
	}

	-- The gap lives on a wrapper rather than on the list layout, so it scales
	-- in with the entry: an arriving banner does not claim its spacing before
	-- it has any height of its own.
	return create "Frame" {
		Name = "MessageSlot",
		LayoutOrder = message.order,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,

		create "UIPadding" {
			PaddingBottom = function()
				return UDim.new(0, math.round(GAP * visibility()))
			end,
		},

		banner,
	}
end

local function MessageList(props: Props)
	local messages = videCharm.useSignalState(props.getMessages)

	return create "Frame" {
		Name = "MessageList",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1 - BOTTOM_INSET, 0),
		Size = UDim2.fromOffset(LIST_WIDTH, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 20,

		create "UIListLayout" {
			FillDirection = Enum.FillDirection.Vertical,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			-- Bottom-anchored growth: the stack extends upward as it fills, so
			-- the newest banner stays put and the older ones ride up.
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			SortOrder = Enum.SortOrder.LayoutOrder,
			-- The gap rides on each entry's own scaled padding instead, so a
			-- banner animating in does not claim its spacing before it exists.
			Padding = UDim.new(0, 0),
		},

		indexes(messages, function(getMessage, _key, isPresent)
			return MessageEntry(getMessage, isPresent), EXIT_DURATION
		end),
	}
end

return MessageList
