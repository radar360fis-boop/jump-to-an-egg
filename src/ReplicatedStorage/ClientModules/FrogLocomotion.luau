--!strict
-- FrogLocomotion — 100% jump-based movement (frog-style locomotion)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Utils = require(ReplicatedStorage.Shared.Utils)

local Remotes = ReplicatedStorage.Remotes

local FrogLocomotion = {}

-- State
local player = Players.LocalPlayer
local character: Model?
local humanoid: Humanoid?
local hrp: BasePart?
local rootJoint: Motor6D?

local isMobile = UserInputService.TouchEnabled
local isSquatting = false
local squatStartTime = 0
local lastJumpTime = 0
local jumpCooldown = 0.3
local jumpPower = Constants.BASE_JUMP_POWER
local moveDirection = Vector3.new()
local camera: Camera?

-- Animation tracks
local squatAnimTrack: AnimationTrack?
local jumpAnimTrack: AnimationTrack?
local idleAnimTrack: AnimationTrack?

-- Settings
local SETTINGS = {
	minJumpPower = 30,
	maxJumpPower = 500,
	chargeRate = 200, -- power per second while squatting
	maxChargeTime = 2,
	airControl = 0.3,
	landingLag = 0.15,
	turnSpeed = 10,
}

-- Initialize
function FrogLocomotion.Initialize()
	print("[FrogLocomotion] Initializing...")

	character = player.Character or player.CharacterAdded:Wait()
	humanoid = character:WaitForChild("Humanoid") :: Humanoid
	hrp = character:WaitForChild("HumanoidRootPart") :: BasePart
	camera = workspace.CurrentCamera

	-- Setup humanoid
	humanoid.AutoRotate = false
	humanoid.JumpPower = jumpPower
	humanoid.WalkSpeed = 0 -- We handle movement via jumping
	humanoid.JumpHeight = 7.2

	-- Load animations
	FrogLocomotion.LoadAnimations()

	-- Input handling
	FrogLocomotion.SetupInput()

	-- Main loop
	RunService.RenderStepped:Connect(FrogLocomotion.OnRenderStep)

	-- Character respawn
	player.CharacterAdded:Connect(function(newChar)
		character = newChar
		humanoid = newChar:WaitForChild("Humanoid") :: Humanoid
		hrp = newChar:WaitForChild("HumanoidRootPart") :: BasePart
		humanoid.AutoRotate = false
		humanoid.JumpPower = jumpPower
		humanoid.WalkSpeed = 0
		FrogLocomotion.LoadAnimations()
	end)

	-- Listen for strength updates
	Remotes.DataUpdated.OnClientEvent:Connect(function(data)
		if data.strength then
			jumpPower = data.strength
			humanoid.JumpPower = jumpPower
		end
	end)

	print("[FrogLocomotion] Initialized")
end

-- Load animations
function FrogLocomotion.LoadAnimations()
	if not humanoid then return end

	local animator = humanoid:FindFirstChild("Animator") or Instance.new("Animator")
	animator.Parent = humanoid

	-- Squat animation (crouch down)
	local squatAnim = Instance.new("Animation")
	squatAnim.AnimationId = "rbxassetid://507768375" -- Crouch
	squatAnimTrack = animator:LoadAnimation(squatAnim)
	squatAnimTrack.Priority = Enum.AnimationPriority.Action

	-- Jump animation
	local jumpAnim = Instance.new("Animation")
	jumpAnim.AnimationId = "rbxassetid://507765000" -- Jump
	jumpAnimTrack = animator:LoadAnimation(jumpAnim)
	jumpAnimTrack.Priority = Enum.AnimationPriority.Action

	-- Idle
	local idleAnim = Instance.new("Animation")
	idleAnim.AnimationId = "rbxassetid://507766388" -- Idle
	idleAnimTrack = animator:LoadAnimation(idleAnim)
	idleAnimTrack.Priority = Enum.AnimationPriority.Idle
	idleAnimTrack:Play()
end

-- Setup input
function FrogLocomotion.SetupInput()
	-- Keyboard: Space/C to squat, release to jump
	UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed then return end

		if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
			FrogLocomotion.StartSquat()
		elseif input.KeyCode == Enum.KeyCode.C or input.KeyCode == Enum.KeyCode.LeftControl then
			FrogLocomotion.StartSquat()
		end
	end)

	UserInputService.InputEnded:Connect(function(input, gameProcessed)
		if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
			FrogLocomotion.ReleaseSquat()
		elseif input.KeyCode == Enum.KeyCode.C or input.KeyCode == Enum.KeyCode.LeftControl then
			FrogLocomotion.ReleaseSquat()
		end
	end)

	-- Mobile: Touch handling
	if isMobile then
		-- We'll use a UI button for jump
		FrogLocomotion.SetupMobileInput()
	end

	-- Movement input
	UserInputService.InputChanged:Connect(function(input, gameProcessed)
		if input.UserInputType == Enum.UserInputType.MouseMovement or
			input.UserInputType == Enum.UserInputType.Touch then
			-- Camera rotation handled separately
		end
	end)
end

-- Mobile input setup
function FrogLocomotion.SetupMobileInput()
	-- This creates a jump button in the UI
	-- Actual button created by UIController
	Remotes.SquatProgress.OnClientEvent:Connect(function(data)
		if data.mobileJump then
			if data.state == "began" then
				FrogLocomotion.StartSquat()
			elseif data.state == "ended" then
				FrogLocomotion.ReleaseSquat()
			end
		end
	end)
end

-- Start squat (charge jump)
function FrogLocomotion.StartSquat()
	if isSquatting then return end
	if not humanoid or humanoid:GetState() == Enum.HumanoidStateType.Jumping then return end
	if tick() - lastJumpTime < jumpCooldown then return end

	isSquatting = true
	squatStartTime = tick()

	-- Play squat animation
	if squatAnimTrack then
		squatAnimTrack:Play(0.1)
		squatAnimTrack:AdjustSpeed(0.5)
	end

	-- Visual feedback: camera tilt down
	if camera then
		TweenService:Create(camera, TweenInfo.new(0.2), { CFrame = camera.CFrame * CFrame.Angles(math.rad(-5), 0, 0) }):Play()
	end

	-- Notify server for training tracking (new format with state)
	Remotes.SquatProgress:FireServer({ mobileJump = false, state = "began" })
end

-- Release squat (execute jump)
function FrogLocomotion.ReleaseSquat()
	if not isSquatting then return end

	isSquatting = false
	local chargeTime = math.min(tick() - squatStartTime, SETTINGS.maxChargeTime)
	local chargedPower = SETTINGS.minJumpPower + (chargeTime * SETTINGS.chargeRate)
	chargedPower = math.min(chargedPower, jumpPower)

	-- Calculate jump direction based on camera and movement input
	local jumpDirection = FrogLocomotion.CalculateJumpDirection()

	-- Apply jump
	if hrp then
		-- Vertical velocity
		local verticalVelocity = math.sqrt(2 * workspace.Gravity * (chargedPower / 50) * 7.2)
		hrp.AssemblyLinearVelocity = Vector3.new(
			jumpDirection.X * chargedPower * 0.8,
			verticalVelocity,
			jumpDirection.Z * chargedPower * 0.8
		)
	end

	-- Play jump animation
	if jumpAnimTrack then
		jumpAnimTrack:Play(0.1)
	end

	-- Camera feedback
	if camera then
		TweenService:Create(camera, TweenInfo.new(0.1), { CFrame = camera.CFrame * CFrame.Angles(math.rad(5), 0, 0) }):Play()
		task.wait(0.1)
		TweenService:Create(camera, TweenInfo.new(0.3), { CFrame = CFrame.new(camera.CFrame.Position, camera.CFrame.Position + camera.CFrame.LookVector) }):Play()
	end

	-- Landing lag
	lastJumpTime = tick()
	task.wait(SETTINGS.landingLag)

	-- Notify server (new format with state)
	Remotes.SquatProgress:FireServer({ mobileJump = false, state = "ended" })

	-- Check if we completed a full squat (for training) - server validates hold duration
	if chargeTime >= 0.5 then
		-- Server will handle validation and reward
	end
end

-- Calculate jump direction
function FrogLocomotion.CalculateJumpDirection(): Vector3
	local moveDir = Vector3.new()

	-- Keyboard movement
	if UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up) then
		moveDir += camera.CFrame.LookVector
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down) then
		moveDir -= camera.CFrame.LookVector
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then
		moveDir -= camera.CFrame.RightVector
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then
		moveDir += camera.CFrame.RightVector
	end

	-- Flatten to horizontal
	moveDir = Vector3.new(moveDir.X, 0, moveDir.Z)

	if moveDir.Magnitude > 0 then
		return moveDir.Unit
	else
		-- Jump straight up if no direction
		return camera.CFrame.LookVector * Vector3.new(1, 0, 1)
	end
end

-- Render step
function FrogLocomotion.OnRenderStep(deltaTime: number)
	if not character or not hrp or not humanoid then return end

	-- Air control
	if humanoid:GetState() == Enum.HumanoidStateType.Freefall or
		humanoid:GetState() == Enum.HumanoidStateType.Jumping then

		local moveDir = FrogLocomotion.CalculateJumpDirection()
		if moveDir.Magnitude > 0 then
			local airVelocity = moveDir * (humanoid.WalkSpeed * SETTINGS.airControl)
			hrp.AssemblyLinearVelocity = Vector3.new(
				Utils.lerp(hrp.AssemblyLinearVelocity.X, airVelocity.X, 0.1),
				hrp.AssemblyLinearVelocity.Y,
				Utils.lerp(hrp.AssemblyLinearVelocity.Z, airVelocity.Z, 0.1)
			)
		end
	end

	-- Auto-face camera direction when moving
	if humanoid:GetState() == Enum.HumanoidStateType.Running then
		local lookDir = camera.CFrame.LookVector * Vector3.new(1, 0, 1)
		if lookDir.Magnitude > 0 then
			hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + lookDir)
		end
	end
end

-- Get current state for UI
function FrogLocomotion.GetState()
	return {
		isSquatting = isSquatting,
		squatTime = isSquatting and (tick() - squatStartTime) or 0,
		jumpPower = jumpPower,
		maxJumpPower = SETTINGS.maxJumpPower,
		canJump = not isSquatting and humanoid and humanoid:GetState() ~= Enum.HumanoidStateType.Jumping,
	}
end

-- Set jump power (from training)
function FrogLocomotion.SetJumpPower(power: number)
	jumpPower = math.clamp(power, SETTINGS.minJumpPower, SETTINGS.maxJumpPower)
	if humanoid then
		humanoid.JumpPower = jumpPower
	end
end

return FrogLocomotion