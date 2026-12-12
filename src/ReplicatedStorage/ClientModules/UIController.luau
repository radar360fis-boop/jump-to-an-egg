--!strict
-- UIController — Main HUD, large colorful mobile-first UI

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Utils = require(ReplicatedStorage.Shared.Utils)

local Remotes = ReplicatedStorage.Remotes
local SquatTraining = require(script.Parent.SquatTraining)
local EggUI = require(script.Parent.EggUI)
local BiomeUI = require(script.Parent.BiomeUI)
local CollectionUI = require(script.Parent.CollectionUI)
local NotificationSystem = require(script.Parent.NotificationSystem)
local ChaserUI = require(script.Parent.ChaserUI)
local DisasterUI = require(script.Parent.DisasterUI)

local UIController = {}

-- State
local player = Players.LocalPlayer
local playerGui: PlayerGui?
local mainHUD: ScreenGui?
local currentScreen = "main"

-- UI References
local coinLabel: TextLabel?
local gemLabel: TextLabel?
local levelLabel: TextLabel?
local strengthLabel: TextLabel?
local speedLabel: TextLabel?
local heightLabel: TextLabel?
local biomeLabel: TextLabel?
local incomeLabel: TextLabel?

local mainButtons: { [string]: TextButton } = {}
local mobileJumpButton: TextButton?

-- Initialize
function UIController.Initialize()
	print("[UIController] Initializing...")

	playerGui = player:WaitForChild("PlayerGui")

	-- Initialize sub-systems
	SquatTraining.Initialize()
	EggUI.Initialize()
	BiomeUI.Initialize()
	CollectionUI.Initialize()
	NotificationSystem.Initialize()
	ChaserUI.Initialize()
	DisasterUI.Initialize()

	-- Create main HUD
	UIController.CreateMainHUD()

	-- Listen for data updates
	Remotes.DataUpdated.OnClientEvent:Connect(UIController.OnDataUpdated)

	-- Listen for notifications
	Remotes.ShowNotification.OnClientEvent:Connect(function(notification)
		NotificationSystem.Show(notification)
	end)

	-- Request initial data
	task.wait(1)
	Remotes.GetPlayerData:InvokeServer()

	print("[UIController] Initialized")
end

-- Create main HUD
function UIController.CreateMainHUD()
	mainHUD = Instance.new("ScreenGui")
	mainHUD.Name = "MainHUD"
	mainHUD.ResetOnSpawn = false
	mainHUD.IgnoreGuiInset = true
	mainHUD.DisplayOrder = 10
	mainHUD.Parent = playerGui

	-- Top bar
	local topBar = UIController.CreateTopBar()
	topBar.Parent = mainHUD

	-- Bottom button bar (mobile-first)
	local bottomBar = UIController.CreateBottomBar()
	bottomBar.Parent = mainHUD

	-- Mobile jump button
	if UserInputService.TouchEnabled then
		UIController.CreateMobileJumpButton()
	end

	-- Side panels (initially hidden)
	UIController.CreateSidePanels()
end

-- Create top bar with stats
function UIController.CreateTopBar(): Frame
	local topBar = Instance.new("Frame")
	topBar.Name = "TopBar"
	topBar.Size = UDim2.new(1, 0, 0, 100)
	topBar.Position = UDim2.new(0, 0, 0, 0)
	topBar.BackgroundColor3 = Color3.fromRGB(15, 25, 15)
	topBar.BackgroundTransparency = 0.1
	topBar.BorderSizePixel = 0
	topBar.ZIndex = 10

	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(30, 50, 30)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 20, 10)),
	})
	gradient.Rotation = 90
	gradient.Parent = topBar

	-- Left side: Coins, Gems, Level
	local leftContainer = Instance.new("Frame")
	leftContainer.Name = "LeftContainer"
	leftContainer.Size = UDim2.new(0.5, -10, 1, 0)
	leftContainer.Position = UDim2.new(0, 10, 0, 0)
	leftContainer.BackgroundTransparency = 1
	leftContainer.Parent = topBar

	local leftLayout = Instance.new("UIListLayout")
	leftLayout.FillDirection = Enum.FillDirection.Horizontal
	leftLayout.Padding = UDim.new(0, 15)
	leftLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	leftLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	leftLayout.Parent = leftContainer

	-- Coin display
	local coinFrame = UIController.CreateStatButton("💰", "0", Color3.fromRGB(255, 215, 0), Color3.fromRGB(200, 170, 0))
	coinFrame.Name = "CoinFrame"
	coinFrame.Parent = leftContainer
	coinLabel = coinFrame:FindFirstChild("Value")

	-- Gem display
	local gemFrame = UIController.CreateStatButton("💎", "0", Color3.fromRGB(0, 255, 255), Color3.fromRGB(0, 200, 200))
	gemFrame.Name = "GemFrame"
	gemFrame.Parent = leftContainer
	gemLabel = gemFrame:FindFirstChild("Value")

	-- Level display
	local levelFrame = UIController.CreateStatButton("⭐", "1", Color3.fromRGB(255, 150, 0), Color3.fromRGB(200, 120, 0))
	levelFrame.Name = "LevelFrame"
	levelFrame.Parent = leftContainer
	levelLabel = levelFrame:FindFirstChild("Value")

	-- Right side: Strength, Speed, Height, Biome, Income
	local rightContainer = Instance.new("Frame")
	rightContainer.Name = "RightContainer"
	rightContainer.Size = UDim2.new(0.5, -10, 1, 0)
	rightContainer.Position = UDim2.new(0.5, 10, 0, 0)
	rightContainer.BackgroundTransparency = 1
	rightContainer.Parent = topBar

	local rightLayout = Instance.new("UIListLayout")
	rightLayout.FillDirection = Enum.FillDirection.Horizontal
	rightLayout.Padding = UDim.new(0, 10)
	rightLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	rightLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	rightLayout.Parent = rightContainer

	-- Strength
	local strFrame = UIController.CreateMiniStat("💪", "50", Color3.fromRGB(255, 100, 100))
	strFrame.Name = "StrengthFrame"
	strFrame.Parent = rightContainer
	strengthLabel = strFrame:FindFirstChild("Value")

	-- Speed
	local spdFrame = UIController.CreateMiniStat("🏃", "16", Color3.fromRGB(100, 255, 100))
	spdFrame.Name = "SpeedFrame"
	spdFrame.Parent = rightContainer
	speedLabel = spdFrame:FindFirstChild("Value")

	-- Height
	local hgtFrame = UIController.CreateMiniStat("📏", "0m", Color3.fromRGB(100, 200, 255))
	hgtFrame.Name = "HeightFrame"
	hgtFrame.Parent = rightContainer
	heightLabel = hgtFrame:FindFirstChild("Value")

	-- Biome
	local bioFrame = UIController.CreateMiniStat("🌍", "Meadow", Color3.fromRGB(200, 150, 255))
	bioFrame.Name = "BiomeFrame"
	bioFrame.Parent = rightContainer
	biomeLabel = bioFrame:FindFirstChild("Value")

	-- Income
	local incFrame = UIController.CreateMiniStat("💵", "$0/s", Color3.fromRGB(0, 255, 150))
	incFrame.Name = "IncomeFrame"
	incFrame.Parent = rightContainer
	incomeLabel = incFrame:FindFirstChild("Value")

	return topBar
end

-- Create stat button (large, clickable)
function UIController.CreateStatButton(icon: string, value: string, textColor: Color3, bgColor: Color3): Frame
	local frame = Instance.new("TextButton")
	frame.Size = UDim2.fromOffset(120, 80)
	frame.BackgroundColor3 = bgColor
	frame.BackgroundTransparency = 0.2
	frame.BorderSizePixel = 0
	frame.Text = ""
	frame.AutoButtonColor = false

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Constants.UI_CORNER_RADIUS)
	corner.Parent = frame

	local stroke = Instance.new("UIStroke")
	stroke.Color = textColor
	stroke.Thickness = 1
	stroke.Transparency = 0.5
	stroke.Parent = frame

	-- Icon
	local iconLabel = Instance.new("TextLabel")
	iconLabel.Size = UDim2.new(1, 0, 0.5, 0)
	iconLabel.Position = UDim2.new(0, 0, 0, 5)
	iconLabel.BackgroundTransparency = 1
	iconLabel.Text = icon
	iconLabel.TextColor3 = textColor
	iconLabel.TextScaled = true
	iconLabel.Font = Enum.Font.GothamBold
	iconLabel.Parent = frame

	-- Value
	local valueLabel = Instance.new("TextLabel")
	valueLabel.Name = "Value"
	valueLabel.Size = UDim2.new(1, 0, 0.5, 0)
	valueLabel.Position = UDim2.new(0, 0, 0.5, -5)
	valueLabel.BackgroundTransparency = 1
	valueLabel.Text = value
	valueLabel.TextColor3 = Color3.new(1, 1, 1)
	valueLabel.TextScaled = true
	valueLabel.Font = Enum.Font.GothamBold
	valueLabel.TextStrokeTransparency = 0
	valueLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	valueLabel.Parent = frame

	-- Hover/press effects
	frame.MouseEnter:Connect(function()
		TweenService:Create(frame, TweenInfo.new(0.1), { BackgroundTransparency = 0 }):Play()
	end)

	frame.MouseLeave:Connect(function()
		TweenService:Create(frame, TweenInfo.new(0.1), { BackgroundTransparency = 0.2 }):Play()
	end)

	frame.MouseButton1Down:Connect(function()
		TweenService:Create(frame, TweenInfo.new(0.05), { Size = UDim2.fromOffset(115, 75) }):Play()
	end)

	frame.MouseButton1Up:Connect(function()
		TweenService:Create(frame, TweenInfo.new(0.1, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(120, 80) }):Play()
	end)

	return frame
end

-- Create mini stat (smaller, read-only)
function UIController.CreateMiniStat(icon: string, value: string, color: Color3): Frame
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromOffset(90, 60)
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = 0.3
	frame.BorderSizePixel = 0

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = frame

	local iconLabel = Instance.new("TextLabel")
	iconLabel.Size = UDim2.new(1, 0, 0.5, 0)
	iconLabel.Position = UDim2.new(0, 0, 0, 2)
	iconLabel.BackgroundTransparency = 1
	iconLabel.Text = icon
	iconLabel.TextColor3 = Color3.new(1, 1, 1)
	iconLabel.TextScaled = true
	iconLabel.Font = Enum.Font.GothamBold
	iconLabel.TextStrokeTransparency = 0
	iconLabel.Parent = frame

	local valueLabel = Instance.new("TextLabel")
	valueLabel.Name = "Value"
	valueLabel.Size = UDim2.new(1, 0, 0.5, 0)
	valueLabel.Position = UDim2.new(0, 0, 0.5, -2)
	valueLabel.BackgroundTransparency = 1
	valueLabel.Text = value
	valueLabel.TextColor3 = Color3.new(1, 1, 1)
	valueLabel.TextScaled = true
	valueLabel.Font = Enum.Font.GothamBold
	valueLabel.TextStrokeTransparency = 0
	valueLabel.Parent = frame

	return frame
end

-- Create bottom bar (main navigation)
function UIController.CreateBottomBar(): Frame
	local bottomBar = Instance.new("Frame")
	bottomBar.Name = "BottomBar"
	bottomBar.Size = UDim2.new(1, 0, 0, 120)
	bottomBar.Position = UDim2.new(0, 0, 1, -120)
	bottomBar.BackgroundColor3 = Color3.fromRGB(10, 20, 10)
	bottomBar.BackgroundTransparency = 0.05
	bottomBar.BorderSizePixel = 0
	bottomBar.ZIndex = 10

	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 40, 20)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 20, 10)),
	})
	gradient.Rotation = -90
	gradient.Parent = bottomBar

	local buttonContainer = Instance.new("Frame")
	buttonContainer.Name = "ButtonContainer"
	buttonContainer.Size = UDim2.new(1, -20, 1, -10)
	buttonContainer.Position = UDim2.new(0, 10, 0, 5)
	buttonContainer.BackgroundTransparency = 1
	buttonContainer.Parent = bottomBar

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 8)
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = buttonContainer

	-- Main action buttons (100x100 minimum)
	local buttons = {
		{ id = "train", icon = "🏋️", label = "TREINAR", color = Color3.fromRGB(0, 200, 100), callback = UIController.OpenTraining },
		{ id = "eggs", icon = "🥚", label = "OVOS", color = Color3.fromRGB(255, 200, 0), callback = UIController.OpenEggs },
		{ id = "biome", icon = "🌍", label = "ÁREAS", color = Color3.fromRGB(100, 150, 255), callback = UIController.OpenBiomes },
		{ id = "collection", icon = "📖", label = "COLEÇÃO", color = Color3.fromRGB(200, 100, 255), callback = UIController.OpenCollection },
		{ id = "shop", icon = "🏪", label = "LOJA", color = Color3.fromRGB(255, 150, 50), callback = UIController.OpenShop },
		{ id = "rebirth", icon = "✨", label = "REBIRTH", color = Color3.fromRGB(255, 50, 200), callback = UIController.OpenRebirth },
	}

	for _, btnData in ipairs(buttons) do
		local btn = UIController.CreateMainButton(btnData)
		btn.Parent = buttonContainer
		mainButtons[btnData.id] = btn
	end

	return bottomBar
end

-- Create main navigation button
function UIController.CreateMainButton(data: { id: string, icon: string, label: string, color: Color3, callback: () -> () }): TextButton
	local btn = Instance.new("TextButton")
	btn.Name = data.id .. "Btn"
	btn.Size = UDim2.fromOffset(100, 100)
	btn.BackgroundColor3 = data.color
	btn.BackgroundTransparency = 0.15
	btn.BorderSizePixel = 0
	btn.Text = ""
	btn.AutoButtonColor = false
	btn.ZIndex = 11

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Constants.UI_CORNER_RADIUS)
	corner.Parent = btn

	local stroke = Instance.new("UIStroke")
	stroke.Color = data.color
	stroke.Thickness = 2
	stroke.Transparency = 0.3
	stroke.Parent = btn

	-- Icon
	local iconLabel = Instance.new("TextLabel")
	iconLabel.Size = UDim2.new(1, -10, 0.6, 0)
	iconLabel.Position = UDim2.new(0, 5, 0, 5)
	iconLabel.BackgroundTransparency = 1
	iconLabel.Text = data.icon
	iconLabel.TextColor3 = Color3.new(1, 1, 1)
	iconLabel.TextScaled = true
	iconLabel.Font = Enum.Font.GothamBold
	iconLabel.TextStrokeTransparency = 0
	iconLabel.Parent = btn

	-- Label
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -10, 0.35, 0)
	label.Position = UDim2.new(0, 5, 0.65, 0)
	label.BackgroundTransparency = 1
	label.Text = data.label
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.TextStrokeTransparency = 0
	label.Parent = btn

	-- Notification badge
	local badge = Instance.new("TextLabel")
	badge.Name = "Badge"
	badge.Size = UDim2.fromOffset(24, 24)
	badge.Position = UDim2.new(1, -12, 0, -12)
	badge.AnchorPoint = Vector2.new(1, 0)
	badge.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
	badge.Text = "0"
	badge.TextColor3 = Color3.new(1, 1, 1)
	badge.TextScaled = true
	badge.Font = Enum.Font.GothamBold
	badge.Visible = false
	badge.ZIndex = 12
	badge.Parent = btn

	local badgeCorner = Instance.new("UICorner")
	badgeCorner.CornerRadius = UDim.new(1, 0)
	badgeCorner.Parent = badge

	-- Effects
	btn.MouseEnter:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.1), { BackgroundTransparency = 0, Size = UDim2.fromOffset(105, 105) }):Play()
	end)

	btn.MouseLeave:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.1), { BackgroundTransparency = 0.15, Size = UDim2.fromOffset(100, 100) }):Play()
	end)

	btn.MouseButton1Down:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.05), { Size = UDim2.fromOffset(95, 95) }):Play()
	end)

	btn.MouseButton1Up:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.1, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(100, 100) }):Play()
		data.callback()
	end)

	return btn
end

-- Create mobile jump button
function UIController.CreateMobileJumpButton()
	mobileJumpButton = Instance.new("TextButton")
	mobileJumpButton.Name = "MobileJumpBtn"
	mobileJumpButton.Size = UDim2.fromOffset(140, 140)
	mobileJumpButton.Position = UDim2.new(1, -160, 1, -280)
	mobileJumpButton.AnchorPoint = Vector2.new(1, 1)
	mobileJumpButton.BackgroundColor3 = Color3.fromRGB(0, 180, 80)
	mobileJumpButton.BackgroundTransparency = 0.1
	mobileJumpButton.BorderSizePixel = 0
	mobileJumpButton.Text = ""
	mobileJumpButton.AutoButtonColor = false
	mobileJumpButton.ZIndex = 20
	mobileJumpButton.Parent = mainHUD

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Constants.UI_CORNER_RADIUS)
	corner.Parent = mobileJumpButton

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(0, 255, 120)
	stroke.Thickness = 3
	stroke.Parent = mobileJumpButton

	-- Icon
	local icon = Instance.new("TextLabel")
	icon.Size = UDim2.new(1, 0, 0.7, 0)
	icon.BackgroundTransparency = 1
	icon.Text = "🐸\nPULAR"
	icon.TextColor3 = Color3.new(1, 1, 1)
	icon.TextScaled = true
	icon.Font = Enum.Font.GothamBold
	icon.TextStrokeTransparency = 0
	icon.Parent = mobileJumpButton

	-- Power indicator ring
	local ring = Instance.new("Frame")
	ring.Name = "PowerRing"
	ring.Size = UDim2.fromOffset(160, 160)
	ring.Position = UDim2.new(0.5, 0, 0.5, 0)
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.BackgroundTransparency = 1
	ring.ZIndex = 19
	ring.Parent = mobileJumpButton

	local ringStroke = Instance.new("UIStroke")
	ringStroke.Color = Color3.fromRGB(0, 255, 120)
	ringStroke.Thickness = 4
	ringStroke.Transparency = 0.5
	ringStroke.Parent = ring

	local ringCorner = Instance.new("UICorner")
	ringCorner.CornerRadius = UDim.new(1, 0)
	ringCorner.Parent = ring

	-- Touch handling for squat/jump
	local squatting = false
	local squatStart = 0

	mobileJumpButton.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			squatting = true
			squatStart = tick()
			Remotes.SquatProgress:FireServer({ mobileJump = true, state = "began" })

			-- Visual feedback
			TweenService:Create(mobileJumpButton, TweenInfo.new(0.2), {
				BackgroundColor3 = Color3.fromRGB(0, 255, 100),
				Size = UDim2.fromOffset(150, 150),
			}):Play()

			-- Ring pulse
			task.spawn(function()
				while squatting do
					TweenService:Create(ringStroke, TweenInfo.new(0.5), { Transparency = 0 }):Play()
					task.wait(0.5)
					TweenService:Create(ringStroke, TweenInfo.new(0.5), { Transparency = 0.5 }):Play()
					task.wait(0.5)
				end
			end)
		end
	end)

	mobileJumpButton.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and squatting then
			squatting = false
			Remotes.SquatProgress:FireServer({ mobileJump = true, state = "ended" })

			TweenService:Create(mobileJumpButton, TweenInfo.new(0.2), {
				BackgroundColor3 = Color3.fromRGB(0, 180, 80),
				Size = UDim2.fromOffset(140, 140),
			}):Play()

			TweenService:Create(ringStroke, TweenInfo.new(0.2), { Transparency = 0.5 }):Play()
		end
	end)
end

-- Create side panels container
function UIController.CreateSidePanels()
	local panels = Instance.new("Frame")
	panels.Name = "SidePanels"
	panels.Size = UDim2.new(1, 0, 1, -220)
	panels.Position = UDim2.new(0, 0, 0, 100)
	panels.BackgroundTransparency = 1
	panels.ZIndex = 5
	panels.Parent = mainHUD

	-- Training panel
	SquatTraining.CreateUI(panels)

	-- Egg panel
	EggUI.CreateUI(panels)

	-- Biome panel
	BiomeUI.CreateUI(panels)

	-- Collection panel
	CollectionUI.CreateUI(panels)

	-- Shop panel (placeholder)
	-- Rebirth panel (placeholder)
end

-- Navigation callbacks
function UIController.OpenTraining()
	UIController.ShowPanel("SquatTrainingUI")
end

function UIController.OpenEggs()
	UIController.ShowPanel("EggUI")
end

function UIController.OpenBiomes()
	UIController.ShowPanel("BiomeUI")
end

function UIController.OpenCollection()
	UIController.ShowPanel("CollectionUI")
end

function UIController.OpenShop()
	-- TODO: Open shop UI
	NotificationSystem.Show({
		type = "Info",
		title = "Loja",
		message = "Gamepasses em breve!",
		duration = 3,
	})
end

function UIController.OpenRebirth()
	-- TODO: Open rebirth UI
	NotificationSystem.Show({
		type = "Info",
		title = "Rebirth",
		message = "Sistema de Rebirth em breve!",
		duration = 3,
	})
end

-- Show panel
function UIController.ShowPanel(panelName: string)
	local panels = mainHUD:FindFirstChild("SidePanels")
	if not panels then return end

	for _, child in ipairs(panels:GetChildren()) do
		if child:IsA("Frame") or child:IsA("ScrollingFrame") then
			child.Visible = child.Name == panelName
		end
	end
end

-- Handle data updates
function UIController.OnDataUpdated(data)
	if data.coins and coinLabel then
		coinLabel.Text = Utils.formatNumber(data.coins)
	end
	if data.gems and gemLabel then
		gemLabel.Text = Utils.formatNumber(data.gems)
	end
	if data.level and levelLabel then
		levelLabel.Text = tostring(data.level)
	end
	if data.strength and strengthLabel then
		strengthLabel.Text = Utils.formatNumber(data.strength)
	end
	if data.speed and speedLabel then
		speedLabel.Text = tostring(data.speed)
	end
	if data.highestHeightReached and heightLabel then
		heightLabel.Text = Utils.formatNumber(data.highestHeightReached) .. "m"
	end
	if data.currentBiome and biomeLabel then
		local biomes = require(script.Parent.Parent.Parent.ServerScriptService.MapBuilder).GetBiomes()
		local biomeName = biomes[data.currentBiome]?.name or "Unknown"
		biomeLabel.Text = biomeName
	end

	-- Calculate total income
	if data.creatures then
		local totalIncome = 0
		for _, creature in ipairs(data.creatures) do
			totalIncome += creature.currentIncome or 0
		end
		if incomeLabel then
			incomeLabel.Text = "$" .. Utils.formatNumber(totalIncome) .. "/s"
		end
	end
end

-- Get main HUD
function UIController.GetHUD(): ScreenGui?
	return mainHUD
end

return UIController