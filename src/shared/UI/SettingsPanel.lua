local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))

local SettingsPanel = React.Component:extend("SettingsPanel")

local CANVAS_W = 1705
local CANVAS_H = 923

local GREEN_COLOR = Color3.fromRGB(50, 196, 96)
local GREY_COLOR = Color3.fromRGB(90, 96, 110)
local PANEL_BG = Color3.fromRGB(10, 16, 28)
local ROW_BG = Color3.fromRGB(17, 29, 51)
local STROKE_COLOR = Color3.fromRGB(40, 56, 88)

local function scalePos(x, y, parentW, parentH)
	return UDim2.fromScale(x / parentW, y / parentH)
end

local function scaleSize(w, h, parentW, parentH)
	return UDim2.fromScale(w / parentW, h / parentH)
end

local function scalePad(px, axisSize)
	return UDim.new(px / axisSize, 0)
end

local function roundedFrame(props, children)
	props.BorderSizePixel = 0
	children = children or {}

	children.Corner = React.createElement("UICorner", {
		CornerRadius = UDim.new(0, props.Radius or 8),
	})

	props.Radius = nil
	return React.createElement("Frame", props, children)
end

local function circleFrame(props, children)
	props.BorderSizePixel = 0
	children = children or {}

	children.Corner = React.createElement("UICorner", {
		CornerRadius = UDim.new(0.5, 0),
	})

	return React.createElement("Frame", props, children)
end

function SettingsPanel:renderToggleRow(icon, label, enabled, onToggle, layoutOrder, rowWidth, rowHeight, listHeight)
	local TOGGLE_W, TOGGLE_H = 64, 32
	local KNOB_SIZE = 24
	local KNOB_PAD = (TOGGLE_H - KNOB_SIZE) / 2

	return roundedFrame({
		Size = UDim2.fromScale(1, rowHeight / listHeight),
		LayoutOrder = layoutOrder,
		BackgroundColor3 = ROW_BG,
		Radius = 10,
		ZIndex = 15,
	}, {
		Stroke = React.createElement("UIStroke", {
			Thickness = 1,
			Color = STROKE_COLOR,
		}),

		Icon = React.createElement("TextLabel", {
			Size = scaleSize(48, 48, rowWidth, rowHeight),
			Position = scalePos(16, (rowHeight - 48) / 2, rowWidth, rowHeight),
			BackgroundTransparency = 1,
			Text = icon,
			TextScaled = true,
			ZIndex = 16,
		}),

		Label = React.createElement("TextLabel", {
			Size = scaleSize(rowWidth - 220, 30, rowWidth, rowHeight),
			Position = scalePos(76, (rowHeight - 30) / 2, rowWidth, rowHeight),
			BackgroundTransparency = 1,
			Text = label,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextScaled = true,
			Font = Enum.Font.GothamBlack,
			ZIndex = 16,
		}, {
			UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 20 }),
		}),

		Toggle = React.createElement("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Size = scaleSize(TOGGLE_W, TOGGLE_H, rowWidth, rowHeight),
			Position = scalePos(rowWidth - 16, rowHeight / 2, rowWidth, rowHeight),
			BackgroundColor3 = enabled and GREEN_COLOR or GREY_COLOR,
			BorderSizePixel = 0,
			Text = "",
			ZIndex = 16,
			[React.Event.Activated] = function()
				if onToggle then
					onToggle(not enabled)
				end
			end,
		}, {
			Corner = React.createElement("UICorner", { CornerRadius = UDim.new(0.5, 0) }),

			Knob = circleFrame({
				AnchorPoint = Vector2.new(enabled and 1 or 0, 0.5),
				Size = UDim2.fromScale(KNOB_SIZE / TOGGLE_W, KNOB_SIZE / TOGGLE_H),
				Position = enabled and UDim2.fromScale(1 - (KNOB_PAD / TOGGLE_W), 0.5)
					or UDim2.fromScale(KNOB_PAD / TOGGLE_W, 0.5),
				BackgroundColor3 = Color3.fromRGB(255, 255, 255),
				ZIndex = 17,
			}),
		}),
	})
end

function SettingsPanel:renderBody(contentWidth, contentHeight)
	local settings = self.props.Settings or {}
	local musicEnabled = settings.MusicEnabled
	local sfxEnabled = settings.SfxEnabled

	if musicEnabled == nil then
		musicEnabled = true
	end

	if sfxEnabled == nil then
		sfxEnabled = true
	end

	local ROW_H = 90
	local ROW_GAP = 14
	local LIST_H = (ROW_H * 2) + ROW_GAP

	return {
		Layout = React.createElement("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = scalePad(ROW_GAP, contentHeight),
		}),

		MusicRow = self:renderToggleRow("🎵", "MUSIK", musicEnabled, function(newEnabled)
			if self.props.OnToggleMusic then
				self.props.OnToggleMusic(newEnabled)
			end
		end, 1, contentWidth, ROW_H, LIST_H),

		SfxRow = self:renderToggleRow("🔊", "EFEK SUARA", sfxEnabled, function(newEnabled)
			if self.props.OnToggleSfx then
				self.props.OnToggleSfx(newEnabled)
			end
		end, 2, contentWidth, ROW_H, LIST_H),
	}
end

function SettingsPanel:render()
	local isVisible = self.props.Visible == true

	local PANEL_W, PANEL_H = 670, 330
	local MARGIN = 20

	local HEADER_W, HEADER_H = PANEL_W - 24, 60
	local CONTENT_W = PANEL_W - 24
	local CONTENT_H = PANEL_H - HEADER_H - 36

	return React.createElement("Frame", {
		Name = "SettingsPanel",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = isVisible,
		ZIndex = 5,
	}, {
		CanvasWrap = React.createElement("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 5,
		}, {
			AspectRatio = React.createElement("UIAspectRatioConstraint", {
				AspectRatio = CANVAS_W / CANVAS_H,
				AspectType = Enum.AspectType.FitWithinMaxSize,
			}),

			MainPanel = roundedFrame({
				AnchorPoint = Vector2.new(1, 0.5),
				Size = scaleSize(PANEL_W, PANEL_H, CANVAS_W, CANVAS_H),
				Position = scalePos(CANVAS_W - MARGIN, CANVAS_H / 2, CANVAS_W, CANVAS_H),
				BackgroundColor3 = PANEL_BG,
				Radius = 16,
				ZIndex = 9,
			}, {
				Stroke = React.createElement("UIStroke", {
					Thickness = 1,
					Color = STROKE_COLOR,
				}),

				Header = React.createElement("Frame", {
					Size = scaleSize(HEADER_W, HEADER_H, PANEL_W, PANEL_H),
					Position = scalePos(12, 12, PANEL_W, PANEL_H),
					BackgroundTransparency = 1,
					ZIndex = 30,
				}, {
					Layout = React.createElement("UIListLayout", {
						FillDirection = Enum.FillDirection.Horizontal,
						SortOrder = Enum.SortOrder.LayoutOrder,
						HorizontalAlignment = Enum.HorizontalAlignment.Right,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Padding = scalePad(16, HEADER_W),
					}),

					TitleLabel = React.createElement("TextLabel", {
						Size = scaleSize(280, HEADER_H, HEADER_W, HEADER_H),
						LayoutOrder = 1,
						BackgroundTransparency = 1,
						Text = "⚙️ PENGATURAN",
						TextXAlignment = Enum.TextXAlignment.Left,
						TextColor3 = Color3.fromRGB(255, 255, 255),
						TextScaled = true,
						Font = Enum.Font.GothamBlack,
						ZIndex = 31,
					}, {
						UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 26 }),
					}),

					CloseButton = React.createElement("TextButton", {
						Size = scaleSize(HEADER_H, HEADER_H, HEADER_W, HEADER_H),
						LayoutOrder = 2,
						BackgroundColor3 = Color3.fromRGB(214, 40, 40),
						BorderSizePixel = 0,
						Text = "✕",
						TextColor3 = Color3.fromRGB(255, 255, 255),
						TextScaled = true,
						Font = Enum.Font.GothamBlack,
						ZIndex = 31,
						[React.Event.Activated] = function()
							if self.props.OnClose then
								self.props.OnClose()
							end
						end,
					}, {
						Corner = React.createElement("UICorner", { CornerRadius = UDim.new(0, 12) }),
					}),
				}),

				Content = React.createElement("Frame", {
					Size = scaleSize(CONTENT_W, CONTENT_H, PANEL_W, PANEL_H),
					Position = scalePos(12, HEADER_H + 24, PANEL_W, PANEL_H),
					BackgroundTransparency = 1,
					ZIndex = 12,
				}, self:renderBody(CONTENT_W, CONTENT_H)),
			}),

			Message = React.createElement("TextLabel", {
				AnchorPoint = Vector2.new(1, 0),
				Size = scaleSize(PANEL_W, 22, CANVAS_W, CANVAS_H),
				Position = scalePos(CANVAS_W - MARGIN, CANVAS_H / 2 + PANEL_H / 2 + 8, CANVAS_W, CANVAS_H),
				BackgroundTransparency = 1,
				Text = self.props.Message or "",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextStrokeTransparency = 0.3,
				TextScaled = true,
				Font = Enum.Font.GothamBold,
				ZIndex = 31,
			}, {
				UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 16 }),
			}),
		}),
	})
end

return SettingsPanel
