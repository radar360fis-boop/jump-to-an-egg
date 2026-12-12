--!strict
-- SquatTraining — Client-side squat tracking, UI feedback, weight management

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Utils = require(ReplicatedStorage.Shared.Utils)

local Remotes = ReplicatedStorage.Remotes

local SquatTraining = {}

-- State
local player = Players.LocalPlayer
local squatCount = 0
local sessionGain = 0
local currentWeight = { id = "none", name = "No Weights", multiplier = 1.0 }
local currentLevel = 1
local currentStrength = Constants.BASE_JUMP_POWER
local maxStrength = Constants.MAX_JUMP_POWER
local gainPerSquat = Constants.STRENGTH_GAIN_PER_TRAIN
local progressToNextLevel = 0
local availableWeights = {}
local isTraining = false

-- UI references
local ui: ScreenGui?
local countLabel: TextLabel?
local gainLabel: TextLabel?
local levelLabel: TextLabel?
local weightLabel: TextLabel?
local progressBar: Frame?
local progressFill: Frame?
local strengthBar: Frame?
local strengthFill: Frame?
local weightButtons: { [string]: TextButton } = {}

-- Initialize
function SquatTraining.Initialize()
	print("[SquatTraining] Initializing...")

	-- Listen for server updates
	Remotes.SquatProgress.OnClientEvent:Connect(SquatTraining.OnSquatProgress)
	Remotes.WeightEquipped.OnClientEvent:Connect(SquatTraining.OnWeightEquipped)
	Remotes.DataUpdated.OnClientEvent:Connect(SquatTraining.OnDataUpdated)

	-- Request initial data
	Remotes.GetPlayerData:InvokeServer()

	print("[SquatTraining] Initialized")
end

-- Create training UI
function SquatTraining.CreateUI(parent: ScreenGui)
	ui = Instance.new("Frame")
	ui.Name = "SquatTrainingUI"
	ui.Size = UDim2.fromOffset(320, 480)
	ui.Position = UDim2.new(1, -340, 0.5, -240)
	ui.AnchorPoint = Vector2.new(0, 0.5)
	ui.BackgroundColor3 = Color3.fromRGB(20, 30, 20)
	ui.BackgroundTransparency = 0.1
	ui.BorderSizePixel = 0
	ui.Parent = parent

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Constants.UI_CORNER_RADIUS)
	corner.Parent = ui

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(0, 200, 100)
	stroke.Thickness = 2
	stroke.Transparency = 0.3
	stroke.Parent = ui

	-- Title
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Size = UDim2.new(1, -20, 0, 50)
	title.Position = UDim2.new(0, 10, 0, 10)
	title.BackgroundTransparency = 1
	title.Text = "🏋️ AGACHAMENTO / SQUAT"
	title.TextColor3 = Color3.fromRGB(0, 255, 100)
	title.TextScaled = true
	title.Font = Enum.Font.GothamBold
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.Parent = ui

	-- Stats container
	local statsContainer = Instance.new("Frame")
	statsContainer.Name = "StatsContainer"
	statsContainer.Size = UDim2.new(1, -20, 0, 180)
	statsContainer.Position = UDim2.new(0, 10, 0, 70)
	statsContainer.BackgroundTransparency = 1
	statsContainer.Parent = ui

	local statsLayout = Instance.new("UIListLayout")
	statsLayout.Padding = UDim.new(0, 10)
	statsLayout.Parent = statsContainer

	-- Squat count
	local countFrame = SquatTraining.CreateStatRow("Agachamentos", "0", Color3.fromRGB(0, 255, 150))
	countFrame.Parent = statsContainer
	countLabel = countFrame:FindFirstChild("Value")

	-- Gain per squat
	local gainFrame = SquatTraining.CreateStatRow("Ganho/Agachamento", "+0", Color3.fromRGB(255, 200, 0))
	gainFrame.Parent = statsContainer
	gainLabel = gainFrame:FindFirstChild("Value")

	-- Session total gain
	local sessionFrame = SquatTraining.CreateStatRow("Ganho Total Sessão", "+0", Color3.fromRGB(100, 255, 100))
	sessionFrame.Parent = statsContainer
	local sessionLabel = sessionFrame:FindFirstChild("Value")

	-- Level
	local levelFrame = SquatTraining.CreateStatRow("Nível de Força", "1", Color3.fromRGB(200, 150, 255))
	levelFrame.Parent = statsContainer
	levelLabel = levelFrame:FindFirstChild("Value")

	-- Current weight
	local weightFrame = SquatTraining.CreateStatRow("Peso Equipado", "Sem Pesos", Color3.fromRGB(255, 150, 100))
	weightFrame.Parent = statsContainer
	weightLabel = weightFrame:FindFirstChild("Value")

	-- Progress to next level
	local progressFrame = Instance.new("Frame")
	progressFrame.Name = "ProgressFrame"
	progressFrame.Size = UDim2.new(1, 0, 0, 60)
	progressFrame.BackgroundTransparency = 1
	progressFrame.Parent = statsContainer

	local progressLabel = Instance.new("TextLabel")
	progressLabel.Size = UDim2.new(1, 0, 0, 20)
	progressLabel.BackgroundTransparency = 1
	progressLabel.Text = "Próximo Nível: 0%"
	progressLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
	progressLabel.TextScaled = true
	progressLabel.Font = Enum.Font.Gotham
	progressLabel.Parent = progressFrame

	progressBar = Instance.new("Frame")
	progressBar.Name = "ProgressBar"
	progressBar.Size = UDim2.new(1, 0, 0, 12)
	progressBar.Position = UDim2.new(0, 0, 0, 25)
	progressBar.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
	progressBar.BorderSizePixel = 0
	progressBar.Parent = progressFrame

	local barCorner = Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(0, 6)
	barCorner.Parent = progressBar

	progressFill = Instance.new("Frame")
	progressFill.Name = "Fill"
	progressFill.Size = UDim2.fromScale(0, 1)
	progressFill.BackgroundColor3 = Color3.fromRGB(0, 200, 100)
	progressFill.BorderSizePixel = 0
	progressFill.Parent = progressBar

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 6)
	fillCorner.Parent = progressFill

	-- Strength bar
	local strengthFrame = Instance.new("Frame")
	strengthFrame.Name = "StrengthFrame"
	strengthFrame.Size = UDim2.new(1, 0, 0, 60)
	strengthFrame.BackgroundTransparency = 1
	strengthFrame.Parent = statsContainer

	local strengthLabel = Instance.new("TextLabel")
	strengthLabel.Size = UDim2.new(1, 0, 0, 20)
	strengthLabel.BackgroundTransparency = 1
	strengthLabel.Text = "Força de Pulo: 50 / 500"
	strengthLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
	strengthLabel.TextScaled = true
	strengthLabel.Font = Enum.Font.Gotham
	strengthLabel.Parent = strengthFrame

	strengthBar = Instance.new("Frame")
	strengthBar.Name = "StrengthBar"
	strengthBar.Size = UDim2.new(1, 0, 0, 12)
	strengthBar.Position = UDim2.new(0, 0, 0, 25)
	strengthBar.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
	strengthBar.BorderSizePixel = 0
	strengthBar.Parent = strengthFrame

	local strBarCorner = Instance.new("UICorner")
	strBarCorner.CornerRadius = UDim.new(0, 6)
	strBarCorner.Parent = strengthBar

	strengthFill = Instance.new("Frame")
	strengthFill.Name = "Fill"
	strengthFill.Size = UDim2.fromScale(0.1, 1)
	strengthFill.BackgroundColor3 = Color3.fromRGB(100, 200, 255)
	strengthFill.BorderSizePixel = 0
	strengthFill.Parent = strengthBar

	local strFillCorner = Instance.new("UICorner")
	strFillCorner.CornerRadius = UDim.new(0, 6)
	strFillCorner.Parent = strengthFill

	-- Weight selection
	local weightSection = Instance.new("Frame")
	weightSection.Name = "WeightSection"
	weightSection.Size = UDim2.new(1, -20, 0, 120)
	weightSection.Position = UDim2.new(0, 10, 1, -130)
	weightSection.AnchorPoint = Vector2.new(0, 1)
	weightSection.BackgroundTransparency = 1
	weightSection.Parent = ui

	local weightTitle = Instance.new("TextLabel")
	weightTitle.Size = UDim2.new(1, 0, 0, 25)
	weightTitle.BackgroundTransparency = 1
	weightTitle.Text = "PESOS DE PERNA DISPONÍVEIS"
	weightTitle.TextColor3 = Color3.fromRGB(150, 150, 150)
	weightTitle.TextScaled = true
	weightTitle.Font = Enum.Font.GothamBold
	weightTitle.TextXAlignment = Enum.TextXAlignment.Left
	weightTitle.Parent = weightSection

	local weightList = Instance.new("ScrollingFrame")
	weightList.Name = "WeightList"
	weightList.Size = UDim2.new(1, 0, 1, -30)
	weightList.Position = UDim2.new(0, 0, 0, 30)
	weightList.BackgroundTransparency = 1
	weightList.ScrollBarThickness = 4
	weightList.ScrollingDirection = Enum.ScrollingDirection.X
	weightList.AutomaticCanvasSize = Enum.AutomaticSize.X
	weightList.Parent = weightSection

	local weightLayout = Instance.new("UIListLayout")
	weightLayout.FillDirection = Enum.FillDirection.Horizontal
	weightLayout.Padding = UDim.new(0, 10)
	weightLayout.Parent = weightList

	-- Close button
	local closeBtn = Instance.new("TextButton")
	closeBtn.Name = "CloseBtn"
	closeBtn.Size = UDim2.fromOffset(40, 40)
	closeBtn.Position = UDim2.new(1, -50, 0, 10)
	closeBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
	closeBtn.Text = "✕"
	closeBtn.TextColor3 = Color3.new(1, 1, 1)
	closeBtn.TextScaled = true
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.Parent = ui

	local closeCorner = Instance.new("UICorner")
	closeCorner.CornerRadius = UDim.new(0, 8)
	closeCorner.Parent = closeBtn

	closeBtn.MouseButton1Click:Connect(function()
		ui.Visible = false
	end)

	-- Make draggable
	SquatTraining.MakeDraggable(ui)

	return ui
end

-- Create stat row
function SquatTraining.CreateStatRow(labelText: string, valueText: string, valueColor: Color3): Frame
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 0, 30)
	frame.BackgroundTransparency = 1

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.6, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = labelText
	label.TextColor3 = Color3.fromRGB(200, 200, 200)
	label.TextScaled = true
	label.Font = Enum.Font.Gotham
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = frame

	local value = Instance.new("TextLabel")
	value.Name = "Value"
	value.Size = UDim2.new(0.4, 0, 1, 0)
	value.Position = UDim2.new(0.6, 0, 0, 0)
	value.BackgroundTransparency = 1
	value.Text = valueText
	value.TextColor3 = valueColor
	value.TextScaled = true
	value.Font = Enum.Font.GothamBold
	value.TextXAlignment = Enum.TextXAlignment.Right
	value.Parent = frame

	return frame
end

-- Make frame draggable
function SquatTraining.MakeDraggable(frame: Frame)
	local dragging = false
	local dragStart: Vector2?
	local startPos: UDim2?

	frame.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or
			input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = frame.Position
		end
	end)

	frame.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or
			input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	game:GetService("UserInputService").InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or
			input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			frame.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end)
end

-- Handle squat progress from server
function SquatTraining.OnSquatProgress(data)
	if type(data) == "boolean" then
		-- Server squat state (true = started, false = ended)
		isTraining = data
		return
	end

	if type(data) == "string" and data == "completed" then
		-- Completed squat for training
		return
	end

	-- Data table with stats
	if type(data) == "table" then
		squatCount = data.count or squatCount
		sessionGain = data.totalGain or sessionGain
		currentStrength = data.currentStrength or currentStrength
		maxStrength = data.maxStrength or maxStrength
		currentLevel = data.level or currentLevel

		if data.gain then
			SquatTraining.ShowGainPopup(data.gain)
		end

		if data.progressToNextLevel then
			progressToNextLevel = data.progressToNextLevel
		end

		SquatTraining.UpdateUI()
	end
end

-- Handle weight equipped
function SquatTraining.OnWeightEquipped(weight)
	currentWeight = weight
	SquatTraining.UpdateWeightButtons()
	SquatTraining.UpdateUI()
end

-- Handle data updated
function SquatTraining.OnDataUpdated(playerData)
	if playerData.strength then
		currentStrength = playerData.strength
	end
	if playerData.strengthLevel then
		currentLevel = playerData.strengthLevel
	end
	SquatTraining.UpdateUI()
end

-- Update UI elements
function SquatTraining.UpdateUI()
	if not ui then return end

	if countLabel then
		countLabel.Text = Utils.formatNumber(squatCount)
	end

	if gainLabel then
		gainLabel.Text = "+" .. Utils.formatNumber(gainPerSquat)
	end

	if levelLabel then
		levelLabel.Text = tostring(currentLevel)
	end

	if weightLabel then
		weightLabel.Text = currentWeight.name .. " (×" .. currentWeight.multiplier .. ")"
	end

	-- Progress bar
	if progressFill then
		TweenService:Create(progressFill, TweenInfo.new(0.3), {
			Size = UDim2.fromScale(progressToNextLevel, 1)
		}):Play()
	end

	-- Strength bar
	if strengthFill then
		local strengthPercent = currentStrength / maxStrength
		TweenService:Create(strengthFill, TweenInfo.new(0.5), {
			Size = UDim2.fromScale(strengthPercent, 1)
		}):Play()

		local strengthLabel = strengthFill.Parent.Parent:FindFirstChild("TextLabel")
		if strengthLabel then
			strengthLabel.Text = `Força de Pulo: {Utils.formatNumber(currentStrength)} / {Utils.formatNumber(maxStrength)}`
		end
	end
end

-- Update weight buttons
function SquatTraining.UpdateWeightButtons()
	if not ui then return end

	local weightList = ui:FindFirstChild("WeightSection")?.WeightList
	if not weightList then return end

	-- Clear existing
	for _, child in ipairs(weightList:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end

	weightButtons = {}

	for _, weight in ipairs(availableWeights) do
		local btn = Instance.new("TextButton")
		btn.Name = weight.id
		btn.Size = UDim2.fromOffset(140, 80)
		btn.BackgroundColor3 = weight.id == currentWeight.id and Color3.fromRGB(0, 150, 80) or Color3.fromRGB(40, 60, 40)
		btn.Text = `{weight.name}\n×{weight.multiplier} ganho`
		btn.TextColor3 = Color3.new(1, 1, 1)
		btn.TextScaled = true
		btn.Font = Enum.Font.GothamBold
		btn.TextWrapped = true
		btn.Parent = weightList

		local btnCorner = Instance.new("UICorner")
		btnCorner.CornerRadius = UDim.new(0, 10)
		btnCorner.Parent = btn

		local btnStroke = Instance.new("UIStroke")
		btnStroke.Color = weight.id == currentWeight.id and Color3.fromRGB(0, 255, 150) or Color3.fromRGB(80, 120, 80)
		btnStroke.Thickness = 2
		btnStroke.Parent = btn

		if weight.cost and weight.cost > 0 then
			local costLabel = Instance.new("TextLabel")
			costLabel.Size = UDim2.new(1, 0, 0, 20)
			costLabel.Position = UDim2.new(0, 0, 1, -20)
			costLabel.BackgroundTransparency = 1
			costLabel.Text = `💰 {Utils.formatNumber(weight.cost)}`
			costLabel.TextColor3 = Color3.fromRGB(255, 200, 0)
			costLabel.TextScaled = true
			costLabel.Font = Enum.Font.Gotham
			costLabel.Parent = btn
		end

		if weight.id ~= currentWeight.id then
			btn.MouseButton1Click:Connect(function()
				Remotes.WeightEquipped:FireServer(weight.id)
			end)
		else
			btn.Text = btn.Text .. "\n✓ EQUIPADO"
		end

		weightButtons[weight.id] = btn
	end
end

-- Show gain popup animation
function SquatTraining.ShowGainPopup(gain: number)
	if not ui then return end

	local popup = Instance.new("TextLabel")
	popup.Size = UDim2.fromOffset(120, 50)
	popup.Position = UDim2.new(0.5, -60, 0.5, -25)
	popup.AnchorPoint = Vector2.new(0.5, 0.5)
	popup.BackgroundTransparency = 1
	popup.Text = `+{gain} FORÇA!`
	popup.TextColor3 = Color3.fromRGB(0, 255, 100)
	popup.TextScaled = true
	popup.Font = Enum.Font.GothamBold
	popup.TextStrokeTransparency = 0
	popup.TextStrokeColor3 = Color3.fromRGB(0, 100, 50)
	popup.ZIndex = 10
	popup.Parent = ui

	-- Animate
	TweenService:Create(popup, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0.5, -60, 0.3, -25),
		TextSize = 28,
	}):Play()

	TweenService:Create(popup, TweenInfo.new(1, Enum.EasingStyle.Quad), {
		TextTransparency = 1,
		TextStrokeTransparency = 1,
		Position = UDim2.new(0.5, -60, 0.1, -25),
	}):Play()

	game:GetService("Debris"):AddItem(popup, 1.5)
end

-- Set available weights
function SquatTraining.SetAvailableWeights(weights)
	availableWeights = weights
	SquatTraining.UpdateWeightButtons()
end

-- Get current stats
function SquatTraining.GetStats()
	return {
		count = squatCount,
		level = currentLevel,
		gainPerSquat = gainPerSquat,
		weightName = currentWeight.name,
		weightMultiplier = currentWeight.multiplier,
		currentStrength = currentStrength,
		maxStrength = maxStrength,
		progressToNextLevel = progressToNextLevel,
		availableWeights = availableWeights,
	}
end

return SquatTraining