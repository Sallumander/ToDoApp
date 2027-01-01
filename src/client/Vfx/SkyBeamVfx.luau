--!strict
--[[
	Client-side RNG Juice VFX:
	- Tier-scaled Sky Beams (core + outer glow sheath + climbing energy rings on Mythic+)
	- Expanding crater shockwave rings (dual-color for mutated rolls)
	- Meteor hit sparks, shatter fragments, training pad pulses
	- Floating reveal orb + glowing comet trail zipping into the equipped Containment Pod
]]

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local AlienConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("AlienConfig"))
local RngJuiceConfig =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("RngJuiceConfig"))

local SkyBeamVfx = {}

local function toColor3(rgb: AlienConfig.RGB): Color3
	return Color3.fromRGB(rgb.R, rgb.G, rgb.B)
end

local function brightenColor3(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(1, 1, 1), math.clamp(amount, 0, 1))
end

local function getVfxFolder(): Folder
	local existing = Workspace:FindFirstChild("ClientVfx")
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "ClientVfx"
	folder.Parent = Workspace
	return folder
end

local function makeVfxPart(name: string, shape: Enum.PartType, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = shape
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	return part
end

local function emitBurst(
	position: Vector3,
	primary: Color3,
	accent: Color3,
	count: number,
	speedMin: number,
	speedMax: number,
	sizePeak: number,
	lifetimeMax: number
)
	local host = makeVfxPart("BurstHost", Enum.PartType.Ball, primary, Enum.Material.SmoothPlastic)
	host.Size = Vector3.new(0.4, 0.4, 0.4)
	host.Transparency = 1
	host.CFrame = CFrame.new(position)
	host.Parent = getVfxFolder()

	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, brightenColor3(primary, 0.35)),
		ColorSequenceKeypoint.new(0.5, primary),
		ColorSequenceKeypoint.new(1, accent),
	})
	emitter.LightEmission = 1
	emitter.LightInfluence = 0
	emitter.Lifetime = NumberRange.new(lifetimeMax * 0.45, lifetimeMax)
	emitter.Speed = NumberRange.new(speedMin, speedMax)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Drag = 2.6
	emitter.Rate = 0
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, sizePeak * 0.6),
		NumberSequenceKeypoint.new(0.25, sizePeak),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.7, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Parent = host
	emitter:Emit(count)

	Debris:AddItem(host, lifetimeMax + 0.35)
end

local function spawnShockwave(position: Vector3, color: Color3, endRadius: number, duration: number, startY: number)
	local ring = makeVfxPart("ShockwaveRing", Enum.PartType.Cylinder, color, Enum.Material.Neon)
	ring.Transparency = 0.25
	ring.Size = Vector3.new(0.22, 1.2, 1.2)
	ring.CFrame = CFrame.new(position.X, startY, position.Z) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = getVfxFolder()

	local tween = TweenService:Create(ring, TweenInfo.new(duration, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.08, endRadius * 2, endRadius * 2),
		Transparency = 1,
	})
	tween:Play()
	tween.Completed:Connect(function()
		ring:Destroy()
	end)
	Debris:AddItem(ring, duration + 0.2)
end

local function spawnShatterShards(position: Vector3, color: Color3, count: number)
	local folder = getVfxFolder()
	for i = 1, count do
		local shard = makeVfxPart("MeteorShard", Enum.PartType.Block, color, Enum.Material.Neon)
		local s = 0.3 + math.random() * 0.45
		shard.Size = Vector3.new(s, s * 0.8, s * 1.15)
		shard.CFrame = CFrame.new(position) * CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		shard.Parent = folder

		local angle = ((i / count) * math.pi * 2) + (math.random() - 0.5) * 0.5
		local dist = 3.2 + math.random() * 4.5
		local lift = 1.5 + math.random() * 4.0
		local target = CFrame.new(position + Vector3.new(math.cos(angle) * dist, lift, math.sin(angle) * dist))
			* CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)

		local duration = 0.38 + math.random() * 0.22
		local tween =
			TweenService:Create(shard, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				CFrame = target,
				Size = Vector3.new(0.05, 0.05, 0.05),
				Transparency = 1,
			})
		tween:Play()
		Debris:AddItem(shard, duration + 0.15)
	end
end

local function spawnSkyBeam(position: Vector3, profile: RngJuiceConfig.JuiceProfile)
	local primary = toColor3(profile.PrimaryColor)
	local accent = toColor3(profile.AccentColor)
	local coreColor = brightenColor3(primary, 0.72)
	local folder = getVfxFolder()

	local basePos = Vector3.new(position.X, 0.5, position.Z)
	local height = profile.BeamHeight
	local outerDiameter = profile.BeamRadius * 2
	local coreDiameter = outerDiameter * 0.42
	local duration = profile.BeamDuration
	local verticalCFrame = CFrame.new(basePos + Vector3.new(0, height * 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90))
	local startCFrame = CFrame.new(basePos + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90))

	local outer = makeVfxPart("SkyBeamOuter", Enum.PartType.Cylinder, primary, Enum.Material.Neon)
	outer.Transparency = 0.42
	outer.Size = Vector3.new(2, outerDiameter * 0.35, outerDiameter * 0.35)
	outer.CFrame = startCFrame
	outer.Parent = folder

	local core = makeVfxPart("SkyBeamCore", Enum.PartType.Cylinder, coreColor, Enum.Material.Neon)
	core.Transparency = 0.1
	core.Size = Vector3.new(2, coreDiameter * 0.35, coreDiameter * 0.35)
	core.CFrame = startCFrame
	core.Parent = folder

	local glow = Instance.new("PointLight")
	glow.Color = primary
	glow.Brightness = 1.6 + profile.EffectiveRank * 0.7
	glow.Range = 20 + profile.EffectiveRank * 8
	glow.Parent = outer

	-- Upward cosmic motes rising inside the sky beam.
	local moteHost = makeVfxPart("BeamMotes", Enum.PartType.Ball, primary, Enum.Material.SmoothPlastic)
	moteHost.Transparency = 1
	moteHost.Size = Vector3.new(outerDiameter, 1, outerDiameter)
	moteHost.CFrame = CFrame.new(basePos + Vector3.new(0, 1.5, 0))
	moteHost.Parent = folder

	local motes = Instance.new("ParticleEmitter")
	motes.Color = ColorSequence.new(coreColor, accent)
	motes.LightEmission = 1
	motes.LightInfluence = 0
	motes.EmissionDirection = Enum.NormalId.Top
	motes.Speed = NumberRange.new(14 + profile.EffectiveRank * 4, 24 + profile.EffectiveRank * 8)
	motes.Lifetime = NumberRange.new(0.8, 1.6)
	motes.Rate = 18 + profile.EffectiveRank * 10
	motes.SpreadAngle = Vector2.new(10, 10)
	motes.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25 + profile.EffectiveRank * 0.05),
		NumberSequenceKeypoint.new(1, 0),
	})
	motes.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	motes.Parent = moteHost

	-- Fast snap-up launch.
	local snapTime = 0.16
	TweenService:Create(outer, TweenInfo.new(snapTime, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = Vector3.new(height, outerDiameter, outerDiameter),
		CFrame = verticalCFrame,
	}):Play()
	TweenService:Create(core, TweenInfo.new(snapTime, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Size = Vector3.new(height, coreDiameter, coreDiameter),
		CFrame = verticalCFrame,
	}):Play()

	-- Climbing energy halo rings for Mythic+ jackpots.
	if profile.EffectiveRank >= 4 then
		local ringCount = profile.EffectiveRank - 1
		for i = 1, ringCount do
			task.delay((i - 1) * 0.22, function()
				local ringColor = if i % 2 == 0 then accent else primary
				local halo = makeVfxPart("BeamHalo", Enum.PartType.Cylinder, ringColor, Enum.Material.Neon)
				halo.Transparency = 0.2
				halo.Size = Vector3.new(0.35, outerDiameter * 1.4, outerDiameter * 1.4)
				halo.CFrame = CFrame.new(basePos + Vector3.new(0, 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
				halo.Parent = folder

				local climbTime = math.max(duration * 0.6, 1.1)
				local targetCFrame = CFrame.new(basePos + Vector3.new(0, math.min(height * 0.65, 90), 0))
					* CFrame.Angles(0, 0, math.rad(90))
				TweenService:Create(halo, TweenInfo.new(climbTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					CFrame = targetCFrame,
					Size = Vector3.new(0.12, outerDiameter * 2.8, outerDiameter * 2.8),
					Transparency = 1,
				}):Play()
				Debris:AddItem(halo, climbTime + 0.15)
			end)
		end
	end

	-- Graceful taper and fade out.
	local holdTime = math.max(duration * 0.45, 0.35)
	local fadeTime = math.max(duration - holdTime, 0.45)
	task.delay(holdTime, function()
		motes.Enabled = false
		TweenService:Create(outer, TweenInfo.new(fadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Size = Vector3.new(height, 0.15, 0.15),
			Transparency = 1,
		}):Play()
		TweenService:Create(core, TweenInfo.new(fadeTime * 0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Size = Vector3.new(height, 0.08, 0.08),
			Transparency = 1,
		}):Play()
		TweenService:Create(glow, TweenInfo.new(fadeTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Brightness = 0,
		}):Play()
	end)

	Debris:AddItem(outer, duration + 0.5)
	Debris:AddItem(core, duration + 0.5)
	Debris:AddItem(moteHost, duration + 1.8)
end

local function launchCometToPod(startPos: Vector3, podPos: Vector3, primary: Color3, accent: Color3, orbSize: number)
	local comet = makeVfxPart("AlienComet", Enum.PartType.Ball, primary, Enum.Material.Neon)
	comet.Size = Vector3.new(orbSize, orbSize, orbSize)
	comet.CFrame = CFrame.new(startPos)
	comet.Parent = getVfxFolder()

	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, orbSize * 0.35, 0)
	a0.Parent = comet
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -orbSize * 0.35, 0)
	a1.Parent = comet

	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Color = ColorSequence.new(brightenColor3(primary, 0.3), accent)
	trail.Lifetime = 0.35
	trail.LightEmission = 1
	trail.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	trail.Parent = comet

	local midPos = startPos:Lerp(podPos, 0.5) + Vector3.new(0, 12, 0)
	local travelTime = 0.52
	local startedAt = os.clock()

	local conn: RBXScriptConnection? = nil
	conn = RunService.RenderStepped:Connect(function()
		local t = math.clamp((os.clock() - startedAt) / travelTime, 0, 1)
		local eased = 1 - (1 - t) * (1 - t)
		-- Quadratic Bezier arc from crater to containment pod.
		local p0 = startPos:Lerp(midPos, eased)
		local p1 = midPos:Lerp(podPos, eased)
		local pos = p0:Lerp(p1, eased)
		comet.CFrame = CFrame.new(pos)
		local scale = math.max(1 - eased * 0.5, 0.35)
		comet.Size = Vector3.new(orbSize * scale, orbSize * scale, orbSize * scale)

		if t >= 1 then
			if conn then
				conn:Disconnect()
				conn = nil
			end
			emitBurst(podPos, primary, accent, 16, 4, 12, 0.45, 0.55)
			comet.Transparency = 1
			Debris:AddItem(comet, 0.45)
		end
	end)
end

local function spawnRevealOrb(
	position: Vector3,
	podPosition: Vector3?,
	alien: AlienConfig.RolledAlien,
	profile: RngJuiceConfig.JuiceProfile
)
	local primary = toColor3(profile.PrimaryColor)
	local accent = toColor3(profile.AccentColor)
	local diameter = math.clamp(AlienConfig.VisualDiameter(alien.Scale) * 0.85, 0.9, 2.3)

	local orb = makeVfxPart("RevealOrb", Enum.PartType.Ball, primary, Enum.Material.Neon)
	orb.Size = Vector3.new(0.2, 0.2, 0.2)
	orb.CFrame = CFrame.new(position)
	orb.Parent = getVfxFolder()

	local peakPos = position + Vector3.new(0, 3.6 + profile.EffectiveRank * 0.35, 0)
	local popTime = 0.28
	TweenService:Create(orb, TweenInfo.new(popTime, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = Vector3.new(diameter, diameter, diameter),
		CFrame = CFrame.new(peakPos),
	}):Play()

	local holdTime = math.min(profile.RevealDuration * 0.55, 1.05)
	task.delay(popTime + holdTime, function()
		if orb.Parent == nil then
			return
		end
		if podPosition then
			orb:Destroy()
			launchCometToPod(peakPos, podPosition, primary, accent, diameter * 0.55)
		else
			local fade = TweenService:Create(orb, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Size = Vector3.new(0.1, 0.1, 0.1),
				Transparency = 1,
			})
			fade:Play()
			Debris:AddItem(orb, 0.4)
		end
	end)
end

function SkyBeamVfx.SpawnHitBurst(position: Vector3, rgb: AlienConfig.RGB, cracked: boolean)
	local primary = toColor3(rgb)
	local accent = brightenColor3(primary, 0.55)
	if cracked then
		emitBurst(position, primary, accent, 22, 8, 20, 0.6, 0.7)
		spawnShatterShards(position, primary, 8)
		spawnShockwave(position, accent, 7.5, 0.35, 0.65)
	else
		emitBurst(position, primary, accent, 9, 5, 13, 0.35, 0.4)
	end
end

function SkyBeamVfx.SpawnTrainPulse(position: Vector3)
	local neonGreen = Color3.fromRGB(76, 255, 146)
	local mint = Color3.fromRGB(190, 255, 220)
	spawnShockwave(position, neonGreen, 6.2, 0.45, position.Y + 0.65)
	emitBurst(position + Vector3.new(0, 1.2, 0), neonGreen, mint, 8, 3, 7, 0.28, 0.55)
end

function SkyBeamVfx.SpawnRollReveal(
	position: Vector3,
	podPosition: Vector3?,
	alien: AlienConfig.RolledAlien,
	profile: RngJuiceConfig.JuiceProfile
)
	local primary = toColor3(profile.PrimaryColor)
	local accent = toColor3(profile.AccentColor)

	-- Tier-scaled particle burst.
	local speedBase = 10 + profile.EffectiveRank * 4
	emitBurst(
		position + Vector3.new(0, 1.2, 0),
		primary,
		accent,
		profile.ParticleCount,
		speedBase * 0.55,
		speedBase * 1.35,
		0.42 + profile.EffectiveRank * 0.12,
		0.7 + profile.EffectiveRank * 0.2
	)

	-- Staggered ground shockwave rings.
	for i = 1, profile.ShockwaveCount do
		local ringColor = if i % 2 == 0 or (profile.HasMutationAccent and i == profile.ShockwaveCount)
			then accent
			else primary
		local ringRadius = profile.ShockwaveRadius * (0.78 + i * 0.16)
		local ringDuration = 0.48 + profile.EffectiveRank * 0.08
		task.delay((i - 1) * 0.14, function()
			spawnShockwave(position, ringColor, ringRadius, ringDuration, 0.68)
		end)
	end

	-- Signature Sky Beam for Rare+ (or boosted) rolls.
	if profile.HasSkyBeam then
		spawnSkyBeam(position, profile)
	end

	-- Floating 3-layer reveal orb that arcs into the equipped containment pod.
	spawnRevealOrb(position, podPosition, alien, profile)
end

return SkyBeamVfx
