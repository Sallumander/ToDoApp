--!strict
-- Run: lune run tests/rng_juice_spec.luau

local AlienConfig = require("../src/shared/Config/AlienConfig")
local RngJuiceConfig = require("../src/shared/Config/RngJuiceConfig")

local failures = 0

local function check(name: string, cond: boolean, detail: string?)
	if cond then
		print("PASS  " .. name)
	else
		failures += 1
		print("FAIL  " .. name .. (if detail then " — " .. detail else ""))
	end
end

-- 1. Tier rank mapping and labels match AlienConfig.Tiers order
local expectedLabels = { "COMMON", "RARE", "EPIC", "MYTHIC", "CELESTIAL", "SINGULARITY" }
local baseProfiles: { RngJuiceConfig.JuiceProfile } = {}

for index, tier in AlienConfig.Tiers do
	local rank = RngJuiceConfig.GetTierRank(tier.Name)
	check("tier rank " .. tier.Name, rank == index, tostring(rank))

	local rolled = AlienConfig.BuildRolledAlien(tier.Name, "Normal", "Normal")
	local profile = RngJuiceConfig.GetProfile(rolled)
	baseProfiles[index] = profile

	check("label for " .. tier.Name, profile.TierLabel == expectedLabels[index], profile.TierLabel)
	check("plain effective rank equals tier rank for " .. tier.Name, profile.EffectiveRank == index)
	check("audio notes present for " .. tier.Name, #profile.Notes >= 1)
	for nIdx, note in profile.Notes do
		check(
			string.format("%s note %d valid", tier.Name, nIdx),
			note.Volume > 0 and note.Volume <= 1 and note.PlaybackSpeed > 0 and note.Delay >= 0
		)
	end
end

-- 2. Sky beam & jackpot gating
check("plain Common has no sky beam", baseProfiles[1].HasSkyBeam == false and baseProfiles[1].BeamHeight == 0)
for rank = 2, 6 do
	check(
		"rank " .. tostring(rank) .. " has sky beam",
		baseProfiles[rank].HasSkyBeam and baseProfiles[rank].BeamHeight > 0
	)
end

for rank = 1, 3 do
	check(
		"rank " .. tostring(rank) .. " is not jackpot",
		baseProfiles[rank].IsJackpot == false and baseProfiles[rank].BroadcastBanner == false
	)
end
for rank = 4, 6 do
	check(
		"rank " .. tostring(rank) .. " is jackpot & broadcast",
		baseProfiles[rank].IsJackpot and baseProfiles[rank].BroadcastBanner
	)
end

-- 3. Monotonic scaling across tiers 1..6
for rank = 2, 6 do
	local prev = baseProfiles[rank - 1]
	local curr = baseProfiles[rank]
	check("BeamHeight grows rank " .. tostring(rank), curr.BeamHeight > prev.BeamHeight)
	check("BeamRadius grows rank " .. tostring(rank), curr.BeamRadius > prev.BeamRadius)
	check("BeamDuration grows rank " .. tostring(rank), curr.BeamDuration > prev.BeamDuration)
	check("ShockwaveRadius grows rank " .. tostring(rank), curr.ShockwaveRadius > prev.ShockwaveRadius)
	check("ParticleCount grows rank " .. tostring(rank), curr.ParticleCount > prev.ParticleCount)
	check("RevealDuration grows rank " .. tostring(rank), curr.RevealDuration > prev.RevealDuration)
	check("CameraShake grows rank " .. tostring(rank), curr.CameraShake > prev.CameraShake)
	check("FovPulse grows rank " .. tostring(rank), curr.FovPulse > prev.FovPulse)
	check("BloomBoost grows rank " .. tostring(rank), curr.BloomBoost > prev.BloomBoost)
	check("BannerDuration grows rank " .. tostring(rank), curr.BannerDuration > prev.BannerDuration)
	check("Note count non-decreasing rank " .. tostring(rank), #curr.Notes >= #prev.Notes)
end

-- 4. Mutation and Size layer boosts
local commonVoid = AlienConfig.BuildRolledAlien("Common Space Blob", "Void", "Normal")
local commonVoidProfile = RngJuiceConfig.GetProfile(commonVoid)
check(
	"Void mutation boosts Common to effective rank 2 with sky beam",
	commonVoidProfile.TierRank == 1
		and commonVoidProfile.EffectiveRank == 2
		and commonVoidProfile.HasSkyBeam == true
		and commonVoidProfile.HasMutationAccent == true
)

local rareCosmic = AlienConfig.BuildRolledAlien("Rare Three-Eyed Scout", "Cosmic", "Normal")
local rareCosmicProfile = RngJuiceConfig.GetProfile(rareCosmic)
check(
	"Cosmic mutation boosts Rare to jackpot rank 4",
	rareCosmicProfile.EffectiveRank == 4 and rareCosmicProfile.IsJackpot == true
)

local colossalSingularity = AlienConfig.BuildRolledAlien("Singularity Cosmic Devourer", "Cosmic", "Colossal")
local colossalSingularityProfile = RngJuiceConfig.GetProfile(colossalSingularity)
check("effective rank clamps at MaxRank (6)", colossalSingularityProfile.EffectiveRank == RngJuiceConfig.MaxRank)

-- Size VFX scaling preserves Tiny < Normal < Huge < Colossal for shockwaves & particles
local tinyEpic = RngJuiceConfig.GetProfile(AlienConfig.BuildRolledAlien("Epic UFO Pilot", "Normal", "Tiny"))
local normalEpic = RngJuiceConfig.GetProfile(AlienConfig.BuildRolledAlien("Epic UFO Pilot", "Normal", "Normal"))
local hugeEpic = RngJuiceConfig.GetProfile(AlienConfig.BuildRolledAlien("Epic UFO Pilot", "Normal", "Huge"))
local colossalEpic = RngJuiceConfig.GetProfile(AlienConfig.BuildRolledAlien("Epic UFO Pilot", "Normal", "Colossal"))
check(
	"shockwave radius scales with size",
	tinyEpic.ShockwaveRadius < normalEpic.ShockwaveRadius
		and normalEpic.ShockwaveRadius < hugeEpic.ShockwaveRadius
		and hugeEpic.ShockwaveRadius < colossalEpic.ShockwaveRadius
)
check(
	"particle count scales with size",
	tinyEpic.ParticleCount < normalEpic.ParticleCount
		and normalEpic.ParticleCount < hugeEpic.ParticleCount
		and hugeEpic.ParticleCount < colossalEpic.ParticleCount
)

-- 5. Camera shake attenuation
check("miner always gets full shake", RngJuiceConfig.ComputeCameraShakeAttenuation(50, true, 1) == 1)
check("non-miner gets zero shake below jackpot", RngJuiceConfig.ComputeCameraShakeAttenuation(5, false, 3) == 0)
local nearbyJackpot = RngJuiceConfig.ComputeCameraShakeAttenuation(20, false, 4)
check(
	"nearby non-miner gets attenuated jackpot rumble",
	nearbyJackpot > 0 and nearbyJackpot <= 0.45,
	tostring(nearbyJackpot)
)
check("far non-miner gets zero rumble", RngJuiceConfig.ComputeCameraShakeAttenuation(100, false, 6) == 0)

-- 6. Compact toast formatting (no text walls / no newlines)
local xeno = AlienConfig.BuildRolledAlien("Mythic Void Xenomorph", "Void", "Colossal")
local xenoProfile = RngJuiceConfig.GetProfile(xeno)
local localToast = RngJuiceConfig.FormatCompactToast(xeno, xenoProfile, "Callum", true)
check("local toast tag includes tier and mutation", localToast.Tag == "MYTHIC • VOID", localToast.Tag)
check(
	"local toast headline is concise alien name",
	localToast.Headline == "Colossal Void Xenomorph",
	localToast.Headline
)
check("local toast rate formatted cleanly", localToast.Rate == "+$150/s", localToast.Rate)
check("local toast has no newlines", string.find(localToast.Headline, "\n", 1, true) == nil)

local broadcastToast = RngJuiceConfig.FormatCompactToast(xeno, xenoProfile, "Callum", false)
check(
	"broadcast toast names miner concisely",
	broadcastToast.Headline == "Callum pulled Colossal Void Xenomorph",
	broadcastToast.Headline
)

if failures > 0 then
	error(string.format("%d test(s) failed", failures))
end
print("All RngJuiceConfig tests passed")
