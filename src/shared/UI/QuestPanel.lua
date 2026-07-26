local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))

local QuestPanel = React.Component:extend("QuestPanel")

local CANVAS_W = 1705
local CANVAS_H = 923

local PANEL_BG = Color3.fromRGB(66, 47, 39)
local PANEL_STROKE = Color3.fromRGB(232, 164, 74)
local ROW_BG = Color3.fromRGB(52, 36, 29)
local TITLE_COLOR = Color3.fromRGB(245, 197, 92)
local DESC_COLOR = Color3.fromRGB(205, 192, 183)
local COIN_TEXT_COLOR = Color3.fromRGB(250, 200, 80)
local EXP_TEXT_COLOR = Color3.fromRGB(205, 160, 255)
local CLAIM_GREEN = Color3.fromRGB(42, 185, 61)
local CLAIM_GREEN_DARK = Color3.fromRGB(10, 59, 18)
local CLOSE_RED = Color3.fromRGB(158, 38, 48)
local SCROLLBAR_COLOR = Color3.fromRGB(236, 222, 195)

local LAYOUT = {
	PanelW = 860,
	PanelH = 560,
	PanelRadius = 26,
	PanelStroke = 4,

	TitleY = 18,
	TitleH = 64,
	TitleMaxSize = 44,

	CloseSize = 56,
	CloseMargin = 18,
	CloseRadius = 14,

	ContentX = 26,
	ContentY = 96,
	ContentBottomPad = 26,

	RowH = 96,
	RowGap = 14,
	RowRadius = 16,

	RowTextX = 22,
	NameY = 16,
	NameH = 36,
	NameW = 300,
	DescY = 56,
	DescH = 26,
	DescW = 300,

	RewardX = 340,
	RewardIconSize = 34,
	RewardGap = 8,
	RewardLabelW = 70,

	ClaimW = 150,
	ClaimH = 52,
	ClaimMarginRight = 40,

	-- Batas ukuran font tiap teks. Naikkan kalau mau teksnya makin besar
	-- (teks pakai TextScaled, jadi angka ini yang jadi plafonnya).
	NameMaxSize = 32,
	DescMaxSize = 20,
	RewardMaxSize = 30,
	ClaimMaxSize = 32,

	ScrollBarThickness = 10,
}

local COIN_ICON_ID = "rbxassetid://104480971227360"
local EXP_ICON_ID = "rbxassetid://119722364907748"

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

local function rewardIcon(imageId, x, rowW, rowH)
	return React.createElement("ImageLabel", {
		AnchorPoint = Vector2.new(0, 0.5),
		Size = scaleSize(LAYOUT.RewardIconSize, LAYOUT.RewardIconSize, rowW, rowH),
		Position = scalePos(x, rowH / 2, rowW, rowH),
		BackgroundTransparency = 1,
		Image = imageId,
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 17,
	})
end

local function rewardLabel(text, color, x, rowW, rowH)
	return React.createElement("TextLabel", {
		AnchorPoint = Vector2.new(0, 0.5),
		Size = scaleSize(LAYOUT.RewardLabelW, LAYOUT.RewardIconSize, rowW, rowH),
		Position = scalePos(x, rowH / 2, rowW, rowH),
		BackgroundTransparency = 1,
		Text = text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = color,
		TextStrokeTransparency = 0.6,
		TextScaled = true,
		Font = Enum.Font.FredokaOne,
		ZIndex = 17,
	}, {
		UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = LAYOUT.RewardMaxSize }),
	})
end

function QuestPanel:init()
	self.panelGroupRef = React.createRef()
	self.panelScaleRef = React.createRef()
end

function QuestPanel:didMount()
	if self.props.Visible then
		self:playPanelIn()
	end
end

function QuestPanel:didUpdate(previousProps)
	if previousProps.Visible ~= self.props.Visible and self.props.Visible then
		self:playPanelIn()
	end
end

function QuestPanel:playPanelIn()
	local group = self.panelGroupRef:getValue()
	local scale = self.panelScaleRef:getValue()

	if not group or not scale then
		return
	end

	group.GroupTransparency = 1
	scale.Scale = 0.85

	TweenService:Create(group, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		GroupTransparency = 0,
	}):Play()

	TweenService:Create(scale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = 1,
	}):Play()
end

function QuestPanel:renderQuestRow(quest, layoutOrder, rowW, listHeight)
	local progress = math.clamp(quest.Progress or 0, 0, quest.Target or 1)
	local target = math.max(quest.Target or 1, 1)
	local isComplete = progress >= target

	local rowH = LAYOUT.RowH

	local actionElement

	if quest.Claimed then
		actionElement = roundedFrame({
			AnchorPoint = Vector2.new(1, 0.5),
			Size = scaleSize(LAYOUT.ClaimW, LAYOUT.ClaimH, rowW, rowH),
			Position = scalePos(rowW - LAYOUT.ClaimMarginRight, rowH / 2, rowW, rowH),
			BackgroundColor3 = CLAIM_GREEN_DARK,
			Radius = 999,
			ZIndex = 18,
		}, {
			Label = React.createElement("ImageLabel", {
				Size = UDim2.fromScale(1, 0.7),
				Position = UDim2.fromScale(0, 0.15),
				BackgroundTransparency = 1,
				Image = "rbxassetid://84501394910904",
				ScaleType = Enum.ScaleType.Fit,
				ZIndex = 19,
			}),
		})
	elseif isComplete then
		actionElement = React.createElement("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Size = scaleSize(LAYOUT.ClaimW, LAYOUT.ClaimH, rowW, rowH),
			Position = scalePos(rowW - LAYOUT.ClaimMarginRight, rowH / 2, rowW, rowH),
			BackgroundColor3 = CLAIM_GREEN,
			BorderSizePixel = 0,
			Text = "Claim",
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextStrokeTransparency = 0.5,
			TextScaled = true,
			Font = Enum.Font.FredokaOne,
			ZIndex = 18,
			[React.Event.Activated] = function()
				if self.props.OnClaimQuest then
					self.props.OnClaimQuest(quest.Id)
				end
			end,
		}, {
			Corner = React.createElement("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			Stroke = React.createElement("UIStroke", {
				Thickness = 2,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = CLAIM_GREEN_DARK,
			}),
			Padding = React.createElement("UIPadding", {
				PaddingTop = UDim.new(0.12, 0),
				PaddingBottom = UDim.new(0.12, 0),
			}),
			UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = LAYOUT.ClaimMaxSize }),
		})
	else
		actionElement = React.createElement("TextLabel", {
			AnchorPoint = Vector2.new(1, 0.5),
			Size = scaleSize(LAYOUT.ClaimW, LAYOUT.ClaimH, rowW, rowH),
			Position = scalePos(rowW - LAYOUT.ClaimMarginRight, rowH / 2, rowW, rowH),
			BackgroundTransparency = 1,
			Text = ("%d/%d"):format(progress, target),
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextStrokeTransparency = 0.4,
			TextScaled = true,
			Font = Enum.Font.FredokaOne,
			ZIndex = 18,
		}, {
			UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = LAYOUT.ClaimMaxSize }),
		})
	end

	local coinX = LAYOUT.RewardX
	local coinLabelX = coinX + LAYOUT.RewardIconSize + LAYOUT.RewardGap
	local expX = coinLabelX + LAYOUT.RewardLabelW + LAYOUT.RewardGap
	local expLabelX = expX + LAYOUT.RewardIconSize + LAYOUT.RewardGap

	return roundedFrame({
		Size = UDim2.fromScale(1, rowH / listHeight),
		LayoutOrder = layoutOrder,
		BackgroundColor3 = ROW_BG,
		Radius = LAYOUT.RowRadius,
		ZIndex = 15,
	}, {
		NameLabel = React.createElement("TextLabel", {
			Size = scaleSize(LAYOUT.NameW, LAYOUT.NameH, rowW, rowH),
			Position = scalePos(LAYOUT.RowTextX, LAYOUT.NameY, rowW, rowH),
			BackgroundTransparency = 1,
			Text = quest.Title or "Quest",
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextStrokeTransparency = 0.5,
			TextScaled = true,
			Font = Enum.Font.FredokaOne,
			ZIndex = 16,
		}, {
			UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = LAYOUT.NameMaxSize }),
		}),

		DescLabel = React.createElement("TextLabel", {
			Size = scaleSize(LAYOUT.DescW, LAYOUT.DescH, rowW, rowH),
			Position = scalePos(LAYOUT.RowTextX, LAYOUT.DescY, rowW, rowH),
			BackgroundTransparency = 1,
			Text = quest.Description or "",
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = DESC_COLOR,
			TextScaled = true,
			Font = Enum.Font.Gotham,
			ZIndex = 16,
		}, {
			UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = LAYOUT.DescMaxSize }),
		}),

		CoinIcon = rewardIcon(COIN_ICON_ID, coinX, rowW, rowH),
		CoinLabel = rewardLabel(tostring(quest.RewardCoins or 0), COIN_TEXT_COLOR, coinLabelX, rowW, rowH),
		ExpIcon = rewardIcon(EXP_ICON_ID, expX, rowW, rowH),
		ExpLabel = rewardLabel(("+%d"):format(quest.RewardXP or 0), EXP_TEXT_COLOR, expLabelX, rowW, rowH),

		Action = actionElement,
	})
end

function QuestPanel:renderQuestList(itemsWidth, itemsHeight)
	local questState = self.props.QuestState or {}
	local quests = questState.Quests or {}

	local items = {
		Layout = React.createElement("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = scalePad(LAYOUT.RowGap, itemsHeight),
		}),
	}

	if #quests == 0 then
		items.Empty = React.createElement("TextLabel", {
			Size = UDim2.fromScale(1, 0.3),
			BackgroundTransparency = 1,
			Text = "Memuat quest hari ini...",
			TextColor3 = DESC_COLOR,
			TextScaled = true,
			Font = Enum.Font.Gotham,
			ZIndex = 16,
		})
	end

	for index, quest in ipairs(quests) do
		items["Quest" .. quest.Id] = self:renderQuestRow(quest, index, itemsWidth, itemsHeight)
	end

	return items
end

function QuestPanel:render()
	local isVisible = self.props.Visible == true

	local PANEL_W, PANEL_H = LAYOUT.PanelW, LAYOUT.PanelH
	local CONTENT_W = PANEL_W - (LAYOUT.ContentX * 2)
	local CONTENT_H = PANEL_H - LAYOUT.ContentY - LAYOUT.ContentBottomPad

	return React.createElement("Frame", {
		Name = "QuestPanel",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 0.5,
		BackgroundColor3 = Color3.fromRGB(0, 0, 0),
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

			PanelGroup = React.createElement("CanvasGroup", {
				ref = self.panelGroupRef,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = scaleSize(PANEL_W, PANEL_H, CANVAS_W, CANVAS_H),
				Position = UDim2.fromScale(0.5, 0.5),
				BackgroundTransparency = 1,
				GroupTransparency = 1,
				ZIndex = 9,
			}, {
				Scale = React.createElement("UIScale", {
					ref = self.panelScaleRef,
					Scale = 0.85,
				}),

				MainPanel = roundedFrame({
					AnchorPoint = Vector2.new(0.5, 0.5),
					Size = UDim2.new(1, -(LAYOUT.PanelStroke * 2), 1, -(LAYOUT.PanelStroke * 2)),
					Position = UDim2.fromScale(0.5, 0.5),
					BackgroundColor3 = PANEL_BG,
					Radius = LAYOUT.PanelRadius,
					ZIndex = 9,
				}, {
					Stroke = React.createElement("UIStroke", {
						Thickness = LAYOUT.PanelStroke,
						Color = PANEL_STROKE,
					}),

					TitleLabel = React.createElement("TextLabel", {
						AnchorPoint = Vector2.new(0.5, 0),
						Size = scaleSize(PANEL_W * 0.5, LAYOUT.TitleH, PANEL_W, PANEL_H),
						Position = scalePos(PANEL_W / 2, LAYOUT.TitleY, PANEL_W, PANEL_H),
						BackgroundTransparency = 1,
						Text = "Quests",
						TextColor3 = TITLE_COLOR,
						TextStrokeTransparency = 0.5,
						TextScaled = true,
						Font = Enum.Font.FredokaOne,
						ZIndex = 31,
					}, {
						UITextSizeConstraint = React.createElement("UITextSizeConstraint", {
							MaxTextSize = LAYOUT.TitleMaxSize,
						}),
					}),

					CloseButton = React.createElement("ImageButton", {
						AnchorPoint = Vector2.new(1, 0),
						Size = scaleSize(LAYOUT.CloseSize, LAYOUT.CloseSize, PANEL_W, PANEL_H),
						Position = scalePos(PANEL_W - LAYOUT.CloseMargin, LAYOUT.CloseMargin, PANEL_W, PANEL_H),
						BackgroundColor3 = CLOSE_RED,
						BorderSizePixel = 0,
						Image = "rbxassetid://112754487055583",	
						ZIndex = 31,
						[React.Event.Activated] = function()
							if self.props.OnClose then
								self.props.OnClose()
							end
						end,
					}, {
						Corner = React.createElement("UICorner", { CornerRadius = UDim.new(0, LAYOUT.CloseRadius) }),
						Padding = React.createElement("UIPadding", {
							PaddingTop = UDim.new(0.18, 0),
							PaddingBottom = UDim.new(0.18, 0),
						}),
					}),

					Content = React.createElement("ScrollingFrame", {
						Size = scaleSize(CONTENT_W, CONTENT_H, PANEL_W, PANEL_H),
						Position = scalePos(LAYOUT.ContentX, LAYOUT.ContentY, PANEL_W, PANEL_H),
						BackgroundTransparency = 1,
						BorderSizePixel = 0,
						CanvasSize = UDim2.fromScale(0, 0),
						AutomaticCanvasSize = Enum.AutomaticSize.Y,
						ScrollBarThickness = LAYOUT.ScrollBarThickness,
						ScrollBarImageColor3 = SCROLLBAR_COLOR,
						ZIndex = 14,
					}, self:renderQuestList(CONTENT_W, CONTENT_H)),
				}),
			}),
		}),
	})
end

return QuestPanel
