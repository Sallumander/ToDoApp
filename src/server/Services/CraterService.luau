--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local TweenService = game:GetService("TweenService")

local AlienConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("AlienConfig"))
local RngJuiceConfig =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("RngJuiceConfig"))
local BillboardConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BillboardConfig"))
local MineTargeting = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MineTargeting"))
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local PlayerStateService = require(script.Parent:WaitForChild("PlayerStateService"))

local CraterService = {}

local started = false
local rng = Random.new()
local lastSwing: { [Player]: number } = {}
local meteorSerial = 0
local remotes: Remotes.RemoteSet? = nil

local function getRemotes(): Remotes.RemoteSet
	if remotes == nil then
		remotes = Remotes.EnsureServer()
	end
	return remotes :: Remotes.RemoteSet
end

local function toColor3(color: AlienConfig.RGB): Color3
	return Color3.fromRGB(color.R, color.G, color.B)
end

local function getCrater(): Folder
	return Workspace:WaitForChild("Crater") :: Folder
end

local function getMeteorsFolder(): Folder
	local crater = getCrater()
	local existing = crater:FindFirstChild("Meteors")
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "Meteors"
	folder.Parent = crater
	return folder
end

local function setBillboardText(part: BasePart, guiName: string, text: string)
	local gui = part:FindFirstChild(guiName)
	if gui and gui:IsA("BillboardGui") then
		local label = gui:FindFirstChild("Label")
		if label and label:IsA("TextLabel") then
			label.Text = text
		end
	end
end

local function attachBillboard(
	part: BasePart,
	guiName: string,
	text: string,
	width: number,
	height: number,
	offsetY: number,
	maxDistance: number
)
	local gui = Instance.new("BillboardGui")
	gui.Name = guiName
	gui.Adornee = part
	gui.Size = UDim2.fromOffset(width, height)
	gui.StudsOffset = Vector3.new(0, offsetY, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = maxDistance
	gui.LightInfluence = 0
	gui.Parent = part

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
end

local function meteorDetailLabel(def: AlienConfig.MeteorDef, hp: number): string
	return string.format("HP %d/%d  ·  Power %d", math.max(hp, 0), def.MaxHP, def.MinPower)
end

local function meteorMaterial(def: AlienConfig.MeteorDef): Enum.Material
	if def.Name == "Iron Meteor" then
		return Enum.Material.Metal
	elseif def.Name == "Plasma Meteor" then
		return Enum.Material.Neon
	elseif def.Name == "Singularity Meteor" then
		return Enum.Material.Foil
	end
	return Enum.Material.Slate
end

local function pulseMeteor(meteor: BasePart)
	local originalSize = meteor.Size
	local originalColor = meteor.Color
	meteor.Color = Color3.fromRGB(255, 255, 255)
	local grow = TweenService:Create(meteor, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = originalSize * 1.12,
	})
	grow:Play()
	grow.Completed:Connect(function()
		if meteor.Parent == nil then
			return
		end
		meteor.Color = originalColor
		TweenService:Create(meteor, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Size = originalSize,
		}):Play()
	end)
end

local function randomPointInCrater(meteorSize: number): Vector3
	local radius = 28
	local dist = rng:NextNumber(4, radius)
	local angle = rng:NextNumber(0, math.pi * 2)
	return Vector3.new(math.cos(angle) * dist, 0.5 + meteorSize * 0.5, math.sin(angle) * dist)
end

local function countMeteors(): number
	local n = 0
	for _, child in getMeteorsFolder():GetChildren() do
		if child:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

local function spawnMeteor()
	if countMeteors() >= AlienConfig.MaxMeteorsInCrater then
		return
	end
	local def = AlienConfig.PickMeteor(function()
		return rng:NextNumber()
	end)
	meteorSerial += 1

	local meteor = Instance.new("Part")
	meteor.Name = "Meteor_" .. tostring(meteorSerial)
	meteor.Shape = Enum.PartType.Ball
	meteor.Size = Vector3.new(def.Size, def.Size, def.Size)
	meteor.Position = randomPointInCrater(def.Size)
	meteor.Anchored = true
	meteor.Color = toColor3(def.Color)
	meteor.Material = meteorMaterial(def)
	meteor:SetAttribute("MeteorType", def.Name)
	meteor:SetAttribute("HP", def.MaxHP)
	meteor:SetAttribute("MaxHP", def.MaxHP)
	meteor:SetAttribute("MinPower", def.MinPower)
	meteor:SetAttribute("LuckBonus", def.LuckBonus)
	meteor.Parent = getMeteorsFolder()

	attachBillboard(
		meteor,
		"NameTag",
		def.Name,
		BillboardConfig.NameWidth,
		BillboardConfig.NameHeight,
		def.Size * 0.55 + 1.1,
		BillboardConfig.NameMaxDistance
	)
	attachBillboard(
		meteor,
		"Details",
		meteorDetailLabel(def, def.MaxHP),
		BillboardConfig.DetailWidth,
		BillboardConfig.DetailHeight,
		def.Size * 0.55 + 2.15,
		BillboardConfig.DetailMaxDistance
	)
end

local function fillCrater()
	while countMeteors() < AlienConfig.MaxMeteorsInCrater do
		spawnMeteor()
	end
end

local function clearPodVisual(pod: BasePart)
	local existing = pod:FindFirstChild("AlienPlaceholder")
	if existing then
		existing:Destroy()
	end
end

local function renderAlienInPod(player: Player, slot: number, alien: AlienConfig.RolledAlien): Vector3?
	local plot = PlayerStateService.GetPlotFolder(player)
	if plot == nil then
		return nil
	end
	local pods = plot:FindFirstChild("ContainmentPods")
	if pods == nil then
		return nil
	end
	local pod = pods:FindFirstChild("Pod_" .. tostring(slot))
	if pod == nil or not pod:IsA("BasePart") then
		return nil
	end

	clearPodVisual(pod)

	local body = Instance.new("Part")
	body.Name = "AlienPlaceholder"
	body.Shape = Enum.PartType.Ball
	local diameter = AlienConfig.VisualDiameter(alien.Scale)
	body.Size = Vector3.new(diameter, diameter, diameter)
	body.Color = toColor3(alien.Color)
	body.Material = Enum.Material.Neon
	body.Anchored = true
	body.CanCollide = false
	body.CFrame = pod.CFrame * CFrame.new(0, 2.4 + diameter * 0.35, 0)
	body.Parent = pod

	local profile = RngJuiceConfig.GetProfile(alien)
	if profile.EffectiveRank >= 3 or profile.HasMutationAccent then
		local light = Instance.new("PointLight")
		light.Name = "AlienGlow"
		light.Color = toColor3(profile.PrimaryColor)
		light.Brightness = 0.6 + profile.EffectiveRank * 0.25
		light.Range = 7 + profile.EffectiveRank * 1.5
		light.Parent = body

		local aura = Instance.new("ParticleEmitter")
		aura.Name = "AlienAura"
		aura.Color = ColorSequence.new(toColor3(profile.PrimaryColor), toColor3(profile.AccentColor))
		aura.LightEmission = 1
		aura.Rate = 4 + profile.EffectiveRank * 2
		aura.Lifetime = NumberRange.new(0.7, 1.3)
		aura.Speed = NumberRange.new(0.4, 1.3)
		aura.SpreadAngle = Vector2.new(180, 180)
		aura.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.14),
			NumberSequenceKeypoint.new(0.6, 0.22),
			NumberSequenceKeypoint.new(1, 0),
		})
		aura.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		})
		aura.Parent = body
	end

	attachBillboard(
		body,
		"Info",
		AlienConfig.FormatBillboard(alien),
		BillboardConfig.AlienWidth,
		BillboardConfig.AlienHeight,
		diameter * 0.55 + 0.9,
		BillboardConfig.AlienMaxDistance
	)

	return body.Position
end

local function restorePodVisuals(player: Player)
	for slot = 1, AlienConfig.PodCount do
		local alien = PlayerStateService.GetPodAlien(player, slot)
		if alien then
			renderAlienInPod(player, slot, alien)
		end
	end
end

local function clearUnownedPlotVisuals()
	local plots = Workspace:FindFirstChild("BasePlots")
	if plots == nil then
		return
	end
	for _, plot in plots:GetChildren() do
		if plot:IsA("Folder") then
			local owner = plot:GetAttribute("OwnerUserId")
			if owner == nil or owner == 0 then
				local pods = plot:FindFirstChild("ContainmentPods")
				if pods then
					for slot = 1, AlienConfig.PodCount do
						local pod = pods:FindFirstChild("Pod_" .. tostring(slot))
						if pod and pod:IsA("BasePart") then
							clearPodVisual(pod)
						end
					end
				end
			end
		end
	end
end

local function givePickaxe(player: Player)
	local function hasPickaxe(container: Instance?): boolean
		return container ~= nil and container:FindFirstChild("LaserPickaxe") ~= nil
	end
	if hasPickaxe(player:FindFirstChild("Backpack")) or hasPickaxe(player.Character) then
		return
	end

	local tool = Instance.new("Tool")
	tool.Name = "LaserPickaxe"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.ToolTip = "Mine nearby meteors"

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.4, 3.2, 0.4)
	handle.Color = Color3.fromRGB(92, 98, 112)
	handle.Material = Enum.Material.Metal
	handle.Parent = tool

	local head = Instance.new("Part")
	head.Name = "Head"
	head.Size = Vector3.new(1.4, 0.4, 0.8)
	head.Color = Color3.fromRGB(120, 255, 190)
	head.Material = Enum.Material.Neon
	head.CanCollide = false
	head.Massless = true
	head.Parent = tool

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = handle
	weld.Part1 = head
	weld.Parent = handle
	head.CFrame = handle.CFrame * CFrame.new(0, 1.6, 0)

	tool.Activated:Connect(function()
		CraterService.TryMine(player)
	end)

	tool.Parent = player:WaitForChild("Backpack")
end

local function getRoot(player: Player): BasePart?
	local character = player.Character
	if character == nil then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function collectMeteorCandidates(origin: Vector3): ({ MineTargeting.Candidate }, { [string]: BasePart })
	local candidates: { MineTargeting.Candidate } = {}
	local byId: { [string]: BasePart } = {}
	for _, child in getMeteorsFolder():GetChildren() do
		if child:IsA("BasePart") then
			local minPower = child:GetAttribute("MinPower")
			local hp = child:GetAttribute("HP")
			if typeof(minPower) == "number" and typeof(hp) == "number" and hp > 0 then
				local id = child.Name
				table.insert(candidates, {
					Id = id,
					Distance = (child.Position - origin).Magnitude,
					MinPower = minPower,
				})
				byId[id] = child
			end
		end
	end
	return candidates, byId
end

function CraterService.TryMine(player: Player)
	local now = os.clock()
	local previous = lastSwing[player]
	if previous and now - previous < 0.3 then
		return
	end
	lastSwing[player] = now

	local root = getRoot(player)
	if root == nil then
		return
	end

	local power = PlayerStateService.GetMiningPower(player)
	local candidates, meteorsById = collectMeteorCandidates(root.Position)
	local pick = MineTargeting.Pick(candidates, AlienConfig.MineRangeStuds, power)
	if pick.Kind == "none" then
		return
	end
	if pick.Kind == "insufficient" then
		local blocked = if pick.Id then meteorsById[pick.Id] else nil
		local insufficientPayload: Remotes.MeteorHitPayload = {
			Kind = "insufficient",
			Position = if blocked then blocked.Position else root.Position,
			RequiredPower = pick.RequiredPower,
			CurrentPower = power,
		}
		getRemotes().MeteorHit:FireClient(player, insufficientPayload)
		return
	end

	local meteor = if pick.Id then meteorsById[pick.Id] else nil
	if meteor == nil then
		return
	end

	local minPower = meteor:GetAttribute("MinPower")
	local hp = meteor:GetAttribute("HP")
	local maxHp = meteor:GetAttribute("MaxHP")
	local meteorType = meteor:GetAttribute("MeteorType")
	local luckBonus = meteor:GetAttribute("LuckBonus")
	if
		typeof(minPower) ~= "number"
		or typeof(hp) ~= "number"
		or typeof(maxHp) ~= "number"
		or typeof(meteorType) ~= "string"
	then
		return
	end

	if power < minPower then
		return
	end

	local meteorPos = meteor.Position
	local nextHp = hp - power
	local cracked = nextHp <= 0
	meteor:SetAttribute("HP", math.max(nextHp, 0))
	pulseMeteor(meteor)

	local def = AlienConfig.GetMeteor(meteorType)
	local meteorColor: AlienConfig.RGB = if def then def.Color else { R = 180, G = 186, B = 204 }
	if def then
		setBillboardText(meteor, "Details", meteorDetailLabel(def, nextHp))
	end

	local hitPayload: Remotes.MeteorHitPayload = {
		Kind = "hit",
		Position = meteorPos,
		Color = meteorColor,
		Damage = power,
		HP = math.max(nextHp, 0),
		MaxHP = maxHp,
		Cracked = cracked,
		MinerUserId = player.UserId,
	}
	getRemotes().MeteorHit:FireAllClients(hitPayload)

	if not cracked then
		return
	end

	local luck = if typeof(luckBonus) == "number" then luckBonus else 0
	task.delay(0.08, function()
		if meteor.Parent then
			meteor:Destroy()
		end
	end)

	local rolled = AlienConfig.RollAlien(luck, function()
		return rng:NextNumber()
	end)
	local slot = PlayerStateService.AddAlien(player, rolled)
	local podPos: Vector3? = nil
	if slot then
		podPos = renderAlienInPod(player, slot, rolled)
	end

	local profile = RngJuiceConfig.GetProfile(rolled)
	local rollPayload: Remotes.AlienRolledPayload = {
		MinerUserId = player.UserId,
		MinerName = player.DisplayName,
		MeteorName = meteorType,
		Position = meteorPos,
		PodPosition = podPos,
		PodSlot = slot,
		Alien = rolled,
		TierRank = profile.TierRank,
		EffectiveRank = profile.EffectiveRank,
		IsJackpot = profile.IsJackpot,
	}
	getRemotes().AlienRolled:FireAllClients(rollPayload)

	task.delay(AlienConfig.MeteorRespawnDelaySeconds, function()
		fillCrater()
	end)
end

local function onPlayerReady(player: Player)
	player.CharacterAdded:Connect(function()
		task.defer(function()
			givePickaxe(player)
			restorePodVisuals(player)
		end)
	end)
	if player.Character then
		givePickaxe(player)
		restorePodVisuals(player)
	end
end

function CraterService.Init()
	if started then
		return
	end
	started = true

	getRemotes()
	getMeteorsFolder()
	fillCrater()

	Players.PlayerAdded:Connect(onPlayerReady)
	Players.PlayerRemoving:Connect(function(player)
		-- PlayerStateService releases the plot first; clear visuals on any now-unowned plot.
		clearUnownedPlotVisuals()
		lastSwing[player] = nil
	end)
	for _, player in Players:GetPlayers() do
		onPlayerReady(player)
	end
end

return CraterService
