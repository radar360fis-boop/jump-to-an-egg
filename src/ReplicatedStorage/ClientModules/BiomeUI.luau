--!strict
-- BiomeUI — Vertical progression UI: Sky → Building → Galaxy

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Utils = require(ReplicatedStorage.Shared.Utils)

local Remotes = ReplicatedStorage.Remotes
local MapBuilder = require(script.Parent.Parent.Parent.ServerScriptService.MapBuilder)

local BiomeUI = {}

-- State
local player = Players.LocalPlayer
local biomeUI: Frame?
local biomeButtons: { [number]: TextButton } = {}

-- Initialize
function BiomeUI.Initialize()
	print("[BiomeUI] Initializing...")
	print("[BiomeUI] Initialized")
end

-- Create UI
function BiomeUI.CreateUI(parent: Frame)
	biomeUI = Instance.new("Frame")
	biomeUI.Name = "BiomeUI"
	biomeUI.Size = UDim2.new(1, 0, 1, 0)
	biomeUI.BackgroundTransparency = 1
	biomeUI.Visible = false
	biomeUI.Parent = parent

	-- Title
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 60)
	title.BackgroundTransparency = 1
	title.Text = "🌍 ÁREAS / MUNDOS"
	title.TextColor3 = Color3.fromRGB(100, 200, 255)
	title.TextScaled = true
	title.Font = Enum.Font.GothamBold
	title.Parent = biomeUI

	-- Subtitle
	local subtitle = Instance.new("TextLabel")
	subtitle.Size = UDim2.new(1, 0, 0, 30)
	subtitle.Position = UDim2.new(0, 0, 0, 55)
	subtitle.BackgroundTransparency = 1
	subtitle.Text = "Pule mais alto para desbloquear novas áreas!"
	subtitle.TextColor3 = Color3.fromRGB(150, 150, 150)
	subtitle.TextScaled = true
	subtitle.Font = Enum.Font.Gotham
	subtitle.Parent = biomeUI

	-- Vertical progress bar (height)
	local progressContainer = Instance.new("Frame")
	progressContainer.Name = "ProgressContainer"
	progressContainer.Size = UDim2.new(0, 80, 1, -160)
	progressContainer.Position = UDim2.new(0, 20, 0, 100)
	progressContainer.BackgroundTransparency = 1
	progressContainer.Parent = biomeUI

	-- Height markers for each biome
	local biomes = MapBuilder.GetBiomes()
	for biomeId = 1, 4 do
		local biome = biomes[biomeId]
		if biome then
			BiomeUI.CreateHeightMarker(progressContainer, biomeId, biome)
		end
	end

	-- Biome cards container
	local cardsContainer = Instance.new("ScrollingFrame")
	cardsContainer.Name = "CardsContainer"
	cardsContainer.Size = UDim2.new(1, -140, 1, -120)
	cardsContainer.Position = UDim2.new(0, 120, 0, 100)
	cardsContainer.BackgroundTransparency = 1
	cardsContainer.ScrollBarThickness = 6
	cardsContainer.AutomaticCanvasSize = Enum.AutomaticSize.Y
	cardsContainer.Parent = biomeUI

	local cardsLayout = Instance.new("UIListLayout")
	cardsLayout.Padding = UDim.new(0, 15)
	cardsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	cardsLayout.Parent = cardsContainer

	-- Create biome cards
	for biomeId = 1, 4 do
		local biome = biomes[biomeId]
		if biome then
			local card = BiomeUI.CreateBiomeCard(biomeId, biome)
			card.LayoutOrder = biomeId
			card.Parent = cardsContainer
			biomeButtons[biomeId] = card
		end
	end

	return biomeUI
end

-- Create height marker on vertical bar
function BiomeUI.CreateHeightMarker(parent: Frame, biomeId: number, biome: any)
	local marker = Instance.new("Frame")
	marker.Name = `Marker_{biomeId}`
	marker.Size = UDim2.new(1, 0, 0, 60)
	marker.BackgroundTransparency = 1
	marker.Parent = parent

	-- Position based on biome height (normalized)
	local totalHeight = 5000
	local markerHeight = 1 - (biome.minHeight / totalHeight)
	marker.Position = UDim2.new(0, 0, markerHeight, -30)

	-- Line
	local line = Instance.new("Frame")
	line.Size = UDim2.new(1, 0, 0, 2)
	line.BackgroundColor3 = biome.platformColor
	line.BorderSizePixel = 0
	line.Parent = marker

	-- Biome icon
	local icon = Instance.new("TextLabel")
	icon.Size = UDim2.fromOffset(40, 40)
	icon.Position = UDim2.new(1, 5, 0.5, -20)
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.BackgroundColor3 = biome.platformColor
	icon.Text = BiomeUI.GetBiomeIcon(biomeId)
	icon.TextColor3 = Color3.new(1, 1, 1)
	icon.TextScaled = true
	icon.Font = Enum.Font.GothamBold
	icon.Parent = marker

	local iconCorner = Instance.new("UICorner")
	iconCorner.CornerRadius = UDim.new(0, 8)
	iconCorner.Parent = icon

	-- Name
	local name = Instance.new("TextLabel")
	name.Size = UDim2.fromOffset(100, 20)
	name.Position = UDim2.new(1, 50, 0.5, -10)
	name.AnchorPoint = Vector2.new(0, 0.5)
	name.BackgroundTransparency = 1
	name.Text = biome.name
	name.TextColor3 = biome.platformColor
	name.TextScaled = true
	name.Font = Enum.Font.GothamBold
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Parent = marker
end

-- Get biome icon
function BiomeUI.GetBiomeIcon(biomeId: number): string
	local icons = {
		[1] = "🌿",
		[2] = "☁️",
		[3] = "🏙️",
		[4] = "🌌",
	}
	return icons[biomeId] or "🌍"
end

-- Create biome card
function BiomeUI.CreateBiomeCard(biomeId: number, biome: any): TextButton
	local card = Instance.new("TextButton")
	card.Name = `BiomeCard_{biomeId}`
	card.Size = UDim2.new(1, -20, 0, 180)
	card.BackgroundColor3 = biome.platformColor
	card.BackgroundTransparency = 0.2
	card.BorderSizePixel = 0
	card.Text = ""
	card.AutoButtonColor = false

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Constants.UI_CORNER_RADIUS)
	corner.Parent = card

	local stroke = Instance.new("UIStroke")
	stroke.Color = biome.platformColor
	stroke.Thickness = 2
	stroke.Transparency = 0.5
	stroke.Parent = card

	-- Gradient background
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, biome.platformColor),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(
			math.max(0, biome.platformColor.R * 255 - 50),
			math.max(0, biome.platformColor.G * 255 - 50),
			math.max(0, biome.platformColor.B * 255 - 50)
		)),
	})
	gradient.Rotation = 45
	gradient.Transparency = NumberSequence.new(0.8, 0.3)
	gradient.Parent = card

	-- Biome icon
	local icon = Instance.new("TextLabel")
	icon.Size = UDim2.fromOffset(60, 60)
	icon.Position = UDim2.new(0, 20, 0.5, -30)
	icon.BackgroundTransparency = 1
	icon.Text = BiomeUI.GetBiomeIcon(biomeId)
	icon.TextColor3 = Color3.new(1, 1, 1)
	icon.TextScaled = true
	icon.Font = Enum.Font.GothamBold
	icon.TextStrokeTransparency = 0
	icon.Parent = card

	-- Info container
	local infoContainer = Instance.new("Frame")
	infoContainer.Size = UDim2.new(1, -100, 1, -20)
	infoContainer.Position = UDim2.new(0, 90, 0, 10)
	infoContainer.BackgroundTransparency = 1
	infoContainer.Parent = card

	local infoLayout = Instance.new("UIListLayout")
	infoLayout.Padding = UDim.new(0, 5)
	infoLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	infoLayout.Parent = infoContainer

	-- Name
	local name = Instance.new("TextLabel")
	name.Size = UDim2.new(1, 0, 0, 30)
	name.BackgroundTransparency = 1
	name.Text = biome.name
	name.TextColor3 = Color3.new(1, 1, 1)
	name.TextScaled = true
	name.Font = Enum.Font.GothamBold
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.TextStrokeTransparency = 0
	name.Parent = infoContainer

	-- Description
	local desc = Instance.new("TextLabel")
	desc.Size = UDim2.new(1, 0, 0, 25)
	desc.BackgroundTransparency = 1
	desc.Text = biome.description
	desc.TextColor3 = Color3.fromRGB(200, 200, 200)
	desc.TextScaled = true
	desc.Font = Enum.Font.Gotham
	desc.TextXAlignment = Enum.TextXAlignment.Left
	desc.TextWrapped = true
	desc.Parent = infoContainer

	-- Requirements
	local reqFrame = Instance.new("Frame")
	reqFrame.Size = UDim2.new(1, 0, 0, 40)
	reqFrame.BackgroundTransparency = 1
	reqFrame.Parent = infoContainer

	local reqLayout = Instance.new("UIListLayout")
	reqLayout.FillDirection = Enum.FillDirection.Horizontal
	reqLayout.Padding = UDim.new(0, 15)
	reqLayout.Parent = reqFrame

	-- Strength req
	local strReq = Instance.new("TextLabel")
	strReq.Size = UDim2.fromOffset(120, 40)
	strReq.BackgroundTransparency = 1
	strReq.Text = `💪 Força: {biome.requiredStrength}`
	strReq.TextColor3 = Color3.fromRGB(255, 150, 150)
	strReq.TextScaled = true
	strReq.Font = Enum.Font.Gotham
	strReq.TextXAlignment = Enum.TextXAlignment.Left
	strReq.Parent = reqFrame

	-- Speed req
	local spdReq = Instance.new("TextLabel")
	spdReq.Size = UDim2.fromOffset(120, 40)
	spdReq.BackgroundTransparency = 1
	spdReq.Text = `🏃 Veloc: {biome.requiredSpeed}`
	spdReq.TextColor3 = Color3.fromRGB(150, 255, 150)
	spdReq.TextScaled = true
	spdReq.Font = Enum.Font.Gotham
	spdReq.TextXAlignment = Enum.TextXAlignment.Left
	spdReq.Parent = reqFrame

	-- Coins req
	local coinReq = Instance.new("TextLabel")
	coinReq.Size = UDim2.fromOffset(120, 40)
	coinReq.BackgroundTransparency = 1
	coinReq.Text = `💰 {Utils.formatNumber(require(script.Parent.Parent.Parent.ServerScriptService.EconomyHelper).GetBiomeUnlockCost(biomeId))}`
	coinReq.TextColor3 = Color3.fromRGB(255, 255, 150)
	coinReq.TextScaled = true
	coinReq.Font = Enum.Font.Gotham
	coinReq.TextXAlignment = Enum.TextXAlignment.Left
	coinReq.Parent = reqFrame

	-- Chaser warning
	if biomeId >= 2 then
		local chaser = require(script.Parent.Parent.Parent.ServerScriptService.MapBuilder).GetChaserForBiome(biomeId)
		if chaser then
			local chaserLabel = Instance.new("TextLabel")
			chaserLabel.Size = UDim2.fromOffset(200, 25)
			chaserLabel.BackgroundTransparency = 1
			chaserLabel.Text = `⚠️ Perseguidor: {chaser.name}`
			chaserLabel.TextColor3 = Color3.fromRGB(255, 100, 100)
			chaserLabel.TextScaled = true
			chaserLabel.Font = Enum.Font.GothamBold
			chaserLabel.TextXAlignment = Enum.TextXAlignment.Left
			chaserLabel.Parent = reqFrame
		end
	end

	-- Lock overlay (for locked biomes)
	local lockOverlay = Instance.new("Frame")
	lockOverlay.Name = "LockOverlay"
	lockOverlay.Size = UDim2.fromScale(1, 1)
	lockOverlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	lockOverlay.BackgroundTransparency = 0.7
	lockOverlay.Visible = false
	lockOverlay.Parent = card

	local lockCorner = Instance.new("UICorner")
	lockCorner.CornerRadius = UDim.new(0, Constants.UI_CORNER_RADIUS)
	lockCorner.Parent = lockOverlay

	local lockIcon = Instance.new("TextLabel")
	lockIcon.Size = UDim2.fromOffset(50, 50)
	lockIcon.Position = UDim2.new(0.5, -25, 0.5, -25)
	lockIcon.BackgroundTransparency = 1
	lockIcon.Text = "🔒"
	lockIcon.TextColor3 = Color3.new(1, 1, 1)
	lockIcon.TextScaled = true
	lockIcon.Font = Enum.Font.GothamBold
	lockIcon.Parent = lockOverlay

	-- Button click
	card.MouseButton1Click:Connect(function()
		if not lockOverlay.Visible then
			BiomeUI.ShowBiomeDetails(biomeId)
		end
	end)

	return card
end

-- Update biome cards based on player progress
function BiomeUI.UpdateBiomes(unlockedBiomes: { number }, currentBiome: number, playerStats: { strength: number, speed: number, coins: number })
	if not biomeUI then return end

	for biomeId, card in pairs(biomeButtons) do
		local lockOverlay = card:FindFirstChild("LockOverlay")
		local stroke = card:FindFirstChild("UIStroke")

		if table.find(unlockedBiomes, biomeId) then
			-- Unlocked
			if lockOverlay then lockOverlay.Visible = false end
			if stroke then
				stroke.Color = biomeId == currentBiome and Color3.fromRGB(0, 255, 150) or Color3.fromRGB(255, 255, 255)
				stroke.Thickness = biomeId == currentBiome and 3 or 2
				stroke.Transparency = biomeId == currentBiome and 0 or 0.5
			end
		else
			-- Locked - check requirements
			local biome = MapBuilder.GetBiomes()[biomeId]
			if biome then
				local canUnlock = playerStats.strength >= biome.requiredStrength
					and playerStats.speed >= biome.requiredSpeed
					and playerStats.coins >= require(script.Parent.Parent.Parent.ServerScriptService.EconomyHelper).GetBiomeUnlockCost(biomeId)

				if lockOverlay then
					lockOverlay.Visible = true
					lockOverlay.BackgroundTransparency = canUnlock and 0.5 or 0.7
				end
			end
		end
	end
end

-- Show biome details popup
function BiomeUI.ShowBiomeDetails(biomeId: number)
	local biome = MapBuilder.GetBiomes()[biomeId]
	if not biome or not biomeUI then return end

	-- Create popup
	local popup = Instance.new("Frame")
	popup.Name = "BiomeDetailPopup"
	popup.Size = UDim2.fromOffset(400, 500)
	popup.Position = UDim2.new(0.5, -200, 0.5, -250)
	popup.AnchorPoint = Vector2.new(0.5, 0.5)
	popup.BackgroundColor3 = Color3.fromRGB(20, 30, 20)
	popup.BorderSizePixel = 0
	popup.ZIndex = 20
	popup.Parent = biomeUI

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Constants.UI_CORNER_RADIUS)
	corner.Parent = popup

	local stroke = Instance.new("UIStroke")
	stroke.Color = biome.platformColor
	stroke.Thickness = 3
	stroke.Parent = popup

	-- Title
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -20, 0, 50)
	title.Position = UDim2.new(0, 10, 0, 10)
	title.BackgroundTransparency = 1
	title.Text = `{BiomeUI.GetBiomeIcon(biomeId)} {biome.name}`
	title.TextColor3 = biome.platformColor
	title.TextScaled = true
	title.Font = Enum.Font.GothamBold
	title.Parent = popup

	-- Close button
	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.fromOffset(40, 40)
	closeBtn.Position = UDim2.new(1, -50, 0, 10)
	closeBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
	closeBtn.Text = "✕"
	closeBtn.TextColor3 = Color3.new(1, 1, 1)
	closeBtn.TextScaled = true
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.Parent = popup

	local closeCorner = Instance.new("UICorner")
	closeCorner.CornerRadius = UDim.new(0, 8)
	closeCorner.Parent = closeBtn

	closeBtn.MouseButton1Click:Connect(function()
		popup:Destroy()
	end)

	-- Content
	local content = Instance.new("Frame")
	content.Size = UDim2.new(1, -20, 1, -80)
	content.Position = UDim2.new(0, 10, 0, 70)
	content.BackgroundTransparency = 1
	content.Parent = popup

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 10)
	layout.Parent = content

	-- Description
	local desc = Instance.new("TextLabel")
	desc.Size = UDim2.new(1, 0, 0, 60)
	desc.BackgroundTransparency = 1
	desc.Text = biome.description
	desc.TextColor3 = Color3.fromRGB(200, 200, 200)
	desc.TextScaled = true
	desc.Font = Enum.Font.Gotham
	desc.TextWrapped = true
	desc.Parent = content

	-- Egg rarities
	local rarityTitle = Instance.new("TextLabel")
	rarityTitle.Size = UDim2.new(1, 0, 0, 30)
	rarityTitle.BackgroundTransparency = 1
	rarityTitle.Text = "🥚 Raridades dos Ovos nesta Área"
	rarityTitle.TextColor3 = Color3.fromRGB(255, 200, 0)
	rarityTitle.TextScaled = true
	rarityTitle.Font = Enum.Font.GothamBold
	rarityTitle.Parent = content

	for rarity, weight in pairs(biome.eggRarityWeights) do
		local rarityRow = Instance.new("Frame")
		rarityRow.Size = UDim2.new(1, 0, 0, 30)
		rarityRow.BackgroundTransparency = 1
		rarityRow.Parent = content

		local rarityLayout = Instance.new("UIListLayout")
		rarityLayout.FillDirection = Enum.FillDirection.Horizontal
		rarityLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		rarityLayout.Parent = rarityRow

		local color = Constants.RARITY_COLORS[rarity] or Color3.new(1, 1, 1)
		local percent = weight

		local colorDot = Instance.new("Frame")
		colorDot.Size = UDim2.fromOffset(20, 20)
		colorDot.BackgroundColor3 = color
		colorDot.BorderSizePixel = 0
		colorDot.Parent = rarityRow

		local dotCorner = Instance.new("UICorner")
		dotCorner.CornerRadius = UDim.new(1, 0)
		dotCorner.Parent = colorDot

		local rarityName = Instance.new("TextLabel")
		rarityName.Size = UDim2.new(0.5, -10, 1, 0)
		rarityName.BackgroundTransparency = 1
		rarityName.Text = rarity
		rarityName.TextColor3 = color
		rarityName.TextScaled = true
		rarityName.Font = Enum.Font.GothamBold
		rarityName.TextXAlignment = Enum.TextXAlignment.Left
		rarityName.Parent = rarityRow

		local rarityPercent = Instance.new("TextLabel")
		rarityPercent.Size = UDim2.new(0.5, 0, 1, 0)
		rarityPercent.BackgroundTransparency = 1
		rarityPercent.Text = string.format("%.1f%%", percent)
		rarityPercent.TextColor3 = Color3.fromRGB(180, 180, 180)
		rarityPercent.TextScaled = true
		rarityPercent.Font = Enum.Font.Gotham
		rarityPercent.TextXAlignment = Enum.TextXAlignment.Right
		rarityPercent.Parent = rarityRow
	end

	-- Creatures
	local creatureTitle = Instance.new("TextLabel")
	creatureTitle.Size = UDim2.new(1, 0, 0, 30)
	creatureTitle.BackgroundTransparency = 1
	creatureTitle.Text = "🐾 Criaturas Encontradas"
	creatureTitle.TextColor3 = Color3.fromRGB(100, 255, 150)
	creatureTitle.TextScaled = true
	creatureTitle.Font = Enum.Font.GothamBold
	creatureTitle.Parent = content

	for _, creatureName in ipairs(biome.creatureTypes) do
		local cLabel = Instance.new("TextLabel")
		cLabel.Size = UDim2.new(1, 0, 0, 25)
		cLabel.BackgroundTransparency = 1
		cLabel.Text = "• " .. creatureName:gsub("_", " "):gsub("(%l)(%w*)", function(a, b) return a:upper() .. b end)
		cLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
		cLabel.TextScaled = true
		cLabel.Font = Enum.Font.Gotham
		cLabel.TextXAlignment = Enum.TextXAlignment.Left
		cLabel.Parent = content
	end

	-- Animate in
	popup.Size = UDim2.fromOffset(0, 0)
	TweenService:Create(popup, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.fromOffset(400, 500)
	}):Play()
end

-- Show/hide
function BiomeUI.SetVisible(visible: boolean)
	if biomeUI then
		biomeUI.Visible = visible
	end
end

return BiomeUI