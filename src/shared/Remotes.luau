--!strict
--[[
	Shared RemoteEvent definitions and payload contracts for Mine Meteors for Aliens.
	Server creates the folder and events; clients wait for them cleanly.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AlienConfig = require(script.Parent:WaitForChild("Config"):WaitForChild("AlienConfig"))

export type MeteorHitPayload = {
	Kind: "hit" | "insufficient",
	Position: Vector3,
	Color: AlienConfig.RGB?,
	Damage: number?,
	HP: number?,
	MaxHP: number?,
	Cracked: boolean?,
	MinerUserId: number?,
	RequiredPower: number?,
	CurrentPower: number?,
}

export type AlienRolledPayload = {
	MinerUserId: number,
	MinerName: string,
	MeteorName: string,
	Position: Vector3,
	PodPosition: Vector3?,
	PodSlot: number?,
	Alien: AlienConfig.RolledAlien,
	TierRank: number,
	EffectiveRank: number,
	IsJackpot: boolean,
}

export type PowerTrainedPayload = {
	Position: Vector3,
	NewPower: number,
	Delta: number,
}

export type RemoteSet = {
	MeteorHit: RemoteEvent,
	AlienRolled: RemoteEvent,
	PowerTrained: RemoteEvent,
}

local Remotes = {}

Remotes.FolderName = "Remotes"
Remotes.Names = {
	MeteorHit = "MeteorHit",
	AlienRolled = "AlienRolled",
	PowerTrained = "PowerTrained",
}

local function ensureEvent(folder: Folder, name: string): RemoteEvent
	local existing = folder:FindFirstChild(name)
	if existing and existing:IsA("RemoteEvent") then
		return existing
	end
	local event = Instance.new("RemoteEvent")
	event.Name = name
	event.Parent = folder
	return event
end

function Remotes.EnsureServer(): RemoteSet
	local folderInstance = ReplicatedStorage:FindFirstChild(Remotes.FolderName)
	local folder: Folder
	if folderInstance and folderInstance:IsA("Folder") then
		folder = folderInstance
	else
		local created = Instance.new("Folder")
		created.Name = Remotes.FolderName
		created.Parent = ReplicatedStorage
		folder = created
	end

	return {
		MeteorHit = ensureEvent(folder, Remotes.Names.MeteorHit),
		AlienRolled = ensureEvent(folder, Remotes.Names.AlienRolled),
		PowerTrained = ensureEvent(folder, Remotes.Names.PowerTrained),
	}
end

function Remotes.WaitForClient(): RemoteSet
	local folder = ReplicatedStorage:WaitForChild(Remotes.FolderName)
	return {
		MeteorHit = folder:WaitForChild(Remotes.Names.MeteorHit) :: RemoteEvent,
		AlienRolled = folder:WaitForChild(Remotes.Names.AlienRolled) :: RemoteEvent,
		PowerTrained = folder:WaitForChild(Remotes.Names.PowerTrained) :: RemoteEvent,
	}
end

return Remotes
