--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Remotes = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Remotes"))
local PlayerStateService = require(script.Parent:WaitForChild("Services"):WaitForChild("PlayerStateService"))
local TrainingService = require(script.Parent:WaitForChild("Services"):WaitForChild("TrainingService"))
local CraterService = require(script.Parent:WaitForChild("Services"):WaitForChild("CraterService"))

Workspace:WaitForChild("Crater")
Workspace:WaitForChild("BasePlots")

Remotes.EnsureServer()
PlayerStateService.Init()
TrainingService.Init()
CraterService.Init()

print("[MineMeteors] Milestone 2 services started")
