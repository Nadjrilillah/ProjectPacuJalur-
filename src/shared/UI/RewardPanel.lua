local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))
local Emitter2DField = require(script.Parent:WaitForChild("Emitter2DField"))

local RewardPanel = React.Component:extend("RewardPanel")

local VFX_FOLDER_NAME = "VFX"

local function findSharedVFXTemplate(name)
	local vfxFolder = ReplicatedStorage:FindFirstChild(VFX_FOLDER_NAME)
	return vfxFolder and vfxFolder:FindFirstChild(name)
end

local CANVAS_W = 1705
local CANVAS_H = 923

local GOLD_COLOR = Color3.fromRGB(255, 196, 40)
local GREEN_COLOR = Color3.fromRGB(50, 196, 96)
local GREY_COLOR = Color3.fromRGB(90, 96, 110)
local PANEL_BG = Color3.fromRGB(10, 16, 28)
local STROKE_COLOR = Color3.fromRGB(40, 56, 88)

local CARD_BG = Color3.fromRGB(155, 154, 151)
local CARD_BG_CLAIMED = Color3.fromRGB(188, 190, 196)
local CARD_BG_LOCKED = Color3.fromRGB(40, 40, 41)
local CARD_TEXT = Color3.fromRGB(250, 250, 249)
local CARD_STROKE = Color3.fromRGB(255, 255, 254)
local SPECIAL_BG = Color3.fromRGB(120, 84, 196)
local SPECIAL_STROKE = Color3.fromRGB(180, 150, 235)

local SPECIAL_GRADIENT_COLORS = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 40, 165)),
	ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 70, 190)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(120, 84, 220)),
	ColorSequenceKeypoint.new(0.75, Color3.fromRGB(60, 210, 255)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(23, 240, 229)),
})

local CLAIM_GLOW_COLORS = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 230, 110)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255)),
})

local CLAIM_BUTTON_GRADIENT = {
	Ready = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(31, 240, 48)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(11, 161, 48)),
	}),
	Claimed = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(165, 168, 176)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 113, 122)),
	}),
	Locked = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(125, 130, 142)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(72, 76, 88)),
	}),
}

local REWARD_BACKGROUND_IMAGE_ID = "rbxassetid://101336565897421"

local CARD_SCALE = 0.8

local function isValidImage(image)
	return typeof(image) == "string" and image ~= "" and image ~= "rbxassetid://0"
end

local function scalePos(x, y, parentW, parentH)
	return UDim2.fromScale(x / parentW, y / parentH)
end

local function scaleSize(w, h, parentW, parentH)
	return UDim2.fromScale(w / parentW, h / parentH)
end

local function scalePad(px, axisSize)
	return UDim.new(px / axisSize, 0)
end

local function startOutlinePulse(stroke, minThickness, maxThickness)
	if not stroke then
		return
	end

	stroke.Thickness = minThickness

	TweenService:Create(
		stroke,
		TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Thickness = maxThickness }
	):Play()
end

local function startSpinningGradient(gradient, duration)
	if not gradient then
		return
	end

	TweenService:Create(
		gradient,
		TweenInfo.new(duration or 2.4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1, false),
		{ Rotation = 360 }
	):Play()
end

local function startShineSweep(shine)
	if not shine then
		return
	end

	shine.Position = UDim2.new(-0.5, 0, -0.5, 0)

	TweenService:Create(
		shine,
		TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, false, 0.9),
		{ Position = UDim2.new(1.5, 0, -0.5, 0) }
	):Play()
end

local function renderClaimShine()
	return React.createElement("Frame", {
		Size = UDim2.new(0.28, 0, 2, 0),
		Rotation = 25,
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
		ZIndex = 22,
		ref = function(instance)
			if instance then
				startShineSweep(instance)
			end
		end,
	}, {
		Fade = React.createElement("UIGradient", {
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(0.5, 0.4),
				NumberSequenceKeypoint.new(1, 1),
			}),
		}),
	})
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

local function imageFrame(props, children)
	children = children or {}

	local radius = props.Radius
	local image = props.Image
	local imageScaleType = props.ImageScaleType or Enum.ScaleType.Crop
	local sliceCenter = props.SliceCenter

	props.Radius = nil
	props.Image = nil
	props.ImageScaleType = nil
	props.SliceCenter = nil
	props.BorderSizePixel = 0
	props.BackgroundColor3 = props.BackgroundColor3 or Color3.fromRGB(10, 16, 28)

	children.Corner = React.createElement("UICorner", {
		CornerRadius = UDim.new(0, radius or 8),
	})

	if isValidImage(image) then
		children.Art = React.createElement("ImageLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ScaleType = imageScaleType,
			SliceCenter = sliceCenter,
			Image = image,
			ZIndex = 1,
		})
	end

	return React.createElement("Frame", props, children)
end

local COIN_ICON_ID = "rbxassetid://104480971227360"
local EXP_ICON_ID = "rbxassetid://119722364907748"

local CHECK_ICON_ID = "rbxassetid://84501394910904"
local LOCK_ICON_ID = "rbxassetid://18276446000"

local function coinIcon(size, layoutOrder, extraProps)
	local props = {
		Size = size,
		LayoutOrder = layoutOrder,
		BackgroundColor3 = GOLD_COLOR,
		BackgroundTransparency = 1,
		ZIndex = 17,
	}

	if extraProps then
		for key, value in pairs(extraProps) do
			props[key] = value
		end
	end

	return circleFrame(props, {
		Icon = React.createElement("ImageLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = COIN_ICON_ID,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 18,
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

local function expIcon(size, layoutOrder, extraProps)
	local props = {
		Size = size,
		LayoutOrder = layoutOrder,
		BackgroundColor3 = Color3.fromRGB(53, 121, 232),
		BackgroundTransparency = 1,
		ZIndex = 17,
	}

	if extraProps then
		for key, value in pairs(extraProps) do
			props[key] = value
		end
	end

	return circleFrame(props, {
		Icon = React.createElement("ImageLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = EXP_ICON_ID,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 18,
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

local function badgeMark(image, fallbackText, fallbackMaxSize)
	if isValidImage(image) then
		return React.createElement("ImageLabel", {
			Size = UDim2.fromScale(1, 1),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.49, 0.2),
			BackgroundTransparency = 1,
			Image = image,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 23,
		})
	end

	return React.createElement("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = fallbackText,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextScaled = true,
		Font = Enum.Font.GothamBlack,
		ZIndex = 23,
	}, fallbackMaxSize and {
		UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = fallbackMaxSize }),
	} or nil)
end

local function statusBadge(isClaimed, isLocked)
	if isClaimed then
		return circleFrame({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1.2, -0.1),
			Size = UDim2.fromScale(0.4, 0.5),
			BackgroundColor3 = GREY_COLOR,
			BackgroundTransparency = 1,
			ZIndex = 22,
		}, {
			Mark = badgeMark(CHECK_ICON_ID, "✓"),
		})
	end

	if isLocked then
		return circleFrame({
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1.2, -0.1),
			Size = UDim2.fromScale(0.4, 0.5),
			BackgroundColor3 = GREY_COLOR,
			BackgroundTransparency = 1,
			ZIndex = 22,
		}, {
			Mark = badgeMark(LOCK_ICON_ID, "🔒", 12),
		})
	end

	return nil
end

function RewardPanel:renderRewardCard(entry, layoutOrder, streak, claimedToday, nextStreakDay)
	local isClaimed = entry.Day <= streak and (entry.Day < streak or claimedToday)
	local isNext = entry.Day == nextStreakDay
	local isLocked = not isClaimed and not isNext

	local bg = CARD_BG

	if isClaimed then
		bg = CARD_BG_CLAIMED
	elseif isLocked then
		bg = CARD_BG_LOCKED
	end

	local strokeColor = CARD_STROKE
	local strokeThickness = 1

	if isNext and not claimedToday then
		strokeColor = GOLD_COLOR
		strokeThickness = 3
	end

	local claimColor = GREEN_COLOR
	local claimText = "KLAIM"
	local claimActive = isNext and not claimedToday
	local claimGradient = CLAIM_BUTTON_GRADIENT.Ready

	if isClaimed then
		claimColor = GREY_COLOR
		claimText = "DIKLAIM"
		claimGradient = CLAIM_BUTTON_GRADIENT.Claimed
	elseif isLocked then
		claimColor = GREY_COLOR
		claimText = "TERKUNCI"
		claimGradient = CLAIM_BUTTON_GRADIENT.Locked
	end

	return React.createElement("Frame", {
		Size = UDim2.fromScale(1, 1),
		LayoutOrder = layoutOrder,
		BackgroundTransparency = 1,
		ZIndex = 15,
	}, {
		CardBody = roundedFrame({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(CARD_SCALE, 0.8),
			BackgroundColor3 = bg,
			Radius = 12,
			ZIndex = 15,
		}, {
			Stroke = React.createElement("UIStroke", {
				Thickness = strokeThickness,
				Color = strokeColor,
				ref = claimActive and function(instance)
					if instance then
						startOutlinePulse(instance, strokeThickness, strokeThickness + 3)
					end
				end or nil,
			}, claimActive and {
				Glow = React.createElement("UIGradient", {
					Color = CLAIM_GLOW_COLORS,
					Rotation = 0,
					ref = function(instance)
						if instance then
							startSpinningGradient(instance, 1.6)
						end
					end,
				}),
			} or nil),

			Icon = coinIcon(UDim2.fromScale(0.6, 0.42), nil, {
				AnchorPoint = Vector2.new(0.5, 0.8),
				Position = UDim2.fromScale(0.5, 0.5),
				ZIndex = 20,
			}),

			DayLabel = React.createElement("TextLabel", {
				Size = UDim2.fromScale(1, 0.15),
				Position = UDim2.fromScale(0, 0),
				BackgroundTransparency = 1,
				Text = "Day " .. tostring(entry.Day),
				TextColor3 = CARD_TEXT,
				TextStrokeTransparency = 0,
				TextScaled = true,
				Font = Enum.Font.GothamBlack,
				ZIndex = 21,
			}, {
				UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 15 }),
			}),

			CoinLabel = React.createElement("TextLabel", {
				Size = UDim2.fromScale(1, 0.2),
				Position = UDim2.fromScale(0, 0.55),
				BackgroundTransparency = 1,
				Text = "x" .. tostring(entry.Coins or 0),
				TextColor3 = CARD_TEXT,
				TextScaled = true,
				Font = Enum.Font.GothamBlack,
				ZIndex = 16,
			}, {
				UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 16 }),
				Stroke = React.createElement("UIStroke", {
					Thickness = 1.2,
					Color = Color3.new(0.007843, 0.007843, 0.007843),
				}),
			}),

			Badge = statusBadge(isClaimed, isLocked),
		}),
		ClaimButton = React.createElement("Frame", {
			Size = UDim2.fromScale(0.82, 0.2),
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.74),
			BackgroundColor3 = claimColor,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			ZIndex = 21,
		}, {
			Corner = React.createElement("UICorner", { CornerRadius = UDim.new(0, 3) }),
			Stroke = React.createElement("UIStroke", {
				Thickness = 2,
				Color = Color3.new(0.007843, 0.007843, 0.007843),
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			Gradient = React.createElement("UIGradient", {
				Color = claimGradient,
				Rotation = 90,
			}),
			Shine = claimActive and renderClaimShine() or nil,
			Label = React.createElement("TextButton", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Text = claimText,
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextScaled = true,
				Font = Enum.Font.GothamBlack,
				Active = claimActive,
				ZIndex = 23,
				[React.Event.Activated] = function()
					if claimActive and self.props.OnClaimDailyReward then
						self.props.OnClaimDailyReward()
					end
				end,
			}, {
				UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 13 }),
			}),
		}),
	})
end

function RewardPanel:renderSpecialCard(entry, streak, claimedToday, nextStreakDay)
	local isClaimed = entry.Day <= streak and (entry.Day < streak or claimedToday)
	local isNext = entry.Day == nextStreakDay
	local isLocked = not isClaimed and not isNext

	local strokeColor = SPECIAL_STROKE
	local strokeThickness = 2

	if isNext and not claimedToday then
		strokeColor = GOLD_COLOR
		strokeThickness = 3
	end

	local rewardIcon

	if isValidImage(entry.BoatSkinIcon) then
		rewardIcon = React.createElement("ImageLabel", {
			Size = UDim2.fromScale(0.95, 0.95),
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, -0.2),
			BackgroundTransparency = 1,
			Image = entry.BoatSkinIcon,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 20,
		})
	else
		rewardIcon = React.createElement("TextLabel", {
			Size = UDim2.fromScale(0.85, 0.34),
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, -0.08),
			BackgroundTransparency = 1,
			Text = entry.Icon or "🎁",
			TextScaled = true,
			ZIndex = 20,
		})
	end

	local claimColor = GREEN_COLOR
	local claimText = "KLAIM"
	local claimActive = isNext and not claimedToday
	local claimGradient = CLAIM_BUTTON_GRADIENT.Ready

	if isClaimed then
		claimColor = GREY_COLOR
		claimText = "DIKLAIM"
		claimGradient = CLAIM_BUTTON_GRADIENT.Claimed
	elseif isLocked then
		claimColor = GREY_COLOR
		claimText = "TERKUNCI"
		claimGradient = CLAIM_BUTTON_GRADIENT.Locked
	end

	local specialBg = isClaimed and GREY_COLOR or SPECIAL_BG

	return React.createElement("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 15,
	}, {
		CardBody = roundedFrame({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(CARD_SCALE, CARD_SCALE),
			BackgroundColor3 = specialBg,
			Radius = 14,
			ZIndex = 15,
		}, {
			Glow = React.createElement("UIGradient", {
				Color = SPECIAL_GRADIENT_COLORS,
				Rotation = 0,
				ref = function(instance)
					if instance then
						startSpinningGradient(instance, 3)
					end
				end,
			}),

			Stroke = React.createElement("UIStroke", {
				Thickness = strokeThickness,
				Color = strokeColor,
				ref = function(instance)
					if instance then
						startOutlinePulse(instance, strokeThickness, strokeThickness + 3)
					end
				end,
			}, {
				Rainbow = React.createElement("UIGradient", {
					Color = SPECIAL_GRADIENT_COLORS,
					Rotation = 0,
					ref = function(instance)
						if instance then
							startSpinningGradient(instance, 2)
						end
					end,
				}),
			}),

			Sparkle = React.createElement(Emitter2DField, {
				Size = UDim2.fromScale(0.95, 0.95),
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, -0.2),
				ZIndex = 19,
				Template = findSharedVFXTemplate("PopupEffect"),
				Continuous = true,
			}),

			Sparkle2 = React.createElement(Emitter2DField, {
				Size = UDim2.fromScale(1, 1),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				ZIndex = 19,
				Template = findSharedVFXTemplate("Sparkle"),
				Continuous = true,
			}),

			Icon = rewardIcon,

			DayLabel = React.createElement("TextLabel", {
				Size = UDim2.fromScale(1, 0.13),
				Position = UDim2.fromScale(0, 0.02),
				BackgroundTransparency = 1,
				Text = "Day " .. tostring(entry.Day),
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextStrokeTransparency = 0.2,
				TextScaled = true,
				Font = Enum.Font.GothamBlack,
				ZIndex = 21,
			}, {
				UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 16 }),
			}),

			Badge = statusBadge(isClaimed, isLocked),

			NameLabel = React.createElement("TextLabel", {
				Size = UDim2.fromScale(0.9, 0.25),
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0.56),
				BackgroundTransparency = 1,
				Text = entry.BoatSkinName and entry.BoatSkinName:upper() or "HADIAH SPESIAL",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextWrapped = true,
				TextScaled = true,
				FontFace = Font.new(
					"rbxasset://fonts/families/Fondamento.json",
					Enum.FontWeight.ExtraBold,
					Enum.FontStyle.Normal
				),
				ZIndex = 16,
			}, {
				UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 14 }),
				Stroke = React.createElement("UIStroke", {
					Thickness = 1,
					Color = Color3.fromRGB(58, 36, 35),
				}),
			}),

			ClaimButton = React.createElement("Frame", {
				Size = UDim2.fromScale(0.82, 0.15),
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0.78),
				BackgroundColor3 = claimColor,
				BorderSizePixel = 0,
				ClipsDescendants = true,
				ZIndex = 21,
			}, {
				Corner = React.createElement("UICorner", { CornerRadius = UDim.new(0, 8) }),
				Gradient = React.createElement("UIGradient", {
					Color = claimGradient,
					Rotation = 90,
				}),
				Shine = claimActive and renderClaimShine() or nil,
				Label = React.createElement("TextButton", {
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					Text = claimText,
					TextColor3 = Color3.fromRGB(255, 255, 255),
					TextScaled = true,
					Font = Enum.Font.GothamBlack,
					Active = claimActive,
					ZIndex = 23,
					[React.Event.Activated] = function()
						if claimActive and self.props.OnClaimDailyReward then
							self.props.OnClaimDailyReward()
						end
					end,
				}, {
					UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 13 }),
				}),
			}),
		}),
	})
end

function RewardPanel:renderBody(contentWidth, contentHeight)
	local rewardState = self.props.RewardState or {}
	local cycle = rewardState.Cycle or {}
	local streak = rewardState.Streak or 0
	local claimedToday = rewardState.ClaimedToday == true
	local nextStreakDay = rewardState.NextStreakDay or 1

	local mainDays = {}
	local specialDay = nil

	for _, entry in ipairs(cycle) do
		if entry.Day == cycle[#cycle].Day then
			specialDay = entry
		else
			table.insert(mainDays, entry)
		end
	end

	local STREAK_Y, STREAK_H = 0, 26
	local GRID_GAP_TOP = 26
	local CLAIM_H = 56
	local CLAIM_GAP = 18

	local GRID_Y = STREAK_Y + STREAK_H + GRID_GAP_TOP
	local GRID_W = contentWidth
	local GRID_H = contentHeight - GRID_Y - CLAIM_H - CLAIM_GAP

	local CARD_GAP = 1
	local COLUMNS = 3
	local ROWS = 2
	local SPECIAL_W_RATIO = 0.26

	local specialW = GRID_W * SPECIAL_W_RATIO
	local gridW = GRID_W - specialW - CARD_GAP
	local cardWidth = (gridW - (CARD_GAP * (COLUMNS - 1))) / COLUMNS
	local cardHeight = (GRID_H - (CARD_GAP * (ROWS - 1))) / ROWS

	local cards = {
		Layout = React.createElement("UIGridLayout", {
			CellSize = scaleSize(cardWidth, cardHeight, gridW, GRID_H),
			CellPadding = scaleSize(CARD_GAP, CARD_GAP, gridW, GRID_H),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}

	for index, entry in ipairs(mainDays) do
		cards["Day" .. entry.Day] = self:renderRewardCard(entry, index, streak, claimedToday, nextStreakDay)
	end

	return React.createElement("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 14,
	}, {

		Grid = React.createElement("Frame", {
			Size = scaleSize(gridW, GRID_H, contentWidth, contentHeight),
			Position = scalePos(0, GRID_Y, contentWidth, contentHeight),
			BackgroundTransparency = 1,
			ZIndex = 14,
		}, cards),

		Special = specialDay and React.createElement("Frame", {
			Size = scaleSize(specialW, GRID_H, contentWidth, contentHeight),
			Position = scalePos(gridW + CARD_GAP, GRID_Y, contentWidth, contentHeight),
			BackgroundTransparency = 1,
			ZIndex = 14,
		}, {
			Card = self:renderSpecialCard(specialDay, streak, claimedToday, nextStreakDay),
		}) or nil,
	})
end

function RewardPanel:render()
	local isVisible = self.props.Visible == true
	local PANEL_SCALE_W, PANEL_SCALE_H = 0.7, 0.9
	local PANEL_W, PANEL_H = CANVAS_W * PANEL_SCALE_W, CANVAS_H * PANEL_SCALE_H

	local HEADER_W, HEADER_H = PANEL_W - 24, 60
	local CONTENT_W = PANEL_W - 150
	local CONTENT_H = PANEL_H - HEADER_H - 250

	return React.createElement("Frame", {
		Name = "RewardPanel",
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

			MainPanel = imageFrame({
				AnchorPoint = Vector2.new(0.5, 0.5),
				Size = UDim2.fromScale(PANEL_SCALE_W, PANEL_SCALE_H),
				Position = UDim2.fromScale(0.5, 0.5),
				BackgroundColor3 = PANEL_BG,
				BackgroundTransparency = 1,
				Image = REWARD_BACKGROUND_IMAGE_ID,
				ImageScaleType = Enum.ScaleType.Slice,
				SliceCenter = Rect.new(600, 600, 900, 600),
				Radius = 16,
				ZIndex = 9,
			}, {

				TitleLabel = React.createElement("ImageLabel", {
					AnchorPoint = Vector2.new(0.5, 0.29),
					Size = UDim2.fromScale(0.5, 1),
					Position = scalePos(PANEL_W / 2, 6, PANEL_W, PANEL_H),
					BackgroundTransparency = 1,
					Image = "rbxassetid://81844711902659",
					ScaleType = Enum.ScaleType.Fit,
					ZIndex = 31,
				}),

				Header = React.createElement("Frame", {
					Size = scaleSize(HEADER_W, HEADER_H, PANEL_W, PANEL_H),
					Position = scalePos(12, 12, PANEL_W, PANEL_H),
					BackgroundTransparency = 1,
					ZIndex = 30,
				}, {

					CloseButton = React.createElement("ImageButton", {
						Size = scaleSize(HEADER_H, HEADER_H, HEADER_W, HEADER_H),
						Position = UDim2.fromScale(0.95, 0.9),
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
					}),
				}),

				Content = React.createElement("Frame", {
					Size = scaleSize(CONTENT_W, CONTENT_H, PANEL_W, PANEL_H),
					Position = scalePos(90, HEADER_H + 140, PANEL_W, PANEL_H),
					BackgroundTransparency = 1,
					ZIndex = 12,
				}, { Body = self:renderBody(CONTENT_W, CONTENT_H) }),
			}),
		}),
	})
end

return RewardPanel
