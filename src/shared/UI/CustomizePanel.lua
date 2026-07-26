

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))

local CustomizePanel = React.Component:extend("CustomizePanel")

local CANVAS_W = 980
local CANVAS_H = 620

local function scalePos(x, y, parentW, parentH)
	return UDim2.fromScale(x / parentW, y / parentH)
end

local function scaleSize(w, h, parentW, parentH)
	return UDim2.fromScale(w / parentW, h / parentH)
end

local function orderedKeys(dictionary)
	local keys = {}

	for key in pairs(dictionary or {}) do
		table.insert(keys, key)
	end

	table.sort(keys)
	return keys
end

local RARITY_FILTERS = { "All", "Common", "Uncommon", "Rare", "Epic", "Limited" }

local RARITY_COLORS = {
	All = Color3.fromRGB(242, 242, 242),
	Common = Color3.fromRGB(214, 214, 214),
	Uncommon = Color3.fromRGB(62, 217, 78),
	Rare = Color3.fromRGB(57, 112, 240),
	Epic = Color3.fromRGB(151, 53, 220),
	Limited = Color3.fromRGB(246, 214, 53),
}

local function getRarityColor(rarity)
	return RARITY_COLORS[rarity or "Common"] or RARITY_COLORS.Common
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

local function pillButton(text, size, callback, layoutOrder)
	return React.createElement("TextButton", {
		Size = size,
		LayoutOrder = layoutOrder,
		BackgroundColor3 = Color3.fromRGB(120, 88, 210),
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
			Color = Color3.fromRGB(60, 32, 110),
		}),
		Padding = React.createElement("UIPadding", {
			PaddingLeft = UDim.new(0, 6),
			PaddingRight = UDim.new(0, 6),
		}),
	})
end

function CustomizePanel:init()
	self:setState({
		Tab = "Boat",
		SelectedId = nil,
		RarityFilter = "All",
	})
end

function CustomizePanel:getCurrentSource()
	local inventory = self.props.Inventory or {}
	local tab = self.state.Tab

	if tab == "Dancer" then
		return inventory.CharacterSkins or {}
	end

	return inventory.BoatSkins or {}
end

function CustomizePanel:getOwnership(skinId)
	local inventory = self.props.Inventory or {}

	if self.state.Tab == "Dancer" then
		local ownedMap = inventory.OwnedCharacterSkins or {}
		return ownedMap[skinId] == true, inventory.EquippedCharacterSkin == skinId
	end

	local ownedMap = inventory.OwnedBoatSkins or {}
	return ownedMap[skinId] == true, inventory.EquippedBoatSkin == skinId
end

function CustomizePanel:getFilteredKeys()
	local source = self:getCurrentSource()
	local filter = self.state.RarityFilter or "All"
	local keys = {}

	for _, skinId in ipairs(orderedKeys(source)) do
		local skinData = source[skinId]
		local rarity = skinData and skinData.Rarity or "Common"

		if filter == "All" or rarity == filter then
			table.insert(keys, skinId)
		end
	end

	return keys
end

function CustomizePanel:getSelectedSkin()
	local source = self:getCurrentSource()
	local selectedId = self.state.SelectedId
	local filter = self.state.RarityFilter or "All"

	if selectedId and source[selectedId] then
		local rarity = source[selectedId].Rarity or "Common"

		if filter == "All" or rarity == filter then
			return selectedId, source[selectedId]
		end
	end

	for _, skinId in ipairs(self:getFilteredKeys()) do
		return skinId, source[skinId]
	end

	return nil, nil
end

function CustomizePanel:doEquip(skinId)
	local isOwned = self:getOwnership(skinId)

	if not isOwned then
		return
	end

	if self.state.Tab == "Dancer" then
		if self.props.OnEquipCharacter then
			self.props.OnEquipCharacter(skinId)
		end
		return
	end

	if self.props.OnEquipBoat then
		self.props.OnEquipBoat(skinId)
	end
end

function CustomizePanel:renderCategoryButton(label, tab, layoutOrder)
	local selected = self.state.Tab == tab
	local color = Color3.fromRGB(90, 70, 150)

	if selected then
		color = Color3.fromRGB(244, 196, 60)
	end

	return React.createElement("TextButton", {
		Size = UDim2.fromScale(0.48, 1),
		LayoutOrder = layoutOrder,
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Text = label,
		TextScaled = true,
		Font = Enum.Font.GothamBlack,
		TextColor3 = selected and Color3.fromRGB(40, 32, 10) or Color3.fromRGB(255, 255, 255),
		TextStrokeTransparency = selected and 1 or 0.3,
		ZIndex = 21,
		[React.Event.Activated] = function()
			self:setState({
				Tab = tab,
				SelectedId = nil,
			})
		end,
	}, {
		Corner = React.createElement("UICorner", {
			CornerRadius = UDim.new(0, 8),
		}),
		Stroke = React.createElement("UIStroke", {
			Thickness = 1,
			Color = Color3.fromRGB(50, 30, 90),
		}),
	})
end

function CustomizePanel:renderRarityButton(rarity, layoutOrder)
	local color = getRarityColor(rarity)
	local selected = (self.state.RarityFilter or "All") == rarity

	return React.createElement("TextButton", {
		Size = UDim2.fromScale(1, 34 / 470),
		LayoutOrder = layoutOrder,
		BackgroundColor3 = color,
		BackgroundTransparency = selected and 0 or 0.3,
		BorderSizePixel = 0,
		Text = rarity,
		TextScaled = true,
		Font = Enum.Font.GothamBlack,
		TextColor3 = Color3.fromRGB(255, 255, 255),
		TextStrokeTransparency = 0.35,
		ZIndex = 20,
		[React.Event.Activated] = function()
			self:setState({
				RarityFilter = rarity,
				SelectedId = nil,
			})
		end,
	}, {
		Corner = React.createElement("UICorner", {
			CornerRadius = UDim.new(0, 8),
		}),
		Stroke = React.createElement("UIStroke", {
			Thickness = selected and 2 or 1,
			Color = selected and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(50, 30, 90),
		}),
	})
end

function CustomizePanel:renderItemCard(skinId, skinData, layoutOrder)
	local isOwned, isEquipped = self:getOwnership(skinId)
	local selected = self.state.SelectedId == skinId

	local actionText = "Pakai"
	local actionColor = Color3.fromRGB(120, 88, 210)
	local actionActive = true

	if isEquipped then
		actionText = "✔ Terpakai"
		actionColor = Color3.fromRGB(90, 90, 100)
		actionActive = false
	elseif not isOwned then
		actionText = "🔒 Terkunci"
		actionColor = Color3.fromRGB(70, 70, 78)
		actionActive = false
	end

	local strokeColor = getRarityColor(skinData.Rarity)
	local strokeThickness = 2

	if selected then
		strokeColor = Color3.fromRGB(255, 242, 81)
		strokeThickness = 3
	end

	local CARD_W, CARD_H = 108, 132

	return roundedFrame({
		Size = UDim2.fromScale(1, 1),
		LayoutOrder = layoutOrder,
		BackgroundColor3 = Color3.fromRGB(40, 32, 66),
		Radius = 12,
		ZIndex = 15,
	}, {
		Stroke = React.createElement("UIStroke", {
			Thickness = strokeThickness,
			Color = strokeColor,
		}),

		Icon = React.createElement("ImageButton", {
			Size = scaleSize(96, 72, CARD_W, CARD_H),
			Position = scalePos(6, 6, CARD_W, CARD_H),
			BackgroundColor3 = Color3.fromRGB(154, 163, 179),
			BorderSizePixel = 0,
			Image = skinData.Icon or "rbxassetid://0",
			ImageTransparency = isOwned and 0 or 0.45,
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 16,
			[React.Event.Activated] = function()
				self:setState({
					SelectedId = skinId,
				})
			end,
		}, {
			Corner = React.createElement("UICorner", {
				CornerRadius = UDim.new(0, 8),
			}),
		}),

		NameLabel = React.createElement("TextLabel", {
			Size = scaleSize(96, 18, CARD_W, CARD_H),
			Position = scalePos(6, 80, CARD_W, CARD_H),
			BackgroundTransparency = 1,
			Text = skinData.DisplayName or skinId,
			TextColor3 = isOwned and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(170, 170, 180),
			TextScaled = true,
			Font = Enum.Font.GothamBold,
			ZIndex = 16,
		}, {
			UITextSizeConstraint = React.createElement("UITextSizeConstraint", {
				MinTextSize = 8,
				MaxTextSize = 14,
			}),
		}),

		Action = React.createElement("TextButton", {
			Size = scaleSize(96, 26, CARD_W, CARD_H),
			Position = scalePos(6, 100, CARD_W, CARD_H),
			BackgroundColor3 = actionColor,
			BorderSizePixel = 0,
			Active = actionActive,
			AutoButtonColor = actionActive,
			Text = actionText,
			TextScaled = true,
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextStrokeTransparency = 0.35,
			Font = Enum.Font.GothamBlack,
			ZIndex = 17,
			[React.Event.Activated] = function()
				self:doEquip(skinId)
			end,
		}, {
			Corner = React.createElement("UICorner", {
				CornerRadius = UDim.new(0, 6),
			}),
		}),
	})
end

function CustomizePanel:renderRarityFilters()
	local buttons = {
		Layout = React.createElement("UIListLayout", {
			FillDirection = Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(8 / 470, 0),
		}),
	}

	for index, rarity in ipairs(RARITY_FILTERS) do
		buttons[rarity] = self:renderRarityButton(rarity, index)
	end

	return buttons
end

function CustomizePanel:renderGridItems()
	local source = self:getCurrentSource()
	local items = {
		Layout = React.createElement("UIGridLayout", {
			CellSize = UDim2.fromScale(108 / 522, 132 / 400),
			CellPadding = UDim2.fromScale(12 / 522, 12 / 400),
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	}

	for index, skinId in ipairs(self:getFilteredKeys()) do
		items[skinId] = self:renderItemCard(skinId, source[skinId], index)
	end

	return items
end

function CustomizePanel:render()
	local inventory = self.props.Inventory or {}
	local isVisible = self.props.Visible == true

	local selectedId, selectedSkin = self:getSelectedSkin()
	local selectedName = "-"
	local selectedIcon = "rbxassetid://0"
	local selectedRarity = "Common"
	local selectedIsOwned = false
	local selectedIsEquipped = false

	if selectedSkin then
		selectedName = selectedSkin.DisplayName or selectedId
		selectedIcon = selectedSkin.Icon or "rbxassetid://0"
		selectedRarity = selectedSkin.Rarity or "Common"
	end

	if selectedId then
		selectedIsOwned, selectedIsEquipped = self:getOwnership(selectedId)
	end

	local statusText = "Ketuk item untuk pilih"
	local statusColor = Color3.fromRGB(120, 88, 210)

	if selectedIsEquipped then
		statusText = "✔ Sedang Dipakai"
		statusColor = Color3.fromRGB(90, 90, 100)
	elseif selectedId and not selectedIsOwned then
		statusText = "🔒 Belum dimiliki - beli di Store"
		statusColor = Color3.fromRGB(70, 70, 78)
	end


	local HEADER_W, HEADER_H = CANVAS_W - 32, 60
	local CONTENT_W, CONTENT_H = CANVAS_W - 32, 470
	local PREVIEW_W, PREVIEW_H = 250, CONTENT_H
	local GRID_W, GRID_H = CONTENT_W - 394, CONTENT_H
	local TABROW_W = GRID_W - 32

	return React.createElement("Frame", {
		Name = "CustomizePanel",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = isVisible,
		ZIndex = 5,
	}, {
		Backdrop = React.createElement("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(60, 32, 96),
			BackgroundTransparency = 0,
			BorderSizePixel = 0,
			ZIndex = 1,
		}, {
			Gradient = React.createElement("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(76, 42, 133)),
					ColorSequenceKeypoint.new(0.5, Color3.fromRGB(150, 108, 199)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(46, 26, 92)),
				}),
			}),
		}),

		CanvasWrap = React.createElement("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.94, 0.9),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 5,
		}, {
			AspectRatio = React.createElement("UIAspectRatioConstraint", {
				AspectRatio = CANVAS_W / CANVAS_H,
				AspectType = Enum.AspectType.FitWithinMaxSize,
			}),

			Canvas = roundedFrame({
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Color3.fromRGB(36, 20, 62),
				BackgroundTransparency = 0.06,
				Radius = 20,
				ZIndex = 5,
			}, {
				Stroke = React.createElement("UIStroke", {
					Thickness = 2,
					Color = Color3.fromRGB(210, 170, 255),
					Transparency = 0.2,
				}),

				Header = React.createElement("Frame", {
					Size = scaleSize(HEADER_W, HEADER_H, CANVAS_W, CANVAS_H),
					Position = scalePos(16, 14, CANVAS_W, CANVAS_H),
					BackgroundTransparency = 1,
					ZIndex = 6,
				}, {
					BackButton = pillButton("⬅ Back", scaleSize(96, 40, HEADER_W, HEADER_H), function()
						if self.props.OnClose then
							self.props.OnClose()
						end
					end),

					Title = React.createElement("TextLabel", {
						AnchorPoint = Vector2.new(0.5, 0),
						Position = scalePos(HEADER_W / 2, 2, HEADER_W, HEADER_H),
						Size = scaleSize(280, 36, HEADER_W, HEADER_H),
						BackgroundTransparency = 1,
						Text = "🎨 Customize",
						TextColor3 = Color3.fromRGB(255, 232, 255),
						TextStrokeTransparency = 0.2,
						TextScaled = true,
						Font = Enum.Font.FredokaOne,
						ZIndex = 6,
					}),

					LevelBadge = React.createElement("TextLabel", {
						AnchorPoint = Vector2.new(1, 0),
						Position = UDim2.fromScale(1, 0),
						Size = scaleSize(150, 26, HEADER_W, HEADER_H),
						BackgroundColor3 = Color3.fromRGB(150, 108, 199),
						BorderSizePixel = 0,
						Text = "Lv. " .. tostring(inventory.Level or 1) .. " " .. (inventory.LevelName or ""),
						TextColor3 = Color3.fromRGB(255, 255, 255),
						TextStrokeTransparency = 0.3,
						TextScaled = true,
						Font = Enum.Font.GothamBold,
						ZIndex = 6,
					}, {
						Corner = React.createElement("UICorner", {
							CornerRadius = UDim.new(1, 0),
						}),
						UITextSizeConstraint = React.createElement("UITextSizeConstraint", {
							MinTextSize = 8,
							MaxTextSize = 14,
						}),
						Padding = React.createElement("UIPadding", {
							PaddingLeft = UDim.new(0, 10),
							PaddingRight = UDim.new(0, 10),
						}),
					}),
				}),

				ContentRow = React.createElement("Frame", {
					Size = scaleSize(CONTENT_W, CONTENT_H, CANVAS_W, CANVAS_H),
					Position = scalePos(16, 82, CANVAS_W, CANVAS_H),
					BackgroundTransparency = 1,
					ZIndex = 6,
				}, {
					Filters = React.createElement("Frame", {
						Size = scaleSize(120, CONTENT_H, CONTENT_W, CONTENT_H),
						BackgroundTransparency = 1,
						ZIndex = 20,
					}, self:renderRarityFilters()),

					PreviewPanel = roundedFrame({
						Size = scaleSize(PREVIEW_W, PREVIEW_H, CONTENT_W, CONTENT_H),
						Position = scalePos(132, 0, CONTENT_W, CONTENT_H),
						BackgroundColor3 = Color3.fromRGB(50, 32, 88),
						Radius = 14,
						ZIndex = 10,
					}, {
						Stroke = React.createElement("UIStroke", {
							Thickness = 2,
							Color = Color3.fromRGB(90, 50, 140),
						}),

						Card = roundedFrame({
							Size = scaleSize(PREVIEW_W - 32, 250, PREVIEW_W, PREVIEW_H),
							Position = scalePos(16, 20, PREVIEW_W, PREVIEW_H),
							BackgroundColor3 = Color3.fromRGB(210, 200, 224),
							Radius = 10,
							ZIndex = 11,
						}, {
							Icon = React.createElement("ImageLabel", {
								Size = UDim2.fromScale(0.82, 0.82),
								Position = UDim2.fromScale(0.09, 0.09),
								BackgroundTransparency = 1,
								Image = selectedIcon,
								ImageTransparency = selectedIsOwned and 0 or 0.45,
								ScaleType = Enum.ScaleType.Fit,
								ZIndex = 12,
							}),
						}),

						RarityTag = roundedFrame({
							Size = scaleSize(PREVIEW_W - 32, 30, PREVIEW_W, PREVIEW_H),
							Position = scalePos(16, 280, PREVIEW_W, PREVIEW_H),
							BackgroundColor3 = getRarityColor(selectedRarity),
							Radius = 15,
							ZIndex = 11,
						}, {
							Label = React.createElement("TextLabel", {
								Size = UDim2.fromScale(1, 1),
								BackgroundTransparency = 1,
								Text = selectedRarity,
								TextColor3 = Color3.fromRGB(255, 255, 255),
								TextStrokeTransparency = 0.3,
								TextScaled = true,
								Font = Enum.Font.GothamBlack,
								ZIndex = 12,
							}, {
								UITextSizeConstraint = React.createElement("UITextSizeConstraint", {
									MaxTextSize = 16,
								}),
							}),
						}),

						NameBar = React.createElement("TextLabel", {
							Size = scaleSize(PREVIEW_W - 32, 44, PREVIEW_W, PREVIEW_H),
							Position = scalePos(16, 320, PREVIEW_W, PREVIEW_H),
							BackgroundTransparency = 1,
							Text = selectedName,
							TextColor3 = Color3.fromRGB(255, 255, 255),
							TextStrokeTransparency = 0.25,
							TextScaled = true,
							Font = Enum.Font.GothamBlack,
							ZIndex = 11,
						}, {
							UITextSizeConstraint = React.createElement("UITextSizeConstraint", {
								MaxTextSize = 22,
							}),
						}),

						StatusBadge = roundedFrame({
							Size = scaleSize(PREVIEW_W - 32, 42, PREVIEW_W, PREVIEW_H),
							Position = scalePos(16, 372, PREVIEW_W, PREVIEW_H),
							BackgroundColor3 = statusColor,
							Radius = 10,
							ZIndex = 11,
						}, {
							Label = React.createElement("TextLabel", {
								Size = UDim2.fromScale(1, 1),
								BackgroundTransparency = 1,
								Text = statusText,
								TextColor3 = Color3.fromRGB(255, 255, 255),
								TextStrokeTransparency = 0.3,
								TextScaled = true,
								Font = Enum.Font.GothamBold,
								ZIndex = 12,
							}, {
								UITextSizeConstraint = React.createElement("UITextSizeConstraint", {
									MaxTextSize = 16,
								}),
							}),
						}),
					}),

					GridPanel = roundedFrame({
						Size = scaleSize(GRID_W, GRID_H, CONTENT_W, CONTENT_H),
						Position = scalePos(394, 0, CONTENT_W, CONTENT_H),
						BackgroundColor3 = Color3.fromRGB(50, 32, 88),
						Radius = 14,
						ZIndex = 9,
					}, {
						Stroke = React.createElement("UIStroke", {
							Thickness = 2,
							Color = Color3.fromRGB(90, 50, 140),
						}),

						TabRow = React.createElement("Frame", {
							Size = scaleSize(TABROW_W, 40, GRID_W, GRID_H),
							Position = scalePos(16, 14, GRID_W, GRID_H),
							BackgroundTransparency = 1,
							ZIndex = 10,
						}, {
							Layout = React.createElement("UIListLayout", {
								FillDirection = Enum.FillDirection.Horizontal,
								SortOrder = Enum.SortOrder.LayoutOrder,
								Padding = UDim.new(8 / TABROW_W, 0),
							}),

							BoatTab = self:renderCategoryButton("🚤 Boat", "Boat", 1),
							DancerTab = self:renderCategoryButton("💃 Dancer", "Dancer", 2),
						}),

						Scroller = React.createElement("ScrollingFrame", {
							Size = scaleSize(TABROW_W, GRID_H - 70, GRID_W, GRID_H),
							Position = scalePos(16, 62, GRID_W, GRID_H),
							BackgroundTransparency = 1,
							BorderSizePixel = 0,
							CanvasSize = UDim2.new(0, 0, 0, 0),
							AutomaticCanvasSize = Enum.AutomaticSize.Y,
							ScrollBarThickness = 8,
							ScrollBarImageColor3 = Color3.fromRGB(200, 170, 240),
							ZIndex = 14,
						}, self:renderGridItems()),
					}),
				}),

				Message = React.createElement("TextLabel", {
					Size = scaleSize(CANVAS_W - 32, 26, CANVAS_W, CANVAS_H),
					Position = scalePos(16, CANVAS_H - 38, CANVAS_W, CANVAS_H),
					BackgroundTransparency = 1,
					Text = self.props.Message or "",
					TextColor3 = Color3.fromRGB(255, 255, 255),
					TextStrokeTransparency = 0.3,
					TextScaled = true,
					Font = Enum.Font.GothamBold,
					ZIndex = 6,
				}, {
					UITextSizeConstraint = React.createElement("UITextSizeConstraint", {
						MaxTextSize = 18,
					}),
				}),
			}),
		}),
	})
end

return CustomizePanel