--!strict
-- Procedural LaserPickaxe swing for R6 and R15. No uploaded animation IDs.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local PickaxeSwing = {}

local swinging = false
local RENDER_STEP = "MineMeteorsPickaxeSwing"

local function getShoulder(character: Model): Motor6D?
	local upperArm = character:FindFirstChild("RightUpperArm")
	if upperArm then
		local motor = upperArm:FindFirstChild("RightShoulder")
		if motor and motor:IsA("Motor6D") then
			return motor
		end
	end

	local torso = character:FindFirstChild("Torso")
	if torso then
		local motor = torso:FindFirstChild("Right Shoulder")
		if motor and motor:IsA("Motor6D") then
			return motor
		end
	end

	return nil
end

function PickaxeSwing.Play(character: Model, tool: Tool)
	if swinging then
		return
	end
	swinging = true

	local shoulder = getShoulder(character)
	local originalGrip = tool.Grip
	local startedAt = os.clock()
	local duration = 0.28

	RunService:BindToRenderStep(RENDER_STEP, Enum.RenderPriority.Character.Value + 1, function()
		local alpha = math.clamp((os.clock() - startedAt) / duration, 0, 1)
		local wave = math.sin(alpha * math.pi)
		if shoulder then
			shoulder.Transform = CFrame.Angles(math.rad(-75) * wave, math.rad(18) * wave, math.rad(-28) * wave)
		end
		if alpha >= 1 then
			RunService:UnbindFromRenderStep(RENDER_STEP)
			if shoulder then
				shoulder.Transform = CFrame.new()
			end
		end
	end)

	local swingGrip = originalGrip * CFrame.Angles(math.rad(-55), math.rad(12), math.rad(-20))
	local outTween = TweenService:Create(tool, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Grip = swingGrip,
	})
	outTween:Play()
	outTween.Completed:Connect(function()
		local backTween =
			TweenService:Create(tool, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Grip = originalGrip,
			})
		backTween:Play()
		backTween.Completed:Connect(function()
			swinging = false
		end)
	end)
end

function PickaxeSwing.BindTool(tool: Tool, getCharacter: () -> Model?)
	if tool:GetAttribute("SwingBound") == true then
		return
	end
	tool:SetAttribute("SwingBound", true)
	tool.Activated:Connect(function()
		local character = getCharacter()
		if character then
			PickaxeSwing.Play(character, tool)
		end
	end)
end

return PickaxeSwing
