local ReplicatedStorage = game:GetService("ReplicatedStorage")

local React = require(game.ReplicatedStorage.Packages.react)
local ReactRoblox = require(ReplicatedStorage:WaitForChild("Packages"):WaitForChild("reactroblox"))

local MainMenuApp = require(script.Parent:WaitForChild("MainMenuApp"))
local e = React.createElement

local function StoryCanvas()
	local statusText, setStatusText = React.useState("Story Preview")
	local busy, setBusy = React.useState(false)

	-- Notifikasi menyala dari awal supaya badge merah di Reward & Quest langsung
	-- kelihatan. Badge hilang setelah tombolnya diklik (seperti di game).
	local rewardBadge, setRewardBadge = React.useState(true)
	local questBadge, setQuestBadge = React.useState(true)

	return e("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, {

		MainMenu = e(MainMenuApp, {
			Busy = busy,
			StatusText = statusText,

			RewardBadge = rewardBadge,
			QuestBadge = questBadge,

			OnStart = function()
				setBusy(true)
				setStatusText("Start clicked - loading preview")
				task.delay(1.5, function()
					setBusy(false)
					setStatusText("Story Preview")
				end)
			end,

			OnStore = function()
				setStatusText("Store clicked")
			end,

			OnSettings = function()
				setStatusText("Settings clicked")
			end,

			OnReward = function()
				setRewardBadge(false)
				setStatusText("Reward dibuka - badge notifikasi hilang")
			end,

			OnQuest = function()
				setQuestBadge(false)
				setStatusText("Quest dibuka - badge notifikasi hilang")
			end,
		}),

		-- Tombol khusus story untuk menyalakan ulang notifikasinya.
		ResetBadges = e("TextButton", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.99),
			Size = UDim2.fromOffset(240, 40),

			BackgroundColor3 = Color3.fromRGB(40, 44, 62),
			BorderSizePixel = 0,

			Text = "Nyalakan ulang notifikasi",
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextScaled = true,
			Font = Enum.Font.GothamBold,

			ZIndex = 50,

			[React.Event.Activated] = function()
				setRewardBadge(true)
				setQuestBadge(true)
				setStatusText("Notifikasi dinyalakan lagi")
			end,
		}, {
			Corner = e("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
			Padding = e("UIPadding", {
				PaddingTop = UDim.new(0, 9),
				PaddingBottom = UDim.new(0, 9),
			}),
		}),
	})
end

return function(target)
	local root = ReactRoblox.createRoot(target)
	root:render(e(StoryCanvas))

	return function()
		root:unmount()
	end
end
