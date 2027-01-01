--!strict
--[[
	Pick a mining target from nearby meteors.
	Prefer the nearest meteor the player can mine; only report insufficient
	power when every in-range meteor is above MiningPower.
]]

export type Candidate = {
	Id: string,
	Distance: number,
	MinPower: number,
}

export type PickResult = {
	Kind: "mine" | "insufficient" | "none",
	Id: string?,
	RequiredPower: number?,
}

local MineTargeting = {}

function MineTargeting.Pick(candidates: { Candidate }, range: number, miningPower: number): PickResult
	local bestMineable: Candidate? = nil
	local bestBlocked: Candidate? = nil

	for _, candidate in candidates do
		if candidate.Distance <= range then
			if miningPower >= candidate.MinPower then
				if bestMineable == nil or candidate.Distance < bestMineable.Distance then
					bestMineable = candidate
				end
			elseif bestBlocked == nil or candidate.Distance < bestBlocked.Distance then
				bestBlocked = candidate
			end
		end
	end

	if bestMineable then
		return {
			Kind = "mine",
			Id = bestMineable.Id,
			RequiredPower = bestMineable.MinPower,
		}
	end
	if bestBlocked then
		return {
			Kind = "insufficient",
			Id = bestBlocked.Id,
			RequiredPower = bestBlocked.MinPower,
		}
	end
	return {
		Kind = "none",
		Id = nil,
		RequiredPower = nil,
	}
end

return MineTargeting
