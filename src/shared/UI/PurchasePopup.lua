local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))
local Emitter2DField = require(script.Parent:WaitForChild("Emitter2DField"))

local PurchasePopup = React.Component:extend("PurchasePopup")

local CARD_W, CARD_H = 380, 470

local RARITY_COLORS = {
	Common = Color3.fromRGB(196, 199, 206),
	Uncommon = Color3.fromRGB(62, 217, 78),
	Rare = Color3.fromRGB(57, 112, 240),
	Epic = Color3.fromRGB(170, 80, 245),
	Limited = Color3.fromRGB(255, 196, 40),
}

local RARITY_LABELS = {
	Common = "COMMON",
	Uncommon = "UNCOMMON",
	Rare = "RARE",
	Epic = "EPIC",
	Limited = "LIMITED",
}

-- Ray sunburst berputar di belakang ikon. Isi id-nya kalau punya asset sunburst;
-- kalau kosong (rbxassetid://0), ray-nya otomatis dilewati.
local RAYS_IMAGE_ID = "rbxassetid://0"
local GLOW_IMAGE_ID = "rbxasset://textures/particles/glow.dds"

local VFX_FOLDER_NAME = "VFX"

local function findSharedVFXTemplate(name)
	local vfxFolder = ReplicatedStorage:FindFirstChild(VFX_FOLDER_NAME)
	return vfxFolder and vfxFolder:FindFirstChild(name)
end

local function isValidImage(image)
	return typeof(image) == "string" and image ~= "" and image ~= "rbxassetid://0"
end

local function getRarityColor(rarity)
	return RARITY_COLORS[rarity or "Common"] or RARITY_COLORS.Common
end

local function lighten(color, amount)
	return color:Lerp(Color3.new(1, 1, 1), amount)
end

function PurchasePopup:init()
	self.cardRef = React.createRef()
	self.glowRef = React.createRef()
	self.raysRef = React.createRef()
	self.iconScaleRef = React.createRef()
	self.shineRef = React.createRef()
	self._loopsStarted = false
end

function PurchasePopup:startLoops()
	if self._loopsStarted then
		return
	end
	self._loopsStarted = true

	local glow = self.glowRef:getValue()
	if glow then
		glow.ImageTransparency = 0.55
		TweenService:Create(
			glow,
			TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ ImageTransparency = 0.18 }
		):Play()
	end

	local rays = self.raysRef:getValue()
	if rays then
		TweenService:Create(
			rays,
			TweenInfo.new(9, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1, false),
			{ Rotation = 360 }
		):Play()
	end
end

function PurchasePopup:animateIn()
	local card = self.cardRef:getValue()
	local iconScale = self.iconScaleRef:getValue()
	local shine = self.shineRef:getValue()

	if card then
		card.Size = UDim2.fromOffset(CARD_W * 0.4, CARD_H * 0.4)
		card.Rotation = -6
		TweenService:Create(card, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(CARD_W, CARD_H),
			Rotation = 0,
		}):Play()
	end

	if iconScale then
		iconScale.Scale = 0
		task.delay(0.12, function()
			local current = self.iconScaleRef:getValue()
			if current then
				TweenService:Create(
					current,
					TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
					{ Scale = 1 }
				):Play()
			end
		end)
	end

	if shine then
		shine.Position = UDim2.new(-0.6, 0, -0.5, 0)
		task.delay(0.2, function()
			local current = self.shineRef:getValue()
			if current then
				current.Position = UDim2.new(-0.6, 0, -0.5, 0)
				TweenService:Create(
					current,
					TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Position = UDim2.new(1.3, 0, -0.5, 0) }
				):Play()
			end
		end)
	end

	self:startLoops()
end

function PurchasePopup:didMount()
	if self.props.Visible then
		self:animateIn()
	end
end

function PurchasePopup:didUpdate(prevProps)
	if self.props.Token ~= nil and self.props.Token ~= prevProps.Token then
		self:animateIn()
	elseif self.props.Visible and not prevProps.Visible then
		self:animateIn()
	end
end

function PurchasePopup:render()
	local isVisible = self.props.Visible == true
	local rarity = self.props.Rarity or "Common"
	local color = getRarityColor(rarity)
	local colorLight = lighten(color, 0.5)

	return React.createElement("TextButton", {
		Name = "PurchasePopup",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = isVisible and 0.5 or 1,
		BorderSizePixel = 0,
		Text = "",
		Visible = isVisible,
		ZIndex = 100,
		[React.Event.Activated] = function()
			if self.props.OnClose then
				self.props.OnClose()
			end
		end,
	}, {
		-- Glow lembut berdenyut di belakang card (warna rarity).
		Glow = React.createElement("ImageLabel", {
			ref = self.glowRef,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.45),
			Size = UDim2.fromOffset(CARD_W * 2, CARD_H * 1.9),
			BackgroundTransparency = 1,
			Image = GLOW_IMAGE_ID,
			ImageColor3 = color,
			ImageTransparency = 0.4,
			ZIndex = 99,
		}),

		-- Sunburst ray berputar (opsional, muncul kalau RAYS_IMAGE_ID diisi).
		Rays = isValidImage(RAYS_IMAGE_ID) and React.createElement("ImageLabel", {
			ref = self.raysRef,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.42),
			Size = UDim2.fromOffset(CARD_W * 2.2, CARD_W * 2.2),
			BackgroundTransparency = 1,
			Image = RAYS_IMAGE_ID,
			ImageColor3 = colorLight,
			ImageTransparency = 0.5,
			ZIndex = 100,
		}) or nil,

		Card = React.createElement("Frame", {
			ref = self.cardRef,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.45),
			Size = UDim2.fromOffset(CARD_W, CARD_H),
			BackgroundColor3 = Color3.fromRGB(20, 20, 30),
			BorderSizePixel = 0,
			ZIndex = 101,
		}, {
			Corner = React.createElement("UICorner", { CornerRadius = UDim.new(0, 24) }),
			Stroke = React.createElement("UIStroke", { Thickness = 3, Color = color }),

			-- Gradient latar card, gelap ke tint rarity halus.
			Gradient = React.createElement("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(34, 34, 50)),
					ColorSequenceKeypoint.new(1, color:Lerp(Color3.fromRGB(16, 16, 24), 0.72)),
				}),
			}),

			-- Emitter partikel (burst sekali + sparkle terus).
			Burst = React.createElement(Emitter2DField, {
				Size = UDim2.fromScale(1, 1),
				Position = UDim2.fromScale(0.5, 0.42),
				AnchorPoint = Vector2.new(0.5, 0.5),
				ZIndex = 102,
				Template = findSharedVFXTemplate("PopupEffect"),
				Continuous = false,
				BurstToken = self.props.Token,
				BurstCount = 45,
			}),

			Sparkle = React.createElement(Emitter2DField, {
				Size = UDim2.fromScale(1, 1),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Vector2.new(0.5, 0.5),
				ZIndex = 101,
				Template = findSharedVFXTemplate("Sparkle"),
				Continuous = true,
			}),

			-- Kilau diagonal yang menyapu sekali pas card muncul (di-clip ke bentuk card).
			ShineClip = React.createElement("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				ClipsDescendants = true,
				ZIndex = 103,
			}, {
				Corner = React.createElement("UICorner", { CornerRadius = UDim.new(0, 24) }),
				Band = React.createElement("Frame", {
					ref = self.shineRef,
					Size = UDim2.new(0.35, 0, 2, 0),
					Position = UDim2.new(-0.6, 0, -0.5, 0),
					Rotation = 22,
					BackgroundColor3 = Color3.fromRGB(255, 255, 255),
					BorderSizePixel = 0,
					ZIndex = 104,
				}, {
					Fade = React.createElement("UIGradient", {
						Transparency = NumberSequence.new({
							NumberSequenceKeypoint.new(0, 1),
							NumberSequenceKeypoint.new(0.5, 0.55),
							NumberSequenceKeypoint.new(1, 1),
						}),
					}),
				}),
			}),

			Banner = React.createElement("TextLabel", {
				AnchorPoint = Vector2.new(0.5, 0),
				Size = UDim2.new(1, -40, 0, 40),
				Position = UDim2.fromScale(0.5, 0.05),
				BackgroundTransparency = 1,
				Text = "✦ BERHASIL DIBELI ✦",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextStrokeTransparency = 0.3,
				TextScaled = true,
				Font = Enum.Font.FredokaOne,
				ZIndex = 105,
			}, {
				UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 24 }),
				Gradient = React.createElement("UIGradient", {
					Rotation = 90,
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 240, 190)),
						ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 200, 90)),
					}),
				}),
			}),

			IconHolder = React.createElement("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.42),
				Size = UDim2.fromOffset(200, 200),
				BackgroundTransparency = 1,
				ZIndex = 104,
			}, {
				IconScale = React.createElement("UIScale", {
					ref = self.iconScaleRef,
					Scale = 1,
				}),
				Frame = React.createElement("Frame", {
					Size = UDim2.fromScale(1, 1),
					BackgroundColor3 = Color3.fromRGB(14, 14, 22),
					BorderSizePixel = 0,
					ZIndex = 104,
				}, {
					Corner = React.createElement("UICorner", { CornerRadius = UDim.new(0, 20) }),
					Stroke = React.createElement("UIStroke", { Thickness = 3, Color = colorLight }),
					Icon = React.createElement("ImageLabel", {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Size = UDim2.fromScale(0.86, 0.86),
						Position = UDim2.fromScale(0.5, 0.5),
						BackgroundTransparency = 1,
						Image = self.props.Icon or "rbxassetid://0",
						ScaleType = Enum.ScaleType.Fit,
						ZIndex = 105,
					}),
				}),
			}),

			RarityTag = React.createElement("Frame", {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0.66),
				Size = UDim2.fromOffset(160, 34),
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				ZIndex = 104,
			}, {
				Corner = React.createElement("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
				Stroke = React.createElement("UIStroke", { Thickness = 2, Color = colorLight }),
				Gradient = React.createElement("UIGradient", {
					Rotation = 90,
					Color = ColorSequence.new({
						ColorSequenceKeypoint.new(0, colorLight),
						ColorSequenceKeypoint.new(1, color),
					}),
				}),
				Label = React.createElement("TextLabel", {
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					Text = RARITY_LABELS[rarity] or "COMMON",
					TextColor3 = Color3.fromRGB(255, 255, 255),
					TextStrokeTransparency = 0.4,
					TextScaled = true,
					Font = Enum.Font.GothamBlack,
					ZIndex = 105,
				}, {
					UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 14 }),
				}),
			}),

			NameLabel = React.createElement("TextLabel", {
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0.74),
				Size = UDim2.new(1, -40, 0, 44),
				BackgroundTransparency = 1,
				Text = self.props.SkinName or "-",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextStrokeTransparency = 0.5,
				TextScaled = true,
				Font = Enum.Font.FredokaOne,
				ZIndex = 104,
			}, {
				UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 28 }),
			}),

			CloseButton = React.createElement("TextButton", {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromScale(0.5, 0.95),
				Size = UDim2.fromOffset(210, 52),
				BackgroundColor3 = Color3.fromRGB(66, 208, 108),
				BorderSizePixel = 0,
				Text = "MANTAP!",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextScaled = true,
				TextStrokeTransparency = 0.4,
				Font = Enum.Font.FredokaOne,
				ZIndex = 104,
				[React.Event.Activated] = function()
					if self.props.OnClose then
						self.props.OnClose()
					end
				end,
			}, {
				Corner = React.createElement("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
				Stroke = React.createElement("UIStroke", { Thickness = 3, Color = Color3.fromRGB(38, 138, 66) }),
				Padding = React.createElement("UIPadding", {
					PaddingTop = UDim.new(0.14, 0),
					PaddingBottom = UDim.new(0.14, 0),
				}),
				UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 24 }),
			}),
		}),
	})
end

return PurchasePopup
