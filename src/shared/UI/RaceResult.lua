local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))

local RaceResult = React.Component:extend("RaceResult")

local CANVAS_W = 940
local CANVAS_H = 560

local CARD_BACKGROUND_IMAGE_ID = "rbxassetid://126412470666683"
local CARD_BACKGROUND_SLICE_CENTER = Rect.new(300, 300, 300, 300)

local MENU_ICON_ID = "rbxassetid://95322097996953"
local TRY_AGAIN_ICON_ID = "rbxassetid://133191488362751"
local FIND_MATCH_ICON_ID = "rbxassetid://76329274134750"

-- Bintang skor (pengganti grade). Isi 3 id ini dengan asset bintang kalian
-- (bintang 1 / bintang 2 / bintang 3). Bintang ke-i pakai id ke-i.
local STAR_IMAGE_IDS = {
	"rbxassetid://107747754997093",
	"rbxassetid://108260026955975",
	"rbxassetid://132841905716472",
}

local EXP_TEXT_GRADIENT = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(206, 181, 235)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(100, 37, 194)),
})

local COIN_TEXT_GRADIENT = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 235, 160)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 150, 40)),
})

local function isValidImage(image)
	return typeof(image) == "string" and image ~= "" and image ~= "rbxassetid://0"
end

local function scalePos(x, y, parentW, parentH)
	return UDim2.fromScale(x / parentW, y / parentH)
end

local function scaleSize(w, h, parentW, parentH)
	return UDim2.fromScale(w / parentW, h / parentH)
end

local function formatTime(seconds)
	seconds = math.max(0, math.floor((seconds or 0) + 0.5))

	local minutes = math.floor(seconds / 60)
	local remainder = seconds % 60

	return string.format("%02d:%02d", minutes, remainder)
end

local function formatSigned(amount)
	amount = math.floor(tonumber(amount) or 0)
	return string.format("+%d", amount)
end

local LAYOUT = {
	ListX = 17,
	NameOffsetX = 190,
	ListTopY = 65,
	ListContentOffsetY = 100,
	RowH = 33,
	RowGap = 13,
	NameColW = 340,
	TimeColW = 140,
	TimeColRightX = 480,

	-- Container recap (Perfect/Great/Miss/Total). Geser RecapBoxX / RecapBoxY buat
	-- menurunkan/menggeser SEMUA baris skor sekaligus. RecapBoxW/H = ukuran kotaknya.
	RecapBoxX = 520,
	RecapBoxY = 215,
	RecapBoxW = 404,
	RecapBoxH = 210,

	RecapValueOffsetX = 220, -- posisi X nilai (RELATIF ke dalam container)
	RecapRowH = 38,
	TotalRowH = 42,
	-- Y tiap baris RELATIF terhadap container di atas (bukan canvas).
	PerfectY = 17,
	GreatY = 70,
	MissY = 125,
	TotalY = 170,

	ActionW = 700,
	ActionH = 70,
	-- Lebar zona klik tiap tombol (transparan, di atas gambar). Dibikin kecil biar
	-- TIDAK saling tumpang-tindih walau gambar tombolnya lebar & overlap - ini yang
	-- bikin klik Menu/Main Lagi/Find Match ke-nyasar sebelumnya.
	ClickW = 200,

	MenuX = 330,
	MenuY = 500,

	TryAgainX = 72,
	TryAgainY = 500,

	FindMatchX = -200,
	FindMatchY = 500,

	ExpX = 70,
	ExpY = 445,
	ExpW = 200,
	ExpH = 35,

	CoinX = 260,
	CoinY = 445,
	CoinW = 300,
	CoinH = 35,

	-- Bintang skor (SATU gambar komposit; STAR_IMAGE_IDS[jumlahBintang] dipilih).
	StarsW = 260,
	StarsH = 130,
	StarsX = 600,
	StarsY = 50,
	StarDropFrom = 170, -- jarak (px) gambar mulai dari atas sebelum "jatuh" ke tempat
}

-- Berapa bintang dari performa (pengganti grade). Ganti pemetaan ini kalau mau.
local function performanceToStars(performance)
	local grade = performance.Grade

	if grade == "S" or grade == "A" then
		return 3
	elseif grade == "B" then
		return 2
	elseif grade == "C" or grade == "D" then
		return 1
	end

	-- Fallback dari akurasi kalau grade tidak ada di payload.
	local total = (performance.Perfect or 0) + (performance.Great or 0) + (performance.Miss or 0)

	if total <= 0 then
		return 0
	end

	local accuracy = ((performance.Perfect or 0) + (performance.Great or 0)) / total

	if accuracy >= 0.8 then
		return 3
	elseif accuracy >= 0.5 then
		return 2
	end

	return 1
end

local function imageFrame(props, children)
	children = children or {}

	local image = props.Image
	local imageScaleType = props.ImageScaleType or Enum.ScaleType.Crop
	local sliceCenter = props.SliceCenter or Rect.new(24, 24, 24, 24)

	props.Image = nil
	props.ImageScaleType = nil
	props.SliceCenter = nil
	props.BorderSizePixel = 0
	props.BackgroundColor3 = props.BackgroundColor3 or Color3.fromRGB(10, 16, 28)

	if isValidImage(image) then
		children.Art = React.createElement("ImageLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ScaleType = imageScaleType,
			SliceCenter = imageScaleType == Enum.ScaleType.Slice and sliceCenter or nil,
			Image = image,
			ZIndex = 1,
		})
	end

	return React.createElement("Frame", props, children)
end

function RaceResult:init()
	self.cardGroupRef = React.createRef()
	self.cardScaleRef = React.createRef()
	self.starRefs = { React.createRef(), React.createRef(), React.createRef() }
end

function RaceResult:didMount()
	if self.props.Visible then
		self:playCardIn()
	end

	if self.props.ShowRecap then
		self:playStarsIn()
	end
end

function RaceResult:didUpdate(previousProps)
	if previousProps.Visible ~= self.props.Visible and self.props.Visible then
		self:playCardIn()
	end

	if previousProps.ShowRecap ~= self.props.ShowRecap and self.props.ShowRecap then
		self:playStarsIn()
	end
end

function RaceResult:starFinalPos()
	return scalePos(LAYOUT.StarsX, LAYOUT.StarsY, CANVAS_W, CANVAS_H)
end

-- Animasi gambar bintang "jatuh" dari atas dengan pantulan kecil, lalu fade-in.
function RaceResult:playStarsIn()
	local instance = self.starRefs[1] and self.starRefs[1]:getValue()

	if not instance then
		return
	end

	local finalPos = self:starFinalPos()

	instance.Position = scalePos(LAYOUT.StarsX, LAYOUT.StarsY - LAYOUT.StarDropFrom, CANVAS_W, CANVAS_H)
	instance.ImageTransparency = 1

	TweenService
		:Create(instance, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = finalPos })
		:Play()

	TweenService
		:Create(
			instance,
			TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ ImageTransparency = 0 }
		)
		:Play()
end

-- Satu gambar bintang komposit dipilih dari jumlah bintang (1/2/3).
function RaceResult:renderStars(performance)
	local starCount = performanceToStars(performance)

	if starCount < 1 then
		return {}
	end

	local imageId = STAR_IMAGE_IDS[math.clamp(starCount, 1, #STAR_IMAGE_IDS)]

	return {
		StarsImage = React.createElement("ImageLabel", {
			ref = self.starRefs[1],
			Size = scaleSize(LAYOUT.StarsW, LAYOUT.StarsH, CANVAS_W, CANVAS_H),
			Position = self:starFinalPos(),
			BackgroundTransparency = 1,
			Image = imageId,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 13,
		}),
	}
end

function RaceResult:playCardIn()
	local group = self.cardGroupRef:getValue()
	local scale = self.cardScaleRef:getValue()

	if not group or not scale then
		return
	end

	group.GroupTransparency = 1
	scale.Scale = 0.82

	TweenService:Create(group, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		GroupTransparency = 0,
	}):Play()

	TweenService:Create(scale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = 1,
	}):Play()
end

function RaceResult:renderResultRow(resultData, index, rowY)
	local isPlayer = resultData.IsPlayer == true
	local didFinish = resultData.DidFinish ~= false

	local statusText

	if didFinish then
		statusText = formatTime(resultData.Time)
	else
		statusText = string.format("%d%%", math.floor(math.clamp(resultData.Progress or 0, 0, 1) * 100))
	end

	local nameColor = isPlayer and Color3.fromRGB(211, 201, 109) or Color3.fromRGB(250, 250, 250)

	local contentY = rowY + LAYOUT.ListContentOffsetY

	return {
		[string.format("Name_%d", index)] = React.createElement("TextLabel", {
			Size = scaleSize(LAYOUT.NameColW, LAYOUT.RowH, CANVAS_W, CANVAS_H),
			Position = scalePos(LAYOUT.ListX + LAYOUT.NameOffsetX, contentY, CANVAS_W, CANVAS_H),
			BackgroundTransparency = 1,
			Text = resultData.DisplayName or resultData.Id or "-",
			TextColor3 = nameColor,
			TextStrokeTransparency = 1,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextScaled = true,
			Font = Enum.Font.GothamBlack,
			ZIndex = 11,
		}, {
			UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 18 }),
		}),

		[string.format("Time_%d", index)] = React.createElement("TextLabel", {
			AnchorPoint = Vector2.new(1, 0),
			Size = scaleSize(LAYOUT.TimeColW, LAYOUT.RowH, CANVAS_W, CANVAS_H),
			Position = scalePos(LAYOUT.TimeColRightX, contentY, CANVAS_W, CANVAS_H),
			BackgroundTransparency = 1,
			Text = statusText,
			TextColor3 = Color3.fromRGB(255, 232, 159),
			TextStrokeTransparency = 0.3,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextScaled = true,
			Font = Enum.Font.GothamBlack,
			ZIndex = 11,
		}, {
			UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 18 }),
		}),
	}
end

-- Semua baris recap dibungkus SATU container Frame. Posisi tiap baris (X/Y) sekarang
-- RELATIF ke container, jadi cukup geser LAYOUT.RecapBoxX/RecapBoxY buat menurunkan
-- atau menggeser SEMUA baris skor sekaligus.
function RaceResult:renderRecapRows(performance, rewards)
	local boxW, boxH = LAYOUT.RecapBoxW, LAYOUT.RecapBoxH

	local function row(y, text, color, size, rowH, strokecolor)
		return React.createElement("TextLabel", {
			Size = scaleSize(boxW - LAYOUT.RecapValueOffsetX, rowH, boxW, boxH),
			Position = scalePos(LAYOUT.RecapValueOffsetX, y, boxW, boxH),
			BackgroundTransparency = 1,
			Text = text,
			TextColor3 = color,
			TextStrokeTransparency = 1,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextScaled = true,
			Font = Enum.Font.GothamBold,
			ZIndex = 12,
		}, {
			UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = size }),
			Stroke2 = React.createElement(
				"UIStroke",
				{ Thickness = 2, Color = strokecolor or Color3.fromRGB(48, 32, 32) }
			),
		})
	end

	return React.createElement("Frame", {
		Size = scaleSize(boxW, boxH, CANVAS_W, CANVAS_H),
		Position = scalePos(LAYOUT.RecapBoxX, LAYOUT.RecapBoxY, CANVAS_W, CANVAS_H),
		BackgroundTransparency = 1,
		ZIndex = 11,
	}, {
		PerfectLabel = row(
			LAYOUT.PerfectY,
			string.format(" x%d", performance.Perfect or 0),
			Color3.fromRGB(120, 210, 255),
			26,
			LAYOUT.RecapRowH,
			Color3.new(0.078431, 0.231373, 0.913725)
		),
		GreatLabel = row(
			LAYOUT.GreatY,
			string.format(" x%d ", performance.Great or 0),
			Color3.fromRGB(226, 69, 30),
			26,
			LAYOUT.RecapRowH,
			Color3.new(0.960784, 0.831373, 0.588235)
		),
		MissLabel = row(
			LAYOUT.MissY,
			string.format(" x%d", performance.Miss or 0),
			Color3.fromRGB(236, 228, 106),
			26,
			LAYOUT.RecapRowH,
			Color3.new(0.333333, 0.086275, 0.086275)
		),
		TotalLabel = row(
			LAYOUT.TotalY,
			tostring(performance.TotalScore or 0),
			Color3.fromRGB(255, 255, 253),
			20,
			LAYOUT.TotalRowH,
			Color3.new(0.207843, 0.113725, 0.113725)
		),
	})
end

local function rewardTextLabel(x, y, w, h, text, gradient)
	return React.createElement("TextLabel", {
		Size = scaleSize(w, h, CANVAS_W, CANVAS_H),
		Position = scalePos(x, y, CANVAS_W, CANVAS_H),
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = Color3.fromRGB(255, 232, 159),
		TextStrokeTransparency = 0.3,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextScaled = true,
		Font = Enum.Font.GothamBlack,
		ZIndex = 11,
	}, {
		UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 26 }),
		Gradient = React.createElement("UIGradient", {
					Color = gradient,
					Rotation = 90,
					
				}) or nil,
	})
end

function RaceResult:renderExpLabel(rewards)
	return rewardTextLabel(
		LAYOUT.ExpX,
		LAYOUT.ExpY,
		LAYOUT.ExpW,
		LAYOUT.ExpH,
		formatSigned(rewards.EXP) .. " EXP",
		EXP_TEXT_GRADIENT
	)
end

function RaceResult:renderCoinLabel(rewards)
	return rewardTextLabel(
		LAYOUT.CoinX,
		LAYOUT.CoinY,
		LAYOUT.CoinW,
		LAYOUT.CoinH,
		formatSigned(rewards.Coins) .. " Coin",
		COIN_TEXT_GRADIENT
	)
end

-- Gambar tombol (display saja, TIDAK menangkap klik) - boleh lebar & saling overlap.
local function actionImage(x, y, iconId)
	return React.createElement("ImageLabel", {
		Size = scaleSize(LAYOUT.ActionW, LAYOUT.ActionH, CANVAS_W, CANVAS_H),
		Position = scalePos(x, y, CANVAS_W, CANVAS_H),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Image = iconId,
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 11,
	})
end

-- Zona klik transparan, sempit (ClickW) & ditaruh pas di tengah tiap gambar tombol,
-- jadi tidak saling tumpang-tindih -> klik tiap tombol dijamin ke handler yang benar.
local function actionClickZone(x, y, onActivated)
	return React.createElement("TextButton", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = scaleSize(LAYOUT.ClickW, LAYOUT.ActionH, CANVAS_W, CANVAS_H),
		Position = scalePos(x + LAYOUT.ActionW / 2, y + LAYOUT.ActionH / 2, CANVAS_W, CANVAS_H),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 21,
		[React.Event.Activated] = onActivated,
	})
end

function RaceResult:renderActionButtons()
	return {
		MenuImage = actionImage(LAYOUT.MenuX, LAYOUT.MenuY, MENU_ICON_ID),
		TryAgainImage = actionImage(LAYOUT.TryAgainX, LAYOUT.TryAgainY, TRY_AGAIN_ICON_ID),
		FindMatchImage = actionImage(LAYOUT.FindMatchX, LAYOUT.FindMatchY, FIND_MATCH_ICON_ID),

		MenuClick = actionClickZone(LAYOUT.MenuX, LAYOUT.MenuY, function()
			if self.props.OnMenu then
				self.props.OnMenu()
			end
		end),

		TryAgainClick = actionClickZone(LAYOUT.TryAgainX, LAYOUT.TryAgainY, function()
			if self.props.OnTryAgain then
				self.props.OnTryAgain()
			end
		end),

		FindMatchClick = actionClickZone(LAYOUT.FindMatchX, LAYOUT.FindMatchY, function()
			if self.props.OnFindMatch then
				self.props.OnFindMatch()
			end
		end),
	}
end

function RaceResult:render()
	local payload = self.props.Payload or {}
	local isVisible = self.props.Visible == true
	local showRecap = self.props.ShowRecap == true
	local results = payload.results or {}

	local sorted = table.clone(results)
	table.sort(sorted, function(a, b)
		return (a.Rank or math.huge) < (b.Rank or math.huge)
	end)

	local performance = payload.performance or {}
	local rewards = payload.rewards or {}

	local cardChildren = {}

	for index, resultData in ipairs(sorted) do
		local rowY = LAYOUT.ListTopY + ((index - 1) * (LAYOUT.RowH + LAYOUT.RowGap))

		for key, element in pairs(self:renderResultRow(resultData, index, rowY)) do
			cardChildren[key] = element
		end
	end

	if showRecap then
		cardChildren.RecapBox = self:renderRecapRows(performance, rewards)

		for key, element in pairs(self:renderStars(performance)) do
			cardChildren[key] = element
		end

		cardChildren.ExpLabel = self:renderExpLabel(rewards)
		cardChildren.CoinLabel = self:renderCoinLabel(rewards)

		for key, element in pairs(self:renderActionButtons()) do
			cardChildren[key] = element
		end
	end

	return React.createElement("ScreenGui", {
		Name = "RaceResultGui",
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		Enabled = isVisible,
		DisplayOrder = 50,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, {
		Backdrop = React.createElement("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BackgroundTransparency = 0.45,
			BorderSizePixel = 0,
			ZIndex = 1,
		}),

		CanvasWrap = React.createElement("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 0.98),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 10,
		}, {
			AspectRatio = React.createElement("UIAspectRatioConstraint", {
				AspectRatio = CANVAS_W / CANVAS_H,
				AspectType = Enum.AspectType.FitWithinMaxSize,
			}),

			CardGroup = React.createElement("CanvasGroup", {
				ref = self.cardGroupRef,
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				GroupTransparency = 1,
				ZIndex = 10,
			}, {
				Scale = React.createElement("UIScale", {
					ref = self.cardScaleRef,
					Scale = 0.82,
				}),

				Card = imageFrame({
					Size = UDim2.fromScale(1, 1),
					BackgroundColor3 = Color3.fromRGB(28, 29, 38),
					Image = CARD_BACKGROUND_IMAGE_ID,
					BackgroundTransparency = 1,
					SliceCenter = CARD_BACKGROUND_SLICE_CENTER,
					ZIndex = 10,
				}, cardChildren),
			}),
		}),
	})
end

return RaceResult
