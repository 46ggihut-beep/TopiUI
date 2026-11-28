local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local Library = {
	Options = {},
	Unloaded = false,
	UseFluentFont = true,
	FontId = "rbxassetid://12187365364",
	NoiseId = "rbxassetid://9968344227",
	FlowDuration = 0.4,
	GraphicsQuality = Enum.GraphicsQuality.Medium, -- mặc định
}

local Connections = {}
local Registry = {}
local function Connect(signal, fn)
	local c = signal:Connect(fn)
	table.insert(Connections, c)
	return c
end

local function SafeDestroy(inst)
	if not inst then return end
	pcall(function()
		if typeof(inst) == "Instance" then
			inst:Destroy()
		elseif type(inst) == "table" and type(inst.Destroy) == "function" then
			inst:Destroy()
		end
	end)
end

----------------------------------------------------------------------
-- Config (giữ nguyên)
----------------------------------------------------------------------
Library.ConfigFolder = "Topi"
Library.ConfigSuffix = "-Topi.json"
Library.AutoSave = true
Library.Settings = {}
local SavePending = false

local function HasFS()
	return type(writefile) == "function" and type(readfile) == "function"
		and type(isfolder) == "function" and type(makefolder) == "function"
end

function Library:GetConfigPath()
	local name = "Player"
	pcall(function() name = Players.LocalPlayer.Name end)
	return self.ConfigFolder .. "/" .. name .. self.ConfigSuffix
end

function Library:LoadConfig()
	if not HasFS() then return self.Settings end
	local ok, data = pcall(function()
		local path = self:GetConfigPath()
		if type(isfile) == "function" and not isfile(path) then return nil end
		return HttpService:JSONDecode(readfile(path))
	end)
	if ok and type(data) == "table" then
		self.Settings = data
	end
	return self.Settings
end

function Library:SaveConfig()
	SavePending = false
	if not HasFS() then return false end
	local data = {}
	for k, v in pairs(self.Settings) do data[tostring(k)] = v end
	for idx, o in pairs(self.Options) do
		if o.Value ~= nil then
			if o.Type == "Dropdown" and o.Multi then
				local list = {}
				local src = (o.ClickOrder and o.Order) or o.Values
				for _, v in ipairs(src) do
					if o.Value[v] then table.insert(list, v) end
				end
				data[tostring(idx)] = list
			else
				data[tostring(idx)] = o.Value
			end
		end
	end
	self.Settings = data
	local ok = pcall(function()
		if not isfolder(self.ConfigFolder) then makefolder(self.ConfigFolder) end
		writefile(self:GetConfigPath(), HttpService:JSONEncode(data))
	end)
	return ok
end

function Library:ApplyConfig()
	self:LoadConfig()
	for idx, o in pairs(self.Options) do
		local v = self.Settings[tostring(idx)]
		if v ~= nil and o.SetValue then
			pcall(function()
				if o.Type == "Slider" then o:SetValue(v, false, true) else o:SetValue(v) end
			end)
		end
	end
end

function Library:DeleteConfig()
	self.Settings = {}
	if HasFS() and type(isfile) == "function" and type(delfile) == "function" then
		pcall(function()
			local path = self:GetConfigPath()
			if isfile(path) then delfile(path) end
		end)
	end
end

function Library:_QueueSave()
	if SavePending or self.Unloaded or not self.AutoSave then return end
	SavePending = true
	task.delay(0.6, function()
		if SavePending and not Library.Unloaded then Library:SaveConfig() end
	end)
end

local function ConfigValue(idx)
	return Library.Settings[tostring(idx)]
end

Library:LoadConfig()

----------------------------------------------------------------------
-- Theme + Graphics Quality (tự động điều chỉnh)
----------------------------------------------------------------------
local Theme = {
	Accent = Color3.fromRGB(96, 205, 255),
	AcrylicBorder = Color3.fromRGB(90, 90, 90),
	GradientA = Color3.fromRGB(60, 60, 60),
	GradientB = Color3.fromRGB(40, 40, 40),
	TitleBarLine = Color3.fromRGB(75, 75, 75),
	Text = Color3.fromRGB(240, 240, 240),
	SubText = Color3.fromRGB(170, 170, 170),
	Element = Color3.fromRGB(120, 120, 120),
	ElementBorder = Color3.fromRGB(35, 35, 35),
	InElementBorder = Color3.fromRGB(90, 90, 90),
	ToggleOff = Color3.fromRGB(175, 175, 175),
	ToggleOn = Color3.fromRGB(0, 0, 0),
	ToggleStroke = Color3.fromRGB(167, 167, 167),
	SliderRail = Color3.fromRGB(120, 120, 120),
	Input = Color3.fromRGB(160, 160, 160),
	InputFocused = Color3.fromRGB(10, 10, 10),
	InputIndicator = Color3.fromRGB(150, 150, 150),
	DropdownHolder = Color3.fromRGB(45, 45, 45),
	DropdownBorder = Color3.fromRGB(35, 35, 35),
}

local function UpdateLiquidGlass(W)
	local main = W.Main
	if not main or not main.Parent then return end
	local isHigh = Library.GraphicsQuality == Enum.GraphicsQuality.High or Library.GraphicsQuality == Enum.GraphicsQuality.Medium
	if not isHigh then
		main.BackgroundTransparency = 1
		return
	end
	main.BackgroundTransparency = 0.18
end

function Library:SetGraphicsQuality(q)
	Library.GraphicsQuality = q
	self:Notify({Title = "TopiUI", Content = "Graphics Quality đã được cập nhật", Duration = 2})
end

local function Tween(inst, t, props)
	local tw = TweenService:Create(inst, TweenInfo.new(t, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- ... (giữ nguyên tất cả hàm Create, Corner, Round, Stroke, NewLabel, DrawX, v.v. không thay đổi)

----------------------------------------------------------------------
-- Liquid Glass tạo mới (đặt ngay sau GetGui())
----------------------------------------------------------------------
local LiquidGlass = {}
LiquidGlass.__index = LiquidGlass

function LiquidGlass.new(parent)
	return setmetatable({
		Parent = parent,
		Noise = nil,
		NoiseFrame = nil,
		NoiseSize = 1200,
		Opacity = 0.24,
		Blur = 18,
		Active = false,
		NoiseId = Library.NoiseId,
	}, LiquidGlass)
end

function LiquidGlass:Start()
	if not self.Active or not self.Parent then return end
	if self.NoiseFrame then return end

	self.Noise = Create("ImageLabel", {
		Parent = self.Parent,
		BackgroundTransparency = 1,
		Image = self.NoiseId,
		ImageColor3 = Color3.fromRGB(255, 255, 255),
		ImageTransparency = 0.85,
		Size = UDim2.fromOffset(self.NoiseSize, self.NoiseSize),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		ZIndex = 0,
		ClipsDescendants = true,
	}, { Corner(50) })

	self.NoiseFrame = self.Noise

	local function loop()
		if not self.Active or not self.Noise or not self.Noise.Parent then return end
		self.Noise.Position = UDim2.new(
			0.5 + math.random(-0.08, 0.08),
			0.5 + math.random(-0.08, 0.08),
			0, 0
		)
		task.wait(1.2 + math.random())
		if self.Active then loop() end
	end
	loop()

	-- Blur + Opacity (rất mượt)
	local blur = Create("Frame", {Parent = self.Parent, Size = UDim2.fromScale(1,1), BackgroundTransparency = 1})
	local bgBlur = Create("Frame", {
		Parent = blur,
		Size = UDim2.fromScale(1.8, 1.8),
		Position = UDim2.fromScale(-0.4, -0.4),
		BackgroundColor3 = Color3.new(0,0,0),
		BackgroundTransparency = 1 - self.Opacity,
		ZIndex = -1,
	}, { Corner(999) })
	self.BlurFrame = bgBlur
end

function LiquidGlass:Stop()
	self.Active = false
	if self.NoiseFrame then SafeDestroy(self.NoiseFrame) end
	self.Noise = nil
	self.NoiseFrame = nil
	if self.BlurFrame then SafeDestroy(self.BlurFrame) end
end

----------------------------------------------------------------------
-- FlowAnim (giữ nguyên, chỉ thêm UpdateLiquidGlass khi Show/Hide)
----------------------------------------------------------------------
local FlowAnim = {}
FlowAnim.__index = FlowAnim
-- ... (giữ nguyên toàn bộ code FlowAnim cũ)

function FlowAnim:Hide(onDone)
	-- ... (toàn bộ code cũ của Hide)
	-- Sau khi hoàn thành animation, gọi:
	UpdateLiquidGlass(self.Window)
	if onDone then onDone() end
end

function FlowAnim:Show(onDone)
	-- ... (toàn bộ code cũ của Show)
	-- Sau khi hoàn thành:
	UpdateLiquidGlass(self.Window)
	if onDone then onDone() end
end

----------------------------------------------------------------------
-- Element base (thêm Liquid Glass cho Container)
----------------------------------------------------------------------
local function Element(parent, title, desc, rightW, icon)
	local order = NextOrder(parent)
	local el = Create("Frame", {
		Parent = parent, Size = UDim2.new(1, 0, 0, 34), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order,
		BackgroundColor3 = Theme.Element, BackgroundTransparency = 0.87, BorderSizePixel = 0,
	}, { Corner(6), Stroke(Theme.ElementBorder, 1, 0.5) })

	-- ... (toàn bộ code cũ của Element không thay đổi)

	local holder = Create("Frame", { ... }) -- giữ nguyên

	-- THÊM LIQUID GLASS CHO CONTAINER
	local containerLG = LiquidGlass.new(parent)
	containerLG.Active = true
	containerLG:Start()

	-- Ghi nhận để UpdateLiquidGlass khi cần
	if not parent.LiquidGlass then parent.LiquidGlass = {} end
	parent.LiquidGlass[containerLG] = true

	return el, titleLbl, descLbl, holder
end

----------------------------------------------------------------------
-- NEW ELEMENTS VỚI LIQUID GLASS
----------------------------------------------------------------------
function Elements:AddToggle(idx, cfg)
	-- ... (toàn bộ code Toggle cũ không thay đổi)

	function T:SetValue(v, force)
		-- ... (toàn bộ code cũ)

		Visual(force == true and not T._ready)

		-- === LIQUID GLASS TOGGLE ===
		if not W._glass then return end
		local isHigh = Library.GraphicsQuality == Enum.GraphicsQuality.High or Library.GraphicsQuality == Enum.GraphicsQuality.Medium
		if isHigh then
			local flip = Create("Frame", {
				Parent = W.Main, BackgroundTransparency = 1, ZIndex = 999,
			}, { Corner(50) })
			Tween(flip, 0.4, { BackgroundTransparency = 1 - W._glass.Opacity })
			Tween(flip, 0.4, { ImageTransparency = 0.3 })
			task.delay(0.6, function() SafeDestroy(flip) end)
		end
	end

	-- ... (giữ nguyên HitOverlay, Visual, v.v.)
end

function Elements:AddButton(cfg)
	-- ... (toàn bộ code Button cũ không thay đổi)

	HitOverlay(el, function()
		-- === LIQUID GLASS BUTTON ===
		if not W._glass then return end
		local isHigh = Library.GraphicsQuality == Enum.GraphicsQuality.High or Library.GraphicsQuality == Enum.GraphicsQuality.Medium
		if isHigh then
			local b = Create("Frame", {Parent = W.Main, Size = el.AbsoluteSize, Position = el.Position, BackgroundTransparency = 1}, { Corner(999) })
			Tween(b, 0.12, { BackgroundTransparency = 0.95 })
			Tween(b, 0.35, { BackgroundTransparency = 1 })
			task.delay(0.45, function() SafeDestroy(b) end)
		end
		if cfg.Callback then task.spawn(cfg.Callback) end
	end)

	-- ... (giữ nguyên)
end

function Elements:AddDropdown(idx, cfg)
	-- ... (toàn bộ code Dropdown cũ không thay đổi)

	local d = Create("ScrollingFrame", {
		Parent = self.Container, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 0, 0), BackgroundTransparency = 1,
	}, { Corner(8), Stroke(Theme.DropdownBorder, 1, 0.5) })

	-- === LIQUID GLASS DROPDOWN ===
	local dropdownLG = LiquidGlass.new(d)
	dropdownLG.Active = true
	dropdownLG:Start()

	-- ... (giữ nguyên rest của code)

	if W._glass then
		W._glass:Start()
	end
end

----------------------------------------------------------------------
-- Window chính thức (thêm Liquid Glass)
----------------------------------------------------------------------
local Window = {}
Window.__index = Window

local function CreateWindow(cfg)
	-- ... (toàn bộ code cũ của CreateWindow không thay đổi đến phần Main)

	-- === THÊM LIQUID GLASS CHO WINDOW ===
	local glass = LiquidGlass.new(Main)
	glass.Active = true
	glass:Start()
	Window._glass = glass

	-- === THÊM HỖ TRỢ TỰ ĐỘI CHỈNH GRAPHICS ===
	UpdateLiquidGlass(Window)

	-- ... (tiếp tục code cũ)

	return Window
end

-- ... (giữ nguyên tất cả các hàm còn lại: SelectTab, AddTab, SetScale, SetSize, SetTransparency, PlayExit, v.v.)

-- Hàm callback khi Graphics Quality thay đổi
Connect(UIS.InputBegan, function(input)
	if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
	if input.KeyCode == Enum.KeyCode.Insert then
		Library:Notify({Title = "TopiUI", Content = "Graphics Quality đã được tự động cập nhật"})
	end
end)

return Library
