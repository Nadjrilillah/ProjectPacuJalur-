local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("react"))
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("reactroblox"))

local PurchasePopup = require(script.Parent:WaitForChild("PurchasePopup"))

local e = React.createElement

-- Contoh skin per-rarity biar bisa dilihat semua variasi warnanya.
local SAMPLES = {
	{ Rarity = "Common", SkinName = "Kapal Kayu", Icon = "rbxassetid://0" },
	{ Rarity = "Uncommon", SkinName = "Kapal Hijau", Icon = "rbxassetid://0" },
	{ Rarity = "Rare", SkinName = "Kapal Samudra", Icon = "rbxassetid://0" },
	{ Rarity = "Epic", SkinName = "Naga Ungu", Icon = "rbxassetid://0" },
	{ Rarity = "Limited", SkinName = "Nyiroro Emas", Icon = "rbxassetid://0" },
}

local function PurchasePopupStory()
	local index, setIndex = React.useState(1)
	local token, setToken = React.useState(1)
	local visible, setVisible = React.useState(true)

	-- Ganti rarity berikutnya + putar ulang animasi belinya.
	local function nextSample()
		setIndex(function(previous)
			return (previous % #SAMPLES) + 1
		end)
		setToken(function(previous)
			return previous + 1
		end)
		setVisible(true)
	end

	local sample = SAMPLES[index]

	return e("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(17, 82, 112),
		BorderSizePixel = 0,
	}, {
		Popup = e(PurchasePopup, {
			Visible = visible,
			Token = token,
			Rarity = sample.Rarity,
			Icon = sample.Icon,
			SkinName = sample.SkinName,
			OnClose = function()
				setVisible(false)
			end,
		}),

		-- Tombol kontrol story: ganti rarity / mainkan ulang animasi.
		NextButton = e("TextButton", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.97),
			Size = UDim2.fromOffset(320, 46),
			BackgroundColor3 = Color3.fromRGB(40, 44, 62),
			BorderSizePixel = 0,
			Text = "Rarity berikutnya / Putar ulang (" .. sample.Rarity .. ")",
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextScaled = true,
			Font = Enum.Font.GothamBold,
			ZIndex = 200,
			[React.Event.Activated] = nextSample,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			Padding = e("UIPadding", {
				PaddingTop = UDim.new(0, 10),
				PaddingBottom = UDim.new(0, 10),
			}),
		}),
	})
end

return function(target)
	local root = ReactRoblox.createRoot(target)
	root:render(e(PurchasePopupStory))

	return function()
		root:unmount()
	end
end
