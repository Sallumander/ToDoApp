--!strict

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AlienConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("AlienConfig"))
local BillboardConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BillboardConfig"))

local CRATER_RADIUS = 42
local PLOT_RING_RADIUS = 78
local GROUND_SIZE = 240

local function makePart(props: {
	Name: string,
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material?,
	Parent: Instance,
	Shape: Enum.PartType?,
	CanCollide: boolean?,
	Anchored: boolean?,
	Transparency: number?,
}): Part
	local part = Instance.new("Part")
	part.Name = props.Name
	part.Size = props.Size
	part.CFrame = props.CFrame
	part.Color = props.Color
	part.Material = props.Material or Enum.Material.SmoothPlastic
	part.Anchored = if props.Anchored == nil then true else props.Anchored
	part.CanCollide = if props.CanCollide == nil then true else props.CanCollide
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if props.Shape then
		part.Shape = props.Shape
	end
	if props.Transparency then
		part.Transparency = props.Transparency
	end
	part.Parent = props.Parent
	return part
end

local function ensureBillboard(
	adornee: BasePart,
	name: string,
	text: string,
	size: Vector2,
	offset: Vector3,
	maxDistance: number
): BillboardGui
	local existing = adornee:FindFirstChild(name)
	if existing and existing:IsA("BillboardGui") then
		return existing
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = name
	gui.Adornee = adornee
	gui.Size = UDim2.fromOffset(size.X, size.Y)
	gui.StudsOffset = offset
	gui.AlwaysOnTop = false
	gui.MaxDistance = maxDistance
	gui.LightInfluence = 0
	gui.Parent = adornee

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamMedium
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(236, 244, 255)
	label.TextStrokeTransparency = 0.55
	label.Text = text
	label.Parent = gui
	return gui
end

local function addPointLight(parent: BasePart, color: Color3, brightness: number, range: number)
	if parent:FindFirstChild("Glow") then
		return
	end
	local light = Instance.new("PointLight")
	light.Name = "Glow"
	light.Color = color
	light.Brightness = brightness
	light.Range = range
	light.Parent = parent
end

local function ensureLighting()
	Lighting.ClockTime = 19.4
	Lighting.Brightness = 1.6
	Lighting.Ambient = Color3.fromRGB(48, 52, 72)
	Lighting.OutdoorAmbient = Color3.fromRGB(42, 48, 70)
	Lighting.ColorShift_Top = Color3.fromRGB(90, 120, 180)
	Lighting.EnvironmentDiffuseScale = 0.45
	Lighting.EnvironmentSpecularScale = 0.35

	if Lighting:FindFirstChild("MineAtmosphere") == nil then
		local atmosphere = Instance.new("Atmosphere")
		atmosphere.Name = "MineAtmosphere"
		atmosphere.Density = 0.32
		atmosphere.Offset = 0.1
		atmosphere.Color = Color3.fromRGB(92, 108, 150)
		atmosphere.Decay = Color3.fromRGB(48, 42, 78)
		atmosphere.Glare = 0.15
		atmosphere.Haze = 1.4
		atmosphere.Parent = Lighting
	end

	if Lighting:FindFirstChild("MineBloom") == nil then
		local bloom = Instance.new("BloomEffect")
		bloom.Name = "MineBloom"
		bloom.Intensity = 0.45
		bloom.Size = 18
		bloom.Threshold = 0.9
		bloom.Parent = Lighting
	end

	if Lighting:FindFirstChild("MineColor") == nil then
		local color = Instance.new("ColorCorrectionEffect")
		color.Name = "MineColor"
		color.Saturation = 0.08
		color.Contrast = 0.06
		color.TintColor = Color3.fromRGB(232, 236, 255)
		color.Parent = Lighting
	end
end

local function ensureGround()
	if Workspace:FindFirstChild("Ground") then
		return
	end

	makePart({
		Name = "Ground",
		Size = Vector3.new(GROUND_SIZE, 2, GROUND_SIZE),
		CFrame = CFrame.new(0, -0.5, 0),
		Color = Color3.fromRGB(28, 32, 44),
		Material = Enum.Material.Ground,
		Parent = Workspace,
	})
end

local function ensureCrater()
	if Workspace:FindFirstChild("Crater") then
		return
	end

	local crater = Instance.new("Folder")
	crater.Name = "Crater"
	crater.Parent = Workspace

	makePart({
		Name = "Floor",
		Size = Vector3.new(1, CRATER_RADIUS * 2, CRATER_RADIUS * 2),
		CFrame = CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(36, 32, 46),
		Material = Enum.Material.Basalt,
		Parent = crater,
		Shape = Enum.PartType.Cylinder,
	})

	local rim = makePart({
		Name = "Rim",
		Size = Vector3.new(2, CRATER_RADIUS * 2 + 8, CRATER_RADIUS * 2 + 8),
		CFrame = CFrame.new(0, -0.4, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(24, 22, 32),
		Material = Enum.Material.Slate,
		Parent = crater,
		Shape = Enum.PartType.Cylinder,
	})
	addPointLight(rim, Color3.fromRGB(120, 170, 255), 0.6, 28)

	local meteors = Instance.new("Folder")
	meteors.Name = "Meteors"
	meteors.Parent = crater
end

local function ensurePlot(index: number)
	local plots: Instance
	local existingPlots = Workspace:FindFirstChild("BasePlots")
	if existingPlots then
		plots = existingPlots
	else
		local folder = Instance.new("Folder")
		folder.Name = "BasePlots"
		folder.Parent = Workspace
		plots = folder
	end

	local plotName = "BasePlot_" .. tostring(index)
	if plots:FindFirstChild(plotName) then
		return
	end

	local angle = ((index - 1) / AlienConfig.PlotCount) * math.pi * 2
	local origin = Vector3.new(math.cos(angle) * PLOT_RING_RADIUS, 0, math.sin(angle) * PLOT_RING_RADIUS)
	local look = CFrame.lookAt(origin, Vector3.new(0, 0, 0))

	local plot = Instance.new("Folder")
	plot.Name = plotName
	plot:SetAttribute("PlotIndex", index)
	plot:SetAttribute("OwnerUserId", 0)
	plot:SetAttribute("OwnerName", "")
	plot.Parent = plots

	makePart({
		Name = "PlotFloor",
		Size = Vector3.new(28, 1, 28),
		CFrame = look * CFrame.new(0, 0.5, 0),
		Color = Color3.fromRGB(46, 52, 68),
		Material = Enum.Material.Limestone,
		Parent = plot,
	})

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Size = Vector3.new(6, 1, 6)
	spawn.CFrame = look * CFrame.new(0, 1.1, 8)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Color = Color3.fromRGB(78, 104, 142)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Parent = plot

	local pad = makePart({
		Name = "TrainingPad",
		Size = Vector3.new(8, 1, 8),
		CFrame = look * CFrame.new(0, 1.1, -2),
		Color = Color3.fromRGB(56, 220, 118),
		Material = Enum.Material.Neon,
		Parent = plot,
	})
	ensureBillboard(
		pad,
		"TrainLabel",
		"STAND TO TRAIN POWER",
		Vector2.new(BillboardConfig.TrainWidth, BillboardConfig.TrainHeight),
		Vector3.new(0, 3.2, 0),
		BillboardConfig.TrainMaxDistance
	)
	addPointLight(pad, Color3.fromRGB(80, 255, 140), 0.8, 14)

	local pods = Instance.new("Folder")
	pods.Name = "ContainmentPods"
	pods.Parent = plot

	for slot = 1, AlienConfig.PodCount do
		local x = -9 + ((slot - 1) * 6)
		local pod = makePart({
			Name = "Pod_" .. tostring(slot),
			Size = Vector3.new(4, 1, 4),
			CFrame = look * CFrame.new(x, 1.1, -10),
			Color = Color3.fromRGB(70, 150, 190),
			Material = Enum.Material.Metal,
			Parent = pods,
		})
		pod:SetAttribute("Slot", slot)
		makePart({
			Name = "Glass",
			Size = Vector3.new(3.4, 5, 3.4),
			CFrame = pod.CFrame * CFrame.new(0, 3, 0),
			Color = Color3.fromRGB(150, 220, 255),
			Material = Enum.Material.Glass,
			CanCollide = false,
			Transparency = 0.45,
			Parent = pod,
		})
		addPointLight(pod, Color3.fromRGB(120, 210, 255), 0.35, 8)
	end
end

local function ensureMap()
	ensureLighting()
	ensureGround()
	ensureCrater()
	if Workspace:FindFirstChild("BasePlots") == nil then
		local folder = Instance.new("Folder")
		folder.Name = "BasePlots"
		folder.Parent = Workspace
	end
	for i = 1, AlienConfig.PlotCount do
		ensurePlot(i)
	end
end

ensureMap()
print("[BootstrapMap] Crater and BasePlots ready")
