--!strict
--[[
	Mine Meteors for Aliens — shared catalog and roll helpers.
	Colors are RGB tables (0-255) so this module can be required in Roblox and in Lune tests.
]]

export type RGB = {
	R: number,
	G: number,
	B: number,
}

export type AlienTier = {
	Name: string,
	ShortName: string,
	Weight: number,
	Rarity: number,
	Color: RGB,
	BaseCashPerSec: number,
	Scale: number,
}

export type Mutation = {
	Name: string,
	Weight: number,
	Rarity: number,
	Multiplier: number,
	Color: RGB,
}

export type SizeDef = {
	Name: string,
	Weight: number,
	Rarity: number,
	Scale: number,
	ValueMultiplier: number,
}

export type MeteorDef = {
	Name: string,
	Weight: number,
	MaxHP: number,
	MinPower: number,
	Color: RGB,
	Size: number,
	LuckBonus: number,
}

export type RolledAlien = {
	TierName: string,
	MutationName: string,
	SizeName: string,
	DisplayName: string,
	CashPerSec: number,
	Scale: number,
	Color: RGB,
}

export type Rng = () -> number

local AlienConfig = {}

AlienConfig.StarterStarDust = 0
AlienConfig.StarterMiningPower = 1
AlienConfig.MaxMeteorsInCrater = 10
AlienConfig.MineRangeStuds = 18
AlienConfig.TrainIntervalSeconds = 1
AlienConfig.IncomeIntervalSeconds = 1
AlienConfig.MeteorRespawnDelaySeconds = 1.5
AlienConfig.OfflineCapSeconds = 8 * 60 * 60
AlienConfig.PodCount = 4
AlienConfig.PlotCount = 8
AlienConfig.PodGlassSize = 3.4
AlienConfig.VisualDiameterMin = 1.05
AlienConfig.VisualDiameterMax = 2.7
AlienConfig.MinAlienScale = 0.7
AlienConfig.MaxAlienScale = 2.1 * 3.5

AlienConfig.Tiers = {
	{
		Name = "Common Space Blob",
		ShortName = "Space Blob",
		Weight = 52,
		Rarity = 0,
		Color = { R = 92, G = 214, B = 92 },
		BaseCashPerSec = 1,
		Scale = 1,
	},
	{
		Name = "Rare Three-Eyed Scout",
		ShortName = "Three-Eyed Scout",
		Weight = 24,
		Rarity = 0.35,
		Color = { R = 64, G = 196, B = 255 },
		BaseCashPerSec = 4,
		Scale = 1.1,
	},
	{
		Name = "Epic UFO Pilot",
		ShortName = "UFO Pilot",
		Weight = 12,
		Rarity = 0.7,
		Color = { R = 176, G = 92, B = 255 },
		BaseCashPerSec = 12,
		Scale = 1.25,
	},
	{
		Name = "Mythic Void Xenomorph",
		ShortName = "Void Xenomorph",
		Weight = 7,
		Rarity = 1.1,
		Color = { R = 88, G = 24, B = 140 },
		BaseCashPerSec = 2.0833333333,
		Scale = 1.45,
	},
	{
		Name = "Celestial Galaxy Overlord",
		ShortName = "Galaxy Overlord",
		Weight = 3.5,
		Rarity = 1.7,
		Color = { R = 255, G = 196, B = 64 },
		BaseCashPerSec = 90,
		Scale = 1.7,
	},
	{
		Name = "Singularity Cosmic Devourer",
		ShortName = "Cosmic Devourer",
		Weight = 1.5,
		Rarity = 2.4,
		Color = { R = 230, G = 230, B = 255 },
		BaseCashPerSec = 250,
		Scale = 2.1,
	},
} :: { AlienTier }

AlienConfig.Mutations = {
	{
		Name = "Normal",
		Weight = 68,
		Rarity = 0,
		Multiplier = 1,
		Color = { R = 220, G = 220, B = 220 },
	},
	{
		Name = "Radioactive",
		Weight = 18,
		Rarity = 0.4,
		Multiplier = 2.5,
		Color = { R = 80, G = 255, B = 70 },
	},
	{
		Name = "Cyborg",
		Weight = 9,
		Rarity = 0.9,
		Multiplier = 5,
		Color = { R = 170, G = 190, B = 210 },
	},
	{
		Name = "Void",
		Weight = 4,
		Rarity = 1.5,
		Multiplier = 12,
		Color = { R = 40, G = 0, B = 70 },
	},
	{
		Name = "Cosmic",
		Weight = 1,
		Rarity = 2.3,
		Multiplier = 25,
		Color = { R = 255, G = 90, B = 220 },
	},
} :: { Mutation }

AlienConfig.Sizes = {
	{
		Name = "Tiny",
		Weight = 22,
		Rarity = 0.15,
		Scale = 0.7,
		ValueMultiplier = 0.8,
	},
	{
		Name = "Normal",
		Weight = 54,
		Rarity = 0,
		Scale = 1,
		ValueMultiplier = 1,
	},
	{
		Name = "Huge",
		Weight = 18,
		Rarity = 0.8,
		Scale = 2,
		ValueMultiplier = 3,
	},
	{
		Name = "Colossal",
		Weight = 6,
		Rarity = 1.6,
		Scale = 3.5,
		ValueMultiplier = 6,
	},
} :: { SizeDef }

AlienConfig.Meteors = {
	{
		Name = "Pebble Meteor",
		Weight = 58,
		MaxHP = 5,
		MinPower = 1,
		Color = { R = 110, G = 110, B = 118 },
		Size = 4,
		LuckBonus = 0,
	},
	{
		Name = "Iron Meteor",
		Weight = 26,
		MaxHP = 22,
		MinPower = 4,
		Color = { R = 168, G = 176, B = 188 },
		Size = 6,
		LuckBonus = 0.6,
	},
	{
		Name = "Plasma Meteor",
		Weight = 12,
		MaxHP = 70,
		MinPower = 12,
		Color = { R = 255, G = 92, B = 196 },
		Size = 8.5,
		LuckBonus = 1.8,
	},
	{
		Name = "Singularity Meteor",
		Weight = 4,
		MaxHP = 180,
		MinPower = 30,
		Color = { R = 48, G = 18, B = 72 },
		Size = 12,
		LuckBonus = 4,
	},
} :: { MeteorDef }

local function indexByName<T>(list: { T }, getName: (T) -> string): { [string]: T }
	local map: { [string]: T } = {}
	for _, item in list do
		map[getName(item)] = item
	end
	return map
end

local tiersByName = indexByName(AlienConfig.Tiers, function(item: AlienTier)
	return item.Name
end)
local mutationsByName = indexByName(AlienConfig.Mutations, function(item: Mutation)
	return item.Name
end)
local sizesByName = indexByName(AlienConfig.Sizes, function(item: SizeDef)
	return item.Name
end)
local meteorsByName = indexByName(AlienConfig.Meteors, function(item: MeteorDef)
	return item.Name
end)

function AlienConfig.GetTier(name: string): AlienTier?
	return tiersByName[name]
end

function AlienConfig.GetMutation(name: string): Mutation?
	return mutationsByName[name]
end

function AlienConfig.GetSize(name: string): SizeDef?
	return sizesByName[name]
end

function AlienConfig.GetMeteor(name: string): MeteorDef?
	return meteorsByName[name]
end

function AlienConfig.ComputeCashPerSec(tier: AlienTier, mutation: Mutation, size: SizeDef): number
	return tier.BaseCashPerSec * mutation.Multiplier * size.ValueMultiplier
end

function AlienConfig.ComputeScale(tier: AlienTier, size: SizeDef): number
	return tier.Scale * size.Scale
end

function AlienConfig.VisualDiameter(alienScale: number): number
	local span = AlienConfig.MaxAlienScale - AlienConfig.MinAlienScale
	local t = 0
	if span > 0 then
		t = math.clamp((alienScale - AlienConfig.MinAlienScale) / span, 0, 1)
	end
	return AlienConfig.VisualDiameterMin + t * (AlienConfig.VisualDiameterMax - AlienConfig.VisualDiameterMin)
end

function AlienConfig.BlendColor(base: RGB, tint: RGB, mutationName: string): RGB
	if mutationName == "Normal" then
		return base
	end
	return {
		R = math.floor((base.R * 0.45) + (tint.R * 0.55) + 0.5),
		G = math.floor((base.G * 0.45) + (tint.G * 0.55) + 0.5),
		B = math.floor((base.B * 0.45) + (tint.B * 0.55) + 0.5),
	}
end

function AlienConfig.BuildDisplayName(tier: AlienTier, mutation: Mutation, size: SizeDef): string
	local parts: { string } = {}
	if size.Name ~= "Normal" then
		table.insert(parts, size.Name)
	end
	if mutation.Name ~= "Normal" and string.find(tier.ShortName, mutation.Name, 1, true) == nil then
		table.insert(parts, mutation.Name)
	end
	table.insert(parts, tier.ShortName)
	return table.concat(parts, " ")
end

function AlienConfig.FormatRate(cashPerSec: number): string
	local rounded = math.floor(cashPerSec + 0.5)
	if math.abs(cashPerSec - rounded) < 0.05 then
		return tostring(rounded)
	end
	return string.format("%.1f", cashPerSec)
end

function AlienConfig.FormatBillboard(rolled: RolledAlien): string
	return string.format("%s - $%s/s", rolled.DisplayName, AlienConfig.FormatRate(rolled.CashPerSec))
end

function AlienConfig.BuildRolledAlien(tierName: string, mutationName: string, sizeName: string): RolledAlien
	local tier = assert(tiersByName[tierName], "unknown tier " .. tierName)
	local mutation = assert(mutationsByName[mutationName], "unknown mutation " .. mutationName)
	local size = assert(sizesByName[sizeName], "unknown size " .. sizeName)
	return {
		TierName = tier.Name,
		MutationName = mutation.Name,
		SizeName = size.Name,
		DisplayName = AlienConfig.BuildDisplayName(tier, mutation, size),
		CashPerSec = AlienConfig.ComputeCashPerSec(tier, mutation, size),
		Scale = AlienConfig.ComputeScale(tier, size),
		Color = AlienConfig.BlendColor(tier.Color, mutation.Color, mutation.Name),
	}
end

local function luckAdjustedWeight(weight: number, rarity: number, luck: number): number
	return weight * (1 + math.max(luck, 0) * rarity)
end

function AlienConfig.PickWeighted<T>(items: { T }, getWeight: (T) -> number, rng: Rng): T
	local total = 0
	for _, item in items do
		total += math.max(getWeight(item), 0)
	end
	assert(total > 0, "weighted pick requires a positive total weight")
	local cursor = rng() * total
	local acc = 0
	for _, item in items do
		acc += math.max(getWeight(item), 0)
		if cursor <= acc then
			return item
		end
	end
	return items[#items]
end

function AlienConfig.RollAlien(luckBonus: number, rng: Rng): RolledAlien
	local tier = AlienConfig.PickWeighted(AlienConfig.Tiers, function(item: AlienTier)
		return luckAdjustedWeight(item.Weight, item.Rarity, luckBonus)
	end, rng)
	local mutation = AlienConfig.PickWeighted(AlienConfig.Mutations, function(item: Mutation)
		return luckAdjustedWeight(item.Weight, item.Rarity, luckBonus)
	end, rng)
	local size = AlienConfig.PickWeighted(AlienConfig.Sizes, function(item: SizeDef)
		return luckAdjustedWeight(item.Weight, item.Rarity, luckBonus)
	end, rng)
	return AlienConfig.BuildRolledAlien(tier.Name, mutation.Name, size.Name)
end

function AlienConfig.PickMeteor(rng: Rng): MeteorDef
	return AlienConfig.PickWeighted(AlienConfig.Meteors, function(item: MeteorDef)
		return item.Weight
	end, rng)
end

return AlienConfig
