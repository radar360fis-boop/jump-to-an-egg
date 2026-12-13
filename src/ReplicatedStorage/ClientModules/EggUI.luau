--!strict
-- EggUI — Egg inventory, hatching, rarity display

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Constants = require(ReplicatedStorage.Shared.Constants)
local Utils = require(ReplicatedStorage.Shared.Utils)
local EggData = require(ReplicatedStorage.Shared.EggData)

local Remotes = ReplicatedStorage.Remotes

local EggUI = {}

-- State
local player = Players.LocalPlayer
local playerGui: PlayerGui?
local eggUI: Frame?
local eggSlots: { Frame } = {}
local selectedEggId: string?
local currentEggsData: { any } = {}

-- Initialize
function EggUI.Initialize()
	print("[EggUI] Initializing...")
	playerGui = player:WaitForChild("PlayerGui")
	print("[EggUI] Initialized")
end

-- Create UI
function EggUI.CreateUI(parent: Frame)
	eggUI = Instance.new("Frame")
	eggUI.Name = "EggUI"
	eggUI.Size = UDim2.new(1, 0, 1, 0)
	eggUI.BackgroundTransparency = 1
	eggUI.Visible = false
	eggUI.Parent = parent

	-- Title
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, 0, 0, 60)
	title.BackgroundTransparency = 1
	title.Text = "🥚 SEUS OVOS"
	title.TextColor3 = Color3.fromRGB(255, 200, 0)
	title.TextScaled = true
	title.Font = Enum.Font.GothamBold
	title.Parent = eggUI

	-- Egg slots container
	local slotsContainer = Instance.new("Frame")
	slotsContainer.Name = "SlotsContainer"
	slotsContainer.Size = UDim2.new(1, -20, 1, -140)
	slotsContainer.Position = UDim2.new(0, 10, 0, 70)
	slotsContainer.BackgroundTransparency = 1
	slotsContainer.Parent = eggUI

	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellSize = UDim2.fromOffset(160, 200)
	gridLayout.CellPadding = UDim2.fromOffset(15, 15)
	gridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	gridLayout.VerticalAlignment = Enum.VerticalAlignment.Top
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gridLayout.Parent = slotsContainer

	-- Create 6 slots (max with gamepass)
	for i = 1, 6 do
		local slot = EggUI.CreateEggSlot(i)
		slot.LayoutOrder = i
		slot.Parent = slotsContainer
		eggSlots[i] = slot
	end

	-- Hatch button
	local hatchBtn = Instance.new("TextButton")
	hatchBtn.Name = "HatchBtn"
	hatchBtn.Size = UDim2.new(0.5, -10, 0, 50)
	hatchBtn.Position = UDim2.new(0, 10, 1, -60)
	hatchBtn.AnchorPoint = Vector2.new(0, 1)
	hatchBtn.BackgroundColor3 = Color3.fromRGB(0, 180, 100)
	hatchBtn.Text = "🐣 CHOCAR SELECIONADO"
	hatchBtn.TextColor3 = Color3.new(1, 1, 1)
	hatchBtn.TextScaled = true
	hatchBtn.Font = Enum.Font.GothamBold
	hatchBtn.Parent = eggUI

	local hatchCorner = Instance.new("UICorner")
	hatchCorner.CornerRadius = UDim.new(0, Constants.UI_CORNER_RADIUS)
	hatchCorner.Parent = hatchBtn

	hatchBtn.MouseButton1Click:Connect(function()
		if selectedEggId then
			Remotes.ClaimEgg:FireServer("hatch_" .. selectedEggId)
		end
	end)

	-- Listen for server hatch start remote (ClaimEgg with hatch_ prefix handled server-side)
	-- Actually the server uses ClaimEgg for both collect and hatch (with hatch_ prefix)
	-- But we should have a separate remote for clarity. For now, keep as-is.

	-- Info panel
	local infoPanel = Instance.new("Frame")
	infoPanel.Name = "InfoPanel"
	infoPanel.Size = UDim2.new(0.5, -10, 0, 50)
	infoPanel.Position = UDim2.new(0.5, 5, 1, -60)
	infoPanel.AnchorPoint = Vector2.new(0, 1)
	infoPanel.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	infoPanel.BackgroundTransparency = 0.2
	infoPanel.BorderSizePixel = 0
	infoPanel.Parent = eggUI

	local infoCorner = Instance.new("UICorner")
	infoCorner.CornerRadius = UDim.new(0, Constants.UI_CORNER_RADIUS)
	infoCorner.Parent = infoPanel

	local infoLabel = Instance.new("TextLabel")
	infoLabel.Name = "InfoLabel"
	infoLabel.Size = UDim2.new(1, -20, 1, 0)
	infoLabel.Position = UDim2.new(0, 10, 0, 0)
	infoLabel.BackgroundTransparency = 1
	infoLabel.Text = "Selecione um ovo para ver detalhes"
	infoLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
	infoLabel.TextScaled = true
	infoLabel.Font = Enum.Font.Gotham
	infoLabel.TextWrapped = true
	infoLabel.Parent = infoPanel

	return eggUI
end

-- Create individual egg slot
function EggUI.CreateEggSlot(index: number): Frame
	local slot = Instance.new("TextButton")
	slot.Name = `Slot_{index}`
	slot.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
	slot.BackgroundTransparency = 0.3
	slot.BorderSizePixel = 0
	slot.Text = ""
	slot.AutoButtonColor = false

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, Constants.UI_CORNER_RADIUS)
	corner.Parent = slot

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(80, 80, 80)
	stroke.Thickness = 2
	stroke.Transparency = 0.5
	stroke.Parent = slot

	-- Egg visual
	local eggVisual = Instance.new("Frame")
	eggVisual.Name = "EggVisual"
	eggVisual.Size = UDim2.fromOffset(80, 100)
	eggVisual.Position = UDim2.new(0.5, 0, 0, 15)
	eggVisual.AnchorPoint = Vector2.new(0.5, 0)
	eggVisual.BackgroundTransparency = 1
	eggVisual.Parent = slot

	local eggImage = Instance.new("ImageLabel")
	eggImage.Name = "EggImage"
	eggImage.Size = UDim2.fromScale(1, 1)
	eggImage.BackgroundTransparency = 1
	eggImage.Image = "rbxassetid://0" -- Placeholder
	eggImage.ScaleType = Enum.ScaleType.Fit
	eggImage.Parent = eggVisual

	-- Rarity badge
	local rarityBadge = Instance.new("TextLabel")
	rarityBadge.Name = "RarityBadge"
	rarityBadge.Size = UDim2.fromOffset(100, 24)
	rarityBadge.Position = UDim2.new(0.5, 0, 0, 120)
	rarityBadge.AnchorPoint = Vector2.new(0.5, 0)
	rarityBadge.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
	rarityBadge.Text = "Common"
	rarityBadge.TextColor3 = Color3.new(1, 1, 1)
	rarityBadge.TextScaled = true
	rarityBadge.Font = Enum.Font.GothamBold
	rarityBadge.Parent = slot

	local badgeCorner = Instance.new("UICorner")
	badgeCorner.CornerRadius = UDim.new(0, 6)
	badgeCorner.Parent = rarityBadge

	-- Name
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "NameLabel"
	nameLabel.Size = UDim2.new(1, -10, 0, 20)
	nameLabel.Position = UDim2.new(0, 5, 0, 150)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = "Slot Vazio"
	nameLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
	nameLabel.TextScaled = true
	nameLabel.Font = Enum.Font.Gotham
	nameLabel.TextWrapped = true
	nameLabel.Parent = slot

	-- Hatch progress
	local progressBar = Instance.new("Frame")
	progressBar.Name = "ProgressBar"
	progressBar.Size = UDim2.new(1, -20, 0, 8)
	progressBar.Position = UDim2.new(0, 10, 1, -20)
	progressBar.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
	progressBar.BorderSizePixel = 0
	progressBar.Visible = false
	progressBar.Parent = slot

	local progCorner = Instance.new("UICorner")
	progCorner.CornerRadius = UDim.new(0, 4)
	progCorner.Parent = progressBar

	local progressFill = Instance.new("Frame")
	progressFill.Name = "Fill"
	progressFill.Size = UDim2.fromScale(0, 1)
	progressFill.BackgroundColor3 = Color3.fromRGB(0, 200, 100)
	progressFill.BorderSizePixel = 0
	progressFill.Parent = progressBar

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(0, 4)
	fillCorner.Parent = progressFill

	-- Selection effect
	slot.MouseButton1Click:Connect(function()
		EggUI.SelectSlot(index)
	end)

	return slot
end

-- Select slot
function EggUI.SelectSlot(index: number)
	for i, slot in ipairs(eggSlots) do
		local stroke = slot:FindFirstChild("UIStroke")
		if stroke then
			stroke.Color = i == index and Color3.fromRGB(0, 255, 150) or Color3.fromRGB(80, 80, 80)
			stroke.Thickness = i == index and 3 or 2
		end
	end

	-- Set selectedEggId from the egg data at this index
	if currentEggsData[index] then
		selectedEggId = currentEggsData[index].id
	else
		selectedEggId = nil
	end
end

-- Update egg display from player data
function EggUI.UpdateEggs(currentEggs: { any }, maxSlots: number)
	if not eggUI then return end

	currentEggsData = currentEggs -- Store for selection reference

	for i = 1, 6 do
		local slot = eggSlots[i]
		local egg = currentEggs[i]

		local eggVisual = slot:FindFirstChild("EggVisual")
		local eggImage = eggVisual and eggVisual:FindFirstChild("EggImage")
		local rarityBadge = slot:FindFirstChild("RarityBadge")
		local nameLabel = slot:FindFirstChild("NameLabel")
		local progressBar = slot:FindFirstChild("ProgressBar")
		local progressFill = progressBar and progressBar:FindFirstChild("Fill")

		if egg then
			-- Has egg
			slot.BackgroundTransparency = 0.1

			if eggImage then
				eggImage.BackgroundColor3 = Constants.RARITY_COLORS[egg.rarity] or Color3.new(1, 1, 1)
			end

			if rarityBadge then
				rarityBadge.Text = egg.rarity
				rarityBadge.BackgroundColor3 = Constants.RARITY_COLORS[egg.rarity] or Color3.new(1, 1, 1)
			end

			if nameLabel then
				nameLabel.Text = egg.name
				nameLabel.TextColor3 = Constants.RARITY_COLORS[egg.rarity] or Color3.new(1, 1, 1)
			end

			if progressBar and egg.isHatching then
				progressBar.Visible = true
				if progressFill then
					local progress = egg.hatchProgress / egg.hatchTime
					TweenService:Create(progressFill, TweenInfo.new(0.5), {
						Size = UDim2.fromScale(math.clamp(progress, 0, 1), 1)
					}):Play()
				end
			elseif progressBar then
				progressBar.Visible = false
			end
		else
			-- Empty slot
			slot.BackgroundTransparency = 0.5

			if eggImage then
				eggImage.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
			end

			if rarityBadge then
				rarityBadge.Text = i <= maxSlots and "Vazio" or "🔒"
				rarityBadge.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
			end

			if nameLabel then
				nameLabel.Text = i <= maxSlots and "Slot Vazio" or "Desbloqueie na Loja"
				nameLabel.TextColor3 = Color3.fromRGB(100, 100, 100)
			end

			if progressBar then
				progressBar.Visible = false
			end
		end
	end
end

-- Show/hide
function EggUI.SetVisible(visible: boolean)
	if eggUI then
		eggUI.Visible = visible
	end
end

return EggUI