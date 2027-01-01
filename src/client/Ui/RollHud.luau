--!strict
--[[
	Compact, zero-clutter roll toast and micro-status pill HUD.
	Shows a single sleek pill at top-center on alien rolls (auto-fades cleanly)
	and a tiny bottom-center pill for training ticks or insufficient power.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local AlienConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("AlienConfig"))
local RngJuiceConfig =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("RngJuiceConfig"))

local RollHud = {}

local toastSerial = 0
local statusSerial = 0

type HudRefs = {
	Gui: ScreenGui,
	ToastFrame: Frame,
	ToastStroke: UIStroke,
	ToastScale: UIScale,
	TagBadge: TextLabel,
	HeadlineLabel: TextLabel,
	RateLabel: TextLabel,
	StatusFrame: Frame,
	StatusStroke: UIStroke,
	StatusLabel: TextLabel,
}

local refs: HudRefs? = nil

local function toColor3(rgb: AlienConfig.RGB): Color3
	return Color3.fromRGB(rgb.R, rgb.G, rgb.B)
end

local function isLightColor(rgb: AlienConfig.RGB): boolean
	local luminance = (0.299 * rgb.R) + (0.587 * rgb.G) + (0.114 * rgb.B)
	return luminance > 165
end

local function ensureHud(): HudRefs
	if refs and refs.Gui.Parent ~= nil then
		return refs
	end

	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local existing = playerGui:FindFirstChild("MineMeteorsHud")
	if existing then
		existing:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "MineMeteorsHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 10
	gui.Parent = playerGui

	-- Top-center compact roll toast pill.
	local toast = Instance.new("Frame")
	toast.Name = "RollToast"
	toast.AnchorPoint = Vector2.new(0.5, 0)
	toast.Position = UDim2.new(0.5, 0, 0, 56)
	toast.AutomaticSize = Enum.AutomaticSize.X
	toast.Size = UDim2.fromOffset(0, 40)
	toast.BackgroundColor3 = Color3.fromRGB(16, 20, 32)
	toast.BackgroundTransparency = 0.14
	toast.Visible = false
	toast.Parent = gui

	local toastCorner = Instance.new("UICorner")
	toastCorner.CornerRadius = UDim.new(0, 12)
	toastCorner.Parent = toast

	local toastStroke = Instance.new("UIStroke")
	toastStroke.Color = Color3.fromRGB(120, 210, 255)
	toastStroke.Thickness = 1.8
	toastStroke.Transparency = 0.1
	toastStroke.Parent = toast

	local toastScale = Instance.new("UIScale")
	toastScale.Scale = 1
	toastScale.Parent = toast

	local toastPadding = Instance.new("UIPadding")
	toastPadding.PaddingLeft = UDim.new(0, 10)
	toastPadding.PaddingRight = UDim.new(0, 12)
	toastPadding.PaddingTop = UDim.new(0, 6)
	toastPadding.PaddingBottom = UDim.new(0, 6)
	toastPadding.Parent = toast

	local toastLayout = Instance.new("UIListLayout")
	toastLayout.FillDirection = Enum.FillDirection.Horizontal
	toastLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	toastLayout.Padding = UDim.new(0, 10)
	toastLayout.SortOrder = Enum.SortOrder.LayoutOrder
	toastLayout.Parent = toast

	local tagBadge = Instance.new("TextLabel")
	tagBadge.Name = "TierTag"
	tagBadge.LayoutOrder = 1
	tagBadge.AutomaticSize = Enum.AutomaticSize.X
	tagBadge.Size = UDim2.fromOffset(0, 24)
	tagBadge.BackgroundColor3 = Color3.fromRGB(64, 196, 255)
	tagBadge.Font = Enum.Font.GothamBlack
	tagBadge.TextSize = 11
	tagBadge.TextColor3 = Color3.fromRGB(14, 18, 28)
	tagBadge.Text = "RARE"
	tagBadge.Parent = toast

	local tagCorner = Instance.new("UICorner")
	tagCorner.CornerRadius = UDim.new(0, 7)
	tagCorner.Parent = tagBadge

	local tagPad = Instance.new("UIPadding")
	tagPad.PaddingLeft = UDim.new(0, 8)
	tagPad.PaddingRight = UDim.new(0, 8)
	tagPad.Parent = tagBadge

	local headline = Instance.new("TextLabel")
	headline.Name = "Headline"
	headline.LayoutOrder = 2
	headline.AutomaticSize = Enum.AutomaticSize.X
	headline.Size = UDim2.fromOffset(0, 26)
	headline.BackgroundTransparency = 1
	headline.Font = Enum.Font.GothamBold
	headline.TextSize = 15
	headline.TextColor3 = Color3.fromRGB(240, 246, 255)
	headline.Text = ""
	headline.Parent = toast

	local rate = Instance.new("TextLabel")
	rate.Name = "Rate"
	rate.LayoutOrder = 3
	rate.AutomaticSize = Enum.AutomaticSize.X
	rate.Size = UDim2.fromOffset(0, 26)
	rate.BackgroundTransparency = 1
	rate.Font = Enum.Font.GothamBold
	rate.TextSize = 14
	rate.TextColor3 = Color3.fromRGB(122, 255, 178)
	rate.Text = ""
	rate.Parent = toast

	-- Bottom-center compact micro-status pill (training / power needed).
	local status = Instance.new("Frame")
	status.Name = "MicroStatus"
	status.AnchorPoint = Vector2.new(0.5, 1)
	status.Position = UDim2.new(0.5, 0, 1, -24)
	status.AutomaticSize = Enum.AutomaticSize.X
	status.Size = UDim2.fromOffset(0, 28)
	status.BackgroundColor3 = Color3.fromRGB(18, 22, 34)
	status.BackgroundTransparency = 0.2
	status.Visible = false
	status.Parent = gui

	local statusCorner = Instance.new("UICorner")
	statusCorner.CornerRadius = UDim.new(0, 10)
	statusCorner.Parent = status

	local statusStroke = Instance.new("UIStroke")
	statusStroke.Color = Color3.fromRGB(80, 235, 140)
	statusStroke.Thickness = 1.4
	statusStroke.Transparency = 0.2
	statusStroke.Parent = status

	local statusPad = Instance.new("UIPadding")
	statusPad.PaddingLeft = UDim.new(0, 12)
	statusPad.PaddingRight = UDim.new(0, 12)
	statusPad.Parent = status

	local statusLabel = Instance.new("TextLabel")
	statusLabel.Name = "Label"
	statusLabel.AutomaticSize = Enum.AutomaticSize.X
	statusLabel.Size = UDim2.fromOffset(0, 28)
	statusLabel.BackgroundTransparency = 1
	statusLabel.Font = Enum.Font.GothamMedium
	statusLabel.TextSize = 13
	statusLabel.TextColor3 = Color3.fromRGB(235, 245, 255)
	statusLabel.Text = ""
	statusLabel.Parent = status

	local created: HudRefs = {
		Gui = gui,
		ToastFrame = toast,
		ToastStroke = toastStroke,
		ToastScale = toastScale,
		TagBadge = tagBadge,
		HeadlineLabel = headline,
		RateLabel = rate,
		StatusFrame = status,
		StatusStroke = statusStroke,
		StatusLabel = statusLabel,
	}
	refs = created
	return created
end

function RollHud.ShowRollToast(
	rolled: AlienConfig.RolledAlien,
	profile: RngJuiceConfig.JuiceProfile,
	minerName: string?,
	isLocal: boolean
)
	local hud = ensureHud()
	toastSerial += 1
	local mySerial = toastSerial

	local formatted = RngJuiceConfig.FormatCompactToast(rolled, profile, minerName, isLocal)
	local primary = toColor3(profile.PrimaryColor)

	hud.TagBadge.Text = formatted.Tag
	hud.TagBadge.BackgroundColor3 = primary
	hud.TagBadge.TextColor3 = if isLightColor(profile.PrimaryColor)
		then Color3.fromRGB(16, 20, 32)
		else Color3.fromRGB(248, 250, 255)
	hud.HeadlineLabel.Text = formatted.Headline
	hud.RateLabel.Text = formatted.Rate
	hud.ToastStroke.Color = primary
	hud.ToastStroke.Thickness = if profile.IsJackpot then 2.6 else 1.8

	hud.ToastFrame.Visible = true
	hud.ToastFrame.Position = UDim2.new(0.5, 0, 0, 40)
	hud.ToastFrame.BackgroundTransparency = 0.4
	hud.ToastStroke.Transparency = 0.1
	hud.TagBadge.BackgroundTransparency = 0
	hud.TagBadge.TextTransparency = 0
	hud.HeadlineLabel.TextTransparency = 0
	hud.RateLabel.TextTransparency = 0
	hud.ToastScale.Scale = if profile.IsJackpot then 0.82 else 0.9

	local popScale = if profile.IsJackpot then 1.08 else 1.0
	TweenService:Create(hud.ToastFrame, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 0, 56),
		BackgroundTransparency = 0.14,
	}):Play()
	TweenService:Create(hud.ToastScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = popScale,
	}):Play()

	if profile.IsJackpot then
		task.delay(0.26, function()
			if toastSerial ~= mySerial then
				return
			end
			TweenService:Create(hud.ToastScale, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Scale = 1,
			}):Play()
		end)
	end

	task.delay(profile.BannerDuration, function()
		if toastSerial ~= mySerial then
			return
		end
		local fadeInfo = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local hideTween = TweenService:Create(hud.ToastFrame, fadeInfo, {
			Position = UDim2.new(0.5, 0, 0, 44),
			BackgroundTransparency = 1,
		})
		TweenService:Create(hud.ToastStroke, fadeInfo, { Transparency = 1 }):Play()
		TweenService:Create(hud.TagBadge, fadeInfo, { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
		TweenService:Create(hud.HeadlineLabel, fadeInfo, { TextTransparency = 1 }):Play()
		TweenService:Create(hud.RateLabel, fadeInfo, { TextTransparency = 1 }):Play()
		hideTween:Play()
		hideTween.Completed:Connect(function()
			if toastSerial == mySerial then
				hud.ToastFrame.Visible = false
			end
		end)
	end)
end

function RollHud.ShowMicroStatus(text: string, accentColor: Color3, duration: number?)
	local hud = ensureHud()
	statusSerial += 1
	local mySerial = statusSerial

	hud.StatusLabel.Text = text
	hud.StatusStroke.Color = accentColor
	hud.StatusStroke.Transparency = 0.2
	hud.StatusLabel.TextColor3 = accentColor:Lerp(Color3.new(1, 1, 1), 0.55)
	hud.StatusLabel.TextTransparency = 0
	hud.StatusFrame.Visible = true
	hud.StatusFrame.BackgroundTransparency = 0.2
	hud.StatusFrame.Position = UDim2.new(0.5, 0, 1, -18)

	TweenService:Create(hud.StatusFrame, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, 0, 1, -24),
	}):Play()

	task.delay(duration or 1.15, function()
		if statusSerial ~= mySerial then
			return
		end
		local fadeInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		local fade = TweenService:Create(hud.StatusFrame, fadeInfo, {
			BackgroundTransparency = 1,
		})
		TweenService:Create(hud.StatusStroke, fadeInfo, { Transparency = 1 }):Play()
		TweenService:Create(hud.StatusLabel, fadeInfo, { TextTransparency = 1 }):Play()
		fade:Play()
		fade.Completed:Connect(function()
			if statusSerial == mySerial then
				hud.StatusFrame.Visible = false
			end
		end)
	end)
end

return RollHud
