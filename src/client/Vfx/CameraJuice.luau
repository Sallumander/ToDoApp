--!strict
--[[
	Subtle, non-nauseating camera shake, FOV punch, and local bloom flash for RNG reveals and mining impacts.
	Always resets cleanly back to baseline so repeated pulls never drift camera FOV or Lighting bloom.
]]

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local CameraJuice = {}

local SHAKE_STEP_NAME = "MineMeteorsCameraShake"
local shakeAmplitude = 0
local shakeBound = false
local baseFov: number? = nil
local fovTween: Tween? = nil
local baseBloomIntensity: number? = nil
local bloomTween: Tween? = nil

local function stopShake()
	if shakeBound then
		RunService:UnbindFromRenderStep(SHAKE_STEP_NAME)
		shakeBound = false
	end
	shakeAmplitude = 0
end

local function ensureShakeLoop()
	if shakeBound then
		return
	end
	shakeBound = true
	RunService:BindToRenderStep(SHAKE_STEP_NAME, Enum.RenderPriority.Camera.Value + 1, function(dt)
		local camera = Workspace.CurrentCamera
		if camera == nil or shakeAmplitude <= 0.002 then
			stopShake()
			return
		end

		local mag = shakeAmplitude
		local offsetX = (math.random() * 2 - 1) * mag
		local offsetY = (math.random() * 2 - 1) * mag
		local roll = (math.random() * 2 - 1) * mag * 1.4
		camera.CFrame = camera.CFrame * CFrame.new(offsetX, offsetY, 0) * CFrame.Angles(0, 0, math.rad(roll))

		shakeAmplitude = shakeAmplitude * math.exp(-dt * 8.5)
	end)
end

function CameraJuice.AddShake(amount: number)
	if amount <= 0 then
		return
	end
	shakeAmplitude = math.clamp(math.max(shakeAmplitude, amount), 0, 1.15)
	ensureShakeLoop()
end

function CameraJuice.PulseFov(boostDegrees: number)
	if boostDegrees <= 0 then
		return
	end
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	if baseFov == nil then
		baseFov = camera.FieldOfView
	end
	local targetBase = baseFov :: number

	if fovTween then
		fovTween:Cancel()
		fovTween = nil
	end

	local kick = TweenService:Create(camera, TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		FieldOfView = math.clamp(targetBase + boostDegrees, 55, 86),
	})
	fovTween = kick
	kick:Play()
	kick.Completed:Connect(function(state)
		if state ~= Enum.PlaybackState.Completed then
			return
		end
		local settle =
			TweenService:Create(camera, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				FieldOfView = targetBase,
			})
		fovTween = settle
		settle:Play()
		settle.Completed:Connect(function(settleState)
			if settleState == Enum.PlaybackState.Completed then
				baseFov = nil
				fovTween = nil
			end
		end)
	end)
end

function CameraJuice.PulseBloom(boostIntensity: number)
	if boostIntensity <= 0 then
		return
	end
	local bloomInstance = Lighting:FindFirstChild("MineBloom")
	if bloomInstance == nil or not bloomInstance:IsA("BloomEffect") then
		return
	end
	local bloom = bloomInstance
	if baseBloomIntensity == nil then
		baseBloomIntensity = bloom.Intensity
	end
	local targetBase = baseBloomIntensity :: number

	if bloomTween then
		bloomTween:Cancel()
		bloomTween = nil
	end

	local flash = TweenService:Create(bloom, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Intensity = targetBase + boostIntensity,
	})
	bloomTween = flash
	flash:Play()
	flash.Completed:Connect(function(state)
		if state ~= Enum.PlaybackState.Completed then
			return
		end
		local settle =
			TweenService:Create(bloom, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Intensity = targetBase,
			})
		bloomTween = settle
		settle:Play()
		settle.Completed:Connect(function(settleState)
			if settleState == Enum.PlaybackState.Completed then
				baseBloomIntensity = nil
				bloomTween = nil
			end
		end)
	end)
end

function CameraJuice.TriggerHitImpulse(cracked: boolean)
	CameraJuice.AddShake(if cracked then 0.16 else 0.05)
end

function CameraJuice.TriggerRollImpulse(shakeAmount: number, fovBoost: number, bloomBoost: number)
	CameraJuice.AddShake(shakeAmount)
	CameraJuice.PulseFov(fovBoost)
	CameraJuice.PulseBloom(bloomBoost)
end

return CameraJuice
