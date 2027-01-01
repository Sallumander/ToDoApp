--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RngJuiceConfig =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("RngJuiceConfig"))
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))

local PickaxeSwing = require(script.Parent:WaitForChild("PickaxeSwing"))
local AudioFeedback = require(script.Parent:WaitForChild("Vfx"):WaitForChild("AudioFeedback"))
local SkyBeamVfx = require(script.Parent:WaitForChild("Vfx"):WaitForChild("SkyBeamVfx"))
local CameraJuice = require(script.Parent:WaitForChild("Vfx"):WaitForChild("CameraJuice"))
local RollHud = require(script.Parent:WaitForChild("Ui"):WaitForChild("RollHud"))

local player = Players.LocalPlayer

local function getLocalRootPosition(): Vector3?
	local character = player.Character
	if character == nil then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position
	end
	return nil
end

local function hookContainer(container: Instance?)
	if container == nil then
		return
	end
	for _, child in container:GetChildren() do
		if child:IsA("Tool") and child.Name == "LaserPickaxe" then
			PickaxeSwing.BindTool(child, function()
				return player.Character
			end)
		end
	end
	container.ChildAdded:Connect(function(child)
		if child:IsA("Tool") and child.Name == "LaserPickaxe" then
			PickaxeSwing.BindTool(child, function()
				return player.Character
			end)
		end
	end)
end

local function onCharacter(character: Model)
	hookContainer(character)
	hookContainer(player:WaitForChild("Backpack"))
end

player.CharacterAdded:Connect(onCharacter)
if player.Character then
	onCharacter(player.Character)
end

local remotes = Remotes.WaitForClient()

remotes.MeteorHit.OnClientEvent:Connect(function(payload: Remotes.MeteorHitPayload)
	if payload.Kind == "insufficient" then
		AudioFeedback.PlayInsufficient()
		local req = payload.RequiredPower or 1
		RollHud.ShowMicroStatus(string.format("Need Power %d", req), Color3.fromRGB(255, 184, 76), 1.25)
		return
	end

	local isLocal = payload.MinerUserId == player.UserId
	local cracked = payload.Cracked == true
	local color = payload.Color or { R = 180, G = 186, B = 204 }

	SkyBeamVfx.SpawnHitBurst(payload.Position, color, cracked)
	AudioFeedback.PlayHit(payload.Position, cracked, isLocal)
	if isLocal then
		CameraJuice.TriggerHitImpulse(cracked)
	end
end)

remotes.AlienRolled.OnClientEvent:Connect(function(payload: Remotes.AlienRolledPayload)
	local profile = RngJuiceConfig.GetProfile(payload.Alien)
	local isLocal = payload.MinerUserId == player.UserId

	SkyBeamVfx.SpawnRollReveal(payload.Position, payload.PodPosition, payload.Alien, profile)
	AudioFeedback.PlayRollReveal(payload.Position, profile, isLocal)

	local distance = math.huge
	local rootPos = getLocalRootPosition()
	if rootPos then
		distance = (payload.Position - rootPos).Magnitude
	end

	local shakeScale = RngJuiceConfig.ComputeCameraShakeAttenuation(distance, isLocal, profile.EffectiveRank)
	if shakeScale > 0 then
		CameraJuice.TriggerRollImpulse(
			profile.CameraShake * shakeScale,
			if isLocal then profile.FovPulse else 0,
			if isLocal then profile.BloomBoost else 0
		)
	end

	if isLocal or profile.BroadcastBanner then
		RollHud.ShowRollToast(payload.Alien, profile, payload.MinerName, isLocal)
	end
end)

remotes.PowerTrained.OnClientEvent:Connect(function(payload: Remotes.PowerTrainedPayload)
	SkyBeamVfx.SpawnTrainPulse(payload.Position)
	AudioFeedback.PlayTrainTick(payload.NewPower)
	RollHud.ShowMicroStatus(
		string.format("+%d Power · %d", payload.Delta, payload.NewPower),
		Color3.fromRGB(76, 255, 146),
		0.95
	)
end)

print("[MineMeteors] Milestone 2 client ready")
