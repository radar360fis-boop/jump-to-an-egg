--!strict
-- Utility functions shared between client and server

local Utils = {}

-- Math Utilities
function Utils.lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

function Utils.clamp(value: number, min: number, max: number): number
	return math.max(min, math.min(max, value))
end

function Utils.round(value: number, decimals: number?): number
	local mult = 10 ^ (decimals or 0)
	return math.floor(value * mult + 0.5) / mult
end

function Utils.formatNumber(num: number): string
	if num >= 1e12 then
		return string.format("%.1fT", num / 1e12)
	elseif num >= 1e9 then
		return string.format("%.1fB", num / 1e9)
	elseif num >= 1e6 then
		return string.format("%.1fM", num / 1e6)
	elseif num >= 1e3 then
		return string.format("%.1fK", num / 1e3)
	else
		return tostring(num)
	end
end

function Utils.formatTime(seconds: number): string
	if seconds < 60 then
		return string.format("%ds", math.floor(seconds))
	elseif seconds < 3600 then
		local mins = math.floor(seconds / 60)
		local secs = math.floor(seconds % 60)
		return string.format("%dm %ds", mins, secs)
	else
		local hours = math.floor(seconds / 3600)
		local mins = math.floor((seconds % 3600) / 60)
		return string.format("%dh %dm", hours, mins)
	end
end

-- Table Utilities
function Utils.deepCopy<T>(original: T): T
	local copy = {}
	for k, v in pairs(original) do
		if type(v) == "table" then
			copy[k] = Utils.deepCopy(v)
		else
			copy[k] = v
		end
	end
	return copy
end

function Utils.shallowCopy<T>(original: T): T
	local copy = {}
	for k, v in pairs(original) do
		copy[k] = v
	end
	return copy
end

function Utils.tableLength(t: { [any]: any }): number
	local count = 0
	for _ in pairs(t) do
		count += 1
	end
	return count
end

function Utils.tableFind<T>(t: { T }, value: T): number?
	for i, v in ipairs(t) do
		if v == value then
			return i
		end
	end
	return nil
end

function Utils.weightedRandom(weights: { [string]: number }): string
	local total = 0
	for _, weight in pairs(weights) do
		total += weight
	end
	local roll = math.random() * total
	local current = 0
	for key, weight in pairs(weights) do
		current += weight
		if roll <= current then
			return key
		end
	end
	-- Fallback
	for key in pairs(weights) do
		return key
	end
	return ""
end

-- String Utilities
function Utils.capitalize(str: string): string
	return string.upper(string.sub(str, 1, 1)) .. string.lower(string.sub(str, 2))
end

function Utils.formatWithCommas(num: number): string
	local formatted = tostring(math.floor(num))
	local k = 3
	while k < #formatted do
		formatted = string.sub(formatted, 1, #formatted - k) .. "," .. string.sub(formatted, #formatted - k + 1)
		k += 4
	end
	return formatted
end

-- Color Utilities
function Utils.lerpColor(a: Color3, b: Color3, t: number): Color3
	return Color3.new(
		Utils.lerp(a.R, b.R, t),
		Utils.lerp(a.G, b.G, t),
		Utils.lerp(a.B, b.B, t)
	)
end

function Utils.getRarityColor(rarity: string): Color3
	local Constants = require(script.Parent.Constants)
	return Constants.RARITY_COLORS[rarity] or Color3.new(1, 1, 1)
end

-- Instance Utilities
function Utils.createInstance(className: string, properties: { [string]: any }, children: { Instance }?): Instance
	local instance = Instance.new(className)
	for property, value in pairs(properties) do
		instance[property] = value
	end
	if children then
		for _, child in ipairs(children) do
			child.Parent = instance
		end
	end
	return instance
end

function Utils.createGuiObject(className: string, properties: { [string]: any }): GuiObject
	return Utils.createInstance(className, properties) :: GuiObject
end

-- Signal/Event Helper
export type Signal<T...> = {
	Connect: (self: Signal<T...>, callback: (T...) -> ()) -> RBXScriptConnection,
	Fire: (self: Signal<T...>, T...) -> (),
	Wait: (self: Signal<T...>) -> T...,
}

function Utils.createSignal<T...>(): Signal<T...>
	local bindable = Instance.new("BindableEvent")
	local signal = {} :: Signal<T...>

	function signal:Connect(callback: (T...) -> ())
		return bindable.Event:Connect(callback)
	end

	function signal:Fire(...: T...)
		bindable:Fire(...)
	end

	function signal:Wait(): T...
		return bindable.Event:Wait()
	end

	return signal
end

-- Debounce Helper
function Utils.debounce(func: () -> (), cooldown: number): () -> ()
	local lastCall = 0
	return function(...)
		local now = tick()
		if now - lastCall >= cooldown then
			lastCall = now
			func(...)
		end
	end
end

-- Throttle Helper
function Utils.throttle(func: () -> (), interval: number): () -> ()
	local lastCall = 0
	return function(...)
		local now = tick()
		if now - lastCall >= interval then
			lastCall = now
			func(...)
		end
	end
end

-- Probability Helper (for Brazil regulation compliance)
function Utils.calculateOdds(weights: { [string]: number }): { [string]: number }
	local total = 0
	for _, weight in pairs(weights) do
		total += weight
	end
	local odds = {}
	for key, weight in pairs(weights) do
		odds[key] = Utils.round(weight / total * 100, 2)
	end
	return odds
end

function Utils.rollWithOdds(odds: { [string]: number }): string
	local roll = math.random() * 100
	local cumulative = 0
	for key, chance in pairs(odds) do
		cumulative += chance
		if roll <= cumulative then
			return key
		end
	end
	-- Fallback to first key
	for key in pairs(odds) do
		return key
	end
	return ""
end

return Utils