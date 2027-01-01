--!strict
-- Run: lune run tests/alien_config_spec.luau

local AlienConfig = require("../src/shared/Config/AlienConfig")

local failures = 0

local function check(name: string, cond: boolean, detail: string?)
	if cond then
		print("PASS  " .. name)
	else
		failures += 1
		print("FAIL  " .. name .. (if detail then " — " .. detail else ""))
	end
end

local function nearly(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

-- Catalog presence
check("has 6 alien tiers", #AlienConfig.Tiers == 6)
check("has 5 mutations", #AlienConfig.Mutations == 5)
check("has 4 sizes", #AlienConfig.Sizes == 4)
check("has 4 meteor types", #AlienConfig.Meteors == 4)

local expectedTiers = {
	"Common Space Blob",
	"Rare Three-Eyed Scout",
	"Epic UFO Pilot",
	"Mythic Void Xenomorph",
	"Celestial Galaxy Overlord",
	"Singularity Cosmic Devourer",
}
for i, name in expectedTiers do
	local tier = AlienConfig.Tiers[i]
	check("tier order " .. name, tier ~= nil and tier.Name == name)
	if tier then
		check(name .. " has Weight", typeof(tier.Weight) == "number" and tier.Weight > 0)
		check(name .. " has BaseCashPerSec", typeof(tier.BaseCashPerSec) == "number" and tier.BaseCashPerSec > 0)
		check(name .. " has Scale", typeof(tier.Scale) == "number" and tier.Scale > 0)
		check(name .. " has Color", typeof(tier.Color) == "table" and tier.Color.R ~= nil)
	end
end

local mutByName: { [string]: any } = {}
for _, m in AlienConfig.Mutations do
	mutByName[m.Name] = m
end
check("Normal 1x", mutByName.Normal ~= nil and nearly(mutByName.Normal.Multiplier, 1))
check("Radioactive 2.5x", mutByName.Radioactive ~= nil and nearly(mutByName.Radioactive.Multiplier, 2.5))
check("Cyborg 5x", mutByName.Cyborg ~= nil and nearly(mutByName.Cyborg.Multiplier, 5))
check("Void 12x", mutByName.Void ~= nil and nearly(mutByName.Void.Multiplier, 12))
check("Cosmic 25x", mutByName.Cosmic ~= nil and nearly(mutByName.Cosmic.Multiplier, 25))

local sizeByName: { [string]: any } = {}
for _, s in AlienConfig.Sizes do
	sizeByName[s.Name] = s
end
check(
	"Tiny 0.7 scale 0.8 value",
	sizeByName.Tiny ~= nil and nearly(sizeByName.Tiny.Scale, 0.7) and nearly(sizeByName.Tiny.ValueMultiplier, 0.8)
)
check(
	"Normal 1x size",
	sizeByName.Normal ~= nil and nearly(sizeByName.Normal.Scale, 1) and nearly(sizeByName.Normal.ValueMultiplier, 1)
)
check(
	"Huge 2x scale 3x value",
	sizeByName.Huge ~= nil and nearly(sizeByName.Huge.Scale, 2) and nearly(sizeByName.Huge.ValueMultiplier, 3)
)
check(
	"Colossal 3.5x scale 6x value",
	sizeByName.Colossal ~= nil
		and nearly(sizeByName.Colossal.Scale, 3.5)
		and nearly(sizeByName.Colossal.ValueMultiplier, 6)
)

local meteorByName: { [string]: any } = {}
for _, m in AlienConfig.Meteors do
	meteorByName[m.Name] = m
	check(m.Name .. " meteor fields", m.MaxHP > 0 and m.MinPower >= 1 and m.Size > 0 and m.LuckBonus >= 0)
end
check("Pebble Meteor exists", meteorByName["Pebble Meteor"] ~= nil)
check("Iron Meteor exists", meteorByName["Iron Meteor"] ~= nil)
check("Plasma Meteor exists", meteorByName["Plasma Meteor"] ~= nil)
check("Singularity Meteor exists", meteorByName["Singularity Meteor"] ~= nil)

check("starter MiningPower is 1", AlienConfig.StarterMiningPower == 1)
check("starter power can mine weakest meteor", meteorByName["Pebble Meteor"].MinPower <= AlienConfig.StarterMiningPower)
check("max meteors is 10", AlienConfig.MaxMeteorsInCrater == 10)
check("mine range is 18", AlienConfig.MineRangeStuds == 18)

-- Cash formula
local voidXeno = AlienConfig.GetTier("Mythic Void Xenomorph")
local voidMut = AlienConfig.GetMutation("Void")
local colossal = AlienConfig.GetSize("Colossal")
check("lookups work", voidXeno ~= nil and voidMut ~= nil and colossal ~= nil)
if voidXeno and voidMut and colossal then
	local rate = AlienConfig.ComputeCashPerSec(voidXeno, voidMut, colossal)
	local expected = voidXeno.BaseCashPerSec * 12 * 6
	check("cash = base * mutation * size", nearly(rate, expected), tostring(rate) .. " vs " .. tostring(expected))
end

-- Display name
local rolled = AlienConfig.BuildRolledAlien("Mythic Void Xenomorph", "Void", "Colossal")
check("display uses mutation and size", rolled.DisplayName == "Colossal Void Xenomorph", rolled.DisplayName)
check(
	"billboard matches spec example style",
	string.find(AlienConfig.FormatBillboard(rolled), "Colossal Void Xenomorph - $", 1, true) ~= nil,
	AlienConfig.FormatBillboard(rolled)
)

local plain = AlienConfig.BuildRolledAlien("Common Space Blob", "Normal", "Normal")
check("plain display is short tier name", plain.DisplayName == "Space Blob", plain.DisplayName)

-- Weighted roll with deterministic RNG
local rngState = 0
local function seqRng(): number
	rngState += 0.17
	if rngState >= 1 then
		rngState -= 1
	end
	return rngState
end

local roll = AlienConfig.RollAlien(0, seqRng)
check("roll returns tier", AlienConfig.GetTier(roll.TierName) ~= nil)
check("roll returns mutation", AlienConfig.GetMutation(roll.MutationName) ~= nil)
check("roll returns size", AlienConfig.GetSize(roll.SizeName) ~= nil)
check("roll cash positive", roll.CashPerSec > 0)

-- Luck should not crash and still return valid catalog entries
local lucky = AlienConfig.RollAlien(4, seqRng)
check("lucky roll valid", AlienConfig.GetTier(lucky.TierName) ~= nil)

local meteor = AlienConfig.PickMeteor(seqRng)
check("picked meteor in catalog", AlienConfig.GetMeteor(meteor.Name) ~= nil)

if failures > 0 then
	error(string.format("%d test(s) failed", failures))
end
print("All AlienConfig tests passed")
