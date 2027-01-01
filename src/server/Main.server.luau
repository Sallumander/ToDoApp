--!strict

local Workspace = game:GetService("Workspace")

local PlayerStateService = require(script.Parent:WaitForChild("Services"):WaitForChild("PlayerStateService"))
local TrainingService = require(script.Parent:WaitForChild("Services"):WaitForChild("TrainingService"))
local CraterService = require(script.Parent:WaitForChild("Services"):WaitForChild("CraterService"))

Workspace:WaitForChild("Crater")
Workspace:WaitForChild("BasePlots")

PlayerStateService.Init()
TrainingService.Init()
CraterService.Init()

print("[MineMeteors] Milestone 1 services started")
