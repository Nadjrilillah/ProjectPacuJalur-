local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))

local SkinShopPanel = React.Component:extend("SkinShopPanel")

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

	children.Corner = React.createElement("UICorner", {
		CornerRadius = UDim.new(0, props.Radius or 8),
	})

	props.Radius = nil
	return React.createElement("Frame", props, children)
end

local function blueButton(text, position, size, callback)
	return React.createElement("TextButton", {
		Size = size,
		Position = position,
		BackgroundColor3 = Color3.fromRGB(70, 121, 235),
		BorderSizePixel = 0,
		Text = text,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextScaled = true,
		TextStrokeTransparency = 0.35,
		Font = Enum.Font.GothamBlack,
		ZIndex = 20,
		[React.Event.Activated] = callback,
	}, {
		Corner = React.createElement("UICorner", {
			CornerRadius = UDim.new(0, 8),
		}),
		Stroke = React.createElement("UIStroke", {
			Thickness = 2,
			Color = Color3.fromRGB(22, 44, 122),
		}),
	})
end

function SkinShopPanel:init()
	local mode = self.props.Mode or "Shop"
	local tab = "Boat"

	self:setState({
		Tab = tab,
		SelectedId = nil,
		Mode = mode,
	})
end

function SkinShopPanel:didUpdate(previousProps)
	if previousProps.Mode ~= self.props.Mode then
		self:setState({
			Mode = self.props.Mode or "Shop",
			SelectedId = nil,
		})
	end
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

function SkinShopPanel:getSelectedSkin()
	local source = self:getCurrentSource()
	local selectedId = self.state.SelectedId

	if selectedId and source[selectedId] then
		return selectedId, source[selectedId]
	end

	for _, skinId in ipairs(orderedKeys(source)) do
		return skinId, source[skinId]
	end

	return nil, nil
end

function SkinShopPanel:doAction(skinId)
	local isOwned = self:getOwnership(skinId)
	local tab = self.state.Tab
	local mode = self.props.Mode or "Shop"

	if mode == "Customize" then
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

function SkinShopPanel:renderCategoryButton(label, y, tab)
	local selected = self.state.Tab == tab
	local color = Color3.fromRGB(69, 113, 232)

	if selected then
		color = Color3.fromRGB(244, 244, 244)
	end

	return React.createElement("TextButton", {
		Size = UDim2.fromOffset(58, 22),
		Position = UDim2.fromOffset(170, y),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Text = label,
		TextScaled = true,
		Font = Enum.Font.GothamBlack,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextStrokeTransparency = 0.3,
		ZIndex = 21,
		[React.Event.Activated] = function()
			self:setState({
				Tab = tab,
				SelectedId = nil,
			})
		end,
	}, {
		Corner = React.createElement("UICorner", {
			CornerRadius = UDim.new(0, 6),
		}),
		Stroke = React.createElement("UIStroke", {
			Thickness = 1,
			Color = Color3.fromRGB(18, 34, 99),
		}),
	})
end

function SkinShopPanel:renderRarityButton(label, y, color)
	return React.createElement("TextButton", {
		Size = UDim2.fromOffset(58, 20),
		Position = UDim2.fromOffset(170, y),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Text = label,
		TextScaled = true,
		Font = Enum.Font.GothamBlack,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextStrokeTransparency = 0.35,
		ZIndex = 20,
	}, {
		Corner = React.createElement("UICorner", {
			CornerRadius = UDim.new(0, 6),
		}),
		Stroke = React.createElement("UIStroke", {
			Thickness = 1,
			Color = Color3.fromRGB(18, 34, 99),
		}),
	})
end

function SkinShopPanel:renderItemCard(skinId, skinData, index)
	local column = (index - 1) % 3
	local row = math.floor((index - 1) / 3)
	local x = 52 + (column * 74)
	local y = 28 + (row * 74)
	local isOwned, isEquipped = self:getOwnership(skinId)
	local selected = self.state.SelectedId == skinId
	local priceText = tostring(skinData.Price or 0)

	if isOwned then
		priceText = "Equip"
	end

	if isEquipped then
		priceText = "Equipped"
	end

	local strokeColor = Color3.fromRGB(31, 42, 84)
	if selected then
		strokeColor = Color3.fromRGB(255, 242, 81)
	end

	return roundedFrame({
		Size = UDim2.fromOffset(68, 68),
		Position = UDim2.fromOffset(x, y),
		BackgroundColor3 = Color3.fromRGB(154, 163, 179),
		Radius = 8,
		ZIndex = 15,
	}, {
		Stroke = React.createElement("UIStroke", {
			Thickness = 2,
			Color = strokeColor,
		}),

		Icon = React.createElement("ImageButton", {
			Size = UDim2.fromOffset(60, 44),
			Position = UDim2.fromOffset(4, 4),
			BackgroundTransparency = 1,
			Image = skinData.Icon or "rbxassetid://0",
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 16,
			[React.Event.Activated] = function()
				self:setState({
					SelectedId = skinId,
				})
			end,
		}),

		Shine = React.createElement("ImageLabel", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = "rbxassetid://0",
			ImageTransparency = 0.75,
			ZIndex = 15,
		}),

		Action = React.createElement("TextButton", {
			Size = UDim2.fromOffset(48, 14),
			Position = UDim2.fromOffset(10, 51),
			BackgroundColor3 = Color3.fromRGB(44, 207, 73),
			BorderSizePixel = 0,
			Text = priceText,
			TextScaled = true,
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextStrokeTransparency = 0.35,
			Font = Enum.Font.GothamBlack,
			ZIndex = 17,
			[React.Event.Activated] = function()
				self:doAction(skinId)
			end,
		}, {
			Corner = React.createElement("UICorner", {
				CornerRadius = UDim.new(0, 4),
			}),
		}),
	})
end

function SkinShopPanel:renderGridItems()
	local source = self:getCurrentSource()
	local items = {}

	for index, skinId in ipairs(orderedKeys(source)) do
		items[skinId] = self:renderItemCard(skinId, source[skinId], index)
	end

	return items
end

function SkinShopPanel:render()
	local inventory = self.props.Inventory or {}
	local isVisible = self.props.Visible == true
	local mode = self.props.Mode or "Shop"
	local title = "Store"

	if mode == "Customize" then
		title = "Customize"
	end

	local selectedId, selectedSkin = self:getSelectedSkin()
	local selectedName = "-"
	local selectedIcon = "rbxassetid://0"

	if selectedSkin then
		selectedName = selectedSkin.DisplayName or selectedId
		selectedIcon = selectedSkin.Icon or "rbxassetid://0"
	end

	local gridItems = self:renderGridItems()

	return React.createElement("ScreenGui", {
		IgnoreGuiInset = true,
		ResetOnSpawn = false,
		Enabled = isVisible,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, {
		Background = React.createElement("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(45, 156, 226),
			BorderSizePixel = 0,
			ZIndex = 1,
		}, {
			Gradient = React.createElement("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(36, 129, 219)),
					ColorSequenceKeypoint.new(0.5, Color3.fromRGB(113, 202, 239)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(13, 111, 185)),
				}),
			}),
		}),

		Back = blueButton("⬅ Back", UDim2.fromOffset(18, 26), UDim2.fromOffset(70, 26), function()
			if self.props.OnClose then
				self.props.OnClose()
			end
		end),

		Coins = React.createElement("TextLabel", {
			Size = UDim2.fromOffset(94, 24),
			Position = UDim2.new(1, -112, 0, 18),
			BackgroundColor3 = Color3.fromRGB(255, 211, 55),
			BorderSizePixel = 0,
			Text = tostring(inventory.Coins or 0) .. " rb",
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextStrokeTransparency = 0.25,
			TextScaled = true,
			Font = Enum.Font.GothamBlack,
			ZIndex = 30,
		}, {
			Corner = React.createElement("UICorner", {
				CornerRadius = UDim.new(1, 0),
			}),
		}),

		PreviewPanel = roundedFrame({
			Size = UDim2.fromOffset(138, 188),
			Position = UDim2.fromOffset(50, 82),
			BackgroundColor3 = Color3.fromRGB(91, 139, 238),
			Radius = 12,
			ZIndex = 10,
		}, {
			Stroke = React.createElement("UIStroke", {
				Thickness = 2,
				Color = Color3.fromRGB(17, 32, 94),
			}),

			TitleButton = blueButton(
				"🎁 " .. title,
				UDim2.fromOffset(32, -18),	
				UDim2.fromOffset(82, 28),
				function() end
			),

			Card = roundedFrame({
				Size = UDim2.fromOffset(106, 136),
				Position = UDim2.fromOffset(16, 18),
				BackgroundColor3 = Color3.fromRGB(187, 190, 196),
				Radius = 6,
				ZIndex = 11,
			}, {
				Icon = React.createElement("ImageLabel", {
					Size = UDim2.fromOffset(96, 96),
					Position = UDim2.fromOffset(5, 8),
					BackgroundTransparency = 1,
					Image = selectedIcon,
					ScaleType = Enum.ScaleType.Fit,
					ZIndex = 12,
				}),
			}),

			NameBar = React.createElement("TextLabel", {
				Size = UDim2.fromOffset(106, 24),
				Position = UDim2.fromOffset(16, 154),
				BackgroundColor3 = Color3.fromRGB(33, 34, 45),
				BorderSizePixel = 0,
				Text = selectedName,
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextStrokeTransparency = 0.25,
				TextScaled = true,
				Font = Enum.Font.GothamBlack,
				ZIndex = 12,
			}),
		}),

		Filters = React.createElement("Frame", {
			Size = UDim2.fromOffset(64, 160),
			Position = UDim2.fromOffset(0, 0),
			BackgroundTransparency = 1,
			ZIndex = 20,
		}, {
			All = self:renderRarityButton("All", 92, Color3.fromRGB(242, 242, 242)),
			Common = self:renderRarityButton("Common", 116, Color3.fromRGB(214, 214, 214)),
			Uncommon = self:renderRarityButton("Uncommon", 140, Color3.fromRGB(62, 217, 78)),
			Rare = self:renderRarityButton("Rare", 164, Color3.fromRGB(57, 112, 240)),
			Epic = self:renderRarityButton("Epic", 188, Color3.fromRGB(151, 53, 220)),
			Limited = self:renderRarityButton("Limited", 212, Color3.fromRGB(246, 214, 53)),
		}),

		GridPanel = roundedFrame({
			Size = UDim2.fromOffset(232, 224),
			Position = UDim2.fromOffset(200, 64),
			BackgroundColor3 = Color3.fromRGB(57, 115, 221),
			Radius = 10,
			ZIndex = 9,
		}, {
			Stroke = React.createElement("UIStroke", {
				Thickness = 2,
				Color = Color3.fromRGB(17, 32, 94),
			}),

			BoatTab = blueButton("Boat", UDim2.fromOffset(60, -24), UDim2.fromOffset(50, 24), function()
				self:setState({
					Tab = "Boat",
					SelectedId = nil,
				})
			end),

			DancerTab = blueButton("Dancer", UDim2.fromOffset(114, -20), UDim2.fromOffset(58, 22), function()
				self:setState({
					Tab = "Dancer",
					SelectedId = nil,
				})
			end),

			Items = React.createElement("Frame", {
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				ZIndex = 14,
			}, gridItems),

			ScrollBar = roundedFrame({
				Size = UDim2.fromOffset(6, 174),
				Position = UDim2.fromOffset(220, 28),
				BackgroundColor3 = Color3.fromRGB(42, 88, 185),
				Radius = 3,
				ZIndex = 20,
			}, {
				Knob = roundedFrame({
					Size = UDim2.fromOffset(6, 18),
					Position = UDim2.fromOffset(0, 0),
					BackgroundColor3 = Color3.fromRGB(137, 211, 255),
					Radius = 3,
					ZIndex = 21,
				}, {}),
			}),
		}),

		Message = React.createElement("TextLabel", {
			Size = UDim2.fromOffset(230, 22),
			Position = UDim2.fromOffset(201, 292),
			BackgroundTransparency = 1,
			Text = self.props.Message or "",
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextStrokeTransparency = 0.3,
			TextScaled = true,
			Font = Enum.Font.GothamBold,
			ZIndex = 31,
		}),
	})
end

return SkinShopPanel
