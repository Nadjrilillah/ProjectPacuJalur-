local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))

local QTEResultPopup = React.Component:extend("QTEResultPopup")

local POPUP_POSITION = UDim2.fromScale(0.5, 0.28)
local POPUP_POSITION_START = UDim2.fromScale(0.5, 0.30)
local POPUP_POSITION_END = UDim2.fromScale(0.5, 0.24)

local RESULT_STYLE = {
	Perfect = {
		Image = "rbxassetid://102711661419292",
		Size = UDim2.fromOffset(230, 58),
		Text = "PERFECT",
		Color = Color3.fromRGB(255, 215, 0),
	},

	Great = {
		Image = "rbxassetid://72404253285538",
		Size = UDim2.fromOffset(190, 50),
		Text = "GREAT",
		Color = Color3.fromRGB(80, 200, 80),
	},

	Miss = {
		Image = "rbxassetid://136872632327278",
		Size = UDim2.fromOffset(170, 48),
		Text = "MISS",
		Color = Color3.fromRGB(220, 60, 60),
	},
}

local function isValidImage(image)
	return typeof(image) == "string" and image ~= "" and image ~= "rbxassetid://0"
end

function QTEResultPopup:init()
	self.groupRef = React.createRef()
	self.scaleRef = React.createRef()
end

function QTEResultPopup:didMount()
	self:play()
end

function QTEResultPopup:didUpdate(previousProps)
	if previousProps.Token ~= self.props.Token then
		self:play()
	end
end

function QTEResultPopup:play()
	local group = self.groupRef:getValue()
	local scale = self.scaleRef:getValue()

	if not group or not scale then
		return
	end

	group.GroupTransparency = 1
	group.Position = POPUP_POSITION_START
	scale.Scale = 0.65

	TweenService:Create(group, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		GroupTransparency = 0,
		Position = POPUP_POSITION,
	}):Play()

	TweenService:Create(scale, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = 1,
	}):Play()

	task.delay(0.32, function()
		if not group then
			return
		end

		TweenService:Create(group, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			GroupTransparency = 1,
			Position = POPUP_POSITION_END,
		}):Play()
	end)
end

function QTEResultPopup:render()
	local result = self.props.Result

	if not result or result == "" then
		return nil
	end

	local style = RESULT_STYLE[result] or RESULT_STYLE.Great


	local content
	if isValidImage(style.Image) then
		content = React.createElement("ImageLabel", {
			Size = UDim2.fromScale(1.3, 1.3),
			BackgroundTransparency = 1,
			Image = style.Image,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 81,
		})
	else
		content = React.createElement("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = style.Text or tostring(result),
			TextScaled = true,
			Font = Enum.Font.GothamBold,
			TextColor3 = style.Color or Color3.fromRGB(255, 255, 255),
			TextStrokeTransparency = 0.2,
			ZIndex = 81,
		}, {
			Stroke = React.createElement("UIStroke", {
				Thickness = 2,
				Color = Color3.fromRGB(20, 18, 24),
			}),
		})
	end

	return React.createElement("ScreenGui", {
		Name = "QTEResultPopupGui",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		DisplayOrder = 60,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, {
		Group = React.createElement("CanvasGroup", {
			ref = self.groupRef,
			Size = style.Size,
			Position = POPUP_POSITION,
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			GroupTransparency = 1,
			ZIndex = 80,
		}, {
			Scale = React.createElement("UIScale", {
				ref = self.scaleRef,
				Scale = 0.65,
			}),

			Content = content,
		}),
	})
end

return QTEResultPopup
