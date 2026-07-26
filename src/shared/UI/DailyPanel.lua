local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))

local DailyPanel = React.Component:extend("DailyPanel")

local CANVAS_W = 1705
local CANVAS_H = 923

local GOLD_COLOR = Color3.fromRGB(255, 196, 40)
local GREEN_COLOR = Color3.fromRGB(50, 196, 96)
local GREY_COLOR = Color3.fromRGB(90, 96, 110)
local PANEL_BG = Color3.fromRGB(10, 16, 28)
local ROW_BG = Color3.fromRGB(17, 29, 51)
local STROKE_COLOR = Color3.fromRGB(40, 56, 88)
local ACCENT_BLUE = Color3.fromRGB(53, 121, 232)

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

local function goldIcon(size, layoutOrder)
	return circleFrame({
		Size = size,
		LayoutOrder = layoutOrder,
		BackgroundColor3 = GOLD_COLOR,
		ZIndex = 32,
	}, {
		Stroke = React.createElement("UIStroke", {
			Thickness = 2,
			Color = Color3.fromRGB(150, 98, 8),
		}),
		Label = React.createElement("TextLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "🪙",
			TextScaled = true,
			ZIndex = 33,
		}, {
			Padding = React.createElement("UIPadding", {
				PaddingTop = UDim.new(0.14, 0),
				PaddingBottom = UDim.new(0.14, 0),
				PaddingLeft = UDim.new(0.14, 0),
				PaddingRight = UDim.new(0.14, 0),
			}),
		}),
	})
end

function DailyPanel:init()
	self:setState({
		Tab = "Quest",
	})
end

function DailyPanel:setTab(tab)
	if self.state.Tab == tab then
		return
	end

	self:setState({ Tab = tab })

	if self.props.OnTabChange then
		self.props.OnTabChange(tab)
	end
end

function DailyPanel:renderTabButton(label, icon, tab, layoutOrder, tabWidth, badge)
	local selected = self.state.Tab == tab

	local children = {
		Corner = React.createElement("UICorner", {
			CornerRadius = UDim.new(0, 8),
		}),
		Padding = React.createElement("UIPadding", {
			PaddingLeft = scalePad(10, tabWidth),
			PaddingRight = scalePad(10, tabWidth),
		}),
		UITextSizeConstraint = React.createElement("UITextSizeConstraint", {
			MaxTextSize = 22,
		}),
	}

	if badge then
		children.Badge = circleFrame({
			Size = UDim2.fromScale(0.16, 0.5),
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, -0.12),
			BackgroundColor3 = Color3.fromRGB(224, 58, 58),
			ZIndex = 23,
		}, {
			Stroke = React.createElement("UIStroke", {
				Thickness = 2,
				Color = Color3.fromRGB(120, 20, 20),
			}),
		})
	end

	return React.createElement("TextButton", {
		Size = UDim2.fromScale(1, 1),
		LayoutOrder = layoutOrder,
		BackgroundColor3 = selected and ACCENT_BLUE or Color3.fromRGB(15, 26, 46),
		BorderSizePixel = 0,
		Text = icon .. "  " .. label,
		TextScaled = true,
		Font = Enum.Font.GothamBlack,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextStrokeTransparency = 0.4,
		ZIndex = 21,
		[React.Event.Activated] = function()
			self:setTab(tab)
		end,
	}, children)
end


function DailyPanel:renderQuestRow(quest, layoutOrder, rowWidth, rowHeight, listHeight)
	local progress = math.clamp(quest.Progress or 0, 0, quest.Target or 1)
	local target = math.max(quest.Target or 1, 1)
	local ratio = progress / target
	local isComplete = progress >= target

	local ACTION_W, ACTION_H = 128, 46
	local actionElement

	if quest.Claimed then
		actionElement = circleFrame({
			Size = UDim2.fromScale(ACTION_H / ACTION_W, 1),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			BackgroundColor3 = GREEN_COLOR,
			ZIndex = 24,
		}, {
			Check = React.createElement("TextLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Text = "✓",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextScaled = true,
				Font = Enum.Font.GothamBlack,
				ZIndex = 25,
			}),
		})
	elseif isComplete then
		actionElement = React.createElement("TextButton", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = GREEN_COLOR,
			BorderSizePixel = 0,
			Text = "KLAIM",
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextScaled = true,
			TextStrokeTransparency = 0.4,
			Font = Enum.Font.GothamBlack,
			ZIndex = 24,
			[React.Event.Activated] = function()
				if self.props.OnClaimQuest then
					self.props.OnClaimQuest(quest.Id)
				end
			end,
		}, {
			Corner = React.createElement("UICorner", { CornerRadius = UDim.new(0, 8) }),
			UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 16 }),
		})
	else
		actionElement = roundedFrame({
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = GREY_COLOR,
			Radius = 8,
			ZIndex = 24,
		}, {
			Label = React.createElement("TextLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Text = ("%d/%d"):format(progress, target),
				TextColor3 = Color3.fromRGB(230, 230, 230),
				TextScaled = true,
				TextStrokeTransparency = 0.4,
				Font = Enum.Font.GothamBlack,
				ZIndex = 25,
			}, {
				UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 16 }),
			}),
		})
	end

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

		Thumb = roundedFrame({
			Size = scaleSize(70, 70, rowWidth, rowHeight),
			Position = scalePos(9, 9, rowWidth, rowHeight),
			BackgroundColor3 = Color3.fromRGB(30, 42, 68),
			Radius = 8,
			ZIndex = 16,
		}, {
			Icon = React.createElement("TextLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Text = quest.Icon or "📋",
				TextScaled = true,
				ZIndex = 17,
			}, {
				Padding = React.createElement("UIPadding", {
					PaddingTop = UDim.new(0.16, 0),
					PaddingBottom = UDim.new(0.16, 0),
					PaddingLeft = UDim.new(0.16, 0),
					PaddingRight = UDim.new(0.16, 0),
				}),
			}),
		}),

		NameLabel = React.createElement("TextLabel", {
			Size = scaleSize(rowWidth - 300, 24, rowWidth, rowHeight),
			Position = scalePos(94, 10, rowWidth, rowHeight),
			BackgroundTransparency = 1,
			Text = quest.Title or "Quest",
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextScaled = true,
			Font = Enum.Font.GothamBlack,
			ZIndex = 16,
		}, {
			UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 18 }),
		}),

		DescLabel = React.createElement("TextLabel", {
			Size = scaleSize(rowWidth - 300, 20, rowWidth, rowHeight),
			Position = scalePos(94, 34, rowWidth, rowHeight),
			BackgroundTransparency = 1,
			Text = quest.Description or "",
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromRGB(170, 182, 204),
			TextScaled = true,
			Font = Enum.Font.Gotham,
			ZIndex = 16,
		}, {
			UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 14 }),
		}),

		ProgressBg = roundedFrame({
			Size = scaleSize(rowWidth - 300, 10, rowWidth, rowHeight),
			Position = scalePos(94, 62, rowWidth, rowHeight),
			BackgroundColor3 = Color3.fromRGB(35, 48, 74),
			Radius = 5,
			ZIndex = 16,
		}, {
			Fill = roundedFrame({
				Size = UDim2.fromScale(ratio, 1),
				BackgroundColor3 = isComplete and GREEN_COLOR or ACCENT_BLUE,
				Radius = 5,
				ZIndex = 17,
			}),
		}),

		RewardRow = React.createElement("Frame", {
			Size = scaleSize(rowWidth - 300, 16, rowWidth, rowHeight),
			Position = scalePos(94, 76, rowWidth, rowHeight),
			BackgroundTransparency = 1,
			ZIndex = 16,
		}, {
			Layout = React.createElement("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				SortOrder = Enum.SortOrder.LayoutOrder,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 6),
			}),
			CoinIcon = goldIcon(UDim2.fromOffset(14, 14), 1),
			CoinLabel = React.createElement("TextLabel", {
				Size = UDim2.fromOffset(50, 16),
				LayoutOrder = 2,
				BackgroundTransparency = 1,
				Text = tostring(quest.RewardCoins or 0),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = GOLD_COLOR,
				TextScaled = true,
				Font = Enum.Font.GothamBold,
				ZIndex = 17,
			}),
			XPLabel = React.createElement("TextLabel", {
				Size = UDim2.fromOffset(70, 16),
				LayoutOrder = 3,
				BackgroundTransparency = 1,
				Text = ("+%d XP"):format(quest.RewardXP or 0),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = Color3.fromRGB(140, 200, 255),
				TextScaled = true,
				Font = Enum.Font.GothamBold,
				ZIndex = 17,
			}),
		}),

		Action = React.createElement("Frame", {
			Size = scaleSize(ACTION_W, ACTION_H, rowWidth, rowHeight),
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale((rowWidth - 14) / rowWidth, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 20,
		}, {
			Content = actionElement,
		}),
	})
end

function DailyPanel:renderQuestList(itemsWidth, itemsHeight)
	local questState = self.props.QuestState or {}
	local quests = questState.Quests or {}

	local rowHeight = 96
	local rowGap = 10

	local items = {
		Layout = React.createElement("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = scalePad(rowGap, itemsHeight),
		}),
	}

	if #quests == 0 then
		items.Empty = React.createElement("TextLabel", {
			Size = UDim2.fromScale(1, 0.3),
			BackgroundTransparency = 1,
			Text = "Memuat quest hari ini...",
			TextColor3 = Color3.fromRGB(170, 182, 204),
			TextScaled = true,
			Font = Enum.Font.Gotham,
			ZIndex = 16,
		})
	end

	for index, quest in ipairs(quests) do
		items["Quest" .. quest.Id] = self:renderQuestRow(quest, index, itemsWidth, rowHeight, itemsHeight)
	end

	return items
end


function DailyPanel:renderRewardCard(entry, layoutOrder, cardWidth, streak, claimedToday, nextStreakDay)
	local isClaimed = entry.Day <= streak and (entry.Day < streak or claimedToday)
	local isNext = entry.Day == nextStreakDay and not (isClaimed and claimedToday and entry.Day == streak)
	isNext = entry.Day == nextStreakDay

	local bg = Color3.fromRGB(17, 29, 51)
	local strokeColor = STROKE_COLOR
	local strokeThickness = 1

	if isClaimed then
		bg = Color3.fromRGB(20, 40, 30)
	end

	if isNext and not claimedToday then
		strokeColor = GOLD_COLOR
		strokeThickness = 2
	end

	local footer

	if isClaimed then
		footer = React.createElement("TextLabel", {
			Size = UDim2.fromScale(1, 0.22),
			BackgroundTransparency = 1,
			Text = "✓ DIKLAIM",
			TextColor3 = GREEN_COLOR,
			TextScaled = true,
			Font = Enum.Font.GothamBlack,
			ZIndex = 17,
		}, {
			UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 12 }),
		})
	elseif isNext then
		footer = React.createElement("TextLabel", {
			Size = UDim2.fromScale(1, 0.22),
			BackgroundTransparency = 1,
			Text = claimedToday and "DIKLAIM HARI INI" or "HARI INI",
			TextColor3 = GOLD_COLOR,
			TextScaled = true,
			Font = Enum.Font.GothamBlack,
			ZIndex = 17,
		}, {
			UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 12 }),
		})
	else
		footer = React.createElement("TextLabel", {
			Size = UDim2.fromScale(1, 0.22),
			BackgroundTransparency = 1,
			Text = "TERKUNCI",
			TextColor3 = Color3.fromRGB(140, 150, 168),
			TextScaled = true,
			Font = Enum.Font.GothamBold,
			ZIndex = 17,
		}, {
			UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 12 }),
		})
	end

	return roundedFrame({
		Size = UDim2.fromScale(1, 1),
		LayoutOrder = layoutOrder,
		BackgroundColor3 = bg,
		Radius = 10,
		ZIndex = 15,
	}, {
		Stroke = React.createElement("UIStroke", {
			Thickness = strokeThickness,
			Color = strokeColor,
		}),

		DayLabel = React.createElement("TextLabel", {
			Size = UDim2.fromScale(1, 0.2),
			Position = UDim2.fromScale(0, 0.06),
			BackgroundTransparency = 1,
			Text = "HARI " .. tostring(entry.Day),
			TextColor3 = Color3.fromRGB(200, 210, 226),
			TextScaled = true,
			Font = Enum.Font.GothamBlack,
			ZIndex = 16,
		}, {
			UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 13 }),
		}),

		Icon = React.createElement("TextLabel", {
			Size = UDim2.fromScale(0.55, 0.32),
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.26),
			BackgroundTransparency = 1,
			Text = entry.Icon or "🪙",
			TextScaled = true,
			ZIndex = 16,
		}),

		CoinLabel = React.createElement("TextLabel", {
			Size = UDim2.fromScale(1, 0.16),
			Position = UDim2.fromScale(0, 0.6),
			BackgroundTransparency = 1,
			Text = tostring(entry.Coins or 0),
			TextColor3 = GOLD_COLOR,
			TextScaled = true,
			Font = Enum.Font.GothamBlack,
			ZIndex = 16,
		}, {
			UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 15 }),
		}),

		XPLabel = React.createElement("TextLabel", {
			Size = UDim2.fromScale(1, 0.14),
			Position = UDim2.fromScale(0, 0.76),
			BackgroundTransparency = 1,
			Text = ("+%d XP"):format(entry.XP or 0),
			TextColor3 = Color3.fromRGB(140, 200, 255),
			TextScaled = true,
			Font = Enum.Font.GothamBold,
			ZIndex = 16,
		}, {
			UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 12 }),
		}),

		Footer = React.createElement("Frame", {
			Size = UDim2.fromScale(1, 0.22),
			Position = UDim2.fromScale(0, 0.92),
			BackgroundTransparency = 1,
			ZIndex = 16,
		}, { Label = footer }),
	})
end

function DailyPanel:renderRewardTab(contentWidth, contentHeight)
	local rewardState = self.props.RewardState or {}
	local cycle = rewardState.Cycle or {}
	local streak = rewardState.Streak or 0
	local claimedToday = rewardState.ClaimedToday == true
	local nextStreakDay = rewardState.NextStreakDay or 1

	local GRID_W, GRID_H = contentWidth, 300
	local CARD_GAP = 10
	local COLUMNS = 4
	local cardWidth = (GRID_W - (CARD_GAP * (COLUMNS - 1))) / COLUMNS

	local cards = {
		Layout = React.createElement("UIGridLayout", {
			CellSize = UDim2.fromOffset(cardWidth, 118),
			CellPadding = UDim2.fromOffset(CARD_GAP, CARD_GAP),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}

	for index, entry in ipairs(cycle) do
		cards["Day" .. entry.Day] = self:renderRewardCard(entry, index, cardWidth, streak, claimedToday, nextStreakDay)
	end

	local claimLabel = "KLAIM HADIAH HARI INI"

	if claimedToday then
		claimLabel = "SUDAH DIKLAIM HARI INI"
	end

	return React.createElement("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 14,
	}, {
		StreakLabel = React.createElement("TextLabel", {
			Size = UDim2.fromScale(1, 0.05),
			BackgroundTransparency = 1,
			Text = ("🔥 Streak login: %d hari"):format(streak),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextScaled = true,
			Font = Enum.Font.GothamBlack,
			ZIndex = 15,
		}, {
			UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 20 }),
		}),

		Grid = React.createElement("Frame", {
			Size = UDim2.new(1, 0, 0, GRID_H),
			Position = UDim2.fromScale(0, 0.08),
			BackgroundTransparency = 1,
			ZIndex = 14,
		}, cards),

		ClaimButton = React.createElement("TextButton", {
			Size = UDim2.fromScale(1, 0.13),
			Position = UDim2.fromScale(0, 0.86),
			BackgroundColor3 = claimedToday and GREY_COLOR or GREEN_COLOR,
			BorderSizePixel = 0,
			Text = claimLabel,
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextScaled = true,
			TextStrokeTransparency = 0.4,
			Font = Enum.Font.GothamBlack,
			ZIndex = 15,
			Active = not claimedToday,
			[React.Event.Activated] = function()
				if claimedToday then
					return
				end

				if self.props.OnClaimDailyReward then
					self.props.OnClaimDailyReward()
				end
			end,
		}, {
			Corner = React.createElement("UICorner", { CornerRadius = UDim.new(0, 12) }),
			UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 20 }),
		}),
	})
end


function DailyPanel:render()
	local isVisible = self.props.Visible == true
	local tab = self.state.Tab

	local questState = self.props.QuestState or {}
	local quests = questState.Quests or {}
	local questReadyCount = 0

	for _, quest in ipairs(quests) do
		if not quest.Claimed and (quest.Progress or 0) >= (quest.Target or 1) then
			questReadyCount += 1
		end
	end

	local rewardState = self.props.RewardState or {}
	local rewardReady = rewardState.ClaimedToday == false and rewardState.Cycle ~= nil and #rewardState.Cycle > 0

	local TOPBAR_W, TOPBAR_H = 670, 76
	local PANEL_W = 670
	local PANEL_H = CANVAS_H - 116

	local TABROW_W, TABROW_H = PANEL_W - 24, 54
	local TABROW_GAP = 6
	local TAB_W = (TABROW_W - TABROW_GAP) / 2

	local CONTENT_W = PANEL_W - 24
	local CONTENT_H = PANEL_H - 96

	return React.createElement("Frame", {
		Name = "DailyPanel",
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

			TopBar = React.createElement("Frame", {
				Size = scaleSize(TOPBAR_W, TOPBAR_H, CANVAS_W, CANVAS_H),
				Position = scalePos(CANVAS_W - TOPBAR_W - 20, 20, CANVAS_W, CANVAS_H),
				BackgroundTransparency = 1,
				ZIndex = 30,
			}, {
				Layout = React.createElement("UIListLayout", {
					FillDirection = Enum.FillDirection.Horizontal,
					SortOrder = Enum.SortOrder.LayoutOrder,
					HorizontalAlignment = Enum.HorizontalAlignment.Right,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = scalePad(16, TOPBAR_W),
				}),

				TitleLabel = React.createElement("TextLabel", {
					Size = scaleSize(280, 60, TOPBAR_W, TOPBAR_H),
					LayoutOrder = 1,
					BackgroundTransparency = 1,
					Text = "📅 DAILY",
					TextXAlignment = Enum.TextXAlignment.Left,
					TextColor3 = Color3.fromRGB(255, 255, 255),
					TextScaled = true,
					Font = Enum.Font.GothamBlack,
					ZIndex = 31,
				}, {
					UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 28 }),
				}),

				CloseButton = React.createElement("ImageButton", {
					Size = scaleSize(60, 60, TOPBAR_W, TOPBAR_H),
					LayoutOrder = 2,
					BackgroundColor3 = Color3.fromRGB(214, 40, 40),
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					Image = "rbxassetid://112754487055583",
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

			MainPanel = roundedFrame({
				Size = scaleSize(PANEL_W, PANEL_H, CANVAS_W, CANVAS_H),
				Position = scalePos(CANVAS_W - PANEL_W - 20, 108, CANVAS_W, CANVAS_H),
				BackgroundColor3 = PANEL_BG,
				Radius = 16,
				ZIndex = 9,
			}, {
				Stroke = React.createElement("UIStroke", {
					Thickness = 1,
					Color = STROKE_COLOR,
				}),

				TabRow = React.createElement("Frame", {
					Size = scaleSize(TABROW_W, TABROW_H, PANEL_W, PANEL_H),
					Position = scalePos(12, 12, PANEL_W, PANEL_H),
					BackgroundTransparency = 1,
					ZIndex = 20,
				}, {
					Layout = React.createElement("UIListLayout", {
						FillDirection = Enum.FillDirection.Horizontal,
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = scalePad(TABROW_GAP, TABROW_W),
					}),

					QuestTab = React.createElement("Frame", {
						Size = UDim2.fromScale(TAB_W / TABROW_W, 1),
						LayoutOrder = 1,
						BackgroundTransparency = 1,
					}, {
						Button = self:renderTabButton("QUEST", "📋", "Quest", 1, TAB_W, questReadyCount > 0),
					}),

					RewardTab = React.createElement("Frame", {
						Size = UDim2.fromScale(TAB_W / TABROW_W, 1),
						LayoutOrder = 2,
						BackgroundTransparency = 1,
					}, {
						Button = self:renderTabButton("HADIAH", "🎁", "Reward", 2, TAB_W, rewardReady),
					}),
				}),

				Content = React.createElement("Frame", {
					Size = scaleSize(CONTENT_W, CONTENT_H, PANEL_W, PANEL_H),
					Position = scalePos(12, 84, PANEL_W, PANEL_H),
					BackgroundTransparency = 1,
					ZIndex = 12,
				}, {
					QuestList = React.createElement("ScrollingFrame", {
						Size = UDim2.fromScale(1, 1),
						BackgroundTransparency = 1,
						BorderSizePixel = 0,
						CanvasSize = UDim2.new(0, 0, 0, 0),
						AutomaticCanvasSize = Enum.AutomaticSize.Y,
						ScrollBarThickness = 6,
						ScrollBarImageColor3 = Color3.fromRGB(90, 130, 200),
						Visible = tab == "Quest",
						ZIndex = 14,
					}, self:renderQuestList(CONTENT_W, CONTENT_H)),

					RewardTabContent = React.createElement("Frame", {
						Size = UDim2.fromScale(1, 1),
						BackgroundTransparency = 1,
						Visible = tab == "Reward",
						ZIndex = 14,
					}, { Body = self:renderRewardTab(CONTENT_W, CONTENT_H) }),
				}),
			}),

			Message = React.createElement("TextLabel", {
				Size = scaleSize(PANEL_W, 22, CANVAS_W, CANVAS_H),
				Position = scalePos(CANVAS_W - PANEL_W - 20, CANVAS_H - 24, CANVAS_W, CANVAS_H),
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

return DailyPanel
