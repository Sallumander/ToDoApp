--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local AlienConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"):WaitForChild("AlienConfig"))
local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local PlayerStateService = require(script.Parent:WaitForChild("PlayerStateService"))

local TrainingService = {}

local started = false
local standingTime: { [Player]: number } = {}
local remotes: Remotes.RemoteSet? = nil

local function getRoot(player: Player): BasePart?
	local character = player.Character
	if character == nil then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

local function getOwnTrainingPad(player: Player): BasePart?
	local plot = PlayerStateService.GetPlotFolder(player)
	if plot == nil then
		return nil
	end
	local pad = plot:FindFirstChild("TrainingPad")
	local root = getRoot(player)
	if pad == nil or not pad:IsA("BasePart") or root == nil then
		return nil
	end
	local localPos = pad.CFrame:PointToObjectSpace(root.Position)
	local half = pad.Size * 0.5
	local withinXZ = math.abs(localPos.X) <= half.X + 1 and math.abs(localPos.Z) <= half.Z + 1
	local withinY = localPos.Y >= -2 and localPos.Y <= 8
	if withinXZ and withinY then
		return pad
	end
	return nil
end

function TrainingService.Init()
	if started then
		return
	end
	started = true
	remotes = Remotes.EnsureServer()

	Players.PlayerRemoving:Connect(function(player)
		standingTime[player] = nil
	end)

	RunService.Heartbeat:Connect(function(dt)
		for _, player in Players:GetPlayers() do
			local pad = getOwnTrainingPad(player)
			if pad then
				local accumulated = (standingTime[player] or 0) + dt
				while accumulated >= AlienConfig.TrainIntervalSeconds do
					accumulated -= AlienConfig.TrainIntervalSeconds
					PlayerStateService.AddMiningPower(player, 1)
					local activeRemotes = remotes
					if activeRemotes then
						local payload: Remotes.PowerTrainedPayload = {
							Position = pad.Position,
							NewPower = PlayerStateService.GetMiningPower(player),
							Delta = 1,
						}
						activeRemotes.PowerTrained:FireClient(player, payload)
					end
				end
				standingTime[player] = accumulated
			else
				standingTime[player] = 0
			end
		end
	end)
end

return TrainingService
