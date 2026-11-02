local vide = require(game.ReplicatedStorage.Packages.vide)
local create = vide.create

type Value<T> = T | (() -> T)

export type Props = {
    --- Standard Vide child slots: `GradientBanner { props..., childA, childB }`.
    [number]: Instance,
    --- `Height` keeps the standalone banner convenient; `Size` and
    --- `AutomaticSize` let a caller instead wrap auto-sized content.
    Height: UDim?,
    Size: Value<UDim2>?,
    AutomaticSize: Value<Enum.AutomaticSize>?,
    FadeEnd: number?,
    PaddingTop: Value<UDim>?,
    PaddingBottom: Value<UDim>?,
    --- Overall background transparency, which may be reactive.
    Transparency: Value<number>?,
    ZIndex: Value<number>?,
    --- Kept for compatibility with callers that already use a named list.
    Children: { Instance }?,
}

local function getChildren(props: Props): { Instance }
    local children = {}

    for index = 1, #props do
        table.insert(children, props[index])
    end

    if props.Children then
        for _, child in props.Children do
            table.insert(children, child)
        end
    end

    return children
end

return function(props: Props)
    local height = props.Height or UDim.new(0, 0)
    local children = getChildren(props)

    return create "Frame" {
        Name = "GradientBanner",
        Size = props.Size or UDim2.new(UDim.new(1, 0), height),
        AutomaticSize = props.AutomaticSize or Enum.AutomaticSize.Y,
        BackgroundTransparency = props.Transparency or 0,
        BorderSizePixel = 0,
        ZIndex = props.ZIndex,

        create "UIGradient" {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(0,0,0)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(0,0,0)),
            }),
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(props.FadeEnd or 0.2, 0),
                NumberSequenceKeypoint.new(1 - (props.FadeEnd or 0.2), 0),
                NumberSequenceKeypoint.new(1, 1),
            }),
        },

        create "UIPadding" {
            PaddingTop = props.PaddingTop or UDim.new(0, 20),
            PaddingBottom = props.PaddingBottom or UDim.new(0, 20),
        },

        table.unpack(children),
    }
end
