--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local AlienConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("AlienConfig"))

export type AlienRecord = AlienConfig.RolledAlien

export type PlayerState = {
	StarDustExact: number,
	MiningPower: number,
	PlotIndex: number?,
	Inventory: { AlienRecord },
	Pods: { AlienRecord? },
	LastIncomeRate: number,
}

local PlayerStateService = {}

local states: { [Player]: PlayerState } = {}
local parked: {
	[number]: {
		StarDustExact: number,
		MiningPower: number,
		Inventory: { AlienRecord },
		Pods: { AlienRecord? },
		LastIncomeRate: number,
		LeftAt: number,
	},
} =
	{}

local started = false

local function emptyPods(): { AlienRecord? }
	return {}
end

local function getLeaderstats(player: Player): Folder
	local existing = player:FindFirstChild("leaderstats")
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	folder.Parent = player
	return folder
end

local function ensureInt(parent: Instance, name: string, value: number): IntValue
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("IntValue") then
		return existing
	end
	local stat = Instance.new("IntValue")
	stat.Name = name
	stat.Value = value
	stat.Parent = parent
	return stat
end

local function syncLeaderstats(player: Player, state: PlayerState)
	local leaderstats = getLeaderstats(player)
	local starDust = ensureInt(leaderstats, "StarDust", 0)
	local miningPower = ensureInt(leaderstats, "MiningPower", AlienConfig.StarterMiningPower)
	starDust.Value = math.floor(state.StarDustExact)
	miningPower.Value = state.MiningPower
end

local function getPlotsFolder(): Folder
	return Workspace:WaitForChild("BasePlots") :: Folder
end

local function getPlot(index: number): Folder?
	local folder = Workspace:FindFirstChild("BasePlots")
	if folder == nil then
		return nil
	end
	local plot = folder:FindFirstChild("BasePlot_" .. tostring(index))
	if plot and plot:IsA("Folder") then
		return plot
	end
	return nil
end

function PlayerStateService.GetPlotFolder(player: Player): Folder?
	local state = states[player]
	if state == nil or state.PlotIndex == nil then
		return nil
	end
	return getPlot(state.PlotIndex)
end

function PlayerStateService.GetState(player: Player): PlayerState?
	return states[player]
end

function PlayerStateService.GetMiningPower(player: Player): number
	local state = states[player]
	if state then
		return state.MiningPower
	end
	return AlienConfig.StarterMiningPower
end

function PlayerStateService.AddMiningPower(player: Player, amount: number)
	local state = states[player]
	if state == nil then
		return
	end
	state.MiningPower += amount
	syncLeaderstats(player, state)
end

function PlayerStateService.GetEquippedRate(player: Player): number
	local state = states[player]
	if state == nil then
		return 0
	end
	local total = 0
	for i = 1, AlienConfig.PodCount do
		local alien = state.Pods[i]
		if alien then
			total += alien.CashPerSec
		end
	end
	return total
end

local function assignPlot(player: Player): number?
	local plots = getPlotsFolder()
	for i = 1, AlienConfig.PlotCount do
		local plot = plots:FindFirstChild("BasePlot_" .. tostring(i))
		if plot and plot:IsA("Folder") then
			local owner = plot:GetAttribute("OwnerUserId")
			if owner == nil or owner == 0 then
				plot:SetAttribute("OwnerUserId", player.UserId)
				plot:SetAttribute("OwnerName", player.Name)
				return i
			end
		end
	end
	return nil
end

local function releasePlot(player: Player)
	local state = states[player]
	if state == nil or state.PlotIndex == nil then
		return
	end
	local plot = getPlot(state.PlotIndex)
	if plot then
		plot:SetAttribute("OwnerUserId", 0)
		plot:SetAttribute("OwnerName", "")
	end
end

local function teleportToPlot(player: Player)
	local plot = PlayerStateService.GetPlotFolder(player)
	if plot == nil then
		return
	end
	local spawn = plot:FindFirstChild("Spawn")
	local character = player.Character
	if spawn and spawn:IsA("BasePart") and character then
		character:PivotTo(spawn.CFrame + Vector3.new(0, 4, 0))
	end
end

local function onCharacterAdded(player: Player, _character: Model)
	task.defer(function()
		teleportToPlot(player)
	end)
end

local function createState(player: Player): PlayerState
	local saved = parked[player.UserId]
	local state: PlayerState
	if saved then
		local elapsed = math.clamp(os.time() - saved.LeftAt, 0, AlienConfig.OfflineCapSeconds)
		local offlinePay = saved.LastIncomeRate * elapsed
		state = {
			StarDustExact = saved.StarDustExact + offlinePay,
			MiningPower = saved.MiningPower,
			PlotIndex = nil :: number?,
			Inventory = saved.Inventory,
			Pods = saved.Pods,
			LastIncomeRate = saved.LastIncomeRate,
		}
		parked[player.UserId] = nil
		if offlinePay > 0 then
			print(string.format("[PlayerState] %s collected %.1f offline StarDust", player.Name, offlinePay))
		end
	else
		state = {
			StarDustExact = AlienConfig.StarterStarDust,
			MiningPower = AlienConfig.StarterMiningPower,
			PlotIndex = nil :: number?,
			Inventory = {},
			Pods = emptyPods(),
			LastIncomeRate = 0,
		}
	end
	state.PlotIndex = assignPlot(player)
	states[player] = state
	syncLeaderstats(player, state)
	if state.PlotIndex == nil then
		warn("[PlayerState] No open BasePlot for " .. player.Name)
	end
	return state
end

function PlayerStateService.AddAlien(player: Player, alien: AlienRecord): number?
	local state = states[player]
	if state == nil then
		return nil
	end
	table.insert(state.Inventory, alien)
	for i = 1, AlienConfig.PodCount do
		if state.Pods[i] == nil then
			state.Pods[i] = alien
			state.LastIncomeRate = PlayerStateService.GetEquippedRate(player)
			return i
		end
	end
	return nil
end

function PlayerStateService.GetPodAlien(player: Player, slot: number): AlienRecord?
	local state = states[player]
	if state == nil then
		return nil
	end
	return state.Pods[slot]
end

local function onPlayerAdded(player: Player)
	createState(player)
	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		onCharacterAdded(player, player.Character)
	end
end

local function onPlayerRemoving(player: Player)
	local state = states[player]
	if state then
		state.LastIncomeRate = PlayerStateService.GetEquippedRate(player)
		parked[player.UserId] = {
			StarDustExact = state.StarDustExact,
			MiningPower = state.MiningPower,
			Inventory = state.Inventory,
			Pods = state.Pods,
			LastIncomeRate = state.LastIncomeRate,
			LeftAt = os.time(),
		}
	end
	releasePlot(player)
	states[player] = nil
end

function PlayerStateService.Init()
	if started then
		return
	end
	started = true

	getPlotsFolder()

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end

	task.spawn(function()
		while true do
			task.wait(AlienConfig.IncomeIntervalSeconds)
			for player, state in states do
				local rate = PlayerStateService.GetEquippedRate(player)
				state.LastIncomeRate = rate
				if rate > 0 then
					state.StarDustExact += rate * AlienConfig.IncomeIntervalSeconds
					syncLeaderstats(player, state)
				end
			end
		end
	end)
end

return PlayerStateService
