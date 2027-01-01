--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AlienConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("AlienConfig"))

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
	offset: Vector3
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
	gui.AlwaysOnTop = true
	gui.Parent = adornee

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.4
	label.Text = text
	label.Parent = gui
	return gui
end

local function ensureGround()
	if Workspace:FindFirstChild("Ground") then
		return
	end

	-- Solid floor under the whole graybox so walking from any plot to the crater never drops into the void.
	-- Plot floors sit at Y=1; this slab top is Y=0.5, a single step down.
	makePart({
		Name = "Ground",
		Size = Vector3.new(GROUND_SIZE, 2, GROUND_SIZE),
		CFrame = CFrame.new(0, -0.5, 0),
		Color = Color3.fromRGB(22, 24, 32),
		Material = Enum.Material.Slate,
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
		Color = Color3.fromRGB(28, 26, 34),
		Material = Enum.Material.Slate,
		Parent = crater,
		Shape = Enum.PartType.Cylinder,
	})

	makePart({
		Name = "Rim",
		Size = Vector3.new(2, CRATER_RADIUS * 2 + 8, CRATER_RADIUS * 2 + 8),
		CFrame = CFrame.new(0, -0.4, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(16, 14, 20),
		Material = Enum.Material.Basalt,
		Parent = crater,
		Shape = Enum.PartType.Cylinder,
	})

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
		Color = Color3.fromRGB(36, 40, 52),
		Material = Enum.Material.Concrete,
		Parent = plot,
	})

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Size = Vector3.new(6, 1, 6)
	spawn.CFrame = look * CFrame.new(0, 1.1, 8)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Color = Color3.fromRGB(70, 90, 120)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Parent = plot

	local pad = makePart({
		Name = "TrainingPad",
		Size = Vector3.new(8, 1, 8),
		CFrame = look * CFrame.new(0, 1.1, -2),
		Color = Color3.fromRGB(40, 255, 90),
		Material = Enum.Material.Neon,
		Parent = plot,
	})
	ensureBillboard(pad, "TrainLabel", "STAND TO TRAIN POWER", Vector2.new(220, 48), Vector3.new(0, 4, 0))

	local pods = Instance.new("Folder")
	pods.Name = "ContainmentPods"
	pods.Parent = plot

	for slot = 1, AlienConfig.PodCount do
		local x = -9 + ((slot - 1) * 6)
		local pod = makePart({
			Name = "Pod_" .. tostring(slot),
			Size = Vector3.new(4, 1, 4),
			CFrame = look * CFrame.new(x, 1.1, -10),
			Color = Color3.fromRGB(80, 220, 255),
			Material = Enum.Material.Glass,
			Transparency = 0.35,
			Parent = pods,
		})
		pod:SetAttribute("Slot", slot)
		makePart({
			Name = "Glass",
			Size = Vector3.new(3.4, 5, 3.4),
			CFrame = pod.CFrame * CFrame.new(0, 3, 0),
			Color = Color3.fromRGB(140, 230, 255),
			Material = Enum.Material.ForceField,
			CanCollide = false,
			Transparency = 0.55,
			Parent = pod,
		})
	end
end

local function ensureMap()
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

	local lighting = game:GetService("Lighting")
	lighting.ClockTime = 0
	lighting.Brightness = 1.2
	lighting.Ambient = Color3.fromRGB(40, 40, 55)
	lighting.OutdoorAmbient = Color3.fromRGB(35, 35, 50)
end

ensureMap()
print("[BootstrapMap] Crater and BasePlots ready")
