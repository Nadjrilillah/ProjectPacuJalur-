local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))

local Countdown = React.Component:extend("Countdown")

local POSITION = UDim2.fromScale(0.5, 0.32)

local VALUE_STYLE = {
	["3"] = {
		Text = "3",
		Color = Color3.fromRGB(255, 226, 120),
		Size = UDim2.fromOffset(160, 160),
	},
	["2"] = {
		Text = "2",
		Color = Color3.fromRGB(255, 200, 96),
		Size = UDim2.fromOffset(160, 160),
	},
	["1"] = {
		Text = "1",
		Color = Color3.fromRGB(255, 168, 72),
		Size = UDim2.fromOffset(160, 160),
	},
	["GO"] = {
		Text = "GO!",
		Color = Color3.fromRGB(120, 235, 120),
		Size = UDim2.fromOffset(300, 150),
	},
}

local DEFAULT_STYLE = {
	Color = Color3.fromRGB(255, 226, 120),
	Size = UDim2.fromOffset(200, 160),
}

local function getStyle(value)
	local style = VALUE_STYLE[value]

	if style then
		return style
	end

	return {
		Text = tostring(value),
		Color = DEFAULT_STYLE.Color,
		Size = DEFAULT_STYLE.Size,
	}
end

function Countdown:init()
	self.groupRef = React.createRef()
	self.scaleRef = React.createRef()
end

function Countdown:didMount()
	self:play()
end

function Countdown:didUpdate(previousProps)
	if previousProps.Token ~= self.props.Token then
		self:play()
	end
end
function Countdown:play()
	local group = self.groupRef:getValue()
	local scale = self.scaleRef:getValue()

	if not group or not scale then
		return
	end

	group.GroupTransparency = 1
	scale.Scale = 0.4

	TweenService:Create(group, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		GroupTransparency = 0,
	}):Play()

	TweenService:Create(scale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = 1,
	}):Play()
end

function Countdown:render()
	local value = self.props.Value
	if value == nil or value == "" then
		return nil
	end

	local style = getStyle(value)

	return React.createElement("ScreenGui", {
		Name = "CountdownGui",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 55,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, {
		Group = React.createElement("CanvasGroup", {
			ref = self.groupRef,
			Size = style.Size,
			Position = POSITION,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			GroupTransparency = 1,
			ZIndex = 70,
		}, {
			Scale = React.createElement("UIScale", {
				ref = self.scaleRef,
				Scale = 0.4,
			}),

			Label = React.createElement("TextLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Text = style.Text or tostring(value),
				TextColor3 = style.Color or DEFAULT_STYLE.Color,
				TextScaled = true,
				TextStrokeTransparency = 0.15,
				FontFace = Font.new(
					"rbxasset://fonts/families/Fondamento.json",
					Enum.FontWeight.Bold,
					Enum.FontStyle.Italic
				),
				ZIndex = 71,
			}, {
				Stroke = React.createElement("UIStroke", {
					Thickness = 3,
					Color = Color3.fromRGB(40, 30, 18),
				}),
			}),
		}),
	})
end

return Countdown
