local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))
local SkinConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("SkinConfig"))

local RaceProgress = React.Component:extend("RaceProgress")

local BAR_WIDTH_SCALE = 0.70
local BAR_HEIGHT_SCALE = 80 / 1080
local BAR_TOP_SCALE = 8 / 1080

local BAR_REFERENCE_WIDTH = 1920 * BAR_WIDTH_SCALE
local BAR_REFERENCE_HEIGHT = 1080 * BAR_HEIGHT_SCALE
local BAR_BACK_WIDTH_SCALE = 1 + 40 / BAR_REFERENCE_WIDTH
local BAR_BACK_HEIGHT_SCALE = 400 / BAR_REFERENCE_HEIGHT
local BAR_BACK_LEFT_SCALE = -10 / BAR_REFERENCE_WIDTH
local BAR_BACK_TOP_SCALE = -50 / BAR_REFERENCE_HEIGHT

local MARKER_HEIGHT_SCALE = 68 / 90
local MARKER_ASPECT_RATIO = 48 / 68
local MARKER_Y_JITTER_SCALE = 18 / 90
local MARKER_Y_BASE_OFFSET_SCALE = -10 / 90
local BOAT_ICON_SCALE = 44 / 68
local AVATAR_ICON_SCALE = 300 / 300

local TIMER_TITLE_WIDTH_SCALE = 500 / 1920
local TIMER_TITLE_HEIGHT_SCALE = 50 / 1080
local TIMER_VALUE_WIDTH_SCALE = 150 / 1920
local TIMER_VALUE_HEIGHT_SCALE = 100 / 1080

local ROW_BACKGROUND_IMAGE = "rbxassetid://107744253571517"
local PLAYER_ROW_BACKGROUND_IMAGE = "rbxassetid://89583215820954"
local USE_SAME_ROW_IMAGE = true

local RANK_BADGE_IMAGES = {
	[1] = "rbxassetid://100625030207474",
	[2] = "rbxassetid://81371210759425",
	[3] = "rbxassetid://134335035571072",
	[4] = "rbxassetid://126440478312211",
	[5] = "rbxassetid://72199970565759",
}

local MAIN_RANK_IMAGES = {
	[1] = "rbxassetid://100625030207474",
	[2] = "rbxassetid://81371210759425",
	[3] = "rbxassetid://134335035571072",
	[4] = "rbxassetid://126440478312211",
	[5] = "rbxassetid://72199970565759",
}

local MAIN_RANK_SHOW_TEXT = false

local UI_PARTICLE_FOLDER_NAME = "UI_Particle"
local RANK_PARTICLE_NAMES = {
	[1] = "1",
	[2] = "2",
	[3] = "3",
}

local RANK_PARTICLE_EMIT_COUNT = 15

local SHOW_ROW_RANK_BADGE = false

local SHOW_ROW_PARTICLE = false

local MAX_ROWS = 5

local PANEL_WIDTH_SCALE = 210 / 1920
local PANEL_HEIGHT_SCALE = 500 / 1080
local MAIN_RANK_WIDTH_SCALE = 300 / 210
local MAIN_RANK_ASPECT_RATIO = 150 / 78
local LIST_TOP_SCALE = 84 / 334
local LIST_HEIGHT_SCALE = 250 / 334

local ROW_HEIGHT_SCALE = 100 / 250
local ROW_SPACING_SCALE = -180 / 250

local BADGE_SCALE = 64 / 250
local ROW_AVATAR_SCALE = 30 / 100
local ROW_LEFT_PADDING_SCALE = 10 / 210
local BADGE_LEFT_PADDING_SCALE = -6 / 210
local BADGE_FOOTPRINT_SCALE = 34 / 210
local BADGE_TO_AVATAR_GAP_SCALE = 6 / 210
local AVATAR_FOOTPRINT_SCALE = 30 / 210
local AVATAR_TO_NAME_GAP_SCALE = 8 / 210
local NAME_LEFT_EXTRA_SCALE = 30 / 100
local NAME_RIGHT_PADDING_SCALE = 5 / 210
local NAME_VERTICAL_PADDING_SCALE = 5 / 100

local function formatTime(seconds)
	seconds = math.max(0, math.floor((seconds or 0) + 0.5))

	local minutes = math.floor(seconds / 60)
	local remainder = seconds % 60

	return string.format("%02d:%02d", minutes, remainder)
end

local function getRankText(rank)
	if rank == 1 then
		return "1st"
	end

	if rank == 2 then
		return "2nd"
	end

	if rank == 3 then
		return "3rd"
	end

	return tostring(rank or "-") .. "th"
end

local function getRankBadgeImage(rank)
	return RANK_BADGE_IMAGES[rank]
end

local function getMainRankImage(rank)
	return MAIN_RANK_IMAGES[rank]
end

local function getBoatIcon(boatData)
	if boatData.BoatIcon and boatData.BoatIcon ~= "" then
		return boatData.BoatIcon
	end

	local skin = SkinConfig.GetBoatSkin(boatData.BoatSkinId)

	if skin and skin.Icon then
		return skin.Icon
	end

	return ""
end

local function getAvatarIcon(boatData)
	-- CharacterIcon berisi hasil Players:GetUserThumbnailAsync (di-resolve di
	-- client, lihat RaceHudClient.client.lua) — ini dicek DULUAN karena lebih
	-- reliable daripada rbxthumb:// mentah, yang sering gagal render pas
	-- testing di Studio walau normal di game yang sudah publish.
	if boatData.CharacterIcon and boatData.CharacterIcon ~= "" then
		return boatData.CharacterIcon
	end

	if boatData.UserId then
		return "rbxthumb://type=AvatarHeadShot&id=" .. tostring(boatData.UserId) .. "&w=48&h=48"
	end

	return SkinConfig.DefaultBotIcon or ""
end

local RankParticle = React.Component:extend("RankParticle")

function RankParticle:init()
	self.holderRef = React.createRef()
end

function RankParticle:didMount()
	self:spawnEmitter()
end

function RankParticle:didUpdate(previousProps)
	if previousProps.Rank ~= self.props.Rank then
		self:clearEmitter()
		self:spawnEmitter()
	end
end

function RankParticle:willUnmount()
	self:clearEmitter()
end

function RankParticle:clearEmitter()
	if self.emitter then
		self.emitter:Destroy()
		self.emitter = nil
	end
end

function RankParticle:spawnEmitter()
	local holder = self.holderRef:getValue()
	if not holder then
		return
	end

	local particleName = RANK_PARTICLE_NAMES[self.props.Rank]
	if not particleName then
		return
	end

	local folder = ReplicatedStorage:FindFirstChild(UI_PARTICLE_FOLDER_NAME)
	if not folder then
		warn("[RaceProgress] Folder '" .. UI_PARTICLE_FOLDER_NAME .. "' tidak ada di ReplicatedStorage.")
		return
	end

	local template = folder:FindFirstChild(particleName)
	if not template then
		warn(("[RaceProgress] Partikel '%s' tidak ada di %s."):format(particleName, UI_PARTICLE_FOLDER_NAME))
		return
	end

	local emitter = template:Clone()
	emitter.Parent = holder
	self.emitter = emitter

	local emit = emitter:FindFirstChild("Emit")
	if emit and emit:IsA("BindableEvent") then
		emit:Fire(self.props.EmitCount or RANK_PARTICLE_EMIT_COUNT)
	end
end

function RankParticle:render()
	return React.createElement("Frame", {
		ref = self.holderRef,
		Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		ZIndex = self.props.ZIndex or 28,
	})
end

function RaceProgress:renderLeaderboardRow(boatData, rank, layoutOrder)
	local isPlayer = boatData.IsPlayer == true

	local rowImage
	if USE_SAME_ROW_IMAGE then
		rowImage = ROW_BACKGROUND_IMAGE
	else
		rowImage = isPlayer and PLAYER_ROW_BACKGROUND_IMAGE or ROW_BACKGROUND_IMAGE
	end
	local rowFallback = isPlayer and Color3.fromRGB(63, 122, 64) or Color3.fromRGB(40, 36, 48)
	local nameColor = isPlayer and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(238, 232, 220)

	local showBadge = SHOW_ROW_RANK_BADGE

	local avatarStartScale = showBadge
			and (BADGE_LEFT_PADDING_SCALE + BADGE_FOOTPRINT_SCALE + BADGE_TO_AVATAR_GAP_SCALE)
		or ROW_LEFT_PADDING_SCALE
	local nameStartScale = avatarStartScale + AVATAR_FOOTPRINT_SCALE + AVATAR_TO_NAME_GAP_SCALE

	local particle = nil
	if showBadge and SHOW_ROW_PARTICLE and RANK_PARTICLE_NAMES[rank] then
		particle = React.createElement(RankParticle, {
			Rank = rank,
			EmitCount = RANK_PARTICLE_EMIT_COUNT,
			ZIndex = 28,
		})
	end

	return React.createElement("ImageLabel", {
		Size = UDim2.fromScale(1.5, 1),
		BackgroundColor3 = rowFallback,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Image = rowImage,
		ScaleType = Enum.ScaleType.Stretch,
		LayoutOrder = layoutOrder,
		ZIndex = 25,
	}, {
		Corner = React.createElement("UICorner", {
			CornerRadius = UDim.new(0, 10),
		}),

		RankBadge = showBadge and React.createElement("ImageLabel", {
			Size = UDim2.fromScale(0.6, 0.6),
			Position = UDim2.fromScale(BADGE_LEFT_PADDING_SCALE, 0.5),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundTransparency = 1,
			Image = getRankBadgeImage(rank),
			ScaleType = Enum.ScaleType.Stretch,
			ZIndex = 26,
		}, {
			AspectRatio = React.createElement("UIAspectRatioConstraint", {
				AspectRatio = 1,
				AspectType = Enum.AspectType.ScaleWithParentSize,
				DominantAxis = Enum.DominantAxis.Height,
			}),
			Particle = particle,
		}) or nil,

		Avatar = React.createElement("ImageLabel", {
			Size = UDim2.fromScale(0.2, 0.23),
			Position = UDim2.fromScale(0.1, 0.45),
			AnchorPoint = Vector2.new(0, 0.5),
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BorderSizePixel = 0,
			Image = getAvatarIcon(boatData),
			ScaleType = Enum.ScaleType.Crop,
			ZIndex = 26,
		}, {
			AspectRatio = React.createElement("UIAspectRatioConstraint", {
				AspectRatio = 1,
				AspectType = Enum.AspectType.ScaleWithParentSize,
				DominantAxis = Enum.DominantAxis.Height,
			}),

			Corner = React.createElement("UICorner", {
				CornerRadius = UDim.new(1, 0),
			}),

			Stroke = React.createElement("UIStroke", {
				Thickness = 2,
				Color = isPlayer and Color3.fromRGB(255, 220, 72) or Color3.fromRGB(80, 60, 95),
			}),
		}),

		-- label teks nama player/bot
		Name = React.createElement("TextLabel", {
			Size = UDim2.fromScale(0.6, 0.4),
			Position = UDim2.fromScale(0.45, 0.3),
			BackgroundTransparency = 1,
			Text = boatData.DisplayName or boatData.RacerId or "Player",
			TextColor3 = nameColor,
			TextStrokeTransparency = 0.4,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left,
			Font = Enum.Font.FredokaOne,
			ZIndex = 26,
		}, {

			Constraint = React.createElement("UITextSizeConstraint", {
				MinTextSize = 11,
				MaxTextSize = 24,
			}),
		}),
	})
end

function RaceProgress:renderPositionPanel(boats, playerRank)
	local sorted = table.clone(boats)
	table.sort(sorted, function(a, b)
		return (a.Rank or math.huge) < (b.Rank or math.huge)
	end)

	local mainRank = playerRank or 1
	local mainParticle = nil
	if RANK_PARTICLE_NAMES[mainRank] then
		mainParticle = React.createElement(RankParticle, {
			Rank = mainRank,
			EmitCount = RANK_PARTICLE_EMIT_COUNT,
			ZIndex = 32,
		})
	end

	local children = {
		MainRank = React.createElement("ImageLabel", {
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromScale(0, 0.2),
			BackgroundTransparency = 1,
			Image = getMainRankImage(mainRank),
			ScaleType = Enum.ScaleType.Stretch,
			ZIndex = 30,
		}, {
			AspectRatio = React.createElement("UIAspectRatioConstraint", {
				AspectRatio = MAIN_RANK_ASPECT_RATIO,
				AspectType = Enum.AspectType.ScaleWithParentSize,
				DominantAxis = Enum.DominantAxis.Width,
			}),

			Particle = mainParticle,

			Label = MAIN_RANK_SHOW_TEXT and React.createElement("TextLabel", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				Text = getRankText(mainRank),
				TextColor3 = Color3.fromRGB(255, 216, 91),
				TextStrokeTransparency = 0.15,
				TextScaled = true,
				Font = Enum.Font.FredokaOne,
				ZIndex = 31,
			}) or nil,
		}),

		List = React.createElement(
			"Frame",
			{
				Size = UDim2.fromScale(1, LIST_HEIGHT_SCALE),
				Position = UDim2.fromScale(0, LIST_TOP_SCALE),
				BackgroundTransparency = 1,
				ZIndex = 24,
			},
			(function()
				local rows = {
					Layout = React.createElement("UIListLayout", {
						FillDirection = Enum.FillDirection.Vertical,
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(ROW_SPACING_SCALE, 0),
					}),
				}

				for index = 1, math.min(MAX_ROWS, #sorted) do
					local boatData = sorted[index]
					local rank = boatData.Rank or index

					rows["Row" .. index] = self:renderLeaderboardRow(boatData, rank, index)
				end

				return rows
			end)()
		),
	}

	return React.createElement("Frame", {
		Size = UDim2.fromScale(PANEL_WIDTH_SCALE, PANEL_HEIGHT_SCALE),
		Position = UDim2.fromScale(0.03, 0.11),
		BackgroundTransparency = 1,
		ZIndex = 20,
	}, children)
end

function RaceProgress:renderBoatMarker(boatData, index)
	local progress = math.clamp(boatData.Progress or 0, 0, 1)

	local yOffsetScale = ((index - 1) % 2) * MARKER_Y_JITTER_SCALE + MARKER_Y_BASE_OFFSET_SCALE
	local avatarIcon = getAvatarIcon(boatData)

	local strokeColor = Color3.fromRGB(88, 55, 118)
	local avatarBackground = Color3.fromRGB(255, 255, 255)

	if boatData.IsPlayer then
		strokeColor = Color3.fromRGB(255, 220, 72)
		avatarBackground = Color3.fromRGB(255, 245, 150)
	end

	-- BoatIcon di-remove dari marker; sekarang cuma menampilkan foto profil
	-- (Avatar). Ikon boat cuma dipakai di shop skin, bukan di HUD race.
	return React.createElement("Frame", {
		Size = UDim2.fromScale(0, MARKER_HEIGHT_SCALE),
		Position = UDim2.fromScale(progress, 0.5 + yOffsetScale),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		ZIndex = 30 + index,
	}, {
		AspectRatio = React.createElement("UIAspectRatioConstraint", {
			AspectRatio = MARKER_ASPECT_RATIO,
			AspectType = Enum.AspectType.ScaleWithParentSize,
			DominantAxis = Enum.DominantAxis.Height,
		}),

		Avatar = React.createElement("ImageLabel", {
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromScale(0.5, 2),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = avatarBackground,
			BorderSizePixel = 0,
			Image = avatarIcon,
			ScaleType = Enum.ScaleType.Crop,
			ZIndex = 35 + index,
		}, {
			AspectRatio = React.createElement("UIAspectRatioConstraint", {
				AspectRatio = 1,
				AspectType = Enum.AspectType.ScaleWithParentSize,
				DominantAxis = Enum.DominantAxis.Height,
			}),

			Corner = React.createElement("UICorner", {
				CornerRadius = UDim.new(1, 0),
			}),

			Stroke = React.createElement("UIStroke", {
				Thickness = 2,
				Color = strokeColor,
			}),
		}),
	})
end

function RaceProgress:render()
	local payload = self.props.Payload or {}
	local isVisible = payload.Visible ~= false
	local boats = payload.Boats or {}
	local children = {}

	children.PositionPanel = self:renderPositionPanel(boats, payload.PlayerRank)

	children.ElapsedTimerTitle = React.createElement("TextLabel", {
		Size = UDim2.fromScale(TIMER_TITLE_WIDTH_SCALE, TIMER_TITLE_HEIGHT_SCALE),
		Position = UDim2.fromScale(0.88, 0.2),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		Text = "Time",
		TextColor3 = Color3.fromRGB(255, 232, 159),
		TextStrokeTransparency = 0.3,
		TextScaled = true,
		FontFace = Font.new("rbxasset://fonts/families/Fondamento.json", Enum.FontWeight.Bold, Enum.FontStyle.Italic),
		ZIndex = 40,
	})

	children.ElapsedTimer = React.createElement("TextLabel", {
		Size = UDim2.fromScale(TIMER_VALUE_WIDTH_SCALE, TIMER_VALUE_HEIGHT_SCALE),
		Position = UDim2.fromScale(0.88, 0.25),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		Text = formatTime(payload.TimeElapsed or 0),
		TextColor3 = Color3.fromRGB(255, 229, 132),
		TextStrokeTransparency = 0.18,
		TextScaled = true,
		FontFace = Font.new("rbxasset://fonts/families/Fondamento.json", Enum.FontWeight.Bold, Enum.FontStyle.Italic),
		ZIndex = 40,
	})

	children.BarRoot = React.createElement("ImageLabel", {
		Size = UDim2.fromScale(BAR_WIDTH_SCALE, BAR_HEIGHT_SCALE),
		Position = UDim2.fromScale(0.5, BAR_TOP_SCALE),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		ZIndex = 20,
	}, {
		BarBack = React.createElement("ImageLabel", {
			Size = UDim2.fromScale(BAR_BACK_WIDTH_SCALE, BAR_BACK_HEIGHT_SCALE),
			Position = UDim2.fromScale(BAR_BACK_LEFT_SCALE, BAR_BACK_TOP_SCALE),
			BackgroundTransparency = 1,
			Image = "rbxassetid://73404650021715",
			ScaleType = Enum.ScaleType.Stretch,
			BorderSizePixel = 0,
			ZIndex = 20,
		}, {
			Corner = React.createElement("UICorner", {
				CornerRadius = UDim.new(1, 0),
			}),
		}),
	})

	for index, boatData in ipairs(boats) do
		children["BoatMarker_" .. index] = React.createElement("Frame", {
			Size = UDim2.fromScale(BAR_WIDTH_SCALE, BAR_HEIGHT_SCALE),
			Position = UDim2.fromScale(0.5, BAR_TOP_SCALE),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundTransparency = 1,
			ZIndex = 29,
		}, {
			Marker = self:renderBoatMarker(boatData, index),
		})
	end

	return React.createElement("ScreenGui", {
		Name = "RaceProgressGui",

		IgnoreGuiInset = false,
		ResetOnSpawn = false,
		Enabled = isVisible,
		DisplayOrder = 40,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, {
		RootContainer = React.createElement("Frame", {
			Size = UDim2.fromScale(1, 1),
			Position = UDim2.fromScale(0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundTransparency = 1,
			ZIndex = 1,
		}, children),
	})
end

return RaceProgress
