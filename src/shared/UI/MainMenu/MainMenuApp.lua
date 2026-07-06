local ReplicatedStorage = game:GetService("ReplicatedStorage")
local React = require(ReplicatedStorage.Packages.react)

local e = React.createElement

local function isValidImage(image)
	return typeof(image) == "string" and image ~= "" and image ~= "rbxassetid://0"
end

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
		Size = props.Size or UDim2.fromScale(1, 1),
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

local function MainMenuApp(props)
	local assets = props.Assets or {}
	local busy = props.Busy == true

	local children = {
		Logo = e("ImageLabel", {
			Name = "Logo",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.025),
			Size = UDim2.fromScale(0.32, 0.28),

			BackgroundTransparency = 1,
			BorderSizePixel = 0,

			Image = "rbxassetid://131534881925610",
			ScaleType = Enum.ScaleType.Fit,

			ZIndex = 2,
		}),

		SettingsButton = e(FullImageButton, {
			Name = "SettingsButton",

			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(0.965, 0.045),
			Size = UDim2.fromScale(0.19, 0.08),

			Image = "rbxassetid://92725986750413",

			Disabled = busy,
			OnActivated = props.OnSettings,

			ZIndex = 3,
		}),

		BottomBar = e("Frame", {
			Name = "BottomBar",

			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.965),
			Size = UDim2.fromScale(0.76, 0.16),

			BackgroundTransparency = 1,
			BorderSizePixel = 0,

			ZIndex = 3,
		}, {
			UIListLayout = e("UIListLayout", {
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0.035, 0),
			}),

			StoreHolder = e("Frame", {
				Name = "StoreHolder",
				LayoutOrder = 1,
				Size = UDim2.fromScale(0.26, 0.62),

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

			StartHolder = e("Frame", {
				Name = "StartHolder",
				LayoutOrder = 2,
				Size = UDim2.fromScale(0.38, 0.9),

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

			CustomizeHolder = e("Frame", {
				Name = "CustomizeHolder",
				LayoutOrder = 3,
				Size = UDim2.fromScale(0.26, 0.62),

				BackgroundTransparency = 1,
				BorderSizePixel = 0,
			}, {
				Button = e(FullImageButton, {
					Name = "CustomizeButton",

					Size = UDim2.fromScale(1, 1),
					Image = "rbxassetid://88828501122360",

					Disabled = busy,
					OnActivated = props.OnCustomize,

					ZIndex = 3,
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
