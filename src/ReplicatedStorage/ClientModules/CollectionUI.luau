--!strict
-- CollectionUI — Creature collection, fusion, rarity ladder

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Utils = require(ReplicatedStorage.Shared.Utils)

local Remotes = ReplicatedStorage.Remotes

local CollectionUI = {}

-- State
local player = Players.LocalPlayer
local collectionUI: Frame?
local selectedCreatures: { string } = {}
local fusionPreview: Frame?

-- Initialize
function CollectionUI.Initialize()
	print("[CollectionUI] Initializing...")
	print("[CollectionUI] Initialized")
end

-- Create UI
function CollectionUI.CreateUI(parent: Frame)
	collectionUI = Instance.new("Frame")
	collectionUI.Name = "CollectionUI"
	collectionUI.Size = UDim2.new(1, 0, 1, 0)
	collectionUI.BackgroundTransparency = 1
	collectionUI.Visible = false
	collectionUI.Parent = parent

	-- Title
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 60)
	title.BackgroundTransparency = 1
	title.Text = "📖 COLEÇÃO DE CRIATURAS"
	title.TextColor3 = Color3.fromRGB(200, 150, 255)
	title.TextScaled = true
	title.Font = Enum.Font.GothamBold
	title.Parent = collectionUI

	-- Tabs
	local tabContainer = Instance.new("Frame")
	tabContainer.Name = "TabContainer"
	tabContainer.Size = UDim2.new(1, 0, 0, 50)
	tabContainer.Position = UDim2.new(0, 0, 0, 55)
	tabContainer.BackgroundTransparency = 1
	tabContainer.Parent = collectionUI

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.Padding = UDim.new(0, 5)
	tabLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	tabLayout.Parent = tabContainer

	local tabs = { "Todas", "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Divine" }
	for _, tabName in ipairs(tabs) do
		local tabBtn = Instance.new("TextButton")
		tabBtn.Name = tabName .. "Tab"
		tabBtn.Size = UDim2.fromOffset(80, 40)
		tabBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
		tabBtn.Text = tabName
		tabBtn.TextColor3 = Color3.fromRGB(180, 180, 180)
		tabBtn.TextScaled = true
		tabBtn.Font = Enum.Font.GothamBold
		tabBtn.Parent = tabContainer

		local tabCorner = Instance.new("UICorner")
		tabCorner.CornerRadius = UDim.new(0, 8)
		tabCorner.Parent = tabBtn

		if tabName == "Todas" then
			tabBtn.BackgroundColor3 = Color3.fromRGB(156, 39, 176)
			tabBtn.TextColor3 = Color3.new(1, 1, 1)
		end
	end

	-- Collection grid
	local gridContainer = Instance.new("ScrollingFrame")
	gridContainer.Name = "GridContainer"
	gridContainer.Size = UDim2.new(1, -20, 1, -180)
	gridContainer.Position = UDim2.new(0, 10, 0, 115)
	gridContainer.BackgroundTransparency = 1
	gridContainer.ScrollBarThickness = 6
	gridContainer.AutomaticCanvasSize = Enum.AutomaticSize.Y
	gridContainer.Parent = collectionUI

	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellSize = UDim2.fromOffset(140, 180)
	gridLayout.CellPadding = UDim2.fromOffset(10, 10)
	gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	gridLayout.Parent = gridContainer

	-- Fusion panel (bottom)
	local fusionPanel = Instance.new("Frame")
	fusionPanel.Name = "FusionPanel"
	fusionPanel.Size = UDim2.new(1, -20, 0, 100)
	fusionPanel.Position = UDim2.new(0, 10, 1, -110)
	fusionPanel.BackgroundColor3 = Color3.fromRGB(30, 20, 50)
	fusionPanel.BackgroundTransparency = 0.2
	fusionPanel.BorderSizePixel = 0
	fusionPanel.Parent = collectionUI

	local fusionCorner = Instance.new("UICorner")
	fusionCorner.CornerRadius = UDim.new(0, Constants.UI_CORNER_RADIUS)
	fusionCorner.Parent = fusionPanel

	local fusionStroke = Instance.new("UIStroke")
	fusionStroke.Color = Color3.fromRGB(156, 39, 176)
	fusionStroke.Thickness = 2
	fusionStroke.Parent = fusionPanel

	-- Fusion title
	local fusionTitle = Instance.new("TextLabel")
	fusionTitle.Size = UDim2.new(1, 0, 0, 25)
	fusionTitle.BackgroundTransparency = 1
	fusionTitle.Text = "✨ FUSÃO 3→1 (Arraste 3 criaturas da mesma raridade)"
	fusionTitle.TextColor3 = Color3.fromRGB(200, 150, 255)
	fusionTitle.TextScaled = true
	fusionTitle.Font = Enum.Font.GothamBold
	fusionTitle.Parent = fusionPanel

	-- Fusion slots
	local fusionSlots = Instance.new("Frame")
	fusionSlots.Name = "FusionSlots"
	fusionSlots.Size = UDim2.new(1, -20, 0, 60)
	fusionSlots.Position = UDim2.new(0, 10, 0, 30)
	fusionSlots.BackgroundTransparency = 1
	fusionSlots.Parent = fusionPanel

	local fusionSlotsLayout = Instance.new("UIListLayout")
	fusionSlotsLayout.FillDirection = Enum.FillDirection.Horizontal
	fusionSlotsLayout.Padding = UDim.new(0, 10)
	fusionSlotsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	fusionSlotsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	fusionSlotsLayout.Parent = fusionSlots

	for i = 1, 3 do
		local slot = Instance.new("Frame")
		slot.Name = `FusionSlot_{i}`
		slot.Size = UDim2.fromOffset(60, 60)
		slot.BackgroundColor3 = Color3.fromRGB(50, 30, 80)
		slot.BorderSizePixel = 0
		slot.Parent = fusionSlots

		local slotCorner = Instance.new("UICorner")
		slotCorner.CornerRadius = UDim.new(0, 10)
		slotCorner.Parent = slot

		local slotStroke = Instance.new("UIStroke")
		slotStroke.Color = Color3.fromRGB(100, 50, 150)
		slotStroke.Thickness = 2
		slotStroke.Parent = slot

		local plus = Instance.new("TextLabel")
		plus.Size = UDim2.fromScale(1, 1)
		plus.BackgroundTransparency = 1
		plus.Text = "+"
		plus.TextColor3 = Color3.fromRGB(150, 100, 200)
		plus.TextScaled = true
		plus.Font = Enum.Font.GothamBold
		plus.Parent = slot
	end

	-- Fusion result preview
	local resultFrame = Instance.new("Frame")
	resultFrame.Name = "ResultFrame"
	resultFrame.Size = UDim2.fromOffset(80, 80)
	resultFrame.Position = UDim2.new(1, -90, 0.5, -40)
	resultFrame.AnchorPoint = Vector2.new(0, 0.5)
	resultFrame.BackgroundColor3 = Color3.fromRGB(40, 20, 60)
	resultFrame.BorderSizePixel = 0
	resultFrame.Parent = fusionPanel

	local resultCorner = Instance.new("UICorner")
	resultCorner.CornerRadius = UDim.new(0, 12)
	resultCorner.Parent = resultFrame

	local resultStroke = Instance.new("UIStroke")
	resultStroke.Color = Color3.fromRGB(156, 39, 176)
	resultStroke.Thickness = 2
	resultStroke.Parent = resultFrame

	local resultLabel = Instance.new("TextLabel")
	resultLabel.Name = "ResultLabel"
	resultLabel.Size = UDim2.fromScale(1, 1)
	resultLabel.BackgroundTransparency = 1
	resultLabel.Text = "?"
	resultLabel.TextColor3 = Color3.fromRGB(150, 100, 200)
	resultLabel.TextScaled = true
	resultLabel.Font = Enum.Font.GothamBold
	resultLabel.Parent = resultFrame

	-- Fuse button
	local fuseBtn = Instance.new("TextButton")
	fuseBtn.Name = "FuseBtn"
	fuseBtn.Size = UDim2.fromOffset(120, 40)
	fuseBtn.Position = UDim2.new(1, -130, 1, -50)
	fuseBtn.AnchorPoint = Vector2.new(0, 1)
	fuseBtn.BackgroundColor3 = Color3.fromRGB(156, 39, 176)
	fuseBtn.Text = "FUNDIR"
	fuseBtn.TextColor3 = Color3.new(1, 1, 1)
	fuseBtn.TextScaled = true
	fuseBtn.Font = Enum.Font.GothamBold
	fuseBtn.Parent = fusionPanel

	local fuseCorner = Instance.new("UICorner")
	fuseCorner.CornerRadius = UDim.new(0, 8)
	fuseCorner.Parent = fuseBtn

	fuseBtn.MouseButton1Click:Connect(function()
		if #selectedCreatures == 3 then
			Remotes.FuseCreatures:FireServer(selectedCreatures)
			selectedCreatures = {}
			CollectionUI.UpdateFusionSlots()
		end
	end)

	return collectionUI
end

-- Update collection display
function CollectionUI.UpdateCollection(creatures: { any }, filterRarity: string?)
	if not collectionUI then return end

	local gridContainer = collectionUI:FindFirstChild("GridContainer")
	if not gridContainer then return end

	-- Clear existing
	for _, child in ipairs(gridContainer:GetChildren()) do
		if child:IsA("Frame") or child:IsA("TextButton") then
			child:Destroy()
		end
	end

	-- Filter creatures
	local filtered = {}
	for _, creature in ipairs(creatures) do
		if not filterRarity or filterRarity == "Todas" or creature.rarity == filterRarity then
			table.insert(filtered, creature)
		end
	end

	-- Sort by rarity then income
	local rarityOrder = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Divine = 7 }
	table.sort(filtered, function(a, b)
		local ra = rarityOrder[a.rarity] or 99
		local rb = rarityOrder[b.rarity] or 99
		if ra ~= rb then return ra < rb end
		return (a.currentIncome or 0) > (b.currentIncome or 0)
	end)

	-- Create creature cards
	for _, creature in ipairs(filtered) do
		local card = CollectionUI.CreateCreatureCard(creature)
		card.Parent = gridContainer
	end
end

-- Create creature card
function CollectionUI.CreateCreatureCard(creature: any): Frame
	local card = Instance.new("TextButton")
	card.Name = creature.id
	card.Size = UDim2.fromOffset(140, 180)
	card.BackgroundColor3 = Constants.RARITY_COLORS[creature.rarity] or Color3.new(1, 1, 1)
	card.BackgroundTransparency = 0.3
	card.BorderSizePixel = 0
	card.Text = ""
	card.AutoButtonColor = false

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Constants.UI_CORNER_RADIUS)
	corner.Parent = card

	local stroke = Instance.new("UIStroke")
	stroke.Color = Constants.RARITY_COLORS[creature.rarity] or Color3.new(1, 1, 1)
	stroke.Thickness = 2
	stroke.Transparency = 0.5
	stroke.Parent = card

	-- Selection highlight
	local selection = Instance.new("Frame")
	selection.Name = "Selection"
	selection.Size = UDim2.fromScale(1, 1)
	selection.BackgroundColor3 = Color3.fromRGB(0, 255, 150)
	selection.BackgroundTransparency = 1
	selection.BorderSizePixel = 0
	selection.Visible = false
	selection.ZIndex = 2
	selection.Parent = card

	local selCorner = Instance.new("UICorner")
	selCorner.CornerRadius = UDim.new(0, Constants.UI_CORNER_RADIUS)
	selCorner.Parent = selection

	local selStroke = Instance.new("UIStroke")
	selStroke.Color = Color3.fromRGB(0, 255, 150)
	selStroke.Thickness = 3
	selStroke.Parent = selection

	-- Creature image placeholder
	local image = Instance.new("Frame")
	image.Size = UDim2.fromOffset(80, 80)
	image.Position = UDim2.new(0.5, -40, 0, 10)
	image.BackgroundColor3 = Constants.RARITY_COLORS[creature.rarity] or Color3.new(1, 1, 1)
	image.BackgroundTransparency = 0.5
	image.BorderSizePixel = 0
	image.Parent = card

	local imgCorner = Instance.new("UICorner")
	imgCorner.CornerRadius = UDim.new(0, 10)
	imgCorner.Parent = image

	-- Mutations
	if creature.mutations and #creature.mutations > 0 then
		for i, mut in ipairs(creature.mutations) do
			local mutLabel = Instance.new("TextLabel")
			mutLabel.Size = UDim2.fromOffset(50, 18)
			mutLabel.Position = UDim2.new(0, 5 + (i - 1) * 55, 0, 5)
			mutLabel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
			mutLabel.BackgroundTransparency = 0.3
			mutLabel.Text = mut
			mutLabel.TextColor3 = Color3.fromRGB(255, 255, 100)
			mutLabel.TextScaled = true
			mutLabel.Font = Enum.Font.GothamBold
			mutLabel.Parent = card

			local mutCorner = Instance.new("UICorner")
			mutCorner.CornerRadius = UDim.new(0, 4)
			mutCorner.Parent = mutLabel
		end
	end

	-- Name
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, -10, 0, 20)
	nameLabel.Position = UDim2.new(0, 5, 0, 95)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = creature.name
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.TextScaled = true
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextStrokeTransparency = 0
	nameLabel.TextXAlignment = Enum.TextXAlignment.Center
	nameLabel.Parent = card

	-- Rarity
	local rarityLabel = Instance.new("TextLabel")
	rarityLabel.Size = UDim2.new(1, -10, 0, 18)
	rarityLabel.Position = UDim2.new(0, 5, 0, 115)
	rarityLabel.BackgroundTransparency = 1
	rarityLabel.Text = creature.rarity
	rarityLabel.TextColor3 = Constants.RARITY_COLORS[creature.rarity] or Color3.new(1, 1, 1)
	rarityLabel.TextScaled = true
	rarityLabel.Font = Enum.Font.GothamBold
	rarityLabel.TextStrokeTransparency = 0
	rarityLabel.TextXAlignment = Enum.TextXAlignment.Center
	rarityLabel.Parent = card

	-- Stats
	local statsLabel = Instance.new("TextLabel")
	statsLabel.Size = UDim2.new(1, -10, 0, 35)
	statsLabel.Position = UDim2.new(0, 5, 0, 135)
	statsLabel.BackgroundTransparency = 1
	statsLabel.Text = `❤️ {creature.currentHealth}  ⚔️ {creature.currentDamage}  💰 ${creature.currentIncome}/s`
	statsLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
	statsLabel.TextScaled = true
	statsLabel.Font = Enum.Font.Gotham
	statsLabel.TextXAlignment = Enum.TextXAlignment.Center
	statsLabel.Parent = card

	-- Level
	local levelLabel = Instance.new("TextLabel")
	levelLabel.Size = UDim2.new(1, -10, 0, 18)
	levelLabel.Position = UDim2.new(0, 5, 1, -23)
	levelLabel.BackgroundTransparency = 1
	levelLabel.Text = `Nv. {creature.level}  Gen {creature.generation}`
	levelLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
	levelLabel.TextScaled = true
	levelLabel.Font = Enum.Font.Gotham
	levelLabel.TextXAlignment = Enum.TextXAlignment.Center
	levelLabel.Parent = card

	-- Click to select for fusion
	card.MouseButton1Click:Connect(function()
		CollectionUI.ToggleCreatureSelection(creature.id, card)
	end)

	return card
end

-- Toggle creature selection for fusion
function CollectionUI.ToggleCreatureSelection(creatureId: string, card: Frame)
	local selection = card:FindFirstChild("Selection")
	local stroke = card:FindFirstChild("UIStroke")

	if table.find(selectedCreatures, creatureId) then
		-- Deselect
		for i, id in ipairs(selectedCreatures) do
			if id == creatureId then
				table.remove(selectedCreatures, i)
				break
			end
		end
		if selection then selection.Visible = false end
		if stroke then stroke.Color = Constants.RARITY_COLORS[card:FindFirstChild("RarityLabel")?.Text or "Common"] or Color3.new(1, 1, 1) end
	else
		-- Select (max 3)
		if #selectedCreatures < 3 then
			table.insert(selectedCreatures, creatureId)
			if selection then selection.Visible = true end
			if stroke then stroke.Color = Color3.fromRGB(0, 255, 150); stroke.Thickness = 3 end
		end
	end

	CollectionUI.UpdateFusionSlots()
end

-- Update fusion slots display
function CollectionUI.UpdateFusionSlots()
	if not collectionUI then return end

	local fusionPanel = collectionUI:FindFirstChild("FusionPanel")
	if not fusionPanel then return end

	local fusionSlots = fusionPanel:FindFirstChild("FusionSlots")
	local resultFrame = fusionPanel:FindFirstChild("ResultFrame")
	local resultLabel = resultFrame and resultFrame:FindFirstChild("ResultLabel")

	if not fusionSlots then return end

	-- Clear slots
	for _, child in ipairs(fusionSlots:GetChildren()) do
		if child:IsA("Frame") then
			for _, grandchild in ipairs(child:GetChildren()) do
				if grandchild:IsA("TextLabel") and grandchild.Text ~= "+" then
					grandchild.Text = "+"
					grandchild.TextColor3 = Color3.fromRGB(150, 100, 200)
				end
			end
		end
	end

	-- Fill with selected
	for i, creatureId in ipairs(selectedCreatures) do
		local slot = fusionSlots:FindFirstChild(`FusionSlot_{i}`)
		if slot then
			local plus = slot:FindFirstChild("TextLabel")
			if plus then
				plus.Text = "✓"
				plus.TextColor3 = Color3.fromRGB(0, 255, 150)
			end
		end
	end

	-- Update preview
	if #selectedCreatures == 3 and resultLabel then
		-- Would need server preview, show "?" for now
		resultLabel.Text = "✨"
		resultLabel.TextColor3 = Color3.fromRGB(255, 200, 0)
	elseif resultLabel then
		resultLabel.Text = "?"
		resultLabel.TextColor3 = Color3.fromRGB(150, 100, 200)
	end
end

-- Show/hide
function CollectionUI.SetVisible(visible: boolean)
	if collectionUI then
		collectionUI.Visible = visible
		if not visible then
			selectedCreatures = {}
			CollectionUI.UpdateFusionSlots()
		end
	end
end

return CollectionUI