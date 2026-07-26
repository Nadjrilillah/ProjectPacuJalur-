local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))
local SkinConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("SkinConfig"))

local SkinShopPanel = React.Component:extend("SkinShopPanel")

-- Gradient beranimasi untuk label rarity Epic (ungu) & Limited (merah).
-- Ada pita putih terang di tengah (keypoint 0.5) - pas gradient-nya diputar, pita ini
-- menyapu keliling bikin efek "kilap" logam mengkilap.
local RARITY_GRADIENTS = {
	Epic = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(108, 28, 190)),
		ColorSequenceKeypoint.new(0.4, Color3.fromRGB(190, 110, 250)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(250, 236, 255)),
		ColorSequenceKeypoint.new(0.6, Color3.fromRGB(190, 110, 250)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(108, 28, 190)),
	}),
	Limited = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(190, 30, 30)),
		ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 128, 80)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 246, 224)),
		ColorSequenceKeypoint.new(0.6, Color3.fromRGB(255, 128, 80)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(190, 30, 30)),
	}),
}

-- Putar rotasi gradient terus-menerus, dipasang lewat ref pas UIGradient-nya mount.
local function startSpinningGradient(gradient, duration)
	if not gradient then
		return
	end

	TweenService:Create(
		gradient,
		TweenInfo.new(duration or 2, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1, false),
		{ Rotation = 360 }
	):Play()
end

local CANVAS_W = 1705
local CANVAS_H = 923

local RARITY_COLORS = {
	Common = Color3.fromRGB(150, 156, 168),
	Uncommon = Color3.fromRGB(62, 217, 78),
	Rare = Color3.fromRGB(57, 112, 240),
	Epic = Color3.fromRGB(151, 53, 220),
	Limited = Color3.fromRGB(219, 68, 55),
}

local RARITY_LABELS = {
	Common = "COMMON",
	Uncommon = "UNCOMMON",
	Rare = "RARE",
	Epic = "EPIC",
	Limited = "LIMITED",
}

local GOLD_COLOR = Color3.fromRGB(255, 196, 40)
local PANEL_BROWN = Color3.fromRGB(72, 47, 33)
local INNER_BROWN = Color3.fromRGB(96, 66, 48)
local GOLD_STROKE = Color3.fromRGB(232, 182, 96)
local CARD_CREAM = Color3.fromRGB(228, 218, 201)
local CARD_STROKE = Color3.fromRGB(176, 146, 106)
local GREEN = Color3.fromRGB(76, 200, 92)
local GREEN_DARK = Color3.fromRGB(44, 150, 66)
local BLUE = Color3.fromRGB(56, 120, 230)
local BLUE_DARK = Color3.fromRGB(34, 82, 170)
local PURPLE_STROKE = Color3.fromRGB(150, 90, 220)
local RED_CLOSE = Color3.fromRGB(196, 46, 58)
local DESC_BG = Color3.fromRGB(22, 18, 28)
local ARROW_GOLD = Color3.fromRGB(255, 196, 40)
local COIN_PILL_BG = Color3.fromRGB(40, 28, 22)

-- SEMUA ukuran/posisi ada di LAYOUT ini (px referensi terhadap CANVAS 1705x923),
-- tinggal ubah angka di sini buat geser/resize elemen manapun.
local LAYOUT = {
	-- Top bar (koin + close) di kanan atas, dibungkus container ber-outline ungu.
	TopBarW = 340,
	TopBarH = 74,
	TopBarMarginRight = 40,
	TopBarMarginTop = 26,

	-- Preview window (tempat 3D boat kelihatan) + overlay nama/deskripsi + panah + tab.
	PreviewW = 1000,
	PreviewH = 380,
	PreviewY = 24,

	DescW = 320,
	DescH = 96,
	DescInsetX = 18,
	DescInsetY = 344,

	ArrowSize = 200,

	TabW = 118,
	TabH = 44,
	TabGap = 10,

	-- Geser vertikal tombol tab, satuannya = kelipatan tinggi tab.
	-- Kecilkan angkanya kalau mau tab naik, besarkan kalau mau turun.
	TabOffsetY = 1.6,

	-- Panel bawah (grid item). Perkecil dua angka Panel* di bawah ini kalau mau lebih
	-- kecil lagi; kartu otomatis ikut mengecil karena tingginya = tinggi panel - pad.
	PanelW = 1180,
	PanelH = 400,
	PanelPad = 18,

	-- Panel di-anchor dari BAWAH canvas (bukan posisi Y absolut) supaya kalau
	-- PanelH diubah, panel tidak jadi melewati batas bawah & kepotong di layar
	-- rasio pendek seperti HP.
	PanelBottomMargin = 10,

	LeftBoxW = 190,

	-- Lebar tiap kartu = CardAspect * tinggi-kartu. Kecilkan CardAspect biar kartunya
	-- lebih ramping & lebih banyak muat di scroll.
	CardAspect = 0.58,
	CardGap = 12,

	-- Tinggi kartu relatif terhadap tinggi area scroll. Kurangi kalau mau jarak
	-- atas-bawah kartu makin lega (tepi kartu makin kelihatan).
	CardHeightScale = 0.86,
}

local function getRarityColor(rarity)
	return RARITY_COLORS[rarity or "Common"] or RARITY_COLORS.Common
end

local function getRarityLabel(rarity)
	return RARITY_LABELS[rarity or "Common"] or RARITY_LABELS.Common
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

local function orderedKeys(dictionary)
	local keys = {}

	for key in pairs(dictionary or {}) do
		table.insert(keys, key)
	end

	table.sort(keys)
	return keys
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

local function goldCoinIcon(size, extraProps)
	local props = {
		Size = size,
		BackgroundColor3 = GOLD_COLOR,
		BackgroundTransparency = 1,
		ZIndex = 32,
	}

	if extraProps then
		for key, value in pairs(extraProps) do
			props[key] = value
		end
	end

	return circleFrame(props, {
		Label = React.createElement("ImageLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = "rbxassetid://104480971227360",
			ScaleType = Enum.ScaleType.Fit,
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

function SkinShopPanel:init()
	self:setState({
		Tab = "Boat",
		SelectedId = nil,
	})
end

function SkinShopPanel:getCurrentSource()
	local inventory = self.props.Inventory or {}
	local tab = self.state.Tab

	if tab == "Dancer" then
		return inventory.CharacterSkins or {}
	end

	return inventory.BoatSkins or {}
end

function SkinShopPanel:getOwnership(skinId)
	local inventory = self.props.Inventory or {}

	if self.state.Tab == "Dancer" then
		local ownedMap = inventory.OwnedCharacterSkins or {}
		return ownedMap[skinId] == true, inventory.EquippedCharacterSkin == skinId
	end

	local ownedMap = inventory.OwnedBoatSkins or {}
	return ownedMap[skinId] == true, inventory.EquippedBoatSkin == skinId
end

function SkinShopPanel:getFilteredKeys()
	local source = self:getCurrentSource()
	local keys = {}

	for _, skinId in ipairs(orderedKeys(source)) do
		table.insert(keys, skinId)
	end

	return keys
end

function SkinShopPanel:getSelectedSkin()
	local source = self:getCurrentSource()
	local selectedId = self.state.SelectedId

	if selectedId and source[selectedId] then
		return selectedId, source[selectedId]
	end

	for _, skinId in ipairs(self:getFilteredKeys()) do
		return skinId, source[skinId]
	end

	return nil, nil
end

function SkinShopPanel:notifyPreview(skinId)
	if self.state.Tab == "Boat" and self.props.OnPreviewBoat then
		self.props.OnPreviewBoat(skinId)
	end
end

function SkinShopPanel:selectStep(step)
	local keys = self:getFilteredKeys()

	if #keys == 0 then
		return
	end

	local selectedId = select(1, self:getSelectedSkin())
	local currentIndex = 1

	for index, skinId in ipairs(keys) do
		if skinId == selectedId then
			currentIndex = index
			break
		end
	end

	local nextIndex = ((currentIndex - 1 + step) % #keys) + 1

	self:setState({
		SelectedId = keys[nextIndex],
	})

	self:notifyPreview(keys[nextIndex])
end

function SkinShopPanel:doAction(skinId)
	local isOwned = self:getOwnership(skinId)
	local tab = self.state.Tab

	self:setState({ SelectedId = skinId })
	self:notifyPreview(skinId)

	if isOwned then
		if tab == "Dancer" then
			if self.props.OnEquipCharacter then
				self.props.OnEquipCharacter(skinId)
			end
			return
		end

		if self.props.OnEquipBoat then
			self.props.OnEquipBoat(skinId)
		end
		return
	end

	local source = self:getCurrentSource()
	local skinData = source[skinId]

	if skinData and skinData.NotForSale then
		return
	end

	if tab == "Dancer" then
		if self.props.OnBuyCharacter then
			self.props.OnBuyCharacter(skinId)
		end
		return
	end

	if self.props.OnBuyBoat then
		self.props.OnBuyBoat(skinId)
	end
end

function SkinShopPanel:renderTab(label, tab, baseColor, darkColor)
	local selected = self.state.Tab == tab

	return React.createElement("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = selected and baseColor or darkColor,
		Position = UDim2.fromScale(0, LAYOUT.TabOffsetY),
		BorderSizePixel = 0,
		Text = label,
		TextScaled = false,
		TextSize = 10,
		Font = Enum.Font.FredokaOne,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextStrokeTransparency = 0.5,
		ZIndex = 22,
		[React.Event.Activated] = function()
			self:setState({
				Tab = tab,
				SelectedId = nil,
			})

			if self.props.OnTabChange then
				self.props.OnTabChange(tab)
			end
		end,
	}, {
		Corner = React.createElement("UICorner", { CornerRadius = UDim.new(0.2, 0) }),
		Stroke = React.createElement("UIStroke", {
			Thickness = 2,
			Color = selected and Color3.fromRGB(7, 7, 7) or darkColor,
			Transparency = selected and 0.35 or 0,
		}),
		Stroke2 = React.createElement("UIStroke", {
			Thickness = 2,
			Color = Color3.new(0.094118, 0.082353, 0.082353),
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 20 }),
	})
end

-- Kartu skin (gaya cream), isinya: icon kapal, nama, bar rarity, tombol GUNAKAN.
function SkinShopPanel:renderCard(skinId, skinData, layoutOrder)
	local isOwned, isEquipped = self:getOwnership(skinId)
	local selected = self.state.SelectedId == skinId
	local rarity = skinData.Rarity or "Common"
	local price = tonumber(skinData.Price) or 0
	local rarityGradient = RARITY_GRADIENTS[rarity]

	local actionElement

	----EQUIPED
	if isEquipped then
		actionElement = roundedFrame({
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = GREEN_DARK,
			Radius = 6,
			ZIndex = 24,
		}, {
			Label = React.createElement("TextLabel", {
				Size = UDim2.fromScale(0.6, 0.6),
				Position = UDim2.fromScale(0.2, 0.2),
				BackgroundTransparency = 1,
				Text = "Dipakai",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextScaled = true,
				Font = Enum.Font.FredokaOne,
				ZIndex = 25,
			}, {
				Stroke = React.createElement(
					"UIStroke",
					{
						Thickness = 1,
						Color = Color3.fromRGB(8, 8, 8),
						ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual,
					}
				),

				UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 18 }),
			}),
			Stroke2 = React.createElement(
				"UIStroke",
				{ Thickness = 1, Color = Color3.fromRGB(8, 8, 8), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
			),
		})

		---NOT FOR SALE
	elseif skinData.NotForSale then
		actionElement = roundedFrame({
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(120, 110, 96),
			BackgroundTransparency = 0.5,
			Radius = 999,
			ZIndex = 24,
		}, {
			Label = React.createElement("TextLabel", {
				Size = UDim2.fromScale(0.9, 0.8),
				Position = UDim2.fromScale(0.05, 0.1),
				BackgroundTransparency = 1,
				Text = "DAILY LOGIN",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextScaled = true,
				TextWrapped = true,
				Font = Enum.Font.FredokaOne,
				ZIndex = 25,
			}, {
				Corner = React.createElement("UICorner", { CornerRadius = UDim.new(0.5, 0) }),

				UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 20 }),
			}),
		})
	elseif isOwned then
		actionElement = React.createElement("TextButton", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = GREEN,
			BorderSizePixel = 0,
			Text = "Gunakan",
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextStrokeTransparency = 0.5,
			TextScaled = true,
			Font = Enum.Font.FredokaOne,
			ZIndex = 24,
			[React.Event.Activated] = function()
				self:doAction(skinId)
			end,
		}, {
			Corner = React.createElement("UICorner", { CornerRadius = UDim.new(0.3, 0) }),
			Stroke = React.createElement(
				"UIStroke",
				{ Thickness = 2, Color = GREEN_DARK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
			),
			UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 20 }),
		})
	else
		actionElement = React.createElement("TextButton", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = GREEN,
			BorderSizePixel = 0,
			Text = "",
			ZIndex = 24,
			[React.Event.Activated] = function()
				self:doAction(skinId)
			end,
		}, {
			Corner = React.createElement("UICorner", { CornerRadius = UDim.new(0.35, 0) }),
			Stroke = React.createElement(
				"UIStroke",
				{ Thickness = 2, Color = GREEN_DARK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
			),
			Layout = React.createElement("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(-0.1, 0),
			}),
			Icon = goldCoinIcon(UDim2.fromScale(0.55, 0.55), { LayoutOrder = 1 }),
			PriceLabel = React.createElement("TextLabel", {
				Size = UDim2.fromScale(0.5, 0.7),

				LayoutOrder = 2,
				BackgroundTransparency = 1,
				Text = tostring(price),
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextScaled = true,
				TextStrokeTransparency = 0.5,
				Font = Enum.Font.FredokaOne,
				ZIndex = 25,
			}, {
				UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 20 }),
			}),
		})
	end

	return roundedFrame({
		Size = UDim2.fromScale(0, LAYOUT.CardHeightScale),
		LayoutOrder = layoutOrder,
		BackgroundColor3 = CARD_CREAM,
		Radius = 16,
		ZIndex = 15,
	}, {
		AspectRatio = React.createElement("UIAspectRatioConstraint", {
			AspectRatio = LAYOUT.CardAspect,
			AspectType = Enum.AspectType.ScaleWithParentSize,
			DominantAxis = Enum.DominantAxis.Height,
		}),

		-- Border seleksi: kalau kartu terpilih & rarity Epic/Limited, warnanya putih
		-- lalu ditumpuk UIGradient rarity yang berputar (efek kilap keliling border);
		-- kalau terpilih tapi rarity lain, emas biasa; kalau tidak terpilih, stroke card.
		Stroke = React.createElement("UIStroke", {
			Thickness = selected and 4 or 2,
			Color = selected and (rarityGradient and Color3.fromRGB(255, 255, 255) or GOLD_COLOR) or CARD_STROKE,
		}, (selected and rarityGradient) and {
			Gradient = React.createElement("UIGradient", {
				Color = rarityGradient,
				Rotation = 0,
				ref = function(instance)
					if instance then
						startSpinningGradient(instance, 1.5)
					end
				end,
			}),
		} or nil),

		SelectArea = React.createElement("TextButton", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Text = "",
			ZIndex = 14,
			[React.Event.Activated] = function()
				self:setState({ SelectedId = skinId })
				self:notifyPreview(skinId)
			end,
		}),

		Content = React.createElement("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = 16,
		}, {
			Padding = React.createElement("UIPadding", {
				PaddingTop = UDim.new(0.06, 0),
				PaddingBottom = UDim.new(0.06, 0),
				PaddingLeft = UDim.new(0.08, 0),
				PaddingRight = UDim.new(0.08, 0),
			}),
			Layout = React.createElement("UIListLayout", {
				FillDirection = Enum.FillDirection.Vertical,
				SortOrder = Enum.SortOrder.LayoutOrder,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				Padding = UDim.new(0.03, 0),
			}),

			Icon = React.createElement("ImageLabel", {
				Size = UDim2.fromScale(1, 0.42),
				LayoutOrder = 1,
				BackgroundTransparency = 1,
				Image = skinData.Icon or "rbxassetid://0",
				ScaleType = Enum.ScaleType.Fit,
				ZIndex = 17,
			}),

			NameLabel = React.createElement("TextLabel", {
				Size = UDim2.fromScale(1, 0.14),
				LayoutOrder = 2,
				BackgroundTransparency = 1,
				Text = skinData.DisplayName or skinId,
				TextColor3 = Color3.fromRGB(70, 48, 28),
				TextScaled = true,
				Font = Enum.Font.FredokaOne,
				ZIndex = 17,
			}, {
				UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 18 }),
			}),

			RarityBar = roundedFrame({
				Size = UDim2.fromScale(0.86, 0.09),
				LayoutOrder = 3,
				-- Epic/Limited pakai warna dasar putih supaya gradient-nya terlihat murni;
				-- rarity lain tetap warna solid biasa.
				BackgroundColor3 = rarityGradient and Color3.fromRGB(255, 255, 255) or getRarityColor(rarity),
				Radius = 999,
				ZIndex = 17,
			}, {
				Gradient = rarityGradient and React.createElement("UIGradient", {
					Color = rarityGradient,
					Rotation = 0,
					ref = function(instance)
						if instance then
							startSpinningGradient(instance, 2)
						end
					end,
				}) or nil,

				Label = React.createElement("TextLabel", {
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					Text = getRarityLabel(rarity),
					TextColor3 = Color3.fromRGB(255, 255, 255),
					TextStrokeTransparency = 0.3,
					TextScaled = true,
					Font = Enum.Font.GothamBlack,
					ZIndex = 18,
				}, {
					UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 11 }),
				}),
			}),

			Action = React.createElement("Frame", {
				Size = UDim2.fromScale(0.94, 0.2),
				LayoutOrder = 4,
				BackgroundTransparency = 1,
				ZIndex = 20,
			}, {
				Content = actionElement,
			}),
		}),
	})
end

function SkinShopPanel:renderCardList()
	local source = self:getCurrentSource()

	local items = {
		Layout = React.createElement("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, LAYOUT.CardGap),
		}),
		Padding = React.createElement("UIPadding", {
			PaddingLeft = UDim.new(0, 6),
			PaddingRight = UDim.new(0, 6),
		}),
	}

	for index, skinId in ipairs(self:getFilteredKeys()) do
		items[skinId] = self:renderCard(skinId, source[skinId], index)
	end

	return items
end

function SkinShopPanel:render()
	local inventory = self.props.Inventory or {}
	local isVisible = self.props.Visible == true

	local selectedId, selectedSkin = self:getSelectedSkin()
	local selectedName = "-"
	local selectedDescription = SkinConfig.GetDescriptionForSkin(nil)
	local selectedIcon = "rbxassetid://0"

	if selectedSkin then
		selectedName = selectedSkin.DisplayName or selectedId
		selectedDescription = SkinConfig.GetDescriptionForSkin(selectedSkin)
		selectedIcon = selectedSkin.Icon or "rbxassetid://0"
	end

	local previewX = (CANVAS_W - LAYOUT.PreviewW) / 2
	local panelX = (CANVAS_W - LAYOUT.PanelW) / 2
	local panelY = CANVAS_H - LAYOUT.PanelH - LAYOUT.PanelBottomMargin

	-- Hitung lebar canvas scroll SECARA EKSPLISIT dari jumlah kartu, biar dijamin
	-- muat semua & bisa di-scroll sampai kartu terakhir (AutomaticCanvasSize sering
	-- meleset kalau lebar kartu berasal dari UIAspectRatioConstraint).
	local scrollW = LAYOUT.PanelW - LAYOUT.LeftBoxW - (LAYOUT.PanelPad * 3)
	local scrollH = LAYOUT.PanelH - (LAYOUT.PanelPad * 2)
	local cardW = LAYOUT.CardAspect * scrollH * LAYOUT.CardHeightScale
	local cardCount = #self:getFilteredKeys()
	local totalCardsW = (cardCount * cardW) + ((cardCount + 1) * LAYOUT.CardGap) + 12
	local canvasXScale = math.max(totalCardsW / scrollW, 1)

	return React.createElement("Frame", {
		Name = "SkinShopPanel",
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

			-- ===== TOP BAR (koin + close), container ber-outline ungu =====
			TopBar = roundedFrame({
				Size = scaleSize(LAYOUT.TopBarW, LAYOUT.TopBarH, CANVAS_W, CANVAS_H),
				Position = scalePos(
					CANVAS_W - LAYOUT.TopBarW - LAYOUT.TopBarMarginRight,
					LAYOUT.TopBarMarginTop,
					CANVAS_W,
					CANVAS_H
				),
				BackgroundColor3 = Color3.fromRGB(30, 22, 30),
				BackgroundTransparency = 1,
				Radius = 16,
				ZIndex = 30,
			}, {

				CoinPill = roundedFrame({
					AnchorPoint = Vector2.new(0, 0.5),
					Size = UDim2.fromScale(0.62, 0.66),
					Position = UDim2.fromScale(0.05, 0.5),
					BackgroundColor3 = COIN_PILL_BG,
					Radius = 999,
					ZIndex = 31,
				}, {
					Icon = goldCoinIcon(UDim2.fromScale(2, 2), {
						AnchorPoint = Vector2.new(0, 0.5),
						Position = UDim2.fromScale(-1, 0.5),
						ZIndex = 34,
					}),
					Amount = React.createElement("TextLabel", {
						AnchorPoint = Vector2.new(1, 0.5),
						Size = UDim2.fromScale(0.9, 0.7),
						Position = UDim2.fromScale(0.5, 0.5),
						BackgroundTransparency = 1,
						Text = tostring(inventory.Coins or 0),
						TextColor3 = GOLD_COLOR,
						TextXAlignment = Enum.TextXAlignment.Right,
						TextScaled = true,
						Font = Enum.Font.FredokaOne,
						ZIndex = 32,
					}, {
						UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 26 }),
					}),
				}),

				CloseButton = React.createElement("ImageButton", {
					AnchorPoint = Vector2.new(1, 0.5),
					Size = UDim2.fromScale(0.22, 1),
					Position = UDim2.fromScale(0.96, 0.5),
					BackgroundColor3 = RED_CLOSE,
					BorderSizePixel = 0,
					Image = "rbxassetid://112754487055583",
					ZIndex = 31,
					[React.Event.Activated] = function()
						if self.props.OnClose then
							self.props.OnClose()
						end
					end,
				}, {
					Corner = React.createElement("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
					Stroke = React.createElement("UIStroke", { Thickness = 2, Color = Color3.fromRGB(120, 24, 34) }),
					Padding = React.createElement("UIPadding", {
						PaddingTop = UDim.new(0.2, 0),
						PaddingBottom = UDim.new(0.2, 0),
					}),
				}),
			}),

			-- ===== PREVIEW WINDOW (3D boat kelihatan lewat sini) =====
			Preview = React.createElement("Frame", {
				Size = scaleSize(LAYOUT.PreviewW, LAYOUT.PreviewH, CANVAS_W, CANVAS_H),
				Position = scalePos(previewX, LAYOUT.PreviewY, CANVAS_W, CANVAS_H),
				BackgroundTransparency = 1,
				ZIndex = 6,
			}, {
				-- Overlay nama + deskripsi skin, kotak gelap di kiri preview.
				DescBox = roundedFrame({
					Size = scaleSize(LAYOUT.DescW, LAYOUT.DescH, LAYOUT.PreviewW, LAYOUT.PreviewH),
					Position = scalePos(LAYOUT.DescInsetX, LAYOUT.DescInsetY, LAYOUT.PreviewW, LAYOUT.PreviewH),
					BackgroundColor3 = DESC_BG,
					BackgroundTransparency = 0.2,
					Radius = 10,
					ZIndex = 8,
				}, {
					NameLabel = React.createElement("TextLabel", {
						Size = scaleSize(LAYOUT.DescW - 28, 30, LAYOUT.DescW, LAYOUT.DescH),
						Position = scalePos(14, 10, LAYOUT.DescW, LAYOUT.DescH),
						BackgroundTransparency = 1,
						Text = selectedName,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextColor3 = GOLD_COLOR,
						TextScaled = true,
						Font = Enum.Font.FredokaOne,
						ZIndex = 9,
					}, {
						UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 22 }),
					}),
					DescLabel = React.createElement("TextLabel", {
						Size = scaleSize(LAYOUT.DescW - 28, 48, LAYOUT.DescW, LAYOUT.DescH),
						Position = scalePos(14, 42, LAYOUT.DescW, LAYOUT.DescH),
						BackgroundTransparency = 1,
						Text = selectedDescription,
						TextXAlignment = Enum.TextXAlignment.Left,
						TextYAlignment = Enum.TextYAlignment.Top,
						TextWrapped = true,
						TextColor3 = Color3.fromRGB(210, 200, 190),
						TextScaled = true,
						Font = Enum.Font.Gotham,
						ZIndex = 9,
					}, {
						UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 13 }),
					}),
				}),

				NavLeft = React.createElement("TextButton", {
					AnchorPoint = Vector2.new(0, 0.5),
					Size = scaleSize(LAYOUT.ArrowSize, LAYOUT.ArrowSize, LAYOUT.PreviewW, LAYOUT.PreviewH),
					Position = UDim2.fromScale(0, 0.7),
					BackgroundTransparency = 1,
					Text = "‹",
					TextColor3 = ARROW_GOLD,
					TextStrokeTransparency = 0.3,
					TextScaled = true,
					Font = Enum.Font.FredokaOne,
					ZIndex = 12,
					[React.Event.Activated] = function()
						self:selectStep(-1)
					end,
				}),

				NavRight = React.createElement("TextButton", {
					AnchorPoint = Vector2.new(1, 0.5),
					Size = scaleSize(LAYOUT.ArrowSize, LAYOUT.ArrowSize, LAYOUT.PreviewW, LAYOUT.PreviewH),
					Position = UDim2.fromScale(1, 0.7),
					BackgroundTransparency = 1,
					Text = "›",
					TextColor3 = ARROW_GOLD,
					TextStrokeTransparency = 0.3,
					TextScaled = true,
					Font = Enum.Font.FredokaOne,
					ZIndex = 12,
					[React.Event.Activated] = function()
						self:selectStep(1)
					end,
				}),

				-- Tab KAPAL / SKIN di pojok kanan-bawah preview.
				TabRow = React.createElement("Frame", {
					AnchorPoint = Vector2.new(1, 1),
					Size = scaleSize(LAYOUT.TabW * 2 + LAYOUT.TabGap, LAYOUT.TabH, LAYOUT.PreviewW, LAYOUT.PreviewH),
					Position = scalePos(LAYOUT.PreviewW - 10, LAYOUT.PreviewH + 2, LAYOUT.PreviewW, LAYOUT.PreviewH),
					BackgroundTransparency = 1,
					ZIndex = 20,
				}, {
					Layout = React.createElement("UIListLayout", {
						FillDirection = Enum.FillDirection.Horizontal,
						SortOrder = Enum.SortOrder.LayoutOrder,
						HorizontalAlignment = Enum.HorizontalAlignment.Right,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Padding = UDim.new(0, LAYOUT.TabGap),
					}),
					KapalTab = React.createElement("Frame", {
						Size = UDim2.fromScale(0.485, 1),
						LayoutOrder = 1,
						BackgroundTransparency = 1,
					}, {
						Button = self:renderTab("KAPAL", "Boat", GREEN, GREEN_DARK),
					}),
					SkinTab = React.createElement("Frame", {
						Size = UDim2.fromScale(0.485, 1),
						LayoutOrder = 2,
						BackgroundTransparency = 1,
					}, {
						Button = self:renderTab("SKIN", "Dancer", BLUE, BLUE_DARK),
					}),
				}),
			}),

			-- ===== PANEL BAWAH (grid item) =====
			ShopPanel = roundedFrame({
				Size = scaleSize(LAYOUT.PanelW, LAYOUT.PanelH, CANVAS_W, CANVAS_H),
				Position = scalePos(panelX, panelY, CANVAS_W, CANVAS_H),
				BackgroundColor3 = PANEL_BROWN,
				BackgroundTransparency = 0.05,
				Radius = 22,
				ZIndex = 9,
			}, {
				Stroke = React.createElement("UIStroke", { Thickness = 4, Color = GOLD_STROKE }),

				-- Kotak besar kiri: preview besar skin terpilih.
				LeftBox = roundedFrame({
					Size = scaleSize(
						LAYOUT.LeftBoxW,
						LAYOUT.PanelH - (LAYOUT.PanelPad * 2),
						LAYOUT.PanelW,
						LAYOUT.PanelH
					),
					Position = scalePos(LAYOUT.PanelPad, LAYOUT.PanelPad, LAYOUT.PanelW, LAYOUT.PanelH),
					BackgroundColor3 = INNER_BROWN,
					Radius = 14,
					ZIndex = 10,
				}, {
					Icon = React.createElement("ImageLabel", {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Size = UDim2.fromScale(0.86, 0.7),
						Position = UDim2.fromScale(0.5, 0.42),
						BackgroundTransparency = 1,
						Image = selectedIcon,
						ScaleType = Enum.ScaleType.Fit,
						ZIndex = 11,
					}),
					Name = React.createElement("TextLabel", {
						AnchorPoint = Vector2.new(0.5, 1),
						Size = UDim2.fromScale(0.9, 0.16),
						Position = UDim2.fromScale(0.5, 0.94),
						BackgroundTransparency = 1,
						Text = selectedName,
						TextColor3 = Color3.fromRGB(255, 240, 210),
						TextScaled = true,
						Font = Enum.Font.FredokaOne,
						ZIndex = 11,
					}, {
						UITextSizeConstraint = React.createElement("UITextSizeConstraint", { MaxTextSize = 22 }),
					}),
				}),

				-- Baris kartu skin (scroll horizontal) di sebelah kanan LeftBox.
				Items = React.createElement("ScrollingFrame", {
					Size = scaleSize(
						LAYOUT.PanelW - LAYOUT.LeftBoxW - (LAYOUT.PanelPad * 3),
						LAYOUT.PanelH - (LAYOUT.PanelPad * 2),
						LAYOUT.PanelW,
						LAYOUT.PanelH
					),
					Position = scalePos(
						LAYOUT.LeftBoxW + (LAYOUT.PanelPad * 2),
						LAYOUT.PanelPad,
						LAYOUT.PanelW,
						LAYOUT.PanelH
					),
					BackgroundTransparency = 1,
					BorderSizePixel = 0,
					CanvasSize = UDim2.fromScale(canvasXScale, 0),
					ScrollingDirection = Enum.ScrollingDirection.X,
					ScrollBarThickness = 8,
					ScrollBarImageColor3 = GOLD_STROKE,
					ZIndex = 14,
				}, self:renderCardList()),
			}),
		}),
	})
end

return SkinShopPanel
