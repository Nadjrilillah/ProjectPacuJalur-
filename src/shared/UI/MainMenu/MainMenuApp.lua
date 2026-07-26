local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage.Packages.react)

local e = React.createElement

local function isValidImage(image)
	return typeof(image) == "string" and image ~= "" and image ~= "rbxassetid://0"
end

local QUEST_ICON_ID = "rbxassetid://91500407971193"
local REWARD_ICON_ID = "rbxassetid://110739482515116"
local BADGE_IMAGE_ID = "rbxassetid://138327140288678"
-- Semua posisi/ukuran dalam skala layar (0-1). Atur di sini kalau mau menggeser
-- elemen main menu.
local LAYOUT = {
	-- ===== CONTAINER KIRI =====
	-- Membungkus logo + tombol Start/Store/Setting jadi satu. Geser PanelX/PanelY
	-- untuk memindahkan SEMUANYA sekaligus (naik/turun/kiri/kanan).
	PanelX = 0.02,
	PanelY = 0.15,
	PanelW = 0.32,
	PanelH = 0.92,

	-- Posisi & ukuran di bawah ini RELATIF terhadap container di atas.
	-- 0 = tepi atas/kiri container, 1 = tepi bawah/kanan container.
	LogoX = 0,
	LogoY = 0,
	LogoW = 0.94,
	LogoH = 0.28,

	-- Tumpukan tombol (Start / Store / Setting).
	MenuX = 0.03,
	MenuY = 0.33,
	MenuW = 0.94,
	MenuH = 0.60,
	MenuGap = 0.06,

	StartH = 0.30,
	SecondaryH = 0.24,

	-- Tombol Reward & Quest. Posisinya titik TENGAH tombol (anchor 0.5, 0.5),
	-- jadi angka 0.5 = benar-benar di tengah layar.
	SideX = 0.8,
	RewardY = 0.35,
	QuestY = 0.62,

	-- Ukuran tombol Reward/Quest dalam skala layar.
	SideButtonW = 0.16,
	SideButtonH = 0.22,

	-- Badge notifikasi (titik merah) di tombol Reward/Quest.
	-- Posisi relatif terhadap tombolnya: 0 = tepi kiri/atas, 1 = tepi kanan/bawah.
	-- Nilai di luar 0-1 berarti menonjol keluar dari tombol.
	BadgeX = 0.8,
	BadgeY = -0.1,
	BadgeW = 0.16,
	BadgeH = 0.32,
}

-- Gambar badge notifikasi. Kosongkan (atau isi "rbxassetid://0") kalau mau
-- kembali memakai titik merah polos tanpa gambar.


local function FullImageButton(props)
	local hovered, setHovered = React.useState(false)
	local pressed, setPressed = React.useState(false)

	local disabled = props.Disabled == true
	local image = props.Image or ""

	local scale = 1

	if hovered then
		scale = 1.05
	end

	if pressed then
		scale = 0.95
	end

	if disabled then
		scale = 1
	end

	local imageTransparency = 0
	local imageColor = Color3.fromRGB(255, 255, 255)

	if disabled then
		imageTransparency = 0.35
		imageColor = Color3.fromRGB(150, 150, 150)
	end

	return e("ImageButton", {
		Name = props.Name or "FullImageButton",

		AnchorPoint = props.AnchorPoint,
		Position = props.Position,
		Size = props.Size or UDim2.fromScale(2, 2),
		LayoutOrder = props.LayoutOrder or 1,

		BackgroundTransparency = 1,
		BorderSizePixel = 0,

		Image = isValidImage(image) and image or "",
		ImageColor3 = imageColor,
		ImageTransparency = imageTransparency,
		ScaleType = props.ScaleType or Enum.ScaleType.Fit,

		AutoButtonColor = false,
		Active = not disabled,
		Selectable = not disabled,

		ZIndex = props.ZIndex or 3,

		[React.Event.MouseEnter] = function()
			if disabled then
				return
			end

			setHovered(true)
		end,

		[React.Event.MouseLeave] = function()
			setHovered(false)
			setPressed(false)
		end,

		[React.Event.InputBegan] = function(_, input)
			if disabled then
				return
			end

			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				setPressed(true)
			end
		end,

		[React.Event.InputEnded] = function(_, input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				setPressed(false)
			end
		end,

		[React.Event.Activated] = function()
			if disabled then
				return
			end

			if props.OnActivated then
				props.OnActivated()
			end
		end,
	}, {
		UIScale = e("UIScale", {
			Scale = scale,
		}),
	})
end

local function MenuIconButton(props)
	local hovered, setHovered = React.useState(false)
	local disabled = props.Disabled == true
	local showBadge = props.ShowBadge == true

	return e("ImageLabel", {
		Name = props.Name or "MenuIconButton",

		AnchorPoint = props.AnchorPoint or Vector2.new(0.5, 0.5),
		Position = props.Position,
		Size = props.Size or UDim2.fromScale(0.16, 0.22),

		BackgroundColor3 = Color3.fromRGB(15, 26, 46),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,

		Active = not disabled,
		Selectable = not disabled,

		ZIndex = 5,

		[React.Event.MouseEnter] = function()
			if not disabled then
				setHovered(true)
			end
		end,

		[React.Event.MouseLeave] = function()
			setHovered(false)
		end,

		[React.Event.InputBegan] = function(_, input)
			if disabled then
				return
			end

			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				if props.OnActivated then
					props.OnActivated()
				end
			end
		end,
	}, {
		UICorner = e("UICorner", {
			CornerRadius = UDim.new(0, 12),
		}),

		Content = e("Frame", {
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ZIndex = 6,
		}, {
			Layout = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Vertical,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 0),
			}),

			Icon = e("ImageLabel", {
				Size = UDim2.fromScale(0.46, 0.7),
				LayoutOrder = 1,
				BackgroundTransparency = 1,
				Image = isValidImage(props.Icon) and props.Icon or "",
				ScaleType = Enum.ScaleType.Fit,
				ZIndex = 6,
			}),

			Label = e("TextLabel", {
				Size = UDim2.fromScale(0.5, 0.28),
				Position = UDim2.fromScale(0.1, 1),
				LayoutOrder = 2,
				BackgroundTransparency = 1,
				Text = props.Label or "",
				TextColor3 = Color3.fromRGB(255, 255, 255),
				TextScaled = true,
				FontFace = Font.new(
					"rbxasset://fonts/families/FredokaOne.json",
					Enum.FontWeight.Regular,
					Enum.FontStyle.Normal
				),
				TextStrokeTransparency = 0.5,
				ZIndex = 6,
			}, {
				UITextSizeConstraint = e("UITextSizeConstraint", {
					MaxTextSize = 20,
				}),
			}),
		}),

		Badge = showBadge and e("ImageLabel", {
			Name = "NotifBadge",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(LAYOUT.BadgeX, LAYOUT.BadgeY),
			Size = UDim2.fromScale(LAYOUT.BadgeW, LAYOUT.BadgeH),

			Image = isValidImage(BADGE_IMAGE_ID) and BADGE_IMAGE_ID or "",
			ScaleType = Enum.ScaleType.Fit,

			-- Kalau tidak ada gambar, jatuh balik ke bulatan merah polos.
			BackgroundColor3 = Color3.fromRGB(224, 58, 58),
			BackgroundTransparency = 0,
			BorderSizePixel = 0,

			ZIndex = 7,
		}, {
			UICorner =  e("UICorner", {
				CornerRadius = UDim.new(0.5, 0),
			}) or nil,

			UIStroke =  e("UIStroke", {
				Thickness = 3,
				Color = Color3.fromRGB(0,0,0),
			}) or nil,
		}) or nil,
	})
end

local function MainMenuApp(props)
	local assets = props.Assets or {}
	local busy = props.Busy == true

	local children = {
		QuestButtonHolder = e(MenuIconButton, {
			Name = "QuestButton",
			Icon = QUEST_ICON_ID,
			Label = "Task",
			Position = UDim2.fromScale(LAYOUT.SideX, LAYOUT.QuestY),
			Size = UDim2.fromScale(LAYOUT.SideButtonW, LAYOUT.SideButtonH),
			Disabled = busy,
			ShowBadge = props.QuestBadge == true,
			OnActivated = props.OnQuest,
		}),

		RewardButtonHolder = e(MenuIconButton, {
			Name = "RewardButton",
			Icon = REWARD_ICON_ID,
			Label = "Reward",
			Position = UDim2.fromScale(LAYOUT.SideX, LAYOUT.RewardY),
			Size = UDim2.fromScale(LAYOUT.SideButtonW, LAYOUT.SideButtonH),
			Disabled = busy,
			ShowBadge = props.RewardBadge == true,
			OnActivated = props.OnReward,
		}),

		-- Container kiri: logo + tombol utama. Geser LAYOUT.PanelX / PanelY untuk
		-- memindahkan logo DAN semua tombol sekaligus.
		LeftPanel = e("Frame", {
			Name = "LeftPanel",

			AnchorPoint = Vector2.new(0, 0),
			Position = UDim2.fromScale(LAYOUT.PanelX, LAYOUT.PanelY),
			Size = UDim2.fromScale(LAYOUT.PanelW, LAYOUT.PanelH),

			BackgroundTransparency = 1,
			BorderSizePixel = 0,

			ZIndex = 2,
		}, {

		Logo = e("ImageLabel", {
			Name = "Logo",
			AnchorPoint = Vector2.new(0, 0),
			Position = UDim2.fromScale(LAYOUT.LogoX, LAYOUT.LogoY),
			Size = UDim2.fromScale(LAYOUT.LogoW, LAYOUT.LogoH),

			BackgroundTransparency = 1,
			BorderSizePixel = 0,

			Image = "rbxassetid://131534881925610",
			ScaleType = Enum.ScaleType.Fit,

			ZIndex = 2,
		}),

		-- Tombol utama ditumpuk vertikal di sisi kiri.
		MenuBar = e("Frame", {
			Name = "MenuBar",

			AnchorPoint = Vector2.new(0, 0),
			Position = UDim2.fromScale(LAYOUT.MenuX, LAYOUT.MenuY),
			Size = UDim2.fromScale(LAYOUT.MenuW, LAYOUT.MenuH),

			BackgroundTransparency = 1,
			BorderSizePixel = 0,

			ZIndex = 3,
		}, {
			UIListLayout = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Vertical,
				HorizontalAlignment = Enum.HorizontalAlignment.Left,
				VerticalAlignment = Enum.VerticalAlignment.Top,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(LAYOUT.MenuGap, 0),
			}),

			StartHolder = e("Frame", {
				Name = "StartHolder",
				LayoutOrder = 1,
				Size = UDim2.fromScale(1, LAYOUT.StartH),

				BackgroundTransparency = 1,
				BorderSizePixel = 0,
			}, {
				Button = e(FullImageButton, {
					Name = "StartButton",

					Size = UDim2.fromScale(1, 1),
					Image = "rbxassetid://116628295923164",

					Disabled = busy,
					OnActivated = props.OnStart,

					ZIndex = 3,
				}),
			}),

			StoreHolder = e("Frame", {
				Name = "StoreHolder",
				LayoutOrder = 2,
				Size = UDim2.fromScale(0.82, LAYOUT.SecondaryH),

				BackgroundTransparency = 1,
				BorderSizePixel = 0,
			}, {
				Button = e(FullImageButton, {
					Name = "StoreButton",

					Size = UDim2.fromScale(1, 1),
					Image = "rbxassetid://128974928056812",

					Disabled = busy,
					OnActivated = props.OnStore,

					ZIndex = 3,
				}),
			}),

			SettingsHolder = e("Frame", {
				Name = "SettingsHolder",
				LayoutOrder = 3,
				Size = UDim2.fromScale(0.82, LAYOUT.SecondaryH),

				BackgroundTransparency = 1,
				BorderSizePixel = 0,
			}, {
				Button = e(FullImageButton, {
					Name = "SettingsButton",

					Size = UDim2.fromScale(1, 1),
					Image = "rbxassetid://92725986750413",

					Disabled = busy,
					OnActivated = props.OnSettings,

					ZIndex = 3,
				}),
			}),
		}),
		}),
	}

	if props.StatusText and props.StatusText ~= "" then
		children.StatusText = e("TextLabel", {
			Name = "StatusText",

			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.77),
			Size = UDim2.fromScale(0.55, 0.052),

			BackgroundTransparency = 0.22,
			BackgroundColor3 = Color3.fromRGB(0, 0, 0),
			BorderSizePixel = 0,

			Text = props.StatusText,
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextScaled = true,
			Font = Enum.Font.GothamBold,

			ZIndex = 10,
		}, {
			UICorner = e("UICorner", {
				CornerRadius = UDim.new(0.25, 0),
			}),

			UITextSizeConstraint = e("UITextSizeConstraint", {
				MinTextSize = 12,
				MaxTextSize = 22,
			}),
		})
	end

	return e("Frame", {
		Name = "MainMenuApp",

		Size = UDim2.fromScale(1, 1),

		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, children)
end

return MainMenuApp
