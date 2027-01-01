--!strict
--[[
	Milestone 2 RNG Juice / Sky Beam profiles.
	Pure Luau (RGB tables 0-255, no Roblox globals) so it can be unit-tested in Lune
	and shared across server and client.
]]

local AlienConfig = require("./AlienConfig")

export type RGB = AlienConfig.RGB

export type AudioNote = {
	SoundId: string,
	Volume: number,
	PlaybackSpeed: number,
	Delay: number,
}

export type JuiceProfile = {
	TierRank: number,
	EffectiveRank: number,
	TierLabel: string,
	PrimaryColor: RGB,
	AccentColor: RGB,
	HasMutationAccent: boolean,
	HasSkyBeam: boolean,
	BeamHeight: number,
	BeamRadius: number,
	BeamDuration: number,
	ShockwaveCount: number,
	ShockwaveRadius: number,
	ParticleCount: number,
	RevealDuration: number,
	CameraShake: number,
	FovPulse: number,
	BloomBoost: number,
	BannerDuration: number,
	BroadcastBanner: boolean,
	IsJackpot: boolean,
	Notes: { AudioNote },
}

export type CompactToast = {
	Tag: string,
	Headline: string,
	Rate: string,
}

type RankPreset = {
	Label: string,
	HasSkyBeam: boolean,
	BeamHeight: number,
	BeamRadius: number,
	BeamDuration: number,
	ShockwaveCount: number,
	ShockwaveRadius: number,
	ParticleCount: number,
	RevealDuration: number,
	CameraShake: number,
	FovPulse: number,
	BloomBoost: number,
	BannerDuration: number,
	Notes: { AudioNote },
}

local SOUND_PING = "rbxasset://sounds/electronicpingshort.wav"
local SOUND_BASS = "rbxasset://sounds/bass.wav"
local SOUND_BUTTON = "rbxasset://sounds/button.wav"

local RngJuiceConfig = {}

RngJuiceConfig.MinRank = 1
RngJuiceConfig.MaxRank = 6
RngJuiceConfig.JackpotMinRank = 4
RngJuiceConfig.NearbyShakeRangeStuds = 90
RngJuiceConfig.NearbyShakeMaxScale = 0.45

RngJuiceConfig.Sounds = {
	Ping = SOUND_PING,
	Bass = SOUND_BASS,
	Button = SOUND_BUTTON,
}

local tierRankByName: { [string]: number } = {}
for index, tier in AlienConfig.Tiers do
	tierRankByName[tier.Name] = index
end

local mutationBoostByName: { [string]: number } = {
	Normal = 0,
	Radioactive = 0,
	Cyborg = 0,
	Void = 1,
	Cosmic = 2,
}

local sizeBoostByName: { [string]: number } = {
	Tiny = 0,
	Normal = 0,
	Huge = 0,
	Colossal = 1,
}

local sizeVfxScaleByName: { [string]: number } = {
	Tiny = 0.85,
	Normal = 1.0,
	Huge = 1.25,
	Colossal = 1.55,
}

local rankPresets: { RankPreset } = {
	-- 1: Common
	{
		Label = "COMMON",
		HasSkyBeam = false,
		BeamHeight = 0,
		BeamRadius = 0,
		BeamDuration = 0,
		ShockwaveCount = 0,
		ShockwaveRadius = 7,
		ParticleCount = 14,
		RevealDuration = 0.75,
		CameraShake = 0.08,
		FovPulse = 0,
		BloomBoost = 0,
		BannerDuration = 1.6,
		Notes = {
			{ SoundId = SOUND_PING, Volume = 0.3, PlaybackSpeed = 1.0, Delay = 0 },
		},
	},
	-- 2: Rare
	{
		Label = "RARE",
		HasSkyBeam = true,
		BeamHeight = 55,
		BeamRadius = 1.35,
		BeamDuration = 1.4,
		ShockwaveCount = 1,
		ShockwaveRadius = 12,
		ParticleCount = 24,
		RevealDuration = 1.05,
		CameraShake = 0.16,
		FovPulse = 0.8,
		BloomBoost = 0.1,
		BannerDuration = 2.0,
		Notes = {
			{ SoundId = SOUND_PING, Volume = 0.35, PlaybackSpeed = 1.0, Delay = 0 },
			{ SoundId = SOUND_PING, Volume = 0.38, PlaybackSpeed = 1.25, Delay = 0.08 },
		},
	},
	-- 3: Epic
	{
		Label = "EPIC",
		HasSkyBeam = true,
		BeamHeight = 95,
		BeamRadius = 2.1,
		BeamDuration = 2.0,
		ShockwaveCount = 1,
		ShockwaveRadius = 16,
		ParticleCount = 38,
		RevealDuration = 1.35,
		CameraShake = 0.28,
		FovPulse = 1.8,
		BloomBoost = 0.2,
		BannerDuration = 2.4,
		Notes = {
			{ SoundId = SOUND_BASS, Volume = 0.35, PlaybackSpeed = 0.95, Delay = 0 },
			{ SoundId = SOUND_PING, Volume = 0.36, PlaybackSpeed = 1.0, Delay = 0.03 },
			{ SoundId = SOUND_PING, Volume = 0.4, PlaybackSpeed = 1.26, Delay = 0.11 },
			{ SoundId = SOUND_PING, Volume = 0.44, PlaybackSpeed = 1.5, Delay = 0.19 },
		},
	},
	-- 4: Mythic
	{
		Label = "MYTHIC",
		HasSkyBeam = true,
		BeamHeight = 160,
		BeamRadius = 3.2,
		BeamDuration = 2.8,
		ShockwaveCount = 2,
		ShockwaveRadius = 22,
		ParticleCount = 56,
		RevealDuration = 1.8,
		CameraShake = 0.48,
		FovPulse = 3.2,
		BloomBoost = 0.38,
		BannerDuration = 3.0,
		Notes = {
			{ SoundId = SOUND_BASS, Volume = 0.5, PlaybackSpeed = 0.82, Delay = 0 },
			{ SoundId = SOUND_PING, Volume = 0.4, PlaybackSpeed = 1.0, Delay = 0.04 },
			{ SoundId = SOUND_PING, Volume = 0.44, PlaybackSpeed = 1.26, Delay = 0.12 },
			{ SoundId = SOUND_PING, Volume = 0.48, PlaybackSpeed = 1.5, Delay = 0.2 },
			{ SoundId = SOUND_PING, Volume = 0.52, PlaybackSpeed = 1.88, Delay = 0.29 },
		},
	},
	-- 5: Celestial
	{
		Label = "CELESTIAL",
		HasSkyBeam = true,
		BeamHeight = 240,
		BeamRadius = 4.6,
		BeamDuration = 3.6,
		ShockwaveCount = 2,
		ShockwaveRadius = 30,
		ParticleCount = 80,
		RevealDuration = 2.25,
		CameraShake = 0.72,
		FovPulse = 5.0,
		BloomBoost = 0.58,
		BannerDuration = 3.6,
		Notes = {
			{ SoundId = SOUND_BASS, Volume = 0.62, PlaybackSpeed = 0.74, Delay = 0 },
			{ SoundId = SOUND_PING, Volume = 0.44, PlaybackSpeed = 1.0, Delay = 0.04 },
			{ SoundId = SOUND_PING, Volume = 0.48, PlaybackSpeed = 1.26, Delay = 0.12 },
			{ SoundId = SOUND_PING, Volume = 0.52, PlaybackSpeed = 1.5, Delay = 0.2 },
			{ SoundId = SOUND_PING, Volume = 0.55, PlaybackSpeed = 1.88, Delay = 0.28 },
			{ SoundId = SOUND_PING, Volume = 0.6, PlaybackSpeed = 2.0, Delay = 0.38 },
		},
	},
	-- 6: Singularity
	{
		Label = "SINGULARITY",
		HasSkyBeam = true,
		BeamHeight = 340,
		BeamRadius = 6.2,
		BeamDuration = 4.6,
		ShockwaveCount = 3,
		ShockwaveRadius = 40,
		ParticleCount = 110,
		RevealDuration = 2.75,
		CameraShake = 1.0,
		FovPulse = 7.2,
		BloomBoost = 0.85,
		BannerDuration = 4.2,
		Notes = {
			{ SoundId = SOUND_BASS, Volume = 0.75, PlaybackSpeed = 0.65, Delay = 0 },
			{ SoundId = SOUND_BASS, Volume = 0.55, PlaybackSpeed = 0.9, Delay = 0.14 },
			{ SoundId = SOUND_PING, Volume = 0.48, PlaybackSpeed = 1.0, Delay = 0.05 },
			{ SoundId = SOUND_PING, Volume = 0.52, PlaybackSpeed = 1.26, Delay = 0.14 },
			{ SoundId = SOUND_PING, Volume = 0.56, PlaybackSpeed = 1.5, Delay = 0.23 },
			{ SoundId = SOUND_PING, Volume = 0.6, PlaybackSpeed = 1.88, Delay = 0.33 },
			{ SoundId = SOUND_PING, Volume = 0.66, PlaybackSpeed = 2.25, Delay = 0.44 },
		},
	},
}

local function brighten(color: RGB, amount: number): RGB
	return {
		R = math.clamp(math.floor(color.R + (255 - color.R) * amount + 0.5), 0, 255),
		G = math.clamp(math.floor(color.G + (255 - color.G) * amount + 0.5), 0, 255),
		B = math.clamp(math.floor(color.B + (255 - color.B) * amount + 0.5), 0, 255),
	}
end

function RngJuiceConfig.GetTierRank(tierName: string): number
	local rank = tierRankByName[tierName]
	if rank then
		return rank
	end
	return RngJuiceConfig.MinRank
end

function RngJuiceConfig.GetMutationBoost(mutationName: string): number
	return mutationBoostByName[mutationName] or 0
end

function RngJuiceConfig.GetSizeBoost(sizeName: string): number
	return sizeBoostByName[sizeName] or 0
end

function RngJuiceConfig.GetSizeVfxScale(sizeName: string): number
	return sizeVfxScaleByName[sizeName] or 1.0
end

function RngJuiceConfig.ComputeEffectiveRank(tierName: string, mutationName: string, sizeName: string): number
	local base = RngJuiceConfig.GetTierRank(tierName)
	local boost = RngJuiceConfig.GetMutationBoost(mutationName) + RngJuiceConfig.GetSizeBoost(sizeName)
	return math.clamp(base + boost, RngJuiceConfig.MinRank, RngJuiceConfig.MaxRank)
end

function RngJuiceConfig.GetProfile(rolled: AlienConfig.RolledAlien): JuiceProfile
	local tierRank = RngJuiceConfig.GetTierRank(rolled.TierName)
	local effectiveRank = RngJuiceConfig.ComputeEffectiveRank(rolled.TierName, rolled.MutationName, rolled.SizeName)
	local preset = rankPresets[effectiveRank]
	local tierPreset = rankPresets[tierRank]
	local sizeScale = RngJuiceConfig.GetSizeVfxScale(rolled.SizeName)

	local mutation = AlienConfig.GetMutation(rolled.MutationName)
	local hasMutationAccent = rolled.MutationName ~= "Normal" and mutation ~= nil
	local accentColor = if hasMutationAccent and mutation then mutation.Color else brighten(rolled.Color, 0.45)

	local isJackpot = effectiveRank >= RngJuiceConfig.JackpotMinRank

	return {
		TierRank = tierRank,
		EffectiveRank = effectiveRank,
		TierLabel = tierPreset.Label,
		PrimaryColor = rolled.Color,
		AccentColor = accentColor,
		HasMutationAccent = hasMutationAccent,
		HasSkyBeam = preset.HasSkyBeam,
		BeamHeight = preset.BeamHeight,
		BeamRadius = preset.BeamRadius,
		BeamDuration = preset.BeamDuration,
		ShockwaveCount = preset.ShockwaveCount,
		ShockwaveRadius = math.floor(preset.ShockwaveRadius * sizeScale + 0.5),
		ParticleCount = math.floor(preset.ParticleCount * sizeScale + 0.5),
		RevealDuration = preset.RevealDuration,
		CameraShake = preset.CameraShake,
		FovPulse = preset.FovPulse,
		BloomBoost = preset.BloomBoost,
		BannerDuration = preset.BannerDuration,
		BroadcastBanner = isJackpot,
		IsJackpot = isJackpot,
		Notes = preset.Notes,
	}
end

function RngJuiceConfig.ComputeCameraShakeAttenuation(
	distanceStuds: number,
	isMiner: boolean,
	effectiveRank: number
): number
	if isMiner then
		return 1
	end
	if effectiveRank < RngJuiceConfig.JackpotMinRank then
		return 0
	end
	if distanceStuds >= RngJuiceConfig.NearbyShakeRangeStuds then
		return 0
	end
	local ratio = 1 - math.max(distanceStuds, 0) / RngJuiceConfig.NearbyShakeRangeStuds
	return ratio * RngJuiceConfig.NearbyShakeMaxScale
end

function RngJuiceConfig.FormatCompactToast(
	rolled: AlienConfig.RolledAlien,
	profile: JuiceProfile,
	minerName: string?,
	isLocal: boolean
): CompactToast
	local tag = profile.TierLabel
	if profile.HasMutationAccent then
		tag = tag .. " • " .. string.upper(rolled.MutationName)
	end

	local headline = rolled.DisplayName
	if not isLocal and minerName and minerName ~= "" then
		headline = string.format("%s pulled %s", minerName, rolled.DisplayName)
	end

	local rate = string.format("+$%s/s", AlienConfig.FormatRate(rolled.CashPerSec))
	return {
		Tag = tag,
		Headline = headline,
		Rate = rate,
	}
end

return RngJuiceConfig
