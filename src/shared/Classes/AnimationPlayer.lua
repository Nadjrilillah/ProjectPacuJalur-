local AnimationPlayer = {}

AnimationPlayer.Default = {
	-- Animasi mendayung. Pendayung yang duduk di sisi kanan kapal memakai
	-- RowerAnimation, yang di sisi kiri memakai RowerAnimationLeft.
	-- Kalau RowerAnimationLeft dikosongkan, semua pendayung pakai animasi kanan.
	RowerAnimation = "rbxassetid://96499566303163",
	RowerAnimationLeft = "rbxassetid://80068817577953",

	StartDances = {
		"rbxassetid://123762034661860",
	},

	FinishDances = {
		"rbxassetid://0",
	},

	FailDances = {
		"rbxassetid://83617508203072",
	},

	GameplayDances = {
		[1] = {
			"rbxassetid://99879110127289",
		},

		[2] = {
			"rbxassetid://138980457623979",
		},

		[3] = {
			"rbxassetid://94366793932506",
		},
	},
}

return AnimationPlayer
