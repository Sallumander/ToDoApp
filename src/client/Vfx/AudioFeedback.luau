--!strict
--[[
	Procedural/built-in audio cues for mining hits, training ticks, and tier-scaled roll reveals.
	Uses local rbxasset://sounds/ assets so playback never fails on third-party audio permissions.
]]

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local RngJuiceConfig =
	require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("RngJuiceConfig"))

local AudioFeedback = {}

local function getSoundFolder(): Folder
	local existing = Workspace:FindFirstChild("ClientVfx")
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "ClientVfx"
	folder.Parent = Workspace
	return folder
end

local function createWorldAnchor(position: Vector3, lifetime: number): Part
	local anchor = Instance.new("Part")
	anchor.Name = "AudioAnchor"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.CFrame = CFrame.new(position)
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Parent = getSoundFolder()
	Debris:AddItem(anchor, lifetime)
	return anchor
end

local function playOneShot(
	parent: Instance,
	soundId: string,
	volume: number,
	playbackSpeed: number,
	withReverb: boolean
)
	local sound = Instance.new("Sound")
	sound.SoundId = soundId
	sound.Volume = volume
	sound.PlaybackSpeed = playbackSpeed
	sound.RollOffMaxDistance = 120
	sound.RollOffMinDistance = 14
	sound.Parent = parent

	if withReverb then
		local reverb = Instance.new("ReverbSoundEffect")
		reverb.DecayTime = 1.6
		reverb.Density = 0.8
		reverb.Diffusion = 0.75
		reverb.WetLevel = -8
		reverb.Parent = sound
	end

	sound:Play()
	sound.Ended:Connect(function()
		sound:Destroy()
	end)
	Debris:AddItem(sound, 4)
end

function AudioFeedback.PlayHit(position: Vector3, cracked: boolean, isLocal: boolean)
	local parent: Instance = if isLocal then SoundService else createWorldAnchor(position, 2)
	local scale = if isLocal then 1 else 0.55

	if cracked then
		playOneShot(parent, RngJuiceConfig.Sounds.Bass, 0.42 * scale, 1.05, false)
		playOneShot(parent, RngJuiceConfig.Sounds.Ping, 0.28 * scale, 1.35, false)
	else
		local jitter = 0.92 + math.random() * 0.16
		playOneShot(parent, RngJuiceConfig.Sounds.Button, 0.3 * scale, 1.1 * jitter, false)
	end
end

function AudioFeedback.PlayInsufficient()
	playOneShot(SoundService, RngJuiceConfig.Sounds.Button, 0.26, 0.58, false)
	task.delay(0.09, function()
		playOneShot(SoundService, RngJuiceConfig.Sounds.Button, 0.22, 0.48, false)
	end)
end

function AudioFeedback.PlayTrainTick(newPower: number)
	-- Gentle ascending pitch cycle so repeated training feels crisp, never harsh.
	local step = (newPower % 8) * 0.045
	playOneShot(SoundService, RngJuiceConfig.Sounds.Ping, 0.16, 0.95 + step, false)
end

function AudioFeedback.PlayRollReveal(position: Vector3, profile: RngJuiceConfig.JuiceProfile, isLocal: boolean)
	local volumeScale = if isLocal then 1 else 0.5
	if not isLocal and profile.EffectiveRank < 2 then
		return
	end

	local parent: Instance = if isLocal then SoundService else createWorldAnchor(position, profile.BeamDuration + 2.5)
	local useReverb = profile.EffectiveRank >= 4

	for _, note in profile.Notes do
		if note.Delay <= 0 then
			playOneShot(parent, note.SoundId, note.Volume * volumeScale, note.PlaybackSpeed, useReverb)
		else
			task.delay(note.Delay, function()
				if parent.Parent ~= nil or parent == SoundService then
					playOneShot(parent, note.SoundId, note.Volume * volumeScale, note.PlaybackSpeed, useReverb)
				end
			end)
		end
	end
end

return AudioFeedback
