--!strict

local Players = game:GetService("Players")

local PickaxeSwing = require(script.Parent:WaitForChild("PickaxeSwing"))

local player = Players.LocalPlayer

local function hookContainer(container: Instance?)
	if container == nil then
		return
	end
	for _, child in container:GetChildren() do
		if child:IsA("Tool") and child.Name == "LaserPickaxe" then
			PickaxeSwing.BindTool(child, function()
				return player.Character
			end)
		end
	end
	container.ChildAdded:Connect(function(child)
		if child:IsA("Tool") and child.Name == "LaserPickaxe" then
			PickaxeSwing.BindTool(child, function()
				return player.Character
			end)
		end
	end)
end

local function onCharacter(character: Model)
	hookContainer(character)
	hookContainer(player:WaitForChild("Backpack"))
end

player.CharacterAdded:Connect(onCharacter)
if player.Character then
	onCharacter(player.Character)
end

print("[MineMeteors] Client ready")
