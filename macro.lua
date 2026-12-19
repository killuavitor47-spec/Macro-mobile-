local __ok, __err = xpcall(function()
--[[
	AHK SKIL v2 (Mobile) - Refatorado em Lua
	Abas: Legit, FZ/FC, Macro, Movimento, Skin, Fontes, Mods, Glitch, Fleasion, Flags, Config
]]

local Services = {
	Players = game:GetService("Players"),
	UIS = game:GetService("UserInputService"),
	RunService = game:GetService("RunService"),
	HttpService = game:GetService("HttpService"),
	TweenService = game:GetService("TweenService"),
	VIM = game:GetService("VirtualInputManager"),
	Stats = game:GetService("Stats"),
	Lighting = game:GetService("Lighting"),
	GuiService = game:GetService("GuiService"),
	Workspace = game:GetService("Workspace"),
}

local Players = Services.Players
local UIS = Services.UIS
local RunService = Services.RunService
local HttpService = Services.HttpService
local TweenService = Services.TweenService
local VIM = Services.VIM
local Stats = Services.Stats
local Lighting = Services.Lighting
local GuiService = Services.GuiService
local Workspace = Services.Workspace

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local genv = (getgenv and getgenv()) or _G

if genv.AHKSkilCleanup then
	pcall(genv.AHKSkilCleanup)
end

-- ==========================================================
-- CONSTANTES E CONFIGURACOES BASE
-- ==========================================================
local ASSETS = {
	BG = "https://i.ibb.co/S7KSH0Nb/484875eff7636b4cf2a572a7c392ee21.jpg",
	BTN = "https://i.ibb.co/93kmgT5d/7db1b1d0590c906e0cc407ea206c2177.jpg",
	AHK_BTN = "https://i.ibb.co/G4m7ZgmY/1795315385693.jpg",
	FLAGS_LIST = "https://raw.githubusercontent.com/MaximumADHD/Roblox-Client-Tracker/roblox/FVariables.txt",
}

local DIR = "AHKSkil"
local FLAGS_SAVE = "delta_fastflags.txt"
local FONTS_FILE = "ahkfonts.txt"
local FLEASION_JSON_FILE = "fleasion.json"
local FLEASION_TXT_FILE = "fleasion.txt"
local MAX_FLAGS = 5000

local Alive = true
local Connections = {}
local Cleanups = {}

local function bind(signal, fn)
	local conn = signal:Connect(fn)
	Connections[#Connections + 1] = conn
	return conn
end

local function onCleanup(fn)
	Cleanups[#Cleanups + 1] = fn
end

local function trim(s)
	return (tostring(s or ""):match("^%s*(.-)%s*$"))
end

local function newInst(className, props, parent)
	local inst = Instance.new(className)
	for k, v in pairs(props or {}) do
		local ok, err = pcall(function()
			inst[k] = v
		end)
		if not ok then
			warn(("[AHK] %s.%s: %s"):format(className, tostring(k), tostring(err)))
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

local function round(inst, radius)
	return newInst("UICorner", { CornerRadius = UDim.new(0, radius) }, inst)
end

local function stroke(inst, color, thickness, transparency)
	return newInst("UIStroke", {
		Color = color,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, inst)
end

local function tween(inst, duration, goal)
	TweenService:Create(inst, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

-- ==========================================================
-- TEMA E TIPOGRAFIA
-- ==========================================================
local Theme = {
	bg = Color3.fromRGB(12, 12, 17),
	side = Color3.fromRGB(16, 16, 23),
	card = Color3.fromRGB(21, 21, 30),
	border = Color3.fromRGB(38, 38, 54),
	accent = Color3.fromRGB(139, 92, 246),
	accent2 = Color3.fromRGB(168, 120, 250),
	sel = Color3.fromRGB(30, 27, 48),
	text = Color3.fromRGB(240, 240, 245),
	dim = Color3.fromRGB(125, 125, 140),
	cat = Color3.fromRGB(96, 96, 112),
	ctrl = Color3.fromRGB(28, 28, 40),
	off = Color3.fromRGB(52, 52, 72),
	good = Color3.fromRGB(80, 220, 140),
	bad = Color3.fromRGB(255, 110, 120),
	gold = Color3.fromRGB(240, 190, 70),
	purple = Color3.fromRGB(170, 120, 255),
	winBg = Color3.fromRGB(14, 12, 22),
	winRow = Color3.fromRGB(26, 21, 40),
	winBox = Color3.fromRGB(32, 28, 48),
}

local FontsEnum = {
	reg = Enum.Font.Gotham,
	med = Enum.Font.GothamMedium,
	bold = Enum.Font.GothamBold,
}

local function makeLabel(parent, text, size, color, font, extraProps)
	local lbl = newInst("TextLabel", {
		BackgroundTransparency = 1,
		Text = text,
		TextSize = size,
		TextColor3 = color or Theme.text,
		Font = font or FontsEnum.med,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, parent)
	if extraProps then
		for k, v in pairs(extraProps) do
			lbl[k] = v
		end
	end
	return lbl
end

-- ==========================================================
-- SISTEMA DE ARQUIVOS E LOGS
-- ==========================================================
local FS = {}

function FS.ensureDir()
	pcall(function()
		if makefolder and isfolder and not isfolder(DIR) then
			makefolder(DIR)
		end
	end)
end

function FS.read(name)
	local ok, data = pcall(function()
		if readfile and isfile and isfile(DIR .. "/" .. name) then
			return readfile(DIR .. "/" .. name)
		end
		return nil
	end)
	return ok and data or nil
end

function FS.write(name, content)
	FS.ensureDir()
	local ok = pcall(function()
		writefile(DIR .. "/" .. name, content)
	end)
	return ok
end

function FS.readRoot(name)
	local ok, data = pcall(function()
		if readfile and isfile and isfile(name) then
			return readfile(name)
		end
		return nil
	end)
	return ok and data or nil
end

function FS.writeRoot(name, content)
	return pcall(function()
		writefile(name, content)
	end)
end

local LogLines = {}
local LogHook = nil

local function Log(msg)
	LogLines[#LogLines + 1] = os.date("%H:%M:%S") .. "  " .. tostring(msg)
	while #LogLines > 8 do
		table.remove(LogLines, 1)
	end
	pcall(warn, "[AHK] " .. tostring(msg))
	if LogHook then
		LogHook(table.concat(LogLines, "\n"))
	end
end

-- ==========================================================
-- GERENCIAMENTO DE PERFIS
-- ==========================================================
local Store = {
	profiles = { Default = {} },
	order = { "Default" },
	current = "Default",
	dirty = false,
}

do
	local raw = FS.read("profiles.json")
	if raw then
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(raw)
		end)
		if ok and type(decoded) == "table" and type(decoded.profiles) == "table" then
			Store.profiles = decoded.profiles
			local seen, ordered = {}, {}
			for _, name in ipairs(decoded.order or {}) do
				if Store.profiles[name] and not seen[name] then
					seen[name] = true
					ordered[#ordered + 1] = name
				end
			end
			for name in pairs(Store.profiles) do
				if not seen[name] then
					seen[name] = true
					ordered[#ordered + 1] = name
				end
			end
			if #ordered == 0 then
				Store.profiles.Default = {}
				ordered = { "Default" }
			end
			Store.order = ordered
			Store.current = (decoded.current and Store.profiles[decoded.current]) and decoded.current or ordered[1]
		end
	end
end

function Store.get(key)
	local p = Store.profiles[Store.current]
	return p and p[key] or nil
end

function Store.set(key, val)
	local p = Store.profiles[Store.current]
	if not p then
		p = {}
		Store.profiles[Store.current] = p
	end
	if p[key] ~= val then
		p[key] = val
		Store.dirty = true
	end
end

function Store.flush()
	Store.dirty = false
	local ok, encoded = pcall(function()
		return HttpService:JSONEncode({
			profiles = Store.profiles,
			order = Store.order,
			current = Store.current,
		})
	end)
	if ok then
		FS.write("profiles.json", encoded)
	end
end

task.spawn(function()
	while Alive do
		task.wait(2)
		if Store.dirty then
			Store.flush()
		end
	end
end)

onCleanup(function()
	if Store.dirty then
		Store.flush()
	end
end)

-- ==========================================================
-- JANELA PRINCIPAL E COMPONENTES DE UI
-- ==========================================================
local WIN_W, WIN_H, SIDE_W = 700, 390, 156
local UserScale = 1

local parentGui = (gethui and gethui()) or PlayerGui
local Gui = newInst("ScreenGui", {
	Name = "AHKSkilGUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 50,
}, parentGui)

local MainScale = newInst("UIScale", {})
local function fitScale()
	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local base = math.min(1, (vp.X - 16) / WIN_W, (vp.Y - 16) / WIN_H)
	MainScale.Scale = math.max(0.45, base) * UserScale
end
fitScale()

if Workspace.CurrentCamera then
	bind(Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), fitScale)
end

local Main = newInst("Frame", {
	Name = "Main",
	Size = UDim2.fromOffset(WIN_W, WIN_H),
	Position = UDim2.fromScale(0.5, 0.5),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = Theme.bg,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Active = true,
	Visible = false,
}, Gui)
round(Main, 12)
stroke(Main, Theme.border, 1.2)
MainScale.Parent = Main

local BG = newInst("ImageLabel", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	ImageTransparency = 0.82,
	ScaleType = Enum.ScaleType.Crop,
	ZIndex = 0,
}, Main)

task.spawn(function()
	local ok, asset = pcall(function()
		if not (isfile and isfile("exotic_bg.jpg")) then
			writefile("exotic_bg.jpg", game:HttpGet(ASSETS.BG))
		end
		return getcustomasset("exotic_bg.jpg")
	end)
	if ok and asset and BG.Parent then
		BG.Image = asset
	end
end)

local function makeDrag(handle, onTap, target)
	target = target or handle
	local dragging, moved, startInput, startPos = false, false, nil, nil
	bind(handle.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, moved, startInput, startPos = true, false, input.Position, target.Position
			local conn
			conn = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					if conn then
						conn:Disconnect()
					end
					if not moved and onTap then
						onTap()
					end
				end
			end)
		end
	end)
	bind(UIS.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - startInput
			if delta.Magnitude > 6 then
				moved = true
			end
			if moved then
				target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
			end
		end
	end)
end

-- Sidebar
local Side = newInst("Frame", {
	Size = UDim2.new(0, SIDE_W, 1, 0),
	BackgroundColor3 = Theme.side,
	BorderSizePixel = 0,
	ZIndex = 2,
}, Main)

newInst("Frame", {
	Size = UDim2.new(0, 1, 1, 0),
	Position = UDim2.new(1, -1, 0, 0),
	BackgroundColor3 = Theme.border,
	BorderSizePixel = 0,
	ZIndex = 3,
}, Side)

local logoBox = newInst("Frame", {
	Size = UDim2.fromOffset(32, 32),
	Position = UDim2.fromOffset(12, 12),
	BackgroundColor3 = Theme.accent,
	BorderSizePixel = 0,
	ZIndex = 3,
}, Side)
round(logoBox, 8)
makeLabel(logoBox, "K", 16, Color3.new(1, 1, 1), FontsEnum.bold, {
	Size = UDim2.fromScale(1, 1),
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 4,
})
makeLabel(Side, "AHK SKIL", 14, Theme.text, FontsEnum.bold, {
	Size = UDim2.new(1, -56, 0, 16),
	Position = UDim2.fromOffset(52, 12),
	ZIndex = 3,
})
makeLabel(Side, "mobile  v2", 10, Theme.dim, FontsEnum.reg, {
	Size = UDim2.new(1, -56, 0, 12),
	Position = UDim2.fromOffset(52, 30),
	ZIndex = 3,
})

local Nav = newInst("ScrollingFrame", {
	Position = UDim2.fromOffset(0, 54),
	Size = UDim2.new(1, -1, 1, -58),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 2,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ZIndex = 3,
}, Side)
newInst("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, Nav)
newInst("UIPadding", {
	PaddingLeft = UDim.new(0, 8),
	PaddingRight = UDim.new(0, 8),
	PaddingBottom = UDim.new(0, 8),
}, Nav)

-- Area de conteudo
local Content = newInst("Frame", {
	Position = UDim2.fromOffset(SIDE_W, 0),
	Size = UDim2.new(1, -SIDE_W, 1, 0),
	BackgroundTransparency = 1,
	ZIndex = 2,
}, Main)

local Top = newInst("Frame", {
	Size = UDim2.new(1, 0, 0, 44),
	BackgroundTransparency = 1,
	ZIndex = 3,
}, Content)

local Pages = newInst("Frame", {
	Position = UDim2.fromOffset(0, 44),
	Size = UDim2.new(1, 0, 1, -44),
	BackgroundTransparency = 1,
	ZIndex = 2,
}, Content)

local DragArea = newInst("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3 }, Top)
do
	local dragging, startInput, startPos = false, nil, nil
	bind(DragArea.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, startInput, startPos = true, input.Position, Main.Position
			local conn
			conn = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					if conn then
						conn:Disconnect()
					end
				end
			end)
		end
	end)
	bind(UIS.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - startInput
			Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end)
end

-- Popup suspenso
local Overlay = newInst("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 100, Visible = false }, Gui)
local Catcher = newInst("TextButton", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Text = "",
	ZIndex = 100,
	AutoButtonColor = false,
}, Overlay)

local Pop = newInst("ScrollingFrame", {
	BackgroundColor3 = Theme.ctrl,
	BorderSizePixel = 0,
	ZIndex = 101,
	ScrollBarThickness = 2,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	Visible = false,
}, Overlay)
round(Pop, 8)
stroke(Pop, Theme.border)
local PopScale = newInst("UIScale", {}, Pop)
newInst("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, Pop)

local Popup = {}
function Popup.close()
	Overlay.Visible = false
	Pop.Visible = false
end
Catcher.MouseButton1Click:Connect(Popup.close)

function Popup.show(anchor, options, current, onPick, minWidth)
	for _, child in ipairs(Pop:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	local sc = MainScale.Scale
	PopScale.Scale = sc
	local ap, asz = anchor.AbsolutePosition, anchor.AbsoluteSize
	local wVis = math.max(asz.X, (minWidth or 0) * sc)
	local hLocal = math.min(#options * 26 + 4, 190)

	for idx, opt in ipairs(options) do
		local b = newInst("TextButton", {
			Size = UDim2.new(1, 0, 0, 26),
			BackgroundColor3 = Theme.sel,
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 102,
			LayoutOrder = idx,
		}, Pop)
		makeLabel(b, tostring(opt), 11, (opt == current) and Theme.accent2 or Theme.text, FontsEnum.med, {
			Size = UDim2.new(1, -14, 1, 0),
			Position = UDim2.fromOffset(8, 0),
			ZIndex = 103,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		bind(b.MouseEnter, function() b.BackgroundTransparency = 0 end)
		bind(b.MouseLeave, function() b.BackgroundTransparency = 1 end)
		b.MouseButton1Click:Connect(function()
			Popup.close()
			if onPick then
				onPick(opt, idx)
			end
		end)
	end

	Pop.Size = UDim2.fromOffset(wVis / sc, hLocal)
	local screen = Gui.AbsoluteSize
	local y = ap.Y + asz.Y + 4
	if y + hLocal * sc > screen.Y - 6 then
		y = math.max(6, ap.Y - hLocal * sc - 4)
	end
	local x = math.min(ap.X, screen.X - wVis - 6)
	Pop.Position = UDim2.fromOffset(math.max(6, x), y)
	Overlay.Visible = true
	Pop.Visible = true
end

-- ==========================================================
-- SISTEMA DE ABAS, SECOES E CONTROLES
-- ==========================================================
local Tabs, TabOrder = {}, {}
local Controls = {}
local navOrder = 0
local currentTab = nil
local SearchHook = nil

local function addCategory(name)
	navOrder = navOrder + 1
	makeLabel(Nav, string.upper(name), 10, Theme.cat, FontsEnum.bold, {
		Size = UDim2.new(1, 0, 0, 24),
		LayoutOrder = navOrder,
		ZIndex = 3,
		TextYAlignment = Enum.TextYAlignment.Bottom,
	})
end

local function setTab(name)
	Popup.close()
	local prev = Tabs[currentTab]
	if prev then
		for _, r in ipairs(prev.rows) do
			r.row.Visible = true
			r.sec.holder.Visible = true
		end
	end
	currentTab = name
	local activeBlue = Color3.fromRGB(70, 150, 255)
	for tabName, t in pairs(Tabs) do
		local isSelected = (tabName == name)
		t.page.Visible = isSelected
		tween(t.btn, 0.12, { BackgroundTransparency = 1, BackgroundColor3 = Theme.sel })
		t.stroke.Transparency = 1
		t.icon.TextColor3 = isSelected and activeBlue or Theme.dim
		if t.img then
			t.img.ImageColor3 = isSelected and activeBlue or Theme.dim
		end
		t.label.TextColor3 = isSelected and Theme.text or Theme.dim
	end
	if SearchHook then
		SearchHook()
	end
end

local Section = {}
Section.__index = Section

local function initValue(opts, kind)
	local saved = opts.key and Store.get(opts.key) or nil
	local val = (saved ~= nil) and saved or opts.default
	local shouldFire = (saved ~= nil and saved ~= opts.default) or (kind == "toggle" and opts.default == true and saved == nil)
	return val, shouldFire
end

local function callChange(opts, val)
	if opts.onChange then
		local ok, err = pcall(opts.onChange, val)
		if not ok then
			warn(("[AHK SKIL] %s: %s"):format(tostring(opts.label or opts.key), tostring(err)))
		end
	end
end

function Section:Row(labelText, h, reserve)
	self.n = self.n + 1
	local row = newInst("Frame", {
		Size = UDim2.new(1, 0, 0, h or 30),
		BackgroundTransparency = 1,
		LayoutOrder = self.n,
		ZIndex = 3,
	}, self.card)
	local lbl = nil
	if labelText then
		lbl = makeLabel(row, labelText, 12, Theme.text, FontsEnum.med, {
			Size = UDim2.new(1, -(reserve or 60), 1, 0),
			ZIndex = 4,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		self.tab.rows[#self.tab.rows + 1] = { row = row, text = string.lower(labelText), sec = self }
	end
	return row, lbl
end

function Section:Toggle(opts)
	local row = self:Row(opts.label, 30, 54)
	local track = newInst("TextButton", {
		Size = UDim2.fromOffset(38, 20),
		Position = UDim2.new(1, -38, 0.5, -10),
		BackgroundColor3 = Theme.off,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 4,
	}, row)
	round(track, 10)
	local knob = newInst("Frame", {
		Size = UDim2.fromOffset(14, 14),
		Position = UDim2.fromOffset(3, 3),
		BackgroundColor3 = Theme.text,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, track)
	round(knob, 7)

	local state = false
	local obj = { kind = "toggle" }

	local function render(anim)
		local col = state and Theme.accent or Theme.off
		local pos = state and UDim2.fromOffset(21, 3) or UDim2.fromOffset(3, 3)
		if anim then
			tween(track, 0.14, { BackgroundColor3 = col })
			tween(knob, 0.14, { Position = pos })
		else
			track.BackgroundColor3 = col
			knob.Position = pos
		end
	end

	function obj.apply(v)
		state = v and true or false
		render(false)
	end

	function obj.Set(v, fire)
		state = v and true or false
		render(true)
		if opts.key then
			Store.set(opts.key, state)
		end
		if fire ~= false then
			callChange(opts, state)
		end
	end

	function obj.Get()
		return state
	end

	track.MouseButton1Click:Connect(function()
		obj.Set(not state, true)
	end)

	local v, fire = initValue(opts, "toggle")
	obj.apply(v)
	if fire then
		task.defer(callChange, opts, state)
	end
	if opts.key then
		Controls[opts.key] = { Set = obj.Set, default = opts.default }
	end
	return obj
end

function Section:Slider(opts)
	local row = self:Row(opts.label, 30, 156)
	local step = opts.step or 1
	local box = newInst("TextBox", {
		Size = UDim2.fromOffset(46, 20),
		Position = UDim2.new(1, -46, 0.5, -10),
		BackgroundColor3 = Theme.ctrl,
		TextColor3 = Theme.text,
		Font = FontsEnum.med,
		TextSize = 11,
		ClearTextOnFocus = false,
		Text = "",
		ZIndex = 4,
	}, row)
	round(box, 5)
	stroke(box, Theme.border)

	local hit = newInst("TextButton", {
		Size = UDim2.fromOffset(98, 26),
		Position = UDim2.new(1, -152, 0.5, -13),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 4,
	}, row)

	local track = newInst("Frame", {
		Size = UDim2.new(1, 0, 0, 4),
		Position = UDim2.new(0, 0, 0.5, -2),
		BackgroundColor3 = Theme.off,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, hit)
	round(track, 2)

	local fill = newInst("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Theme.accent,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, track)
	round(fill, 2)

	local dot = newInst("Frame", {
		Size = UDim2.fromOffset(12, 12),
		Position = UDim2.new(0, -6, 0.5, -6),
		BackgroundColor3 = Theme.text,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, track)
	round(dot, 6)

	local value = opts.default
	local obj = { kind = "slider" }

	local function fmt(v)
		if step < 1 then
			return tostring(math.floor(v * 100 + 0.5) / 100)
		end
		return tostring(math.floor(v + 0.5))
	end

	local function snap(v)
		v = math.floor((v - opts.min) / step + 0.5) * step + opts.min
		return math.clamp(v, opts.min, opts.max)
	end

	local function render()
		local alpha = (value - opts.min) / (opts.max - opts.min)
		fill.Size = UDim2.fromScale(alpha, 1)
		dot.Position = UDim2.new(alpha, -6, 0.5, -6)
		box.Text = fmt(value)
	end

	function obj.apply(v)
		value = snap(tonumber(v) or opts.default)
		render()
	end

	function obj.Set(v, fire)
		value = snap(tonumber(v) or value)
		render()
		if opts.key then
			Store.set(opts.key, value)
		end
		if fire ~= false then
			callChange(opts, value)
		end
	end

	function obj.Get()
		return value
	end

	local dragging = false
	local function setFromX(x)
		local alpha = math.clamp((x - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
		obj.Set(opts.min + alpha * (opts.max - opts.min), true)
	end

	bind(hit.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			self.tab.page.ScrollingEnabled = false
			setFromX(input.Position.X)
			local conn
			conn = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
					self.tab.page.ScrollingEnabled = true
					if conn then
						conn:Disconnect()
					end
				end
			end)
		end
	end)

	bind(UIS.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFromX(input.Position.X)
		end
	end)

	box.FocusLost:Connect(function()
		local num = tonumber(box.Text:match("[%-%d%.]+"))
		if num then
			obj.Set(num, true)
		else
			render()
		end
	end)

	local v, fire = initValue(opts, "slider")
	obj.apply(v)
	if fire then
		task.defer(callChange, opts, value)
	end
	if opts.key then
		Controls[opts.key] = { Set = obj.Set, default = opts.default }
	end
	return obj
end

function Section:Dropdown(opts)
	local row = self:Row(opts.label, 30, 132)
	local btn = newInst("TextButton", {
		Size = UDim2.fromOffset(126, 22),
		Position = UDim2.new(1, -126, 0.5, -11),
		BackgroundColor3 = Theme.ctrl,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 4,
	}, row)
	round(btn, 6)
	stroke(btn, Theme.border)

	local cur = makeLabel(btn, "", 11, Theme.text, FontsEnum.med, {
		Size = UDim2.new(1, -22, 1, 0),
		Position = UDim2.fromOffset(8, 0),
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 5,
	})
	makeLabel(btn, "v", 10, Theme.dim, FontsEnum.bold, {
		Size = UDim2.fromOffset(14, 22),
		Position = UDim2.new(1, -16, 0, 0),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 5,
	})

	local value = opts.default
	local obj = { kind = "dropdown" }

	local function getList()
		return type(opts.options) == "function" and opts.options() or opts.options
	end

	function obj.apply(v)
		value = v
		cur.Text = tostring(v or "-")
	end

	function obj.Set(v, fire)
		value = v
		cur.Text = tostring(v or "-")
		if opts.key then
			Store.set(opts.key, value)
		end
		if fire ~= false then
			callChange(opts, value)
		end
	end

	function obj.Get()
		return value
	end

	btn.MouseButton1Click:Connect(function()
		local list = getList() or {}
		if #list == 0 then
			return
		end
		Popup.show(btn, list, value, function(v)
			obj.Set(v, true)
		end, 126)
	end)

	local v, fire = initValue(opts, "dropdown")
	obj.apply(v)
	if fire then
		task.defer(callChange, opts, value)
	end
	if opts.key then
		Controls[opts.key] = { Set = obj.Set, default = opts.default }
	end
	return obj
end

local KeyBinds = {}
local listeningKB = nil

function Section:Keybind(opts)
	local row = self:Row(opts.label, 30, 84)
	local pill = newInst("TextButton", {
		Size = UDim2.fromOffset(76, 22),
		Position = UDim2.new(1, -76, 0.5, -11),
		BackgroundColor3 = Color3.fromRGB(14, 14, 20),
		Text = "None",
		TextColor3 = Theme.text,
		Font = FontsEnum.med,
		TextSize = 11,
		AutoButtonColor = false,
		ZIndex = 4,
	}, row)
	round(pill, 11)
	stroke(pill, Theme.border)

	local value = nil
	local obj = { kind = "keybind", pill = pill }

	function obj.apply(v)
		if v == "" then
			v = nil
		end
		value = v
		pill.Text = v or "None"
	end

	function obj.Set(v, fire)
		obj.apply(v)
		if opts.key then
			Store.set(opts.key, value or "")
		end
		if fire ~= false then
			callChange(opts, value)
		end
	end

	function obj.Get()
		return value
	end

	pill.MouseButton1Click:Connect(function()
		listeningKB = obj
		pill.Text = "..."
	end)

	KeyBinds[#KeyBinds + 1] = { obj = obj, press = opts.onPress }

	local v = opts.key and Store.get(opts.key) or nil
	if v == nil then
		v = opts.default
	end
	obj.apply(v)
	if opts.key then
		Controls[opts.key] = { Set = obj.Set, default = opts.default }
	end
	return obj
end

function Section:Button(opts)
	local row = self:Row(nil, 28)
	local b = newInst("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = opts.primary and Theme.accent or Theme.ctrl,
		Text = opts.label,
		TextColor3 = Theme.text,
		Font = FontsEnum.bold,
		TextSize = 11,
		AutoButtonColor = false,
		ZIndex = 4,
	}, row)
	round(b, 6)
	if not opts.primary then
		stroke(b, Theme.border)
	end
	self.tab.rows[#self.tab.rows + 1] = { row = row, text = string.lower(opts.label), sec = self }

	b.MouseButton1Click:Connect(function()
		if opts.onClick then
			local ok, err = pcall(opts.onClick)
			if not ok then
				warn(("[AHK SKIL] %s: %s"):format(tostring(opts.label), tostring(err)))
			end
		end
	end)

	local obj = { btn = b }
	function obj.SetText(t) b.Text = t end
	function obj.SetColor(col) b.TextColor3 = col end
	return obj
end

function Section:Status(initialText, color)
	self.n = self.n + 1
	local lbl = makeLabel(self.card, initialText or "", 10, color or Theme.dim, FontsEnum.reg, {
		Size = UDim2.new(1, 0, 0, 14),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		LayoutOrder = self.n,
		ZIndex = 4,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	local obj = { label = lbl }
	function obj.Set(t, c)
		if lbl.Parent then
			lbl.Text = t
			lbl.TextColor3 = c or Theme.dim
		end
	end
	return obj
end

function Section:Custom(h)
	self.n = self.n + 1
	return newInst("Frame", {
		Size = UDim2.new(1, 0, 0, h),
		BackgroundTransparency = 1,
		LayoutOrder = self.n,
		ZIndex = 3,
	}, self.card)
end

-- ==========================================================
-- ICONES E CRIADOR DE ABAS
-- ==========================================================
local ICON_B64 = {
	cubo2 = "iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAYAAABXAvmHAAADW0lEQVR42u1aS2sUQRD+Zpxd1gfRgJFEbxIjigiCj70pKgmS4M1ADiIKelKUsB7Euyho8gMUkRwkd/GQYA7iRRDRkJNvAjl4ERTUzT6yn5caaDrduzuzPfuQLRh2Znq6qr6urq9qZ9cjiU4WHx0uXQD/K4ANACYAfJZjXO65F5IuD49kluQi18s7GfNc2nTp/D6SLxWHS8p5QTl/RXJ/OwHYRfKp4mCe5JohAmsakFmZ2zIAvSSntFUusbaUNCBToqtpADaSzMVwvBaQnOhODECK5HnZIqYtEVcKypbLi42USwA+yWGSK5akdCWqzhWx6TcCwCN5UqPEgiVBXcmaEmGK7VPVqLdaIfMA7AVwUK7LTajevhyhrQMAhsSX2IUsQ/KGlnylBFZf13tdbMfaQqaJ20jec8A+tdjoLsmtdfpkBZAnedHCBgMkZ+ooXFH3+4zoNrHfBZJ/ogAI5TvJMxY2GCL5IgYQ3fF50WVivxGN/eoGoHP8IsmjBjbwSB4juVQnxapjSxadIHnYwn6RI2BarT2W1RqTiJmcLWhRHbVEdZDkXJWoRgZga8SekOw3zEuTvKQkt8oshSp51U/ycR3bMTYAG2PcIdljmL+Z5G3luVtyT3+uR3TUy2wNA7Bx9jULzfXJYaLEqzFqizMAptbiF8lxkkGVwhOQPCfPxmkInQMwJelXkse1JPVJnpCxRhrCdb56lhdbcd52VQAUAWTkegTAvJwPA5iT81UA6Zg91bqeKHDciGUA/BW9KWUsJeDKADa1+2sVX1aYWkTTSdjrvtjqAkgIQKUNfa1EAeB3ymLbHP2ocHarJfThSxQAY/KZUfi72VLWCuNoFACfAGwH8FD4OxBllSbt9aLYTAN4JL58iLrXfwC4AmA3gGdKIVpNCEhFdIeF8LnYviy+xE7WbwDOAjgE4K2E1CWQcMXDVuSN2BoT287qwHsARwCcBrCsACk24HxRWfFl0Z0VW4kUMgJYADAoPyH9FuOViEDCfEqLjgnRuRA1qn4DDDELoA/ApLKK5RqMFY6H+TQJYIfoKreilVgFMA2gF8ADYY4t4ozejZZlLABwX+ZMA8i3Qy/0E0AOwE6hPdP3gUDGBgDclDkNi5fQXw2y8vnacu1MkgLQbae7ADpF/gFntr8LJ1+zsgAAAABJRU5ErkJggg==",
	blusa = "iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAYAAABXAvmHAAAE4klEQVR42u2ZW2hcVRSGv5nMtKlNiLENUtpGYxpFxAreklqkqVgQBPVJkZonieCTCIIWtRR9VwQVH/RBW61aEbX4UrD6YNQSbdFibNX0olWbGBPNpUmTmfl9mP/Q48lckxmlMgs2Jyezz9rr3/vfa6+1dkwS57PEOc+lBuC/lsQCvrkQuA24BRgHTgIH3aZL1LEU2AA8C1wMPAbss75pQJUEEAfq3C4CrgJuBNZ5sCb3+dmtlMEvAK4H1gArgW5gEvgFGAb+BM4CM0CmkKJYES+UsKEdQKsHugZottEZP6eBJ4G3gakSAHQB7wKr/D4D/AaMAGkbvx94C/ihEIhCK9AEbATuBm4FVkd+P+NZW+n3zaZBMQBLTMFVwAHgU6AduAtoC/XbBFwG7AL6gb/KAbAUuAfYYY4Gs70POGI6yTO/yTPa4lUaBuby6E0C1xrsLPAJ8KZ17Qce93iB9BjsduBVr0xRAE2ekR7P0jjwPvCRZ2wMiBlEkw3pMrW2epDDERBxz3wH0GsQS4AG0+ckcAL42PRcbbr2GNBWoA84Ns9RSIq26yQ9JOm0pClJT0taL6k+R9+EpG5JJ3ROdkrqkpSUFJPUIKlD0mZJz4f6DUnaLmmdpHhEb73HfErShPs+Yr3/sCHXCsx4qZuAz4F3gO/y0CIFfA28ADxoDt/nGfzQq9UOrDXFuv3dEPAcsNueJ5PDhgFgp53IvcAW//ZFMQo12Hhs3GABTuPNtceu8X5TY6N5HpVJ4BDwhr/5qYDbTQF/GGzKLV3KHugGbgbqgYlcH0UkYw7vtgeSV+Dh0O8/elX32vgBgynkw+uAS7y3zgBfuRUFcMqzfgNwuWnxvWcgnwg4bo+Sshc7YvocsCOot55jRXSF3e0au9JZr8RIKQD2Aqe9ClvM/xeB34sMOGc+y17qFXufdARoqWFC4KangUYDSpYSzE0a7aRDhyvKHDR4pg0qE2rlJB8Zu9RlBjGa6zCL5znclpmD5DsB/wVpBDq9n8aAo2ZGUQqlzNlmv7c68hz0Eqa8aUdL2OClShAoXupJTQHrgdtt43Ibf3b+ms8/nJDULKkvdOhMhf4ek7RNUqsPKhbZYta1zboDmfAzbVuac32fL6GZslscDYW/4Xyg1xu8EglR3Lp6rTt8Hg052NuTL9dIFDhEPgBWAHf6f7PeG4FrvQl4rQI0iltXWyisHvVZ0e/3g/kO00QBD3AKeMYuNOj7APBEyG1WSuZCY+wCXvLhNWtbZvPlBIkibmzCLZCj/iblc6ESNRlZV8q6vwV+rVZSnwg9kz6wFisx60qEcoaqVCXikc0cqyCFYpF8OV4NACoxhlmspMqhZq2wVQNQA1ADUANQA1Bu3JKpAvh4KP5SNQEkQ3XSmUgoXU5oEe6btq7AnmQ1AaQjaWA8R0JfTvIfvn/INUbFAYw7To+76NRSAfq0kC09ppy8DFcrFhLZy4Y+v3cCdzhrW6issI4NDqcHnEhV7Y5sEHjdA7YDj7pqcdhLH3NTAe4Hxa064GqyJfS1nKsKllXGiZV50R0jW6/fQfZGpTGSIyxEgkLaIeBl4LNIFlhRAMHm7XQl4UqyF35tCzR+BHiP7AXKN679zFX6ljKXJzpOtlI87v8tD+nKFNhbmYjP/5LsHUR/uZt3MStQCyVqAP5PAP4GzxV0WYYsZaMAAAAASUVORK5CYII=",
	espadas = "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",
	mira = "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",
	pasta = "iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAYAAABXAvmHAAADeUlEQVR42u2aO4yMURTHf/fO7iIeBSGh0CgUIlQiEUIQNJRUolEo1BIJCiQSShUNLYVQsOsdzxDiTQQdIsLGc5ddc/8K58o12RnfPL9P4iY3mW/3zp3zP+d/njNOEv/y8vzjq6vi2TV4j/IGEC0RmrinnAcQJ8kngo8FRpkgWawRgA8VFlSnLRCAWcBOYB4wpo73l4E3wDFgL/Cl0yCcpNnARWBik3fdBlYA/QYidArABWAxMAR0N+jAP4Ae4Dyw3HwqtMASygJgyKjkmvywYVPAfmBzi8N8qAWglXz9YcrYARw0q6oBrTvgO/A1ARI6ASAV4IsBaNSpB4GbwHbgYbV72gEgRqdSi+76ACwAnowUHJoFoDZn5yFgNHACWGNKKbcCQLykRGdWPzDdfOIPKnU1SY+ycb1diSv60yerEAaSaKlGAAQT/ppFmavA2w4krZBEJCXWD/VQKGp+G7Ar+fu4FuSQegpPZxFqsB4LROF32e4CtgDrgKlJwnFtpJKS14PAUWBrFgsEE/AxMMeAHAFWF6CfOdCVkX8eOGSZdqMJ36oSpBmLbMgCoGQgTtnz+sSZ82pJo9K++wzad8BT4BEwzWjkc+6nYx66lgUAwDkz2XJreMo5UafSAsd9xnI20mdl3k28fbYHvgF9PsPB98Blq0kWFWAcE1lxF3jmM/DsKvAZmG8+EHIGEK1/Jqsme41zq5ocvdDiLu10LQCyGD9sBwUsa3O2pY6c9NqGCFUBRC0/AF4AM4DZBeL/RSsnSj4Dz5yNS7otExchfJ6Mzz5D+JQByHvJsv+gWQAg+L/w7AYw3nrSTnZgtehzC3gVJxW+xsFLliwWApOSsiLv8NmbssTX4Fk8WJTwGa3fl8rja/AsOvDSgkQfZxHxfmoRX4U+t80HZgEzk7IiTwDi1+x12HKUqlkgDZ8r7Uw5Z/o42ydHCpeq4JlGCJ+uAOHzE3Clok773RKGhGevgDsWeeYVhP8euA68qxz0enNYb2BKwGFDuASYUIDmJVTQ509lSlon6bmkl5L2SeqRhKSzksqShiWFnPaQfq33kqZIcraJO77okTQm+cduFWcNSFplcpVS4SXhJMWJbzcwF9gErLU5ZJ7c/2y83wPcq/Ylh7O5ljMAk80XPuYofBzoDlgp89dvaCjwimE9tPunBu2e/5AVgP7/WqXD6yfEEn+zKVpylwAAAABJRU5ErkJggg==",
	raio = "iVBORw0KGgoAAAANSUhEUgAAADAAAAAwCAYAAABXAvmHAAAECElEQVR42s2aSYhcVRSG//eq49SmlSjGAYNiwAFcSG8SVBTBYeGEiEEhEFSSjTggiulAFnHjRkVcGggmCO5cBSMkCwPOAxKwRYzgACa2GlHI0Omq+tyci4dLVde9b6jUhUe9d6vee99/77nnnHu6C0AT3jqS+pIC6D2StkmalbS9mGABMfhdkp4zAaEtTKKAGPxeSc9Lut2ukdSTNCXpaQGTcBRAJ+p7EDjI/60HLNknwGZAkwZeAA8DH0fg4ehb3yb7/dSkgHeAR4HPI/CuO+/b9YYAfyZmIAZfAWwEvnbgXWcmuPNF4AF3n8YpoAgjZsc5wOPAoWXAPfxx4O4YfhwCYvDzgC3A/AhwnPn8A9w2CL5NATH4+cBTwPcJ4B7+L2Cdt/m2BcTgFwDPAocTwT38UeCm5eCbFBCDrwJeAH7KAPfwvwA3jIJvQkAMfjEwB/yaCY4FKWy21qbA1xEQg18KbAd+i4D6pLUAPw+scbFBTQsoowdfDrwM/F4R3MN/YwORDJ8rwD90DfAK8GcNcA//GXBRLnyOgMI+rwZeBf6uCe7hD5q3yoZPFVDaMQf82wC4j7AHgGn3nuz1OGo/UFpuvlrSUes7LWmFpKJivt+znH+/pDvtHYX1Z7dyxPd9+80xSW9b31nWX7WVtilZK+kxe1YQld8S7T+sgWeAk5ENV2ne9HYCM6l+v44XCjY669Lfbo110HeR91vg5mjNqY04EEboXODNASkANbzRErB1wLsaj8Te1T0EHGnIK4V79wFXpbrVJlKJK4G9Q+w716TCbCwAj0QxqJVkzo/Qiw6gX8OkvDnuMAFl1TiQ6haDH5+VdEDSjH1XNVYsSjpb0ilJF9p14WpFyXEgyRO78w2Spq2vqBjkMPgTkrZa4CwHwafGgVFrIUzvWzXMpxftGXYD17a9Bkr38N0Vg1svsvn3gfVD1lijAko3+u/ay09X9DhYQeu+CLxsKw6UrsTxXiZ8DP6D1YfKKlG46o4sFKb2ZsJ7U1kAXgJW5phLU7nQNLA/A97nSyeA14DL6oLnCggvmQE+TFywsWfZA1wf5TpF3ZJODvwq4JME+Niz7HOZZnhe0VQxLRX+EuCrEfDxAv0CuL+KZ2lKQMeVTg4tAx+DHwaecPeXbYCPEtBx5ZPvloH3pvKH5fMrm1qgVQWENPkaV5RdGuFZXreZGhv4MAEB/jrg5wGjHHuWd1wRtjHPUlVAgL/R1Ti7QzzLB8AtbXmWKgKm3IZ9ITITbz5f2p8/W/UsuQIC/DrgmIP3I/4j8OS4PEuVGbjVlQ0XI88y5+o2Y12gqQLucPBhgZ4C3gCumFRwL+ajyD3uOdOeJecoJe2SdFzSp1Zs3Shp3v6ZopDUHbofnYD2H/LT45ZDLB/zAAAAAElFTkSuQmCC",
	tinta = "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",
	cubo = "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",
	foguete = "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",
}

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local function b64decode(data)
	local rev = {}
	for i = 1, #B64 do
		rev[B64:sub(i, i)] = i - 1
	end
	local out, buf, bits = {}, 0, 0
	for ch in data:gmatch(".") do
		local v = rev[ch]
		if v then
			buf = buf * 64 + v
			bits = bits + 6
			if bits >= 8 then
				bits = bits - 8
				local byte = math.floor(buf / (2 ^ bits))
				buf = buf - byte * (2 ^ bits)
				out[#out + 1] = string.char(byte)
			end
		end
	end
	return table.concat(out)
end

local ICON_ASSET = {}
local function loadIcons()
	if not (writefile and getcustomasset) then
		return
	end
	pcall(makefolder, DIR)
	pcall(makefolder, DIR .. "/icons")
	for name, b64 in pairs(ICON_B64) do
		pcall(function()
			local path = DIR .. "/icons/" .. name .. ".png"
			if not (isfile and isfile(path)) then
				writefile(path, b64decode(b64))
			end
			local asset = getcustomasset(path)
			if type(asset) == "string" and asset ~= "" then
				ICON_ASSET[name] = asset
			end
		end)
	end
end
pcall(loadIcons)

local function addTab(name, iconChar, iconKey)
	navOrder = navOrder + 1
	local btn = newInst("TextButton", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = Theme.sel,
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = navOrder,
		ZIndex = 3,
	}, Nav)
	round(btn, 7)
	local st = stroke(btn, Theme.accent, 1, 1)

	local ic = makeLabel(btn, iconChar or "*", 13, Theme.dim, FontsEnum.bold, {
		Size = UDim2.fromOffset(20, 30),
		Position = UDim2.fromOffset(8, 0),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 4,
	})

	local img = nil
	if iconKey and ICON_ASSET[iconKey] then
		ic.Visible = false
		img = newInst("ImageLabel", {
			Size = UDim2.fromOffset(16, 16),
			Position = UDim2.fromOffset(10, 7),
			BackgroundTransparency = 1,
			Image = ICON_ASSET[iconKey],
			ImageColor3 = Theme.dim,
			ZIndex = 4,
		}, btn)
	end

	local lb = makeLabel(btn, name, 12, Theme.dim, FontsEnum.med, {
		Size = UDim2.new(1, -36, 1, 0),
		Position = UDim2.fromOffset(34, 0),
		ZIndex = 4,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})

	local page = newInst("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Theme.accent,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
		ZIndex = 2,
	}, Pages)
	newInst("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, page)
	newInst("UIPadding", {
		PaddingTop = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 14),
		PaddingLeft = UDim.new(0, 12),
		PaddingRight = UDim.new(0, 14),
	}, page)

	local wrap = newInst("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, page)
	newInst("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Top,
	}, wrap)

	local cols = {}
	for ci = 1, 2 do
		local col = newInst("Frame", {
			Size = UDim2.new(0.5, -6, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = ci,
		}, wrap)
		newInst("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, col)
		cols[ci] = col
	end

	local tab = {
		name = name,
		btn = btn,
		stroke = st,
		icon = ic,
		img = img,
		label = lb,
		page = page,
		cols = cols,
		rows = {},
		secN = 0,
	}

	function tab:Section(colIdx, title)
		self.secN = self.secN + 1
		local holder = newInst("Frame", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = self.secN,
		}, cols[colIdx])
		newInst("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, holder)
		makeLabel(holder, string.upper(title), 10, Theme.cat, FontsEnum.bold, {
			Size = UDim2.new(1, 0, 0, 14),
			LayoutOrder = 0,
			ZIndex = 3,
		})
		local card = newInst("Frame", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Theme.card,
			BackgroundTransparency = 0.1,
			BorderSizePixel = 0,
			LayoutOrder = 1,
			ZIndex = 3,
		}, holder)
		round(card, 8)
		stroke(card, Theme.border)
		newInst("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, card)
		newInst("UIPadding", {
			PaddingTop = UDim.new(0, 6),
			PaddingBottom = UDim.new(0, 6),
			PaddingLeft = UDim.new(0, 10),
			PaddingRight = UDim.new(0, 10),
		}, card)
		return setmetatable({ card = card, holder = holder, tab = self, n = 0 }, Section)
	end

	Tabs[name] = tab
	TabOrder[#TabOrder + 1] = name
	btn.MouseButton1Click:Connect(function()
		setTab(name)
	end)
	return tab
end

-- ==========================================================
-- BARRA SUPERIOR, BUSCA, PERFIS E BOTAO FLUTUANTE
-- ==========================================================
local profBtn = newInst("TextButton", {
	Size = UDim2.fromOffset(150, 28),
	Position = UDim2.fromOffset(12, 8),
	BackgroundColor3 = Theme.ctrl,
	Text = "",
	AutoButtonColor = false,
	ZIndex = 4,
}, Top)
round(profBtn, 7)
stroke(profBtn, Theme.border)

local profLbl = makeLabel(profBtn, "", 11, Theme.text, FontsEnum.med, {
	Size = UDim2.new(1, -26, 1, 0),
	Position = UDim2.fromOffset(10, 0),
	TextTruncate = Enum.TextTruncate.AtEnd,
	ZIndex = 5,
})
makeLabel(profBtn, "v", 10, Theme.dim, FontsEnum.bold, {
	Size = UDim2.fromOffset(14, 28),
	Position = UDim2.new(1, -18, 0, 0),
	TextXAlignment = Enum.TextXAlignment.Center,
	ZIndex = 5,
})

local editBtn = newInst("TextButton", {
	Size = UDim2.fromOffset(28, 28),
	Position = UDim2.fromOffset(168, 8),
	BackgroundColor3 = Theme.ctrl,
	Text = "",
	AutoButtonColor = false,
	ZIndex = 4,
}, Top)
round(editBtn, 7)
stroke(editBtn, Theme.border)
do
	local pen = newInst("Frame", {
		Size = UDim2.fromOffset(4, 13),
		Position = UDim2.new(0.5, -2, 0.5, -7),
		BackgroundColor3 = Theme.text,
		BorderSizePixel = 0,
		Rotation = 45,
		ZIndex = 5,
	}, editBtn)
	round(pen, 1)
	newInst("Frame", {
		Size = UDim2.fromOffset(4, 3),
		Position = UDim2.new(0.5, -9, 0.5, 5),
		BackgroundColor3 = Theme.accent2,
		BorderSizePixel = 0,
		Rotation = 45,
		ZIndex = 5,
	}, editBtn)
end

local renameBox = newInst("TextBox", {
	Size = UDim2.fromOffset(150, 28),
	Position = UDim2.fromOffset(12, 8),
	BackgroundColor3 = Theme.ctrl,
	TextColor3 = Theme.text,
	Font = FontsEnum.med,
	TextSize = 11,
	ClearTextOnFocus = false,
	Text = "",
	Visible = false,
	ZIndex = 6,
}, Top)
round(renameBox, 7)
stroke(renameBox, Theme.accent)

local searchBox = newInst("TextBox", {
	Size = UDim2.fromOffset(132, 28),
	Position = UDim2.new(1, -200, 0, 8),
	BackgroundColor3 = Theme.ctrl,
	TextColor3 = Theme.text,
	PlaceholderText = "Buscar...",
	PlaceholderColor3 = Theme.dim,
	Font = FontsEnum.med,
	TextSize = 11,
	ClearTextOnFocus = false,
	Text = "",
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 4,
}, Top)
round(searchBox, 7)
stroke(searchBox, Theme.border)
newInst("UIPadding", { PaddingLeft = UDim.new(0, 28) }, searchBox)
do
	local lens = newInst("Frame", {
		Size = UDim2.fromOffset(9, 9),
		Position = UDim2.new(1, -(200 - 10), 0, 14),
		BackgroundTransparency = 1,
		ZIndex = 5,
	}, Top)
	round(lens, 5)
	stroke(lens, Theme.dim, 1.5)
	newInst("Frame", {
		Size = UDim2.fromOffset(5, 1.6),
		Position = UDim2.new(1, -(200 - 17), 0, 24),
		BackgroundColor3 = Theme.dim,
		BorderSizePixel = 0,
		Rotation = 45,
		ZIndex = 5,
	}, Top)
end

local function topIconBtn(text, xRight, cb, color)
	local b = newInst("TextButton", {
		Size = UDim2.fromOffset(26, 28),
		Position = UDim2.new(1, -xRight, 0, 8),
		BackgroundTransparency = 1,
		Text = text,
		TextColor3 = color or Theme.dim,
		Font = FontsEnum.bold,
		TextSize = 14,
		ZIndex = 4,
	}, Top)
	b.MouseButton1Click:Connect(cb)
	return b
end

local minimized = false
topIconBtn("-", 62, function()
	minimized = not minimized
	Pages.Visible = not minimized
	Side.Visible = not minimized
	Main.Size = minimized and UDim2.fromOffset(WIN_W, 44) or UDim2.fromOffset(WIN_W, WIN_H)
end)
topIconBtn("X", 34, function()
	Main.Visible = false
end, Theme.bad)

local function applySearch()
	local q = string.lower(trim(searchBox.Text))
	local tab = Tabs[currentTab]
	if not tab then
		return
	end
	local secVisible = {}
	for _, r in ipairs(tab.rows) do
		local show = (q == "") or (string.find(r.text, q, 1, true) ~= nil)
		r.row.Visible = show
		if show then
			secVisible[r.sec] = true
		end
	end
	for _, r in ipairs(tab.rows) do
		r.sec.holder.Visible = (q == "") or (secVisible[r.sec] == true)
	end
end
bind(searchBox:GetPropertyChangedSignal("Text"), applySearch)
SearchHook = applySearch

local function refreshProfile()
	profLbl.Text = "Perfil: " .. Store.current
end

local function loadProfile(name)
	Store.current = name
	Store.dirty = true
	for key, ctl in pairs(Controls) do
		local val = Store.get(key)
		if val == nil then
			val = ctl.default
		end
		pcall(ctl.Set, val, true)
	end
	refreshProfile()
	Log("perfil: " .. name)
end

profBtn.MouseButton1Click:Connect(function()
	local opts = {}
	for _, n in ipairs(Store.order) do
		opts[#opts + 1] = n
	end
	opts[#opts + 1] = "+ Novo perfil"
	Popup.show(profBtn, opts, Store.current, function(pick)
		if pick == "+ Novo perfil" then
			local nm = "Perfil " .. (#Store.order + 1)
			Store.profiles[nm] = {}
			Store.order[#Store.order + 1] = nm
			loadProfile(nm)
		else
			loadProfile(pick)
		end
	end, 150)
end)

editBtn.MouseButton1Click:Connect(function()
	renameBox.Text = Store.current
	renameBox.Visible = true
	renameBox:CaptureFocus()
end)

renameBox.FocusLost:Connect(function()
	renameBox.Visible = false
	local nm = trim(renameBox.Text):sub(1, 18)
	if nm ~= "" and nm ~= Store.current and not Store.profiles[nm] then
		Store.profiles[nm] = Store.profiles[Store.current]
		Store.profiles[Store.current] = nil
		for i, n in ipairs(Store.order) do
			if n == Store.current then
				Store.order[i] = nm
			end
		end
		Store.current = nm
		Store.dirty = true
		refreshProfile()
	end
end)
refreshProfile()

bind(UIS.InputBegan, function(input)
	if input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end
	if listeningKB then
		local target = listeningKB
		listeningKB = nil
		if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace then
			target.Set(nil, false)
		else
			target.Set(input.KeyCode.Name, true)
		end
		return
	end
	if UIS:GetFocusedTextBox() then
		return
	end
	for _, kb in ipairs(KeyBinds) do
		local boundKey = kb.obj.Get()
		if boundKey and boundKey == input.KeyCode.Name and kb.press then
			pcall(kb.press)
		end
	end
end)

local OpenBtn = newInst("ImageButton", {
	Size = UDim2.fromOffset(42, 42),
	Position = UDim2.fromScale(0.03, 0.2),
	BackgroundColor3 = Color3.fromRGB(14, 14, 18),
	Image = "",
	ScaleType = Enum.ScaleType.Crop,
	AutoButtonColor = false,
	ZIndex = 60,
}, Gui)
round(OpenBtn, 21)
stroke(OpenBtn, Color3.fromRGB(235, 235, 245), 1.6)

task.spawn(function()
	local ok, asset = pcall(function()
		if not (isfile and isfile("ahk_btn.jpg")) then
			writefile("ahk_btn.jpg", game:HttpGet(ASSETS.BTN))
		end
		return getcustomasset("ahk_btn.jpg")
	end)
	if ok and asset and OpenBtn.Parent then
		OpenBtn.Image = asset
	end
end)

makeDrag(OpenBtn, function()
	Main.Visible = not Main.Visible
	Popup.close()
end)

-- ==========================================================
-- INFRAESTRUTURA DE ENTRADA, GATILHOS E EQUIPAMENTO
-- ==========================================================
local Cfg = {
	sendMode = "Auto",
	waitEquip = 0.12,
	soruWait = 0.12,
	faceCam = false,
}

local Lock = { busy = false, busyAt = 0, lastInput = 0, quietUntil = 0 }
function Lock.acquire()
	if Lock.busy and os.clock() - Lock.busyAt > 10 then
		Lock.busy = false
	end
	if Lock.busy then
		return false
	end
	Lock.busy = true
	Lock.busyAt = os.clock()
	return true
end

function Lock.release(quiet)
	Lock.busy = false
	Lock.quietUntil = os.clock() + (quiet or 0.8)
end

local Synth = { n = 0 }
function Synth.begin()
	Synth.n = Synth.n + 1
end
function Synth.finish()
	task.delay(0.3, function()
		Synth.n = math.max(0, Synth.n - 1)
	end)
end
function Synth.active()
	return Synth.n > 0
end

bind(UIS.InputBegan, function()
	if not Synth.active() then
		Lock.lastInput = os.clock()
	end
end)

local Triggers = { handlers = {}, last = {} }
function Triggers.on(fn)
	Triggers.handlers[#Triggers.handlers + 1] = fn
end

function Triggers.fire(name, src)
	if Synth.active() then
		return
	end
	local now = os.clock()
	if Triggers.last[name] and now - Triggers.last[name] < (name == "Soru" and 1.0 or 0.25) then
		return
	end
	Triggers.last[name] = now
	Log(("gatilho %s (%s)"):format(name, tostring(src)))
	for _, h in ipairs(Triggers.handlers) do
		task.spawn(function()
			local ok, err = pcall(h, name, src)
			if not ok then
				Log(("erro no gatilho %s: %s"):format(name, tostring(err)))
			end
		end)
	end
end

local TRIGGER_KEY = {
	Z = true, X = true, C = true, V = true, F = true,
	One = true, Two = true, Three = true, Four = true,
}

bind(UIS.InputBegan, function(input)
	if input.UserInputType ~= Enum.UserInputType.Keyboard or UIS:GetFocusedTextBox() then
		return
	end
	local keyName = input.KeyCode.Name
	if TRIGGER_KEY[keyName] then
		Triggers.fire(keyName, "tecla")
	end
end)

local Remotes = { recent = {} }
genv.AHKSkilOnRemote = function(a1, a2, a3)
	genv.AHKSkilLast = a1
	for _, v in ipairs({ a1, a2, a3 }) do
		if type(v) == "string" then
			local low = string.lower(v)
			if low:find("soru", 1, true) or low:find("flash", 1, true) then
				Triggers.fire("Soru", "remote")
				break
			end
		end
	end
	local seen = false
	for _, v in ipairs(Remotes.recent) do
		if v == a1 then
			seen = true
			break
		end
	end
	if not seen then
		Remotes.recent[#Remotes.recent + 1] = a1
		while #Remotes.recent > 6 do
			table.remove(Remotes.recent, 1)
		end
	end
	if string.upper(a1) == "F" then
		Triggers.fire("F", "remote")
	end
end

if hookmetamethod and getnamecallmethod and not genv.AHKSkilHook4 then
	pcall(function()
		local oldNamecall
		oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
			if getnamecallmethod() == "FireServer" then
				local a1, a2, a3 = ...
				local fn = genv.AHKSkilOnRemote
				if fn and typeof(a1) == "string" then
					task.defer(fn, a1, a2, a3)
				end
				local rw = genv.AHKSkilRewrite
				if rw then
					local packed = table.pack(...)
					if rw(packed) then
						return oldNamecall(self, table.unpack(packed, 1, packed.n))
					end
				end
			end
			return oldNamecall(self, ...)
		end)
		genv.AHKSkilHook4 = true
	end)
end

local SKILL_NAMES = { "Z", "X", "C", "V", "F", "Soru", "One", "Two", "Three", "Four" }
local SKILL_CANON = {}
for _, n in ipairs(SKILL_NAMES) do
	SKILL_CANON[string.lower(n)] = n
end
SKILL_CANON["1"], SKILL_CANON["2"], SKILL_CANON["3"], SKILL_CANON["4"] = "One", "Two", "Three", "Four"

local Skills = { slots = {}, conns = {}, onSlotChange = nil }
for _, n in ipairs(SKILL_NAMES) do
	Skills.slots[n] = { obj = nil, auto = false }
end

local function attachSlot(name)
	if Skills.conns[name] then
		for _, c in ipairs(Skills.conns[name]) do
			c:Disconnect()
		end
	end
	Skills.conns[name] = {}
	local o = Skills.slots[name] and Skills.slots[name].obj
	if not o then
		return
	end
	local function fire()
		Triggers.fire(name, "botão")
	end
	Skills.conns[name][#Skills.conns[name] + 1] = o.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then
			fire()
		end
	end)
	if o:IsA("GuiButton") then
		Skills.conns[name][#Skills.conns[name] + 1] = o.Activated:Connect(fire)
		Skills.conns[name][#Skills.conns[name] + 1] = o.MouseButton1Down:Connect(fire)
	end
end

local AUTO_KEYS = { Z = true, X = true, C = true, V = true, F = true }
local function guiShown(o)
	local cur = o
	while cur and cur ~= PlayerGui do
		if cur:IsA("GuiObject") and not cur.Visible then
			return false
		end
		if cur:IsA("ScreenGui") and not cur.Enabled then
			return false
		end
		cur = cur.Parent
	end
	return o.AbsoluteSize.X > 0 and o.AbsoluteSize.Y > 0
end

local function isUseText(t)
	t = string.lower(trim(t or ""))
	return t == "usar" or t == "use" or t == "utilizar" or t == "click" or t == "tap"
end

local lastAutoScan = 0
function Skills.autoScan()
	local now = os.clock()
	if now - lastAutoScan < 0.25 then
		return
	end
	lastAutoScan = now

	local main = PlayerGui:FindFirstChild("Main")
	local sk = main and main:FindFirstChild("Skills")
	if sk then
		local foundAny = false
		for _, wf in ipairs(sk:GetChildren()) do
			if wf:IsA("GuiObject") and wf.Visible then
				for key in pairs(AUTO_KEYS) do
					local b = wf:FindFirstChild(key)
					if b and b:IsA("GuiButton") then
						local s = Skills.slots[key]
						if s.obj ~= b then
							s.obj, s.auto = b, true
							attachSlot(key)
							if Skills.onSlotChange then
								Skills.onSlotChange(key)
							end
						end
						foundAny = true
					end
				end
			end
		end
		if foundAny then
			return
		end
	end

	local labels, useBtns = {}, {}
	for _, d in ipairs(PlayerGui:GetDescendants()) do
		if not d:IsDescendantOf(Gui) then
			if d:IsA("TextLabel") or d:IsA("TextButton") then
				local t = trim(d.Text or "")
				local key = t:match("^%[(%u)%]$")
				if key and AUTO_KEYS[key] and guiShown(d) then
					labels[key] = labels[key] or {}
					table.insert(labels[key], d)
				end
				if d:IsA("TextButton") and isUseText(t) and guiShown(d) then
					useBtns[#useBtns + 1] = d
				end
			end
		end
	end

	for key, list in pairs(labels) do
		local s = Skills.slots[key]
		local best, bestD = nil, 1e9
		for _, lb in ipairs(list) do
			local ly = lb.AbsolutePosition.Y + lb.AbsoluteSize.Y / 2
			if lb:IsA("GuiButton") then
				best, bestD = lb, 0
			else
				for _, b in ipairs(useBtns) do
					local by = b.AbsolutePosition.Y + b.AbsoluteSize.Y / 2
					local dy = math.abs(by - ly)
					if dy < 44 and dy < bestD then
						best, bestD = b, dy
					end
				end
				if not best then
					local anc = lb.Parent
					for _ = 1, 3 do
						if anc and anc ~= PlayerGui then
							for _, c in ipairs(anc:GetDescendants()) do
								if c:IsA("GuiButton") and guiShown(c) then
									best, bestD = c, 30
									break
								end
							end
							if best then
								break
							end
							anc = anc.Parent
						end
					end
				end
			end
		end
		if best and s.obj ~= best then
			s.obj, s.auto = best, true
			attachSlot(key)
			if Skills.onSlotChange then
				Skills.onSlotChange(key)
			end
		end
	end
end

task.spawn(function()
	while Alive do
		pcall(Skills.autoScan)
		task.wait(1.2)
	end
end)

onCleanup(function()
	for _, n in ipairs(SKILL_NAMES) do
		for _, c in ipairs(Skills.conns[n] or {}) do
			c:Disconnect()
		end
	end
end)

local VK = {
	Z = 0x5A, X = 0x58, C = 0x43, V = 0x56, F = 0x46,
	One = 0x31, Two = 0x32, Three = 0x33, Four = 0x34,
}

function Skills.pressKey(name, hold, viaExecutor)
	if viaExecutor then
		if keypress and keyrelease and VK[name] then
			keypress(VK[name])
			task.wait((hold and hold > 0) and hold or 0.05)
			keyrelease(VK[name])
			return true
		end
		return false
	end
	local kc = Enum.KeyCode[name]
	if not kc or not VK[name] then
		return false
	end
	VIM:SendKeyEvent(true, kc, false, game)
	task.wait((hold and hold > 0) and hold or 0.05)
	VIM:SendKeyEvent(false, kc, false, game)
	return true
end

local function fireSig(sig)
	local did = false
	if getconnections then
		local ok, cs = pcall(getconnections, sig)
		if ok and type(cs) == "table" then
			for _, c in ipairs(cs) do
				pcall(function() c:Fire() end)
				did = true
			end
		end
	end
	if not did and firesignal then
		did = pcall(firesignal, sig)
	end
	return did
end

function Skills.canSignal()
	return (getconnections ~= nil) or (firesignal ~= nil)
end

function Skills.pressObj(obj, hold, method)
	if method == "Sinal" then
		if not Skills.canSignal() then
			return false
		end
		fireSig(obj.MouseButton1Down)
		task.wait((hold and hold > 0) and hold or 0.04)
		fireSig(obj.MouseButton1Up)
		fireSig(obj.Activated)
		fireSig(obj.MouseButton1Click)
		return true
	end
	local inset = Vector2.new(0, 0)
	local sg = obj:FindFirstAncestorOfClass("ScreenGui")
	if sg and not sg.IgnoreGuiInset then
		inset = GuiService:GetGuiInset()
	end
	local c = obj.AbsolutePosition + obj.AbsoluteSize / 2 + inset
	VIM:SendMouseButtonEvent(c.X, c.Y, 0, true, game, 0)
	task.wait((hold and hold > 0) and hold or 0.05)
	VIM:SendMouseButtonEvent(c.X, c.Y, 0, false, game, 0)
	return true
end

function Skills.press(name, hold)
	Synth.begin()
	local ok, res = pcall(function()
		local mode = Cfg.sendMode
		local s = Skills.slots[name]
		local obj = s and s.obj
		if obj and not obj:IsDescendantOf(PlayerGui) then
			obj = nil
		end
		if not obj and Skills.autoScan then
			Skills.autoScan()
			obj = s and s.obj
		end
		if mode == "Executor" then
			return Skills.pressKey(name, hold, true)
		end
		if mode == "Tecla" then
			return Skills.pressKey(name, hold, false)
		end
		if mode == "Sinal" and obj then
			return Skills.pressObj(obj, hold, "Sinal")
		end
		if obj and Skills.canSignal() then
			return Skills.pressObj(obj, hold, "Sinal")
		end
		if obj then
			return Skills.pressObj(obj, hold, "Toque")
		end
		return Skills.pressKey(name, hold, false)
	end)
	Synth.finish()
	if not ok then
		Log(("erro ao apertar %s: %s"):format(name, tostring(res)))
		return false
	end
	if not res then
		Log(name .. ": botão não encontrado na tela (abra o painel de skills da arma)")
	end
	return res
end

local function overRect(frame, pt)
	if not frame.Visible then
		return false
	end
	local fp, fs = frame.AbsolutePosition, frame.AbsoluteSize
	return pt.X >= fp.X and pt.X <= fp.X + fs.X and pt.Y >= fp.Y and pt.Y <= fp.Y + fs.Y
end

function Skills.clickCenter()
	local cam = Workspace.CurrentCamera
	local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
	local spots = { Vector2.new(0.5, 0.5), Vector2.new(0.5, 0.2), Vector2.new(0.8, 0.5), Vector2.new(0.2, 0.5) }
	for _, sp in ipairs(spots) do
		local pt = Vector2.new(vp.X * sp.X, vp.Y * sp.Y)
		if not overRect(Main, pt) then
			Synth.begin()
			pcall(function()
				VIM:SendMouseButtonEvent(pt.X, pt.Y, 0, true, game, 0)
				task.wait(0.03)
				VIM:SendMouseButtonEvent(pt.X, pt.Y, 0, false, game, 0)
			end)
			Synth.finish()
			return true
		end
	end
	return false
end

local function equipWhere(pred)
	local ch = LocalPlayer.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not hum then
		return false, false
	end
	for _, t in ipairs(ch:GetChildren()) do
		if t:IsA("Tool") and pred(t) then
			return true, false
		end
	end
	local bp = LocalPlayer:FindFirstChild("Backpack")
	if bp then
		for _, t in ipairs(bp:GetChildren()) do
			if t:IsA("Tool") and pred(t) then
				hum:EquipTool(t)
				task.wait(Cfg.waitEquip)
				return true, true
			end
		end
	end
	return false, false
end

local function equipByName(match)
	match = string.lower(match)
	return equipWhere(function(t)
		return string.find(string.lower(t.Name), match, 1, true) ~= nil
	end)
end

local function equipByTip(tip)
	return equipWhere(function(t)
		return t.ToolTip == tip
	end)
end

local TIP_OF = {
	melee = "Melee", soco = "Melee",
	fruit = "Blox Fruit", fruta = "Blox Fruit",
	sword = "Sword", espada = "Sword",
	gun = "Gun", arma = "Gun",
}

local function equipSmart(what)
	local tip = TIP_OF[string.lower(what)]
	if tip then
		return equipByTip(tip)
	end
	return equipByName(what)
end

local function portalEquipped()
	local ch = LocalPlayer.Character
	if not ch then
		return false
	end
	for _, t in ipairs(ch:GetChildren()) do
		if t:IsA("Tool") and string.find(string.lower(t.Name), "portal", 1, true) then
			return true
		end
	end
	return false
end

local function heldTool()
	local ch = LocalPlayer.Character
	for _, t in ipairs(ch and ch:GetChildren() or {}) do
		if t:IsA("Tool") then
			return t
		end
	end
	return nil
end

local function heldToolName()
	local t = heldTool()
	return t and t.Name or "nenhuma"
end

local function getPing()
	local ok, val = pcall(function()
		return Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
	end)
	return (ok and val) or 0
end

local function faceCamera()
	local ch = LocalPlayer.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	local cam = Workspace.CurrentCamera
	if not hrp or not cam then
		return
	end
	local look = cam.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.01 then
		return
	end
	hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + flat.Unit)
end

do
	local animConn
	local function hookChar(ch)
		if animConn then
			animConn:Disconnect()
			animConn = nil
		end
		task.spawn(function()
			local hum = ch:WaitForChild("Humanoid", 10)
			local src = hum and (hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 5)) or hum
			if not src or not Alive then
				return
			end
			animConn = src.AnimationPlayed:Connect(function(tr)
				local nm = string.lower(tostring(tr.Name or ""))
				if nm:find("soru", 1, true) or nm:find("flash", 1, true) then
					Triggers.fire("Soru", "animação")
				end
			end)
		end)
	end
	bind(LocalPlayer.CharacterAdded, hookChar)
	if LocalPlayer.Character then
		hookChar(LocalPlayer.Character)
	end
	onCleanup(function()
		if animConn then
			animConn:Disconnect()
		end
	end)
end

-- ==========================================================
-- SKIN ENGINE E COSMETICOS
-- ==========================================================
local Presets = {
	{ "White", Color3.fromRGB(245, 248, 255) },
	{ "Purple", Color3.fromRGB(145, 65, 255) },
	{ "Red", Color3.fromRGB(255, 48, 72) },
	{ "Divine", Color3.fromRGB(255, 205, 55) },
	{ "Cosmic Nebula", Color3.fromRGB(95, 55, 235) },
	{ "Electric Pink", Color3.fromRGB(255, 45, 165) },
	{ "Sunset Horizon", Color3.fromRGB(255, 115, 55) },
	{ "Black", Color3.fromRGB(10, 10, 12) },
}

local PresetColor = {}
for _, p in ipairs(Presets) do
	PresetColor[p[1]] = p[2]
end

local Skin = { Enabled = false, Color = Presets[2][2], Orig = {}, Held = nil }

local function heldFruit()
	local ch = LocalPlayer.Character
	for _, t in ipairs(ch and ch:GetChildren() or {}) do
		if t:IsA("Tool") and t.ToolTip == "Blox Fruit" then
			return t
		end
	end
	return nil
end

local function skSave(inst, key, val)
	Skin.Orig[inst] = Skin.Orig[inst] or {}
	if Skin.Orig[inst][key] == nil then
		Skin.Orig[inst][key] = val
	end
end

local function skApply(inst, col)
	if not inst or not inst.Parent then
		return
	end
	pcall(function()
		if inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") then
			skSave(inst, "Color", inst.Color)
			inst.Color = ColorSequence.new(col)
		elseif inst:IsA("PointLight") or inst:IsA("SpotLight") or inst:IsA("SurfaceLight") then
			skSave(inst, "Color", inst.Color)
			inst.Color = col
		elseif inst:IsA("Highlight") then
			skSave(inst, "Fill", inst.FillColor)
			skSave(inst, "Outline", inst.OutlineColor)
			inst.FillColor = col
			inst.OutlineColor = col:Lerp(Color3.new(1, 1, 1), 0.35)
		elseif inst:IsA("BasePart") then
			skSave(inst, "Color", inst.Color)
			inst.Color = col
		end
	end)
end

local function skRestoreAll()
	for inst, o in pairs(Skin.Orig) do
		pcall(function()
			if inst.Parent then
				if inst:IsA("Highlight") then
					if o.Fill then inst.FillColor = o.Fill end
					if o.Outline then inst.OutlineColor = o.Outline end
				elseif o.Color then
					inst.Color = o.Color
				end
			end
		end)
	end
	Skin.Orig = {}
end

local function skScan()
	local tool = heldFruit()
	if not Skin.Enabled or not tool then
		if next(Skin.Orig) then
			skRestoreAll()
		end
		Skin.Held = nil
		return
	end
	Skin.Held = tool
	local count = 0
	for _, d in ipairs(tool:GetDescendants()) do
		skApply(d, Skin.Color)
		count = count + 1
		if count % 300 == 0 then
			task.wait()
		end
	end
	for _, root in ipairs(Workspace:GetChildren()) do
		local nm = root.Name
		if nm == "Effects" or nm == "FX" or nm == "Debris" or nm == "Fruit" then
			for _, d in ipairs(root:GetDescendants()) do
				if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("PointLight") or d:IsA("Highlight") then
					skApply(d, Skin.Color)
				end
				count = count + 1
				if count % 300 == 0 then
					task.wait()
				end
			end
		end
	end
end

bind(Workspace.DescendantAdded, function(d)
	if not Skin.Enabled or not Skin.Held then
		return
	end
	task.defer(function()
		if Skin.Enabled and Skin.Held and (d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("PointLight")) then
			local p = d.Parent
			if p and (d:IsDescendantOf(Skin.Held) or (p:IsA("BasePart") and not (LocalPlayer.Character and p:IsDescendantOf(LocalPlayer.Character)))) then
				skApply(d, Skin.Color)
			end
		end
	end)
end)

task.spawn(function()
	while Alive do
		task.wait(1)
		pcall(skScan)
	end
end)

local Cosm = { Korblox = false, Headless = false, saved = {} }
local KOR_MESH, KOR_TEX = "rbxassetid://902942093", "rbxassetid://902843398"

local function cosmApply()
	local ch = LocalPlayer.Character
	if not ch then
		return
	end
	pcall(function()
		local head = ch:FindFirstChild("Head")
		if head then
			if Cosm.Headless then
				Cosm.saved[head] = Cosm.saved[head] or head.Transparency
				head.Transparency = 1
				for _, f in ipairs(head:GetChildren()) do
					if f:IsA("Decal") then
						Cosm.saved[f] = Cosm.saved[f] or f.Transparency
						f.Transparency = 1
					end
				end
			elseif Cosm.saved[head] then
				head.Transparency = Cosm.saved[head]
				Cosm.saved[head] = nil
				for _, f in ipairs(head:GetChildren()) do
					if f:IsA("Decal") and Cosm.saved[f] then
						f.Transparency = Cosm.saved[f]
						Cosm.saved[f] = nil
					end
				end
			end
		end

		for _, nm in ipairs({ "RightUpperLeg", "RightLowerLeg", "RightFoot" }) do
			local p = ch:FindFirstChild(nm)
			if p and p:IsA("MeshPart") then
				if Cosm.Korblox then
					if not Cosm.saved[p] then
						Cosm.saved[p] = { p.MeshId, p.TextureID, p.Transparency }
					end
					if nm == "RightUpperLeg" then
						pcall(function()
							p.MeshId = KOR_MESH
							p.TextureID = KOR_TEX
						end)
					else
						p.Transparency = 1
					end
				elseif Cosm.saved[p] then
					pcall(function()
						p.MeshId = Cosm.saved[p][1]
						p.TextureID = Cosm.saved[p][2]
					end)
					p.Transparency = Cosm.saved[p][3] or 0
					Cosm.saved[p] = nil
				end
			end
		end
	end)
end

bind(LocalPlayer.CharacterAdded, function()
	task.wait(1)
	cosmApply()
end)

task.spawn(function()
	while Alive do
		task.wait(2)
		if Cosm.Korblox or Cosm.Headless then
			cosmApply()
		end
	end
end)

onCleanup(function()
	Cosm.Korblox = false
	Cosm.Headless = false
	cosmApply()
	Skin.Enabled = false
	skRestoreAll()
end)

-- ==========================================================
-- FASTFLAGS ENGINE
-- ==========================================================
local Flags = {
	Official = nil,
	OfficialCount = 0,
	Results = {},
	Busy = false,
	opts = { onlyExisting = true, useOfficial = true, verify = true, blockRisky = true, safeMode = true },
	crashed = {},
	lastCrash = nil,
}

local RISKY = {
	"crash", "assert", "abort", "terminate", "forcequit", "deadlock", "nullderef",
	"disablevalidation", "taskscheduler", "numofthreads", "numofschedulers",
	"s2physicssenderrate", "voxelizer", "raknet", "frmqualityleveloverride", "targetfps",
	"luau", "graphicsprefer", "graphicsdisable", "preferd3d", "prefervulkan", "preferopengl", "prefermetal",
}
local PREFIXES = { "DFFlag", "DFInt", "DFString", "DFLog", "SFFlag", "FFlag", "FInt", "FString", "FLog" }

local function stripPrefix(name)
	for _, p in ipairs(PREFIXES) do
		if name:sub(1, #p) == p then
			return name:sub(#p + 1)
		end
	end
	return name
end

local function riskOf(name)
	local low = string.lower(name)
	for _, r in ipairs(RISKY) do
		if low:find(r, 1, true) then
			return r
		end
	end
	return nil
end

local CRASH_FILE, INFLIGHT_FILE = "flags_crashed.txt", "flags_inflight.txt"

local function valueOk(name, val)
	local v = tostring(val or "")
	local low = string.lower(v)
	if name:match("^[DS]?FFlag") then
		return low == "true" or low == "false" or low == "1" or low == "0"
	end
	if name:match("^D?FInt") or name:match("^SFInt") or name:match("^[DS]?FLog") then
		local n = tonumber(v)
		return n ~= nil and n == math.floor(n) and n >= -2147483648 and n <= 2147483647
	end
	return true
end

local function saveCrashed()
	local arr = {}
	for k in pairs(Flags.crashed) do
		arr[#arr + 1] = k
	end
	table.sort(arr)
	FS.write(CRASH_FILE, table.concat(arr, "\n"))
end

function Flags.loadCrashed()
	Flags.crashed = {}
	for line in (FS.read(CRASH_FILE) or ""):gmatch("[^\r\n]+") do
		line = trim(line)
		if line ~= "" then
			Flags.crashed[line] = true
		end
	end
	local changed = false
	for line in (FS.read(INFLIGHT_FILE) or ""):gmatch("[^\r\n]+") do
		line = trim(line)
		if line ~= "" then
			if not Flags.crashed[line] then
				Flags.crashed[line] = true
				changed = true
			end
			Flags.lastCrash = line
		end
	end
	if changed then
		saveCrashed()
	end
	if (FS.read(INFLIGHT_FILE) or "") ~= "" then
		FS.write(INFLIGHT_FILE, "")
	end
end

function Flags.clearCrashed()
	Flags.crashed, Flags.lastCrash = {}, nil
	FS.write(CRASH_FILE, "")
	FS.write(INFLIGHT_FILE, "")
end

function Flags.allowed(name, val)
	if Flags.crashed[name] then
		return false
	end
	if Flags.opts.blockRisky and riskOf(name) then
		return false
	end
	return valueOk(name, val)
end

local function normVal(v)
	v = trim(tostring(v or ""):gsub(",%s*$", ""))
	if v:match('^"[^{%[]*"$') then
		v = v:sub(2, -2)
	end
	local low = string.lower(v)
	if low == "true" then
		return "True"
	elseif low == "false" then
		return "False"
	end
	return v
end

local function parseEntries(content)
	local entries = {}
	if content:match("^%s*{") then
		local pos, len = 1, #content
		local function skipWS()
			while pos <= len and content:sub(pos, pos):match("%s") do
				pos = pos + 1
			end
		end
		local function readStr()
			pos = pos + 1
			local st = pos
			while pos <= len do
				local c = content:sub(pos, pos)
				if c == "\\" then
					pos = pos + 2
				elseif c == '"' then
					local r = content:sub(st, pos - 1)
					pos = pos + 1
					return r
				else
					pos = pos + 1
				end
			end
			return content:sub(st, pos - 1)
		end
		local function readVal()
			skipWS()
			local c = content:sub(pos, pos)
			if c == '"' then
				return readStr()
			elseif c == "{" or c == "[" then
				local d, st, op, cl = 0, pos, c, (c == "{") and "}" or "]"
				repeat
					local ch = content:sub(pos, pos)
					if ch == op then
						d = d + 1
					elseif ch == cl then
						d = d - 1
					end
					pos = pos + 1
				until d == 0 or pos > len
				return (content:sub(st, pos - 1):gsub("%s+", " "))
			else
				local st = pos
				while pos <= len and not content:sub(pos, pos):match("[,}%]\n]") do
					pos = pos + 1
				end
				return trim(content:sub(st, pos - 1))
			end
		end

		while pos <= len and content:sub(pos, pos) ~= "{" do
			pos = pos + 1
		end
		pos = pos + 1
		while pos <= len do
			skipWS()
			local c = content:sub(pos, pos)
			if c == "}" then
				break
			end
			if c == "," then
				pos = pos + 1
				skipWS()
			end
			if content:sub(pos, pos) == '"' then
				local key = readStr()
				skipWS()
				if content:sub(pos, pos) == ":" then
					pos = pos + 1
				end
				local v = trim((readVal() or ""):gsub(",%s*$", ""))
				if key ~= "" then
					entries[#entries + 1] = { name = key, val = v }
				end
			else
				pos = pos + 1
			end
		end
	else
		for line in content:gmatch("[^\r\n]+") do
			line = trim(line)
			if line ~= "" and not line:match("^[{%[%]}]") then
				local name, v = line:match('^"?([^"=:]+)"?%s*[=:]%s*"?(.-)"?%s*,?$')
				if not name then
					name, v = line:match("^(%S+)%s+(.+)$")
				end
				if name then
					name = name:gsub("%s", "")
					if name ~= "" then
						entries[#entries + 1] = { name = name, val = v or "" }
					end
				end
			end
		end
	end
	return entries
end

function Flags.fetchOfficial()
	if Flags.Official then
		return Flags.Official
	end
	local ok, body = pcall(function()
		return game:HttpGet(ASSETS.FLAGS_LIST, true)
	end)
	if not ok or type(body) ~= "string" or #body < 2000 then
		return nil
	end
	local set, count, n = {}, 0, 0
	for line in body:gmatch("[^\r\n]+") do
		local nm = line:match("^%s*%[[^%]]*%]%s*([%w_]+)") or line:match("^%s*([%w_]+)%s*$")
		if nm then
			set[nm] = true
			set[stripPrefix(nm)] = true
			count = count + 1
		end
		n = n + 1
		if n % 1500 == 0 then
			task.wait()
		end
	end
	body = nil
	if count < 100 then
		return nil
	end
	Flags.Official, Flags.OfficialCount = set, count
	return set
end

local function flagExists(name, set)
	local cands = { name, stripPrefix(name) }
	if set then
		for _, c in ipairs(cands) do
			if set[c] then
				return true
			end
		end
	end
	if getfflag then
		for _, c in ipairs(cands) do
			local ok, v = pcall(getfflag, c)
			if ok and v ~= nil and tostring(v) ~= "" then
				return true
			end
		end
		return false
	end
	return set and false or nil
end

local function setOne(name, val)
	local tried = {}
	for _, c in ipairs({ name, stripPrefix(name) }) do
		if c ~= "" and not tried[c] then
			tried[c] = true
			if setfflag and pcall(setfflag, c, val) then
				return true, c
			end
			if syn and syn.setfflag and pcall(syn.setfflag, c, val) then
				return true, c
			end
		end
	end
	return false, nil
end

local function confirmed(used, val)
	if not getfflag then
		return false
	end
	local ok, cur = pcall(getfflag, used)
	return ok and cur ~= nil and string.lower(tostring(cur)) == string.lower(val)
end

function Flags.run(content, onProgress)
	local entries = parseEntries(content)
	local idx, list, dup = {}, {}, 0
	for _, e in ipairs(entries) do
		if e.name ~= "" then
			if idx[e.name] then
				list[idx[e.name]].val = e.val
				dup = dup + 1
			else
				list[#list + 1] = { name = e.name, val = e.val }
				idx[e.name] = #list
			end
		end
	end

	local extra = 0
	if #list > MAX_FLAGS then
		extra = #list - MAX_FLAGS
		for k = #list, MAX_FLAGS + 1, -1 do
			list[k] = nil
		end
	end

	local set = Flags.opts.useOfficial and Flags.fetchOfficial() or nil
	local stats = {
		total = #list, ok = 0, confirmed = 0, missing = 0,
		risky = 0, refused = 0, dup = dup, extra = extra,
		crash = 0, invalid = 0,
		official = set ~= nil,
	}
	Flags.Results = {}
	local pause = Flags.opts.safeMode and 0.12 or 0.03

	for i, e in ipairs(list) do
		local val = normVal(e.val)
		local res = { name = e.name, val = val, status = "ok" }
		local risk = Flags.opts.blockRisky and riskOf(e.name) or nil

		if Flags.crashed[e.name] then
			res.status, res.reason = "crash", "já fechou o jogo antes (bloqueada)"
			stats.crash = stats.crash + 1
		elseif risk then
			res.status, res.reason = "risco", "bloqueada p/ evitar crash (" .. risk .. ")"
			stats.risky = stats.risky + 1
		elseif not valueOk(e.name, val) then
			res.status, res.reason = "invalida", "valor inválido p/ o tipo da flag (pode crashar)"
			stats.invalid = stats.invalid + 1
		else
			local exists = flagExists(e.name, set)
			if exists == false and Flags.opts.onlyExisting then
				res.status, res.reason = "inexistente", "não existe nesta versão do Roblox"
				stats.missing = stats.missing + 1
			else
				FS.write(INFLIGHT_FILE, e.name)
				local ok, used = setOne(e.name, val)
				if ok and Flags.opts.verify and not Flags.opts.safeMode and not confirmed(used, val) then
					local alt = string.lower(val)
					if alt ~= val then
						pcall(setfflag, used, alt)
					end
					if not confirmed(used, val) and val:lower() == "true" then
						pcall(setfflag, used, "1")
					end
				end
				if ok then
					stats.ok = stats.ok + 1
					if Flags.opts.verify and confirmed(used, val) then
						res.confirmed = true
						stats.confirmed = stats.confirmed + 1
					end
				else
					res.status, res.reason = "recusada", "executor recusou"
					stats.refused = stats.refused + 1
				end
				task.wait(pause)
			end
		end

		Flags.Results[#Flags.Results + 1] = res
		if onProgress then
			onProgress(i, #list, res, stats)
		end
		if i % 25 == 0 then
			task.wait()
		end
	end
	FS.write(INFLIGHT_FILE, "")
	return stats
end

Flags.loadCrashed()

function Flags.exportValid()
	local lines = {}
	for _, r in ipairs(Flags.Results) do
		if r.status == "ok" then
			lines[#lines + 1] = ('  "%s": %s'):format(r.name, HttpService:JSONEncode(r.val))
		end
	end
	return "{\n" .. table.concat(lines, ",\n") .. "\n}", #lines
end

-- ==========================================================
-- MODS VISUAIS E DESEMPENHO
-- ==========================================================
local Mods = {
	sky = {},
	mineSky = nil,
	hiddenEffects = {},
	oof = { on = false, orig = {} },
	fpsLbl = nil,
	fpsConn = nil,
	al = nil,
	glitchFog = nil,
	glitchBright = nil,
	glitchShadows = nil,
}

local function isSkyEffectClass(inst)
	return inst:IsA("Sky")
		or inst:IsA("Atmosphere")
		or inst:IsA("Clouds")
		or inst:IsA("SunRaysEffect")
		or inst:IsA("BloomEffect")
		or inst:IsA("ColorCorrectionEffect")
		or inst:IsA("DepthOfFieldEffect")
end

function Mods.graySky(on)
	if on then
		for _, c in ipairs(Lighting:GetChildren()) do
			if isSkyEffectClass(c) then
				Mods.sky[#Mods.sky + 1] = { inst = c, parent = c.Parent }
				pcall(function() c.Parent = nil end)
			end
		end
		for _, c in ipairs(Workspace.Terrain:GetChildren()) do
			if c:IsA("Clouds") then
				Mods.hiddenEffects[#Mods.hiddenEffects + 1] = { inst = c, parent = c.Parent }
				pcall(function() c.Parent = nil end)
			end
		end
		if not Mods.mineSky or not Mods.mineSky.Parent then
			local atm = Instance.new("Atmosphere")
			atm.Name = "AHKCleanSky"
			atm.Color, atm.Decay = Color3.fromRGB(165, 165, 172), Color3.fromRGB(165, 165, 172)
			atm.Density, atm.Offset, atm.Glare, atm.Haze = 0.15, 0.5, 0, 0
			atm.Parent = Lighting
			Mods.mineSky = atm
		end
	else
		if Mods.mineSky then
			pcall(function() Mods.mineSky:Destroy() end)
			Mods.mineSky = nil
		end
		for _, item in ipairs(Mods.sky) do
			if item.inst then
				pcall(function() item.inst.Parent = item.parent or Lighting end)
			end
		end
		Mods.sky = {}
		for _, item in ipairs(Mods.hiddenEffects) do
			if item.inst then
				pcall(function() item.inst.Parent = item.parent or Workspace.Terrain end)
			end
		end
		Mods.hiddenEffects = {}
	end
end

local function oofApply(char)
	task.spawn(function()
		local head = char:WaitForChild("Head", 5)
		local died = head and head:WaitForChild("Died", 5)
		if died and Mods.oof.on then
			Mods.oof.orig[died] = Mods.oof.orig[died] or died.SoundId
			died.SoundId = "rbxasset://sounds/uuhhh.mp3"
		end
	end)
end
bind(LocalPlayer.CharacterAdded, oofApply)

function Mods.oofToggle(on)
	Mods.oof.on = on
	if on then
		if LocalPlayer.Character then
			oofApply(LocalPlayer.Character)
		end
	else
		for d, id in pairs(Mods.oof.orig) do
			if d.Parent then
				d.SoundId = id
			end
		end
		Mods.oof.orig = {}
	end
end

function Mods.showFps(on)
	if Mods.fpsConn then
		Mods.fpsConn:Disconnect()
		Mods.fpsConn = nil
	end
	if Mods.fpsLbl then
		Mods.fpsLbl:Destroy()
		Mods.fpsLbl = nil
	end
	if not on then
		return
	end
	Mods.fpsLbl = newInst("TextLabel", {
		Size = UDim2.fromOffset(160, 22),
		Position = UDim2.new(1, -170, 0, 6),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.4,
		TextColor3 = Color3.new(1, 1, 1),
		Font = FontsEnum.bold,
		TextSize = 12,
		Text = "FPS: --",
		ZIndex = 60,
	}, Gui)
	round(Mods.fpsLbl, 6)

	local frames, t0 = 0, os.clock()
	Mods.fpsConn = RunService.RenderStepped:Connect(function()
		frames = frames + 1
		local dt = os.clock() - t0
		if dt >= 0.5 and Mods.fpsLbl then
			Mods.fpsLbl.Text = ("FPS: %d  Ping: %dms"):format(math.floor(frames / dt), math.floor(getPing()))
			frames, t0 = 0, os.clock()
		end
	end)
end

function Mods.antiLag(on)
	pcall(function()
		local r = settings().Rendering
		if on then
			Mods.al = { q = r.QualityLevel, sh = Lighting.GlobalShadows, deco = Workspace.Terrain.Decoration }
			r.QualityLevel = Enum.QualityLevel.Level01
			Lighting.GlobalShadows = false
			Workspace.Terrain.Decoration = false
		elseif Mods.al then
			r.QualityLevel = Mods.al.q
			Lighting.GlobalShadows = Mods.al.sh
			Workspace.Terrain.Decoration = Mods.al.deco
			Mods.al = nil
		end
	end)
end

function Mods.stretch(pct)
	pcall(function() RunService:UnbindFromRenderStep("AHKStretch") end)
	if pct >= 100 then
		return
	end
	local f = pct / 100
	RunService:BindToRenderStep("AHKStretch", Enum.RenderPriority.Camera.Value + 1, function()
		local cam = Workspace.CurrentCamera
		cam.CFrame = cam.CFrame * CFrame.new(0, 0, 0, 1, 0, 0, 0, f, 0, 0, 0, 1)
	end)
end

function Mods.noFog(on)
	pcall(function()
		if on then
			if Mods.glitchFog == nil then
				Mods.glitchFog = Lighting.FogEnd
			end
			Lighting.FogEnd = 1e6
		elseif Mods.glitchFog ~= nil then
			Lighting.FogEnd = Mods.glitchFog
			Mods.glitchFog = nil
		end
	end)
end

function Mods.fullBright(on)
	pcall(function()
		if on then
			if Mods.glitchBright == nil then
				Mods.glitchBright = { Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient }
			end
			Lighting.Brightness = 2
			Lighting.Ambient = Color3.fromRGB(200, 200, 200)
			Lighting.OutdoorAmbient = Color3.fromRGB(200, 200, 200)
		elseif Mods.glitchBright ~= nil then
			Lighting.Brightness = Mods.glitchBright[1]
			Lighting.Ambient = Mods.glitchBright[2]
			Lighting.OutdoorAmbient = Mods.glitchBright[3]
			Mods.glitchBright = nil
		end
	end)
end

function Mods.noShadows(on)
	pcall(function()
		if on then
			if Mods.glitchShadows == nil then
				Mods.glitchShadows = Lighting.GlobalShadows
			end
			Lighting.GlobalShadows = false
		elseif Mods.glitchShadows ~= nil then
			Lighting.GlobalShadows = Mods.glitchShadows
			Mods.glitchShadows = nil
		end
	end)
end

onCleanup(function()
	Mods.graySky(false)
	Mods.oofToggle(false)
	Mods.showFps(false)
	Mods.antiLag(false)
	Mods.noFog(false)
	Mods.fullBright(false)
	Mods.noShadows(false)
	pcall(function() RunService:UnbindFromRenderStep("AHKStretch") end)
end)

-- ==========================================================
-- GLITCH (SUPER BOOST)
-- ==========================================================
local Glitch = { stopFn = nil }

local function boostNow(power, duration, dirFn)
	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then
		return
	end
	local dir = dirFn(hrp)
	if not dir then
		return
	end

	if Glitch.stopFn then
		pcall(Glitch.stopFn)
	end

	local att, lv
	local okCreate = pcall(function()
		hum.PlatformStand = true
		att = Instance.new("Attachment")
		att.Parent = hrp
		lv = Instance.new("LinearVelocity")
		lv.MaxForce = 9999999
		lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		lv.VectorVelocity = dir * power
		lv.Attachment0 = att
		lv.Parent = hrp
	end)

	if not okCreate then
		pcall(function() if lv then lv:Destroy() end end)
		pcall(function() if att then att:Destroy() end end)
		pcall(function() hum.PlatformStand = false end)
		return
	end

	local active = true
	local endT = tick() + duration
	local dmgConn

	local function stop()
		if not active then
			return
		end
		active = false
		if Glitch.stopFn == stop then
			Glitch.stopFn = nil
		end
		if dmgConn then
			dmgConn:Disconnect()
			dmgConn = nil
		end
		pcall(function() if lv then lv:Destroy() end end)
		pcall(function() if att then att:Destroy() end end)
		pcall(function() if hum then hum.PlatformStand = false end end)
	end
	Glitch.stopFn = stop

	local pg = LocalPlayer:FindFirstChild("PlayerGui")
	local dmgLabel = pg and pg:FindFirstChild("Main") and pg.Main:FindFirstChild("DmgCounter") and pg.Main.DmgCounter:FindFirstChild("Text")
	local startText = dmgLabel and dmgLabel.Text or ""
	if dmgLabel then
		dmgConn = dmgLabel:GetPropertyChangedSignal("Text"):Connect(function()
			local t = dmgLabel.Text
			if t ~= startText and t ~= "" and t ~= "0" then
				stop()
			end
		end)
	end

	while active and tick() < endT do
		task.wait()
	end
	stop()
end

local function camDir()
	local c = Workspace.CurrentCamera
	return c and c.CFrame.LookVector or Vector3.new(0, 0, -1)
end

local function mouseDir(hrp)
	local ok, m = pcall(function() return LocalPlayer:GetMouse() end)
	if not ok or not m or not m.Hit then
		return nil
	end
	local d = m.Hit.p - hrp.Position
	return d.Magnitude >= 0.1 and d.Unit or nil
end

local styles = {
	{ label = "Sanguine Z", ids = { "14418367908" }, name = "GhoulZCharge", power = 400, dur = 0.9, charge = 1.0 },
	{ label = "Diamond Z", ids = { "14414815375" }, power = 250, dur = 0.3, charge = 1.0 },
	{ label = "Dragon Talon Z", ids = { "18839089313", "18839094649" }, name = "DTalon_ZCharge", power = 400, dur = 0.9, charge = 1.0 },
	{ label = "Godhuman Z", ids = { "11386614665", "11386617902" }, name = "GodhumanZCharge", power = 400, dur = 0.9, charge = 0.85 },
}
for _, s in ipairs(styles) do
	s.enabled, s.charging, s.start = false, false, 0
end

local eclaw = { enabled = false, power = 400, dur = 1.7, charge = 0 }

bind(RunService.Heartbeat, function()
	if not Alive then
		return
	end
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	local tracks
	for _, s in ipairs(styles) do
		if s.enabled then
			tracks = tracks or hum:GetPlayingAnimationTracks()
			local isCharging = false
			for _, animTrack in ipairs(tracks) do
				local id = animTrack.Animation and tostring(animTrack.Animation.AnimationId) or ""
				if s.name and animTrack.Name == s.name then
					isCharging = true
					break
				end
				for _, want in ipairs(s.ids) do
					if id:find(want, 1, true) then
						isCharging = true
						break
					end
				end
				if isCharging then
					break
				end
			end
			if isCharging then
				if not s.charging then
					s.charging = true
					s.start = tick()
				end
			elseif s.charging then
				if (tick() - s.start) >= s.charge then
					task.spawn(boostNow, s.power, s.dur, camDir)
				end
				s.charging = false
				s.start = 0
			end
		end
	end
end)

local function hookEClaw(char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then
		return
	end
	hum.AnimationPlayed:Connect(function(tr)
		if not eclaw.enabled then
			return
		end
		local id = tr.Animation and tostring(tr.Animation.AnimationId) or ""
		if id:find("6875496851", 1, true) or tr.Name == "ElectroClawXImpact" then
			local t0 = tick()
			tr.Stopped:Connect(function()
				if eclaw.enabled and (tick() - t0) >= eclaw.charge then
					task.spawn(boostNow, eclaw.power, eclaw.dur, mouseDir)
				end
			end)
		end
	end)
end

bind(LocalPlayer.CharacterAdded, hookEClaw)
if LocalPlayer.Character then
	task.spawn(hookEClaw, LocalPlayer.Character)
end

onCleanup(function()
	eclaw.enabled = false
	for _, s in ipairs(styles) do
		s.enabled, s.charging = false, false
	end
	if Glitch.stopFn then
		pcall(Glitch.stopFn)
	end
end)

-- ==========================================================
-- FONTES PERSONALIZADAS
-- ==========================================================
local FONTS_TEMPLATE = [[# AHKFONTS - coloque uma fonte por linha (linhas com # sao ignoradas)
Gotham
GothamBold
Arcade
Fantasy
SciFi
Bangers
Creepster
FredokaOne
Oswald
PermanentMarker
Sarpanch
Ubuntu
Michroma
Highway
]]

local Fonts = { list = {}, orig = {}, current = nil, token = 0, conn = nil }
local function fontIsText(o)
	return o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")
end

function Fonts.loadList()
	local raw = FS.read(FONTS_FILE)
	if not raw then
		raw = FS.read("fonts.txt") or FONTS_TEMPLATE
		FS.write(FONTS_FILE, raw)
	end
	local out = {}
	for line in raw:gmatch("[^\r\n]+") do
		line = trim(line)
		if line ~= "" and line:sub(1, 1) ~= "#" then
			out[#out + 1] = line
		end
	end
	Fonts.list = out
	return out
end

function Fonts.resolve(name)
	local ok, f = pcall(function() return Enum.Font[name] end)
	if ok and f then
		return "enum", f
	end
	if name:match("^rbxasset") then
		local ok2, face = pcall(Font.new, name)
		if ok2 and face then
			return "face", face
		end
	end
	return nil, nil
end

local function fontApplyTo(o, kind, val)
	if Fonts.orig[o] == nil then
		Fonts.orig[o] = o.FontFace
	end
	if kind == "enum" then
		o.Font = val
	else
		o.FontFace = val
	end
end

function Fonts.restore()
	Fonts.token = Fonts.token + 1
	Fonts.current = nil
	local arr = {}
	for o, face in pairs(Fonts.orig) do
		arr[#arr + 1] = { o, face }
	end
	Fonts.orig = {}
	task.spawn(function()
		for i, pair in ipairs(arr) do
			if pair[1].Parent then
				pcall(function() pair[1].FontFace = pair[2] end)
			end
			if i % 150 == 0 then
				task.wait()
			end
		end
	end)
end

function Fonts.apply(name)
	local kind, val = Fonts.resolve(name)
	if not kind then
		Log("fonte inválida no ahkfonts: " .. tostring(name))
		return false
	end
	Fonts.token = Fonts.token + 1
	local tk = Fonts.token
	Fonts.current = { kind, val }

	task.spawn(function()
		local count = 0
		for _, d in ipairs(PlayerGui:GetDescendants()) do
			if Fonts.token ~= tk then
				return
			end
			if fontIsText(d) and not d:IsDescendantOf(Gui) then
				pcall(fontApplyTo, d, kind, val)
			end
			count = count + 1
			if count % 150 == 0 then
				task.wait()
			end
		end
	end)

	if not Fonts.conn then
		Fonts.conn = bind(PlayerGui.DescendantAdded, function(d)
			if Fonts.current and fontIsText(d) and not d:IsDescendantOf(Gui) then
				task.defer(function()
					if Fonts.current then
						pcall(fontApplyTo, d, Fonts.current[1], Fonts.current[2])
					end
				end)
			end
		end)
	end
	return true
end

onCleanup(function()
	Fonts.restore()
end)

-- ==========================================================
-- FLEASION ENGINE
-- ==========================================================
local FLEASION_TEMPLATE = [[# FLEASION - cole flags, icones/imagens/assets e ajustes visuais (aplica na hora)
# FFlagDebugForceFutureIsBrightPhase3 = false
# DFIntTaskSchedulerTargetFps = 120
# icon: rbxassetid://123456789
# sky: rbxassetid://123456789
# ambient: 180, 180, 210
# brightness: 2
# fogend: 1000
# ui_tint: 255, 255, 255
# hide_ui: false
]]

local Fleasion = { savedProps = {}, sky = nil, watchConn = nil, activeConfig = nil }

local function flSave(inst, prop, val)
	Fleasion.savedProps[inst] = Fleasion.savedProps[inst] or {}
	if Fleasion.savedProps[inst][prop] == nil then
		Fleasion.savedProps[inst][prop] = val
	end
end

local function normalizeAssetId(v)
	v = trim(tostring(v or ""))
	if v == "" then
		return nil
	end
	if v:match("^rbxassetid://") or v:match("^rbxasset://") or v:match("^http") then
		return v
	end
	if v:match("^%d+$") then
		return "rbxassetid://" .. v
	end
	return v
end

local function parseColor3(v)
	if typeof(v) == "Color3" then
		return v
	end
	local s = trim(tostring(v or ""))
	if s:sub(1, 1) == "#" and #s >= 7 then
		local r = tonumber(s:sub(2, 3), 16)
		local g = tonumber(s:sub(4, 5), 16)
		local b = tonumber(s:sub(6, 7), 16)
		if r and g and b then
			return Color3.fromRGB(r, g, b)
		end
	end
	local nums = {}
	for n in s:gmatch("[%d%.]+") do
		nums[#nums + 1] = tonumber(n)
	end
	if #nums >= 3 then
		if nums[1] <= 1 and nums[2] <= 1 and nums[3] <= 1 and not s:find("%.") then
			return Color3.fromRGB(nums[1], nums[2], nums[3])
		elseif nums[1] <= 1 and nums[2] <= 1 and nums[3] <= 1 then
			return Color3.new(nums[1], nums[2], nums[3])
		else
			return Color3.fromRGB(math.clamp(nums[1], 0, 255), math.clamp(nums[2], 0, 255), math.clamp(nums[3], 0, 255))
		end
	end
	return nil
end

local function parseBool(v)
	if type(v) == "boolean" then
		return v
	end
	local s = string.lower(trim(tostring(v or "")))
	if s == "true" or s == "1" or s == "yes" or s == "on" then
		return true
	end
	if s == "false" or s == "0" or s == "no" or s == "off" then
		return false
	end
	return nil
end

function Fleasion.loadFiles()
	local jRaw = FS.read(FLEASION_JSON_FILE)
	if not jRaw then
		jRaw = '{\n  "flags": {},\n  "appearance": {}\n}'
		FS.write(FLEASION_JSON_FILE, jRaw)
	end
	local tRaw = FS.read(FLEASION_TXT_FILE)
	if not tRaw then
		tRaw = FLEASION_TEMPLATE
		FS.write(FLEASION_TXT_FILE, tRaw)
	end
	return jRaw, tRaw
end

local function applyIconOverrideToGui(inst, iconAsset, tintCol)
	if not inst or inst:IsDescendantOf(Gui) then
		return
	end
	pcall(function()
		if inst:IsA("ImageLabel") or inst:IsA("ImageButton") then
			if iconAsset and iconAsset ~= "" then
				local nm = string.lower(inst.Name .. " " .. (inst.Image or ""))
				if nm:find("icon") or nm:find("img") or nm:find("btn") or nm:find("slot") or nm:find("avatar") or nm:find("cursor") or (inst.Image and inst.Image ~= "") then
					flSave(inst, "Image", inst.Image)
					inst.Image = iconAsset
				end
			end
			if tintCol then
				flSave(inst, "ImageColor3", inst.ImageColor3)
				inst.ImageColor3 = tintCol
			end
		end
	end)
end

local function applyAppearanceBatch(cfg)
	Fleasion.activeConfig = cfg
	pcall(function()
		if cfg.brightness ~= nil then
			local b = tonumber(cfg.brightness)
			if b then
				flSave(Lighting, "Brightness", Lighting.Brightness)
				Lighting.Brightness = b
			end
		end
		if cfg.ambient then
			local col = parseColor3(cfg.ambient)
			if col then
				flSave(Lighting, "Ambient", Lighting.Ambient)
				Lighting.Ambient = col
			end
		end
		if cfg.outdoorAmbient then
			local col = parseColor3(cfg.outdoorAmbient)
			if col then
				flSave(Lighting, "OutdoorAmbient", Lighting.OutdoorAmbient)
				Lighting.OutdoorAmbient = col
			end
		end
		if cfg.fogEnd ~= nil then
			local fe = tonumber(cfg.fogEnd)
			if fe then
				flSave(Lighting, "FogEnd", Lighting.FogEnd)
				Lighting.FogEnd = fe
			end
		end
		if cfg.clockTime ~= nil then
			local ct = tonumber(cfg.clockTime)
			if ct then
				flSave(Lighting, "ClockTime", Lighting.ClockTime)
				Lighting.ClockTime = ct
			end
		end
		if cfg.skyAsset then
			local skId = normalizeAssetId(cfg.skyAsset)
			if skId then
				if Fleasion.sky then
					Fleasion.sky:Destroy()
					Fleasion.sky = nil
				end
				local sk = Instance.new("Sky")
				sk.SkyboxBk, sk.SkyboxDn, sk.SkyboxFt = skId, skId, skId
				sk.SkyboxLf, sk.SkyboxRt, sk.SkyboxUp = skId, skId, skId
				sk.Parent = Lighting
				Fleasion.sky = sk
			end
		end
		if cfg.hideUi ~= nil then
			local h = parseBool(cfg.hideUi)
			if h ~= nil then
				for _, sg in ipairs(PlayerGui:GetChildren()) do
					if sg:IsA("ScreenGui") and sg ~= Gui then
						flSave(sg, "Enabled", sg.Enabled)
						sg.Enabled = not h
					end
				end
			end
		end
	end)

	local iconAsset = normalizeAssetId(cfg.iconAsset)
	local tintCol = cfg.uiTint and parseColor3(cfg.uiTint) or nil
	local decalAsset = normalizeAssetId(cfg.decalAsset)
	local matOverride = nil
	if cfg.material and tostring(cfg.material) ~= "" then
		local okM, m = pcall(function() return Enum.Material[tostring(cfg.material)] end)
		if okM and m then
			matOverride = m
		end
	end

	task.spawn(function()
		local count = 0
		for _, d in ipairs(PlayerGui:GetDescendants()) do
			applyIconOverrideToGui(d, iconAsset, tintCol)
			count = count + 1
			if count % 250 == 0 then
				task.wait()
			end
		end
		if decalAsset or matOverride then
			for _, d in ipairs(Workspace:GetDescendants()) do
				if decalAsset and (d:IsA("Decal") or d:IsA("Texture")) then
					pcall(function()
						flSave(d, "Texture", d.Texture)
						d.Texture = decalAsset
					end)
				elseif matOverride and d:IsA("BasePart") and not (LocalPlayer.Character and d:IsDescendantOf(LocalPlayer.Character)) then
					pcall(function()
						flSave(d, "Material", d.Material)
						d.Material = matOverride
					end)
				end
				count = count + 1
				if count % 350 == 0 then
					task.wait()
				end
			end
		end
	end)

	if not Fleasion.watchConn then
		Fleasion.watchConn = bind(PlayerGui.DescendantAdded, function(d)
			local cur = Fleasion.activeConfig
			if not cur then
				return
			end
			task.defer(function()
				if Fleasion.activeConfig then
					applyIconOverrideToGui(d, normalizeAssetId(cur.iconAsset), cur.uiTint and parseColor3(cur.uiTint) or nil)
				end
			end)
		end)
	end
end

function Fleasion.restoreAppearance()
	Fleasion.activeConfig = nil
	if Fleasion.sky then
		Fleasion.sky:Destroy()
		Fleasion.sky = nil
	end
	for inst, props in pairs(Fleasion.savedProps) do
		pcall(function()
			if inst and inst.Parent then
				for k, v in pairs(props) do
					inst[k] = v
				end
			end
		end)
	end
	Fleasion.savedProps = {}
end

function Fleasion.applyContent(rawContent)
	local content = tostring(rawContent or "")
	local cfg = {
		flagsLines = {}, iconAsset = nil, skyAsset = nil, decalAsset = nil,
		uiTint = nil, ambient = nil, outdoorAmbient = nil, brightness = nil,
		fogEnd = nil, clockTime = nil, hideUi = nil, material = nil,
	}

	local decodedJson = nil
	if content:match("^%s*{") then
		local ok, data = pcall(function() return HttpService:JSONDecode(content) end)
		if ok and type(data) == "table" then
			decodedJson = data
		end
	end

	if decodedJson then
		if type(decodedJson.flags) == "table" then
			for k, v in pairs(decodedJson.flags) do
				cfg.flagsLines[#cfg.flagsLines + 1] = tostring(k) .. "=" .. tostring(v)
			end
		end
		local app = (type(decodedJson.appearance) == "table") and decodedJson.appearance or decodedJson
		cfg.iconAsset = app.icon or app.icons or app.iconAsset
		cfg.skyAsset = app.sky or app.skyAsset
		cfg.decalAsset = app.decal or app.texture or app.decalAsset
		cfg.uiTint = app.ui_tint or app.uiTint or app.tint
		cfg.ambient = app.ambient
		cfg.outdoorAmbient = app.outdoor_ambient or app.outdoorAmbient
		cfg.brightness = app.brightness
		cfg.fogEnd = app.fog_end or app.fogEnd
		cfg.clockTime = app.clock_time or app.clockTime
		cfg.hideUi = app.hide_ui or app.hideUi
		cfg.material = app.material
		for k, v in pairs(decodedJson) do
			if k ~= "flags" and k ~= "appearance" and type(v) ~= "table" then
				local lk = string.lower(tostring(k))
				if lk:find("^f?flag") or lk:find("^dfint") or lk:find("^fflag") or lk:find("^fint") or lk:find("^dflag") then
					cfg.flagsLines[#cfg.flagsLines + 1] = tostring(k) .. "=" .. tostring(v)
				end
			end
		end
	else
		for line in (content .. "\n"):gmatch("([^\n]*)\n") do
			local ln = trim(line:gsub("\r", ""))
			if ln ~= "" and ln:sub(1, 1) ~= "#" and ln:sub(1, 2) ~= "--" then
				local key, val = ln:match("^([%w_%.%-]+)%s*[:=]%s*(.+)$")
				if key and val then
					key = trim(key)
					val = trim(val:gsub('^"(.-)"$', "%1"))
					local lk = string.lower(key)
					if lk == "icon" or lk == "icons" or lk == "icon_asset" then cfg.iconAsset = val
					elseif lk == "sky" or lk == "sky_asset" then cfg.skyAsset = val
					elseif lk == "decal" or lk == "texture" then cfg.decalAsset = val
					elseif lk == "ui_tint" or lk == "tint" then cfg.uiTint = val
					elseif lk == "ambient" then cfg.ambient = val
					elseif lk == "outdoor_ambient" then cfg.outdoorAmbient = val
					elseif lk == "brightness" then cfg.brightness = val
					elseif lk == "fogend" or lk == "fog_end" then cfg.fogEnd = val
					elseif lk == "clocktime" or lk == "clock_time" then cfg.clockTime = val
					elseif lk == "hide_ui" or lk == "hideui" then cfg.hideUi = val
					elseif lk == "material" then cfg.material = val
					else
						cfg.flagsLines[#cfg.flagsLines + 1] = key .. "=" .. val
					end
				end
			end
		end
	end

	local appliedFlags = 0
	for _, fl in ipairs(cfg.flagsLines) do
		local k, v = fl:match("^([^=]+)=(.+)$")
		if k and v then
			k, v = trim(k), normVal(v)
			if Flags.allowed(k, v) then
				FS.write(INFLIGHT_FILE, k)
				if setOne(k, v) then
					appliedFlags = appliedFlags + 1
				end
				task.wait(Flags.opts.safeMode and 0.12 or 0.03)
			end
		end
	end
	FS.write(INFLIGHT_FILE, "")

	applyAppearanceBatch(cfg)
	return appliedFlags, cfg
end

onCleanup(function()
	Fleasion.restoreAppearance()
end)

-- ==========================================================
-- MACRO ENGINE (hotkey.txt)
-- ==========================================================
local HOTKEY_TEMPLATE = [[# HOTKEY - macros (o script le este arquivo e segue exatamente o que estiver aqui)
# Formato:   GATILHO -> acao ; acao ; acao
# Gatilhos:  Z X C V F Soru One Two Three Four
# Acoes:
#   key Z          aperta a skill Z        |  key Z 0.3   aperta e segura 0.3s  |  key Z x3  aperta 3 vezes
#   hold Z 0.5     segura a skill Z por 0.5s
#   wait 0.15      espera 0.15s
#   equip sword    troca de arma (melee, fruit, sword, gun ou parte do nome da arma)
#   click          toque no centro da tela (M1)
#   face           vira o boneco para a direcao da camera
]]

local Macro = { On = false, rules = {}, errors = {}, count = 0, text = nil, onReload = nil }

function Macro.parseAction(str)
	local cmd, rest = str:match("^(%S+)%s*(.-)$")
	cmd = string.lower(cmd or "")
	if cmd == "key" or cmd == "tap" or cmd == "hold" then
		local toks = {}
		for t in rest:gmatch("%S+") do
			toks[#toks + 1] = t
		end
		if #toks == 0 then
			return nil, cmd .. " sem tecla"
		end
		local name = SKILL_CANON[string.lower(toks[1])]
		if not name then
			return nil, "tecla '" .. toks[1] .. "' inválida"
		end
		local hold, count = 0, 1
		for k = 2, #toks do
			local x = toks[k]:match("^[xX](%d+)$")
			if x then
				count = math.clamp(tonumber(x), 1, 20)
			else
				local n = tonumber(toks[k])
				if n then
					hold = math.clamp(n, 0, 10)
				else
					return nil, "argumento '" .. toks[k] .. "' inválido"
				end
			end
		end
		if cmd == "hold" and hold == 0 then
			hold = 0.3
		end
		return { type = "key", name = name, hold = hold, count = count }
	elseif cmd == "wait" or cmd == "delay" then
		local n = tonumber(rest)
		if not n then
			return nil, "wait precisa de um número"
		end
		return { type = "wait", t = math.clamp(n, 0, 10) }
	elseif cmd == "equip" then
		if rest == "" then
			return nil, "equip sem nome da arma"
		end
		return { type = "equip", what = rest }
	elseif cmd == "click" then
		return { type = "click" }
	elseif cmd == "face" then
		return { type = "face" }
	end
	return nil, "ação '" .. cmd .. "' desconhecida"
end

function Macro.parseLine(line, no)
	local trig, acts = line:match("^(%S+)%s*%-%>%s*(.+)$")
	if not trig then
		return nil, "linha " .. no .. ": use  GATILHO -> ação ; ação"
	end
	local canon = SKILL_CANON[string.lower(trig)]
	if not canon then
		return nil, "linha " .. no .. ": gatilho '" .. trig .. "' inválido"
	end
	local list = {}
	for part in (acts .. ";"):gmatch("([^;]*);") do
		part = trim(part)
		if part ~= "" then
			local a, err = Macro.parseAction(part)
			if not a then
				return nil, "linha " .. no .. ": " .. err
			end
			list[#list + 1] = a
		end
	end
	if #list == 0 then
		return nil, "linha " .. no .. ": sem ações"
	end
	return { trigger = canon, actions = list }
end

function Macro.parse(content)
	local rules, errors, count, lineNo = {}, {}, 0, 0
	for line in (content .. "\n"):gmatch("([^\n]*)\n") do
		lineNo = lineNo + 1
		line = trim(line:gsub("\r", ""))
		if line ~= "" and line:sub(1, 1) ~= "#" and line:sub(1, 2) ~= "--" then
			line = line:gsub("=>", "->")
			local r, err = Macro.parseLine(line, lineNo)
			if r then
				local key = string.lower(r.trigger)
				rules[key] = rules[key] or {}
				table.insert(rules[key], r)
				count = count + 1
			else
				errors[#errors + 1] = err
			end
		end
	end
	return rules, errors, count
end

function Macro.reload(content)
	local rules, errors, count = Macro.parse(content)
	Macro.rules, Macro.errors, Macro.count, Macro.text = rules, errors, count, content
	Log(("hotkey: %d macro(s) carregada(s), %d erro(s)"):format(count, #errors))
	if Macro.onReload then
		Macro.onReload()
	end
end

function Macro.exec(rule)
	for _, a in ipairs(rule.actions) do
		if not Macro.On then
			return
		end
		if a.type == "key" then
			for i = 1, a.count do
				Skills.press(a.name, a.hold)
				if i < a.count then
					task.wait(0.05)
				end
			end
		elseif a.type == "wait" then
			task.wait(a.t)
		elseif a.type == "equip" then
			if not equipSmart(a.what) then
				Log("macro: arma '" .. a.what .. "' não encontrada")
			end
		elseif a.type == "click" then
			Skills.clickCenter()
		elseif a.type == "face" then
			faceCamera()
		end
	end
end

Triggers.on(function(name)
	if not Macro.On or Macro.count == 0 then
		return
	end
	local list = Macro.rules[string.lower(name)]
	if not list or not Lock.acquire() then
		return
	end
	local ok, err = pcall(function()
		for _, r in ipairs(list) do
			Macro.exec(r)
		end
	end)
	Lock.release(0.5)
	if not ok then
		Log("macro erro: " .. tostring(err))
	end
end)

task.spawn(function()
	local raw = FS.read("hotkey.txt")
	if not raw then
		raw = HOTKEY_TEMPLATE
		FS.write("hotkey.txt", raw)
	end
	Macro.reload(raw)
	while Alive do
		task.wait(1)
		local cur = FS.read("hotkey.txt")
		if cur and cur ~= Macro.text then
			Macro.reload(cur)
		end
	end
end)

-- ==========================================================
-- MODULO SORU AIM (DEFINIDO ANTES DAS JANELAS AHK)
-- ==========================================================
local SoruAimModule = {}
SoruAimModule.__init = function()
	local camera = Workspace.CurrentCamera
	local enabled = false
	local maxRange = 300
	local aimMode = "360"
	local fovType = "V1"
	local fovRadius = 100
	local priority = "Nearest"
	local showFOVCircle = false
	local currentTarget = nil
	local predictedPos = nil

	local fovGui = Instance.new("ScreenGui")
	fovGui.Name = "Nameless_Soru_FOV_Gui"
	fovGui.ResetOnSpawn = false
	fovGui.IgnoreGuiInset = true
	fovGui.Parent = (gethui and gethui()) or PlayerGui

	local fovFrame = Instance.new("Frame")
	fovFrame.Name = "SoruFOVCircle"
	fovFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	fovFrame.BackgroundTransparency = 1
	fovFrame.Visible = false
	fovFrame.Parent = fovGui

	local fovStroke = Instance.new("UIStroke")
	fovStroke.Color = Color3.fromRGB(0, 255, 0)
	fovStroke.Thickness = 2
	fovStroke.Parent = fovFrame

	local fovCorner = Instance.new("UICorner")
	fovCorner.CornerRadius = UDim.new(1, 0)
	fovCorner.Parent = fovFrame

	local function getHRP(model)
		return model and model:FindFirstChild("HumanoidRootPart")
	end

	local function isAlly(targetPlayer)
		local myGui = LocalPlayer:FindFirstChild("PlayerGui")
		local scrolling = myGui
			and myGui:FindFirstChild("Main")
			and myGui.Main:FindFirstChild("Allies")
			and myGui.Main.Allies:FindFirstChild("Container")
			and myGui.Main.Allies.Container:FindFirstChild("Allies")
			and myGui.Main.Allies.Container.Allies:FindFirstChild("ScrollingFrame")
		if scrolling then
			for _, frame in pairs(scrolling:GetDescendants()) do
				if frame:IsA("ImageButton") and frame.Name == targetPlayer.Name then
					return true
				end
			end
		end
		return false
	end

	local function isProtected(targetPlayer)
		local char = targetPlayer and targetPlayer.Character
		if not char then
			return true
		end
		if char:GetAttribute("SafeZone") == true or char:GetAttribute("PvpDisabled") == true or char:GetAttribute("CombatProtected") == true or char:GetAttribute("PVP") == false then
			return true
		end
		if targetPlayer:GetAttribute("SafeZone") == true or targetPlayer:GetAttribute("PvpDisabled") == true or targetPlayer:GetAttribute("CombatProtected") == true then
			return true
		end
		if char:FindFirstChild("SafeZone") or char:FindFirstChild("CombatPD") or char:FindFirstChild("PvpDisabled") or char:FindFirstChildWhichIsA("ForceField") then
			return true
		end
		return false
	end

	local function isEnemy(targetPlayer)
		if not targetPlayer or targetPlayer == LocalPlayer or isProtected(targetPlayer) then
			return false
		end
		local myTeam, targetTeam = LocalPlayer.Team, targetPlayer.Team
		if myTeam and targetTeam then
			if myTeam.Name == "Pirates" and targetTeam.Name == "Marines" then return true end
			if myTeam.Name == "Marines" and targetTeam.Name == "Pirates" then return true end
			if myTeam.Name == "Pirates" and targetTeam.Name == "Pirates" then return not isAlly(targetPlayer) end
			if myTeam.Name == "Marines" and targetTeam.Name == "Marines" then return false end
		end
		return true
	end

	local function getFOVCenter()
		if fovType == "V2" then
			return UIS:GetMouseLocation()
		end
		if not camera then
			camera = Workspace.CurrentCamera
		end
		return camera.ViewportSize / 2
	end

	local function isValid(hrp, lpHRP)
		if not hrp or not lpHRP then
			return false
		end
		if not camera then
			camera = Workspace.CurrentCamera
		end
		if aimMode == "180" then
			local dir = (hrp.Position - lpHRP.Position).Unit
			if lpHRP.CFrame.LookVector:Dot(dir) < 0 then
				return false
			end
		elseif aimMode == "FOV" then
			local screenPos, onScreen = camera:WorldToViewportPoint(hrp.Position)
			if not onScreen then
				return false
			end
			if (Vector2.new(screenPos.X, screenPos.Y) - getFOVCenter()).Magnitude > fovRadius then
				return false
			end
		end
		return true
	end

	local function getSoruTarget(lpHRP)
		if not lpHRP then
			return nil
		end
		if not camera then
			camera = Workspace.CurrentCamera
		end
		local valid = {}

		for _, pl in ipairs(Players:GetPlayers()) do
			if pl ~= LocalPlayer and isEnemy(pl) and pl.Character and pl.Character.Parent then
				local hum = pl.Character:FindFirstChildWhichIsA("Humanoid")
				local hrp = getHRP(pl.Character)
				if hum and hum.Health > 0 and hrp and isValid(hrp, lpHRP) then
					local dist = (hrp.Position - lpHRP.Position).Magnitude
					if dist <= maxRange then
						table.insert(valid, { HRP = hrp, Humanoid = hum, Distance = dist })
					end
				end
			end
		end

		if #valid == 0 then
			return nil
		end

		if aimMode == "360" or aimMode == "180" then
			if priority == "Nearest" then
				table.sort(valid, function(a, b) return a.Distance < b.Distance end)
			elseif priority == "Low HP" then
				table.sort(valid, function(a, b) return a.Humanoid.Health < b.Humanoid.Health end)
			elseif priority == "Looking At Me" then
				table.sort(valid, function(a, b)
					local dirA = (lpHRP.Position - a.HRP.Position).Unit
					local dirB = (lpHRP.Position - b.HRP.Position).Unit
					return a.HRP.CFrame.LookVector:Dot(dirA) > b.HRP.CFrame.LookVector:Dot(dirB)
				end)
			end
		else
			local center = getFOVCenter()
			table.sort(valid, function(a, b)
				local pA = camera:WorldToViewportPoint(a.HRP.Position)
				local pB = camera:WorldToViewportPoint(b.HRP.Position)
				return (Vector2.new(pA.X, pA.Y) - center).Magnitude < (Vector2.new(pB.X, pB.Y) - center).Magnitude
			end)
		end

		return valid[1].HRP
	end

	task.spawn(function()
		while Alive do
			task.wait(0.2)
			if enabled then
				local myHRP = getHRP(LocalPlayer.Character)
				local targetHRP = myHRP and getSoruTarget(myHRP)
				if targetHRP then
					currentTarget = targetHRP
					predictedPos = targetHRP.Position
				else
					currentTarget = nil
					predictedPos = nil
				end
			else
				currentTarget = nil
				predictedPos = nil
			end
		end
	end)

	bind(RunService.RenderStepped, function()
		if Alive and showFOVCircle and enabled then
			local center = getFOVCenter()
			fovFrame.Position = UDim2.new(0, center.X, 0, center.Y)
			fovFrame.Size = UDim2.new(0, fovRadius * 2, 0, fovRadius * 2)
			fovFrame.Visible = true
		else
			fovFrame.Visible = false
		end
	end)

	local mouse = LocalPlayer:GetMouse()
	task.spawn(function()
		local mt = getrawmetatable and getrawmetatable(game)
		if not mt then
			return
		end
		local oldIndex = mt.__index
		setreadonly(mt, false)

		genv.AHKSkilRewrite = function(packed)
			if Alive and enabled and predictedPos and packed[1] == "C" then
				local changed = false
				for i = 1, packed.n do
					if typeof(packed[i]) == "Vector3" then
						packed[i] = predictedPos
						changed = true
					end
				end
				return changed
			end
			return false
		end
		onCleanup(function()
			genv.AHKSkilRewrite = nil
		end)

		mt.__index = newcclosure(function(t, k)
			if Alive and enabled and predictedPos and t == mouse then
				if k == "Hit" then return CFrame.new(predictedPos) end
				if k == "Target" then return nil end
			end
			return oldIndex(t, k)
		end)

		setreadonly(mt, true)
	end)

	function SoruAimModule:SetEnabled(v)
		enabled = v and true or false
		if not enabled then
			currentTarget, predictedPos = nil, nil
		end
	end
	function SoruAimModule:SetRange(v) maxRange = tonumber(v) or 300 end
	function SoruAimModule:SetAimMode(v) aimMode = v end
	function SoruAimModule:SetFOVType(v) fovType = v end
	function SoruAimModule:SetFOVRadius(v) fovRadius = tonumber(v) or 100 end
	function SoruAimModule:SetPriority(v) priority = v end
	function SoruAimModule:SetShowFOVCircle(v) showFOVCircle = v and true or false end
	function SoruAimModule:GetPredictedPos() return predictedPos end
	function SoruAimModule:GetTarget() return currentTarget end
end
SoruAimModule.__init()
SoruAimModule.__init = nil

local function soru_aim()
	return SoruAimModule
end
genv.soru_aim = soru_aim
genv.NamelessSoruAimModule = SoruAimModule

onCleanup(function()
	SoruAimModule:SetEnabled(false)
	SoruAimModule:SetShowFOVCircle(false)
	pcall(function()
		local g = ((gethui and gethui()) or PlayerGui):FindFirstChild("Nameless_Soru_FOV_Gui")
		if g then
			g:Destroy()
		end
	end)
end)

-- ==========================================================
-- JANELAS AHK (SORU E COMBO) + FUNCAO SORU AHK REFEITA
-- ==========================================================
local DEF_T = 0.2
local Cats = {
	{ name = "Melee", tip = "Melee", slot = "One", keys = { "Z", "X", "C" } },
	{ name = "Fruit", tip = "Blox Fruit", slot = "Two", keys = { "Z", "X", "C", "V", "F" } },
	{ name = "Sword", tip = "Sword", slot = "Three", keys = { "Z", "X" } },
	{ name = "Gun", tip = "Gun", slot = "Four", keys = { "Z", "X" } },
}
local catInfo = {}
for _, c in ipairs(Cats) do
	catInfo[c.name] = c
end

local function clampNum(v, fallback)
	local n = tonumber(v)
	return n and math.clamp(n, 0, 5) or fallback
end

local function numTxt(s, fallback)
	return clampNum(tostring(s):match("[%d%.]+"), fallback)
end

local function winBtn(parent, text, size, pos, bg)
	local b = newInst("TextButton", {
		Size = size,
		Position = pos,
		BackgroundColor3 = bg or Theme.winBox,
		TextColor3 = Theme.text,
		Font = FontsEnum.bold,
		TextSize = 10,
		Text = text,
		AutoButtonColor = false,
	}, parent)
	round(b, 6)
	return b
end

local function miniSwitch(parent, pos, onTap)
	local pill = newInst("TextButton", {
		Size = UDim2.fromOffset(40, 20),
		Position = pos,
		BackgroundColor3 = Theme.off,
		Text = "",
		AutoButtonColor = false,
	}, parent)
	round(pill, 10)
	local knob = newInst("Frame", {
		Size = UDim2.fromOffset(14, 14),
		Position = UDim2.fromOffset(3, 3),
		BackgroundColor3 = Theme.text,
		BorderSizePixel = 0,
	}, pill)
	round(knob, 7)

	local function set(on)
		tween(pill, 0.12, { BackgroundColor3 = on and Theme.accent or Theme.off })
		tween(knob, 0.12, { Position = on and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3) })
	end
	pill.MouseButton1Click:Connect(onTap)
	return set
end

local function heldTip()
	local ch = LocalPlayer.Character
	for _, t in ipairs(ch and ch:GetChildren() or {}) do
		if t:IsA("Tool") then
			return t.ToolTip
		end
	end
	return nil
end

local function ensureHeld(tip, slot)
	for attempt = 1, 4 do
		if heldTip() == tip then
			if attempt > 1 then
				task.wait(0.15)
			end
			return true
		end
		if not equipByTip(tip) and slot then
			Skills.press(slot)
		end
		task.wait(math.max(Cfg.waitEquip, 0.12) + 0.05 * attempt)
	end
	return heldTip() == tip
end

-- Alinha o personagem para a posição prevista do SoruAimModule antes de disparar
local function aimAtSoruTargetIfAvailable()
	local targetHRP = SoruAimModule:GetTarget()
	local predPos = SoruAimModule:GetPredictedPos() or (targetHRP and targetHRP.Position)
	if not predPos then
		return false
	end
	local ch = LocalPlayer.Character
	local hrp = ch and ch:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return false
	end
	local flatTarget = Vector3.new(predPos.X, hrp.Position.Y, predPos.Z)
	if (flatTarget - hrp.Position).Magnitude >= 0.05 then
		pcall(function()
			hrp.CFrame = CFrame.lookAt(hrp.Position, flatTarget)
		end)
	end
	return true
end

local function makeAhk(kind, winOffset, btnPos)
	local A = {
		On = false,
		Queue = {},
		Cfg = {},
		Win = nil,
		Btn = nil,
		MacroBtn = nil,
		Mod = "V2",
		UseAim = true,
		status = nil,
	}
	for _, c in ipairs(Cats) do
		A.Cfg[c.name] = {}
		for _, k in ipairs(c.keys) do
			A.Cfg[c.name][k] = { on = false, delay = DEF_T, hold = DEF_T }
		end
	end
	local fileName = "ahk_" .. string.lower(kind) .. ".json"

	local function normalize()
		local inQ, clean = {}, {}
		for _, st in ipairs(A.Queue) do
			local d = A.Cfg[st.cat] and A.Cfg[st.cat][st.key]
			local id = st.cat .. "_" .. st.key
			if d and d.on and not inQ[id] then
				inQ[id] = true
				clean[#clean + 1] = st
			end
		end
		for _, c in ipairs(Cats) do
			for _, k in ipairs(c.keys) do
				local d = A.Cfg[c.name][k]
				if d.on and not inQ[c.name .. "_" .. k] then
					clean[#clean + 1] = { cat = c.name, key = k, switchDelay = 0.15 }
				end
			end
		end
		A.Queue = clean
	end

	function A.export()
		local data = { mod = A.Mod, useAim = A.UseAim, queue = {}, cfg = {} }
		for _, st in ipairs(A.Queue) do
			data.queue[#data.queue + 1] = { cat = st.cat, key = st.key, sw = st.switchDelay }
		end
		for _, c in ipairs(Cats) do
			for _, k in ipairs(c.keys) do
				local d = A.Cfg[c.name][k]
				data.cfg[c.name .. "_" .. k] = { on = d.on, delay = d.delay, hold = d.hold }
			end
		end
		return HttpService:JSONEncode(data)
	end

	function A.import(jsonStr)
		local ok, data = pcall(function() return HttpService:JSONDecode(jsonStr) end)
		if not ok or type(data) ~= "table" then
			return false, "JSON inválido"
		end
		if data.mod == "V1" or data.mod == "V2" then
			A.Mod = data.mod
		end
		if type(data.useAim) == "boolean" then
			A.UseAim = data.useAim
		end
		if type(data.cfg) == "table" then
			for _, c in ipairs(Cats) do
				for _, k in ipairs(c.keys) do
					local s = data.cfg[c.name .. "_" .. k]
					if type(s) == "table" then
						local d = A.Cfg[c.name][k]
						d.on = (s.on == true)
						d.delay = clampNum(s.delay, DEF_T)
						d.hold = clampNum(s.hold, DEF_T)
					end
				end
			end
		end
		A.Queue = {}
		if type(data.queue) == "table" then
			for _, q in ipairs(data.queue) do
				if type(q) == "table" and A.Cfg[q.cat] and A.Cfg[q.cat][q.key] then
					A.Queue[#A.Queue + 1] = { cat = q.cat, key = q.key, switchDelay = clampNum(q.sw, 0.15) }
				end
			end
		end
		normalize()
		return true
	end

	function A.reset()
		for _, c in ipairs(Cats) do
			for _, k in ipairs(c.keys) do
				local d = A.Cfg[c.name][k]
				d.on, d.delay, d.hold = false, DEF_T, DEF_T
			end
		end
		A.Queue = {}
		A.Mod = "V2"
		A.UseAim = true
	end

	local saved = FS.read(fileName)
	if saved then
		A.import(saved)
	end

	-- Função Soru AHK refeita com suporte a V1/V2, Aim do SoruAimModule e fila ordenada
	function A.run()
		if not A.On then
			return
		end
		if #A.Queue == 0 then
			Log("AHK " .. kind .. ": fila vazia - ligue as skills na janela")
			if A.status then
				A.status("Fila vazia: ligue skills na janela", Theme.gold)
			end
			return
		end
		if not Lock.acquire() then
			Log("AHK " .. kind .. ": ocupado, gatilho ignorado")
			return
		end

		local q = {}
		for _, st in ipairs(A.Queue) do
			q[#q + 1] = st
		end

		task.spawn(function()
			if A.status then
				A.status("Executando fila...", Theme.gold)
			end

			local ok, err = pcall(function()
				local lastCat = nil
				if kind == "Soru" then
					task.wait(math.max(0.05, Cfg.soruWait or 0.12))
				end

				for idx, st in ipairs(q) do
					if not A.On or not Alive then
						break
					end
					local d = A.Cfg[st.cat] and A.Cfg[st.cat][st.key]
					if d and d.on then
						local info = catInfo[st.cat]

						-- V2: troca de arma por tipo; V1: usa o atalho de slot direto sem forçar troca por tipo
						if A.Mod == "V2" and info then
							if lastCat and lastCat ~= st.cat then
								task.wait(math.clamp(st.switchDelay or 0.12, 0, 5))
							end
							if not ensureHeld(info.tip, info.slot) then
								equipSmart(string.lower(st.cat))
								task.wait(Cfg.waitEquip)
							end
							lastCat = st.cat
						elseif A.Mod == "V1" and info and info.slot then
							if lastCat and lastCat ~= st.cat then
								Skills.press(info.slot, 0.03)
								task.wait(math.clamp(st.switchDelay or 0.08, 0, 5))
							end
							lastCat = st.cat
						end

						if d.delay > 0 then
							task.wait(d.delay)
						end

						if A.UseAim and not aimAtSoruTargetIfAvailable() and Cfg.faceCam then
							faceCamera()
						elseif not A.UseAim and Cfg.faceCam then
							faceCamera()
						end

						Skills.press(st.key, d.hold)
						if A.status then
							A.status(("[%d] %s %s enviado"):format(idx, st.cat, st.key), Theme.good)
						end
						RunService.Heartbeat:Wait()
					end
				end
			end)

			task.wait(0.15)
			Lock.release(0.6)
			if A.status then
				A.status(ok and "Pronto" or ("Erro: " .. tostring(err)), ok and Theme.good or Theme.bad)
			end
		end)
	end

	local buildWindow
	local function rebuild()
		if not A.Win then
			return
		end
		local vis, pos = A.Win.Visible, A.Win.Position
		A.Win:Destroy()
		A.Win = buildWindow()
		A.Win.Position = pos
		A.Win.Visible = vis
	end

	function buildWindow()
		local W = newInst("Frame", {
			Size = UDim2.fromOffset(560, 330),
			Position = UDim2.new(0.5, winOffset, 0.5, winOffset),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Theme.winBg,
			BorderSizePixel = 0,
			Active = true,
			ZIndex = 30,
		}, Gui)
		round(W, 12)
		stroke(W, Color3.fromRGB(120, 70, 230), 1.5)
		newInst("UIScale", { Scale = math.min(1, MainScale.Scale) }, W)

		local H = newInst("Frame", { Size = UDim2.new(1, -120, 0, 34), BackgroundTransparency = 1 }, W)
		makeLabel(H, "AHK " .. string.upper(kind), 13, Theme.purple, FontsEnum.bold, {
			Size = UDim2.new(1, 0, 1, 0),
			Position = UDim2.fromOffset(12, 0),
		})
		makeDrag(H, nil, W)
		winBtn(W, "-", UDim2.fromOffset(28, 24), UDim2.new(1, -36, 0, 5)).MouseButton1Click:Connect(function()
			W.Visible = false
		end)

		local L = newInst("Frame", {
			Size = UDim2.fromOffset(262, 280),
			Position = UDim2.fromOffset(10, 40),
			BackgroundColor3 = Color3.fromRGB(20, 16, 30),
			BorderSizePixel = 0,
		}, W)
		round(L, 8)

		local R = newInst("Frame", {
			Size = UDim2.fromOffset(268, 280),
			Position = UDim2.fromOffset(282, 40),
			BackgroundColor3 = Color3.fromRGB(20, 16, 30),
			BorderSizePixel = 0,
		}, W)
		round(R, 8)

		makeLabel(R, "FILA", 10, Theme.purple, FontsEnum.bold, {
			Size = UDim2.new(1, -16, 0, 20),
			Position = UDim2.fromOffset(8, 6),
		})
		local QS = newInst("ScrollingFrame", {
			Size = UDim2.new(1, -16, 0, 148),
			Position = UDim2.fromOffset(8, 26),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollBarThickness = 2,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
		}, R)
		newInst("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, QS)

		local setters, delayBoxes = {}, {}
		local redrawQueue
		function redrawQueue()
			for _, c in ipairs(QS:GetChildren()) do
				if c:IsA("Frame") then
					c:Destroy()
				end
			end
			local order, prev = 0, nil
			for idx, st in ipairs(A.Queue) do
				if prev and prev ~= st.cat then
					order = order + 1
					local sw = newInst("Frame", {
						Size = UDim2.new(1, -4, 0, 22),
						BackgroundColor3 = Theme.winBg,
						BorderSizePixel = 0,
						LayoutOrder = order,
					}, QS)
					round(sw, 4)
					makeLabel(sw, "Delay da troca de arma", 9, Theme.gold, FontsEnum.bold, {
						Size = UDim2.new(1, -64, 1, 0),
						Position = UDim2.fromOffset(8, 0),
					})
					local box = newInst("TextBox", {
						Size = UDim2.fromOffset(52, 16),
						Position = UDim2.new(1, -56, 0, 3),
						BackgroundColor3 = Theme.winBox,
						TextColor3 = Theme.gold,
						Text = (st.switchDelay or 0.15) .. "s",
						ClearTextOnFocus = false,
						Font = FontsEnum.bold,
						TextSize = 9,
					}, sw)
					round(box, 4)
					box.FocusLost:Connect(function()
						st.switchDelay = numTxt(box.Text, 0.15)
						box.Text = st.switchDelay .. "s"
					end)
				end
				order = order + 1
				local d = A.Cfg[st.cat][st.key]
				local row = newInst("Frame", {
					Size = UDim2.new(1, -4, 0, 26),
					BackgroundColor3 = Theme.winBg,
					BorderSizePixel = 0,
					LayoutOrder = order,
				}, QS)
				round(row, 4)
				makeLabel(row, ("[%d] %s %s  D:%ss H:%ss"):format(idx, st.cat, st.key, d.delay, d.hold), 9, Theme.text, FontsEnum.bold, {
					Size = UDim2.new(1, -30, 1, 0),
					Position = UDim2.fromOffset(8, 0),
				})
				local del = winBtn(row, "x", UDim2.fromOffset(18, 18), UDim2.new(1, -22, 0.5, -9))
				del.TextColor3 = Theme.bad
				del.MouseButton1Click:Connect(function()
					d.on = false
					local sset = setters[st.cat .. "_" .. st.key]
					if sset then
						sset(false)
					end
					for i2, q in ipairs(A.Queue) do
						if q == st then
							table.remove(A.Queue, i2)
							break
						end
					end
					redrawQueue()
				end)
				prev = st.cat
			end
		end

		local stl = makeLabel(R, "Pronto", 9, Theme.good, Enum.Font.Code, {
			Size = UDim2.new(1, -16, 0, 14),
			Position = UDim2.fromOffset(8, 258),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		A.status = function(t, col)
			if stl.Parent then
				stl.Text = t
				stl.TextColor3 = col or Theme.good
			end
		end

		local smart = winBtn(R, "DELAY SMART", UDim2.new(0.5, -12, 0, 26), UDim2.fromOffset(8, 180))
		smart.TextColor3 = Theme.gold
		local runBtn = winBtn(R, "RODAR FILA", UDim2.new(0.5, -12, 0, 26), UDim2.new(0.5, 4, 0, 180), Theme.accent)
		local resetBtn = winBtn(R, "RESET", UDim2.new(0.33, -8, 0, 26), UDim2.fromOffset(8, 212))
		resetBtn.TextColor3 = Theme.bad
		local saveBtn = winBtn(R, "SAVE", UDim2.new(0.33, -8, 0, 26), UDim2.new(0.33, 0, 0, 212))
		local shareBtn = winBtn(R, "SHARE", UDim2.new(0.33, -8, 0, 26), UDim2.new(0.66, 0, 0, 212))

		smart.MouseButton1Click:Connect(function()
			local ping = LocalPlayer:GetNetworkPing()
			local prev = nil
			for idx, st in ipairs(A.Queue) do
				local d = A.Cfg[st.cat][st.key]
				local v = (idx == 1) and math.max(0.05, ping * 1.2) or math.max(0.04, ping * 0.9)
				if prev and prev ~= st.cat then
					st.switchDelay = math.clamp(tonumber(("%.2f"):format(ping * 1.5)), 0.15, 5)
				end
				d.delay = tonumber(("%.2f"):format(v))
				local tb = delayBoxes[st.cat .. "_" .. st.key]
				if tb then
					tb.Text = d.delay .. "s"
				end
				prev = st.cat
			end
			redrawQueue()
			A.status("Delays calculados pelo ping", Theme.good)
		end)

		runBtn.MouseButton1Click:Connect(function()
			if #A.Queue == 0 then
				A.status("Fila vazia: ligue as skills", Theme.bad)
				return
			end
			A.run()
		end)

		resetBtn.MouseButton1Click:Connect(function()
			A.reset()
			rebuild()
			A.status("Resetado", Theme.good)
		end)

		saveBtn.MouseButton1Click:Connect(function()
			local ok = FS.write(fileName, A.export())
			A.status(ok and "Salvo em AHKSkil/" .. fileName or "Não foi possível salvar", ok and Theme.good or Theme.bad)
		end)

		local share = newInst("Frame", {
			Size = UDim2.fromOffset(500, 210),
			Position = UDim2.fromOffset(30, 60),
			BackgroundColor3 = Theme.winBg,
			Visible = false,
			ZIndex = 40,
		}, W)
		round(share, 10)
		stroke(share, Theme.purple, 1.5)

		local shScroll = newInst("ScrollingFrame", {
			Size = UDim2.new(1, -20, 0, 128),
			Position = UDim2.fromOffset(10, 14),
			BackgroundColor3 = Theme.winRow,
			BorderSizePixel = 0,
			ScrollBarThickness = 3,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ZIndex = 41,
		}, share)
		round(shScroll, 6)

		local shBox = newInst("TextBox", {
			Size = UDim2.new(1, -8, 0, 110),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			TextColor3 = Theme.text,
			Font = Enum.Font.Code,
			TextSize = 10,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			MultiLine = true,
			ClearTextOnFocus = false,
			TextWrapped = true,
			Text = "",
			ZIndex = 42,
		}, shScroll)

		local shMsg = makeLabel(share, "", 9, Theme.good, Enum.Font.Code, {
			Size = UDim2.new(1, -20, 0, 14),
			Position = UDim2.fromOffset(10, 150),
			ZIndex = 41,
		})
		local shCopy = winBtn(share, "COPIAR", UDim2.fromOffset(110, 28), UDim2.fromOffset(10, 170))
		local shImp = winBtn(share, "IMPORTAR", UDim2.fromOffset(110, 28), UDim2.fromOffset(128, 170), Theme.accent)
		local shClose = winBtn(share, "FECHAR", UDim2.fromOffset(110, 28), UDim2.new(1, -120, 0, 170))
		for _, b in ipairs({ shCopy, shImp, shClose }) do
			b.ZIndex = 41
		end

		shareBtn.MouseButton1Click:Connect(function()
			shBox.Text = A.export()
			shMsg.Text = ""
			share.Visible = true
		end)
		shClose.MouseButton1Click:Connect(function()
			share.Visible = false
		end)
		shCopy.MouseButton1Click:Connect(function()
			local ok = pcall(function() setclipboard(shBox.Text) end)
			shMsg.Text = ok and "Copiado!" or "Sem suporte a setclipboard"
			shMsg.TextColor3 = ok and Theme.good or Theme.bad
		end)
		shImp.MouseButton1Click:Connect(function()
			local ok, err = A.import(shBox.Text)
			if ok then
				share.Visible = false
				rebuild()
				A.status("Config importada", Theme.good)
			else
				shMsg.Text = tostring(err)
				shMsg.TextColor3 = Theme.bad
			end
		end)

		if kind == "Combo" then
			local macroTog = winBtn(W, "", UDim2.fromOffset(42, 24), UDim2.new(1, -86, 0, 5))
			local function setMacroBtn(on)
				if on and not A.MacroBtn then
					local b = newInst("TextButton", {
						Size = UDim2.fromOffset(40, 26),
						Position = UDim2.fromScale(0.85, 0.4),
						BackgroundColor3 = Theme.winBg,
						Text = "RUN",
						TextColor3 = Theme.purple,
						Font = FontsEnum.bold,
						TextSize = 9,
						AutoButtonColor = false,
						ZIndex = 46,
					}, Gui)
					round(b, 7)
					stroke(b, Color3.fromRGB(150, 100, 255), 1.4)
					makeDrag(b, function() A.run() end)
					A.MacroBtn = b
				elseif not on and A.MacroBtn then
					A.MacroBtn:Destroy()
					A.MacroBtn = nil
				end
				macroTog.TextColor3 = A.MacroBtn and Theme.good or Theme.purple
			end
			macroTog.MouseButton1Click:Connect(function()
				setMacroBtn(not A.MacroBtn)
			end)
			setMacroBtn(true)
		end

		makeLabel(L, "MODO", 10, Theme.text, FontsEnum.bold, {
			Size = UDim2.new(0.2, 0, 0, 22),
			Position = UDim2.fromOffset(10, 6),
		})
		local modBtn = winBtn(L, "", UDim2.fromOffset(115, 22), UDim2.new(0.24, 0, 0, 6))
		modBtn.TextColor3 = Theme.purple
		local function modText()
			modBtn.Text = (A.Mod == "V2") and "V2: tipo" or "V1: slot"
		end
		modText()
		modBtn.MouseButton1Click:Connect(function()
			A.Mod = (A.Mod == "V2") and "V1" or "V2"
			modText()
		end)

		local aimBtn = winBtn(L, "", UDim2.fromOffset(72, 22), UDim2.new(1, -80, 0, 6))
		local function aimText()
			aimBtn.Text = A.UseAim and "AIM: ON" or "AIM: OFF"
			aimBtn.TextColor3 = A.UseAim and Theme.good or Theme.dim
		end
		aimText()
		aimBtn.MouseButton1Click:Connect(function()
			A.UseAim = not A.UseAim
			aimText()
		end)

		local tabs, pages = {}, {}
		local function showCat(n)
			for name, pg in pairs(pages) do
				pg.Visible = (name == n)
			end
			for name, b in pairs(tabs) do
				b.TextColor3 = (name == n) and Theme.purple or Color3.fromRGB(190, 190, 205)
			end
		end

		for ci, c in ipairs(Cats) do
			local name = c.name
			local tb = newInst("TextButton", {
				Size = UDim2.new(0.25, 0, 0, 22),
				Position = UDim2.new((ci - 1) * 0.25, 0, 0, 34),
				BackgroundTransparency = 1,
				Text = name,
				Font = FontsEnum.bold,
				TextSize = 11,
			}, L)
			tabs[name] = tb
			tb.MouseButton1Click:Connect(function() showCat(name) end)

			local pg = newInst("ScrollingFrame", {
				Size = UDim2.new(1, -12, 0, 214),
				Position = UDim2.fromOffset(6, 60),
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ScrollBarThickness = 2,
				CanvasSize = UDim2.new(),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				Visible = false,
			}, L)
			newInst("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, pg)
			pages[name] = pg

			for ki, key in ipairs(c.keys) do
				local cfg = A.Cfg[name][key]
				local id = name .. "_" .. key
				local row = newInst("Frame", {
					Size = UDim2.new(1, -4, 0, 30),
					BackgroundColor3 = Theme.winRow,
					BorderSizePixel = 0,
					LayoutOrder = ki,
				}, pg)
				round(row, 6)
				makeLabel(row, key, 10, Theme.text, FontsEnum.bold, {
					Size = UDim2.fromOffset(42, 30),
					Position = UDim2.fromOffset(8, 0),
				})

				local function mkBox(x, ph, val)
					local tb2 = newInst("TextBox", {
						Size = UDim2.fromOffset(52, 22),
						Position = UDim2.fromOffset(x, 4),
						BackgroundColor3 = Theme.winBg,
						TextColor3 = Theme.purple,
						Text = val .. "s",
						PlaceholderText = ph,
						ClearTextOnFocus = false,
						Font = FontsEnum.bold,
						TextSize = 9,
					}, row)
					round(tb2, 4)
					return tb2
				end

				local dBox, hBox = mkBox(52, "Delay", cfg.delay), mkBox(110, "Hold", cfg.hold)
				delayBoxes[id] = dBox
				dBox.FocusLost:Connect(function()
					cfg.delay = numTxt(dBox.Text, DEF_T)
					dBox.Text = cfg.delay .. "s"
					redrawQueue()
				end)
				hBox.FocusLost:Connect(function()
					cfg.hold = numTxt(hBox.Text, DEF_T)
					hBox.Text = cfg.hold .. "s"
					redrawQueue()
				end)

				local set
				set = miniSwitch(row, UDim2.new(1, -48, 0.5, -10), function()
					cfg.on = not cfg.on
					set(cfg.on)
					if cfg.on then
						A.Queue[#A.Queue + 1] = { cat = name, key = key, switchDelay = 0.15 }
					else
						for i2, q in ipairs(A.Queue) do
							if q.cat == name and q.key == key then
								table.remove(A.Queue, i2)
								break
							end
						end
					end
					redrawQueue()
				end)
				setters[id] = set
				set(cfg.on)
			end
		end

		showCat("Melee")
		redrawQueue()
		return W
	end

	local function buildButton()
		local b = newInst("ImageButton", {
			Size = UDim2.fromOffset(40, 40),
			Position = btnPos,
			BackgroundColor3 = Theme.winBg,
			Image = "",
			ScaleType = Enum.ScaleType.Crop,
			AutoButtonColor = false,
			ZIndex = 45,
		}, Gui)
		round(b, 20)
		stroke(b, Color3.fromRGB(150, 100, 255), 1.6)
		task.spawn(function()
			local ok, asset = pcall(function()
				if not (isfile and isfile("ahk_win_btn.jpg")) then
					writefile("ahk_win_btn.jpg", game:HttpGet(ASSETS.AHK_BTN))
				end
				return getcustomasset("ahk_win_btn.jpg")
			end)
			if ok and asset and b.Parent then
				b.Image = asset
			end
		end)
		makeDrag(b, function()
			if A.Win then
				A.Win.Visible = not A.Win.Visible
			end
		end)
		return b
	end

	function A.set(on)
		A.On = on
		if on then
			if not A.Win then A.Win = buildWindow() end
			if not A.Btn then A.Btn = buildButton() end
			A.Win.Visible = true
		else
			if A.Win then A.Win:Destroy(); A.Win = nil end
			if A.Btn then A.Btn:Destroy(); A.Btn = nil end
			if A.MacroBtn then A.MacroBtn:Destroy(); A.MacroBtn = nil end
			A.status = nil
		end
	end

	return A
end

local ahkSoru = makeAhk("Soru", 0, UDim2.fromScale(0.03, 0.55))
local ahkCombo = makeAhk("Combo", 16, UDim2.fromScale(0.03, 0.72))

-- Exposição global da função Soru AHK refeita
genv.SoruAHK = ahkSoru

Triggers.on(function(name)
	if name == "Soru" and ahkSoru.On then
		task.defer(function()
			ahkSoru.run()
		end)
	end
end)

onCleanup(function()
	genv.SoruAHK = nil
	ahkSoru.set(false)
	ahkCombo.set(false)
end)

-- ==========================================================
-- FZ / FC
-- ==========================================================
local FZ = { mode = nil, armed = false, delayD = 0.15, floatBtn = nil, pick = { cat = "Estilo", key = "Z" } }

local function fzRefreshFloat()
	local b = FZ.floatBtn
	if not b then
		return
	end
	b.TextTransparency = FZ.armed and 0 or 0.55
	b.BackgroundTransparency = FZ.armed and 0.3 or 0.6
	local st = b:FindFirstChildOfClass("UIStroke")
	if st then
		st.Transparency = FZ.armed and 0 or 0.6
	end
end

local function fzDestroyFloat()
	if FZ.floatBtn then
		FZ.floatBtn:Destroy()
		FZ.floatBtn = nil
	end
end

local function fzCreateFloat(text)
	fzDestroyFloat()
	local b = newInst("TextButton", {
		Size = UDim2.fromOffset(40, 40),
		Position = UDim2.fromScale(0.85, 0.45),
		BackgroundColor3 = Color3.new(0, 0, 0),
		Text = text,
		TextColor3 = Color3.new(1, 1, 1),
		Font = FontsEnum.bold,
		TextSize = 11,
		AutoButtonColor = false,
		ZIndex = 40,
	}, Gui)
	round(b, 20)
	stroke(b, Color3.new(1, 1, 1), 1.4)
	FZ.floatBtn = b
	FZ.armed = true
	fzRefreshFloat()
	makeDrag(b, function()
		FZ.armed = not FZ.armed
		fzRefreshFloat()
	end)
end

local function fzSetMode(m)
	FZ.mode = m
	if m then
		fzCreateFloat(m == "FD" and "FZ\nDark" or "F\nPortal")
	else
		FZ.armed = false
		fzDestroyFloat()
	end
end

onCleanup(fzDestroyFloat)

Triggers.on(function(name)
	if name ~= "F" or not FZ.mode or not FZ.armed then
		return
	end
	if FZ.mode == "FP" and not portalEquipped() then
		Log("F detectado, mas a Portal não está equipada (atual: " .. heldToolName() .. ")")
		return
	end
	if not Lock.acquire() then
		return
	end
	local ok, err = pcall(function()
		if FZ.mode == "FD" then
			local held = string.lower(heldToolName())
			if not string.find(held, "dark", 1, true) then
				Log("FZ Dark: a fruta Dark não está na mão (atual: " .. heldToolName() .. ")")
				return
			end
			task.wait(FZ.delayD)
			equipSmart("melee")
			task.wait(0.12)
			if Cfg.faceCam then
				faceCamera()
			end
			Skills.press("Z")
		else
			task.wait(0.15)
			local what = ({ Estilo = "melee", Fruta = "fruit", Espada = "sword", Arma = "gun" })[FZ.pick.cat] or "melee"
			equipSmart(what)
			task.wait(0.15)
			if Cfg.faceCam then
				faceCamera()
			end
			Skills.press(FZ.pick.key)
		end
	end)
	Lock.release(1)
	if not ok then
		Log("FZ/FC erro: " .. tostring(err))
	end
end)

local function pickWindow(_, groups, pos, onPick, actions)
	local W = newInst("Frame", {
		Size = UDim2.fromOffset(300, 60 + #groups * 50 + (actions and 36 or 0)),
		Position = pos,
		BackgroundColor3 = Theme.winBg,
		BorderSizePixel = 0,
		Active = true,
		Visible = false,
		ZIndex = 30,
	}, Gui)
	round(W, 12)
	stroke(W, Color3.fromRGB(120, 70, 230), 1.5)
	local H = newInst("Frame", { Size = UDim2.new(1, -40, 0, 34), BackgroundTransparency = 1 }, W)
	makeDrag(H, nil, W)
	winBtn(W, "-", UDim2.fromOffset(26, 22), UDim2.new(1, -32, 0, 6)).MouseButton1Click:Connect(function()
		W.Visible = false
	end)

	local btns = {}
	for gi, g in ipairs(groups) do
		local y = 40 + (gi - 1) * 50
		makeLabel(W, g.name, 10, Theme.dim, FontsEnum.med, {
			Size = UDim2.fromOffset(280, 14),
			Position = UDim2.fromOffset(12, y),
		})
		local n = #g.items
		local w = math.floor((276 - (n - 1) * 4) / n)
		for i, it in ipairs(g.items) do
			local b = winBtn(W, it, UDim2.fromOffset(w, 24), UDim2.fromOffset(12 + (i - 1) * (w + 4), y + 16))
			b.MouseButton1Click:Connect(function()
				g.value = it
				for _, bb in ipairs(btns) do
					if bb.g == g then
						bb.b.BackgroundColor3 = (bb.it == it) and Theme.accent or Theme.winBox
					end
				end
				if onPick then
					onPick(g.id, it)
				end
			end)
			btns[#btns + 1] = { b = b, g = g, it = it }
		end
	end

	if actions then
		local ay = 40 + #groups * 50 + 2
		local aw = math.floor((276 - (#actions - 1) * 4) / #actions)
		for i, ac in ipairs(actions) do
			local b = winBtn(W, ac.label, UDim2.fromOffset(aw, 26), UDim2.fromOffset(12 + (i - 1) * (aw + 4), ay), ac.color)
			b.MouseButton1Click:Connect(ac.fn)
		end
	end

	local api = { Win = W }
	function api.set(id, val)
		for _, bb in ipairs(btns) do
			if bb.g.id == id then
				bb.g.value = val
				bb.b.BackgroundColor3 = (bb.it == val) and Theme.accent or Theme.winBox
			end
		end
	end
	function api.show(v)
		W.Visible = v
	end
	onCleanup(function() W:Destroy() end)
	return api
end

-- ==========================================================
-- CRIACAO DAS ABAS
-- ==========================================================
local Tab = {}
addCategory("Combate")
Tab.Legit = addTab("Legit", "A", "mira")
Tab.Fz = addTab("FZ/FC", "F", "espadas")
Tab.Mac = addTab("Macro", "M", "pasta")
Tab.Movimento = addTab("Movimento", "V", "raio")

addCategory("Visual")
Tab.Skin = addTab("Skin", "S", "tinta")
Tab.Font = addTab("Fontes", "T")
Tab.Mods = addTab("Mods", "+", "cubo2")
Tab.Glitch = addTab("Glitch", "G", "raio")
Tab.Fleasion = addTab("Fleasion", "FL", "blusa")

addCategory("Sistema")
Tab.Flags = addTab("Flags", "#", "foguete")
Tab.Cfg = addTab("Config", "*", "engrenagem")

-- Aba Legit
xpcall(function()
	local s1 = Tab.Legit:Section(1, "AHK Soru")
	s1:Status("Ao usar o Soru, troca de arma e usa as skills escolhidas na janela.")
	s1:Toggle({ label = "Ativar AHK Soru (janela)", key = "ahk.soru", default = false, onChange = function(v) ahkSoru.set(v) end })
	s1:Slider({ label = "Espera após o Soru (s)", key = "cfg.soruWait", min = 0.05, max = 1, step = 0.01, default = 0.12, onChange = function(v) Cfg.soruWait = v end })
	local soruStat = s1:Status("Último gatilho: nenhum ainda")
	Triggers.on(function(name, src)
		if name == "Soru" then
			soruStat.Set("Último gatilho: Soru (" .. tostring(src) .. ")", Theme.good)
		end
	end)

	local s2 = Tab.Legit:Section(1, "AHK Combo")
	s2:Status("Monte a fila e toque no botão RUN (ou RODAR FILA) para executar.")
	s2:Toggle({ label = "Ativar AHK Combo (janela)", key = "ahk.combo", default = false, onChange = function(v) ahkCombo.set(v) end })

	local sAim = Tab.Legit:Section(2, "Soru Aim")
	sAim:Toggle({ label = "Ativar soru aim", key = "legit.soruaim", default = false, onChange = function(v) soru_aim():SetEnabled(v) end })
	sAim:Toggle({ label = "Mostrar círculo FOV", key = "legit.soruaim.fovcircle", default = false, onChange = function(v) soru_aim():SetShowFOVCircle(v) end })
	sAim:Dropdown({ label = "Modo de mira", key = "legit.soruaim.mode", options = { "360", "180", "FOV" }, default = "360", onChange = function(v) soru_aim():SetAimMode(v) end })
	sAim:Dropdown({ label = "Centro do FOV", key = "legit.soruaim.fovtype", options = { "V1", "V2" }, default = "V1", onChange = function(v) soru_aim():SetFOVType(v) end })
	sAim:Dropdown({ label = "Prioridade", key = "legit.soruaim.prio", options = { "Nearest", "Low HP", "Looking At Me" }, default = "Nearest", onChange = function(v) soru_aim():SetPriority(v) end })
	sAim:Slider({ label = "Raio FOV", key = "legit.soruaim.fovradius", min = 20, max = 500, step = 5, default = 100, onChange = function(v) soru_aim():SetFOVRadius(v) end })
	sAim:Slider({ label = "Alcance máximo", key = "legit.soruaim.range", min = 50, max = 1000, step = 10, default = 300, onChange = function(v) soru_aim():SetRange(v) end })
	sAim:Status("Mira automática para alvos válidos usando Nameless Soru Auto Aim.")
end, function(e) Log("Erro na aba Legit: " .. tostring(e)) end)

-- Aba FZ/FC
xpcall(function()
	local fpTog, fdTog
	local fpWin = pickWindow("", {
		{ id = "cat", name = "Categoria", items = { "Estilo", "Fruta", "Espada", "Arma" }, value = "Estilo" },
		{ id = "key", name = "Skill", items = { "Z", "X", "C", "V", "F" }, value = "Z" },
	}, UDim2.fromScale(0.35, 0.3), function(id, v)
		FZ.pick[id] = v
		Store.set("fp." .. id, v)
	end)

	FZ.pick.cat = Store.get("fp.cat") or "Estilo"
	FZ.pick.key = Store.get("fp.key") or "Z"
	fpWin.set("cat", FZ.pick.cat)
	fpWin.set("key", FZ.pick.key)

	local s1 = Tab.Fz:Section(1, "Skill F Portal")
	fpTog = s1:Toggle({ label = "Skill F Portal", key = "fp.on", default = false, onChange = function(v)
		if v then
			if fdTog then fdTog.apply(false) end
			fzSetMode("FP")
		elseif FZ.mode == "FP" then
			fzSetMode(nil)
		end
		fpWin.show(v)
	end })
	s1:Status("Segure a Portal, use o F. Escolha na janela qual skill sai depois: Estilo, Fruta, Espada ou Arma + Z, X, C, V ou F.")

	local s5 = Tab.Fz:Section(1, "FZ Dark")
	fdTog = s5:Toggle({ label = "Ativar FZ Dark", key = "fd.on", default = false, onChange = function(v)
		if v then
			if fpTog then fpTog.apply(false) end
			fzSetMode("FD")
		elseif FZ.mode == "FD" then
			fzSetMode(nil)
		end
	end })
	s5:Status("Segure a fruta Dark, use o F. O script troca para o estilo de luta e usa o Z.")

	local s3 = Tab.Fz:Section(2, "Opções")
	s3:Toggle({ label = "Virar para a câmera antes", key = "fz.face", default = false, onChange = function(v) Cfg.faceCam = v end })

	local s4 = Tab.Fz:Section(2, "Diagnóstico")
	local fzInfo = s4:Status("...")
	task.spawn(function()
		while Alive do
			local f = Skills.slots.F.obj and "botão F: achado" or "botão F: não achado (abra o painel de skills)"
			fzInfo.Set("Arma na mão: " .. heldToolName() .. "\n" .. f, Skills.slots.F.obj and Theme.good or Theme.gold)
			task.wait(0.5)
		end
	end)
end, function(e) Log("Erro na aba FZ/FC: " .. tostring(e)) end)

-- Aba Macro
xpcall(function()
	local s1 = Tab.Mac:Section(1, "Arquivo hotkey")
	local info = s1:Status("...")
	local errs, editor = nil, nil

	local function refreshInfo()
		local state = not Macro.On and "desligado" or (Macro.count > 0 and "ATIVO" or "ligado, mas o arquivo não tem macros (inativo)")
		info.Set(("Arquivo: workspace/AHKSkil/hotkey.txt\nMacros: %d   Erros: %d\nEstado: %s"):format(Macro.count, #Macro.errors, state),
			(Macro.On and Macro.count > 0) and Theme.good or Theme.dim)
		if errs then
			if #Macro.errors > 0 then
				errs.Set(table.concat(Macro.errors, "\n"), Theme.bad)
			else
				errs.Set("Nenhum erro.", Theme.good)
			end
		end
		if editor and Macro.text and not editor:IsFocused() then
			editor.Text = Macro.text
		end
	end

	Macro.onReload = refreshInfo
	s1:Toggle({ label = "Ativar macros do arquivo", key = "macro.on", default = false, onChange = function(v)
		Macro.On = v
		refreshInfo()
	end })
	s1:Button({ label = "Salvar editor no arquivo", primary = true, onClick = function()
		if editor then
			FS.write("hotkey.txt", editor.Text)
			Macro.reload(editor.Text)
		end
	end })
	s1:Button({ label = "Recarregar do arquivo", onClick = function()
		local cur = FS.read("hotkey.txt")
		if cur then
			Macro.reload(cur)
		end
	end })
	s1:Button({ label = "Restaurar modelo", onClick = function()
		FS.write("hotkey.txt", HOTKEY_TEMPLATE)
		Macro.reload(HOTKEY_TEMPLATE)
	end })

	local s2 = Tab.Mac:Section(1, "Erros do arquivo")
	errs = s2:Status("...")

	local s3 = Tab.Mac:Section(2, "Editor (hotkey.txt)")
	local holder = s3:Custom(230)
	local ed = newInst("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(14, 14, 20),
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 4,
	}, holder)
	round(ed, 6)

	editor = newInst("TextBox", {
		Size = UDim2.new(1, -8, 0, 224),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		TextColor3 = Theme.text,
		Font = Enum.Font.Code,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		MultiLine = true,
		ClearTextOnFocus = false,
		TextWrapped = true,
		Text = Macro.text or "",
		ZIndex = 5,
	}, ed)
	newInst("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4) }, editor)
	refreshInfo()
end, function(e) Log("Erro na aba Macro: " .. tostring(e)) end)

-- Aba Skin
xpcall(function()
	local skWin = pickWindow("", {
		{ id = "p1", name = "Cores", items = { "White", "Purple", "Red", "Divine" }, value = "Purple" },
		{ id = "p2", name = "Mais cores", items = { "Cosmic Nebula", "Electric Pink", "Sunset Horizon", "Black" }, value = nil },
	}, UDim2.fromScale(0.35, 0.25), function(id, v)
		Skin.Color = PresetColor[v] or Skin.Color
		Store.set("skin.preset", v)
		skWin.set(id == "p1" and "p2" or "p1", nil)
	end, {
		{ label = "APLICAR COR", color = Color3.fromRGB(70, 40, 160), fn = function()
			Skin.Enabled = true
			task.spawn(skScan)
		end },
		{ label = "REMOVER COR", color = Color3.fromRGB(120, 40, 60), fn = function()
			Skin.Enabled = false
			skRestoreAll()
		end },
	})

	local savedPreset = Store.get("skin.preset") or "Purple"
	Skin.Color = PresetColor[savedPreset] or Skin.Color
	skWin.set("p1", savedPreset)
	skWin.set("p2", savedPreset)

	local s1 = Tab.Skin:Section(1, "Skin da fruta")
	s1:Toggle({ label = "Trocar skin da fruta", key = "skin.on", default = false, onChange = function(v)
		skWin.show(v)
		if not v then
			Skin.Enabled = false
			skRestoreAll()
		end
	end })
	s1:Status("Escolha a cor na janela e toque em APLICAR COR (ou REMOVER COR). Só muda a fruta quando ela está na mão.")

	local s2 = Tab.Skin:Section(2, "Visual falso (só você vê)")
	s2:Toggle({ label = "Korblox falso", key = "skin.korblox", default = false, onChange = function(v)
		Cosm.Korblox = v
		cosmApply()
	end })
	s2:Toggle({ label = "Headless falso", key = "skin.headless", default = false, onChange = function(v)
		Cosm.Headless = v
		cosmApply()
	end })
end, function(e) Log("Erro na aba Skin: " .. tostring(e)) end)

-- Aba Fontes
xpcall(function()
	Fonts.loadList()
	local sel = nil
	local s1 = Tab.Font:Section(1, "Fonte do jogo")
	local info = s1:Status("...")
	local function refreshInfo()
		info.Set(("Arquivo: workspace/AHKSkil/%s\nFontes na lista: %d"):format(FONTS_FILE, #Fonts.list), Theme.dim)
	end

	sel = s1:Dropdown({
		label = "Selecionar fonte",
		key = "font.sel",
		default = "Padrão (original)",
		options = function()
			local o = { "Padrão (original)" }
			for _, f in ipairs(Fonts.list) do
				o[#o + 1] = f
			end
			return o
		end,
		onChange = function(v)
			if v == "Padrão (original)" then
				Fonts.restore()
			else
				Fonts.apply(v)
			end
		end,
	})

	s1:Button({ label = "Recarregar ahkfonts", primary = true, onClick = function()
		Fonts.loadList()
		refreshInfo()
		Log(("ahkfonts recarregado (%d fontes)"):format(#Fonts.list))
	end })

	s1:Button({ label = "Voltar à fonte original", onClick = function()
		Fonts.restore()
		sel.Set("Padrão (original)", false)
	end })
	refreshInfo()

	local s2 = Tab.Font:Section(2, "Como usar")
	s2:Status("Coloque as fontes que você quer dentro de workspace/AHKSkil/ahkfonts.txt (uma por linha) e toque em 'Recarregar ahkfonts' para aparecerem na lista.")
end, function(e) Log("Erro na aba Fontes: " .. tostring(e)) end)

-- Aba Mods
xpcall(function()
	local s1 = Tab.Mods:Section(1, "Visual")
	s1:Toggle({ label = "Remover Céu / Efeitos (Sky)", key = "mod.gray", default = false, onChange = Mods.graySky })
	s1:Toggle({ label = "Remover neblina (No Fog)", key = "mod.fog", default = false, onChange = Mods.noFog })
	s1:Toggle({ label = "Iluminação total (FullBright)", key = "mod.bright", default = false, onChange = Mods.fullBright })
	s1:Toggle({ label = "Remover sombras globais", key = "mod.shadows", default = false, onChange = Mods.noShadows })
	s1:Toggle({ label = "Old Oof Sound", key = "mod.oof", default = false, onChange = Mods.oofToggle })
	s1:Toggle({ label = "Display FPS", key = "mod.fps", default = false, onChange = Mods.showFps })
	s1:Toggle({ label = "De-Rendering (Anti-Lag)", key = "mod.antilag", default = false, onChange = Mods.antiLag })

	local s2 = Tab.Mods:Section(2, "Câmera e Desempenho")
	s2:Slider({ label = "Camera Sensitivity", key = "mod.sens", min = 1, max = 7, step = 1, default = 4, onChange = function(v)
		pcall(function() UserSettings():GetService("UserGameSettings").MouseSensitivity = v * 0.25 end)
	end })
	s2:Slider({ label = "Stretch Resolution %", key = "mod.stretch", min = 40, max = 100, step = 1, default = 100, onChange = Mods.stretch })
	s2:Slider({ label = "Limite de FPS", key = "mod.fpscap", min = 30, max = 240, step = 15, default = 120, onChange = function(v)
		if setfpscap then
			pcall(setfpscap, v)
		end
	end })
end, function(e) Log("Erro na aba Mods: " .. tostring(e)) end)

-- Aba Glitch
xpcall(function()
	-- cada bloco: Power, Duration (cs), [Charge min], Enable e Keybind (a tecla liga/desliga o Enable)
	local function boostSection(col, title, st, o)
		local sec = Tab.Glitch:Section(col, title)
		st.power = o.power
		st.dur = o.dur / 100
		if o.charge then
			st.charge = o.charge / 100
		end
		sec:Slider({ label = "Power", key = o.id .. ".power", min = 50, max = 5000, step = 10, default = o.power, onChange = function(v) st.power = v end })
		sec:Slider({ label = "Duration (cs)", key = o.id .. ".dur", min = 10, max = 250, step = 5, default = o.dur, onChange = function(v) st.dur = v / 100 end })
		if o.charge then
			sec:Slider({ label = "Charge min", key = o.id .. ".charge", min = 0, max = 200, step = 5, default = o.charge, onChange = function(v) st.charge = v / 100 end })
		end
		local tog = sec:Toggle({
			label = o.enable,
			key = o.toggleKey,
			default = o.on,
			onChange = function(v)
				st.enabled = v
				if not v then
					st.charging, st.start = false, 0
				end
			end,
		})
		sec:Keybind({ label = o.keybind, key = o.id .. ".key", onPress = function() tog.Set(not tog.Get(), true) end })
	end

	-- coluna esquerda
	boostSection(1, "Sanguine Z Boost", styles[1], {
		id = "glitch.sang", power = 400, dur = 200, enable = "Enable Sanguine", keybind = "Keybind Sanguine",
		toggleKey = "glitch.style." .. styles[1].label, on = true,
	})
	boostSection(1, "ECLaw X Boost", eclaw, {
		id = "glitch.eclaw", power = 400, dur = 90, enable = "Enable EClaw Boost", keybind = "Keybind EClaw",
		toggleKey = "glitch.eclaw", on = false,
	})
	-- coluna direita
	boostSection(2, "Diamond Glitch", styles[2], {
		id = "glitch.dia", power = 400, dur = 90, charge = 10, enable = "Enable Diamond", keybind = "Keybind Diamond",
		toggleKey = "glitch.style." .. styles[2].label, on = false,
	})
	-- extras que já existiam no script (mesmo formato)
	boostSection(2, "Dragon Talon Z Boost", styles[3], {
		id = "glitch.dt", power = 400, dur = 90, enable = "Enable Dragon Talon", keybind = "Keybind Dragon Talon",
		toggleKey = "glitch.style." .. styles[3].label, on = true,
	})
	boostSection(1, "Godhuman Z Boost", styles[4], {
		id = "glitch.gh", power = 400, dur = 90, enable = "Enable Godhuman", keybind = "Keybind Godhuman",
		toggleKey = "glitch.style." .. styles[4].label, on = false,
	})
end, function(e) Log("Erro na aba Glitch: " .. tostring(e)) end)

-- Aba Fleasion
xpcall(function()
	local initJson, initTxt = Fleasion.loadFiles()
	local s1 = Tab.Fleasion:Section(1, "Fleasion (cole aqui)")
	local flInfo = s1:Status("Lê AHKSkil/fleasion.json e AHKSkil/fleasion.txt")
	local holder = s1:Custom(150)

	local scroll = newInst("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(14, 14, 20),
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 4,
	}, holder)
	round(scroll, 6)

	local flBox = newInst("TextBox", {
		Size = UDim2.new(1, -8, 0, 140),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Text = initTxt ~= "" and initTxt or initJson,
		PlaceholderText = "Cole JSON ou linhas do Fleasion (ex.: icon: rbxassetid://..., ambient: 180,180,210, FFlag...)",
		TextColor3 = Theme.text,
		PlaceholderColor3 = Theme.dim,
		Font = Enum.Font.Code,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		MultiLine = true,
		ClearTextOnFocus = false,
		TextWrapped = true,
		ZIndex = 5,
	}, scroll)
	newInst("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4) }, flBox)

	local s2 = Tab.Fleasion:Section(1, "Ações imediatas")
	local function applyNow(textToApply)
		local flagsApplied = Fleasion.applyContent(textToApply)
		flInfo.Set(("Aplicado na hora! Flags aplicadas: %d\nArquivos: AHKSkil/%s | %s"):format(flagsApplied, FLEASION_JSON_FILE, FLEASION_TXT_FILE), Theme.good)
		Log(("Fleasion aplicado (%d flags)"):format(flagsApplied))
	end

	s2:Button({ label = "Aplicar agora", primary = true, onClick = function()
		FS.write(FLEASION_TXT_FILE, flBox.Text)
		applyNow(flBox.Text)
	end })
	s2:Button({ label = "Ler arquivo fleasion.json", onClick = function()
		local j = FS.read(FLEASION_JSON_FILE) or "{}"
		flBox.Text = j
		applyNow(j)
	end })
	s2:Button({ label = "Ler arquivo fleasion.txt", onClick = function()
		local t = FS.read(FLEASION_TXT_FILE) or ""
		flBox.Text = t
		applyNow(t)
	end })
	s2:Button({ label = "Restaurar aparência original", onClick = function()
		Fleasion.restoreAppearance()
		flInfo.Set("Aparência original restaurada.", Theme.dim)
	end })

	local s3 = Tab.Fleasion:Section(2, "Ícones e aparência")
	s3:Status("Modifica ícones da interface, iluminação/ambiente, céu, texturas e flags em tempo real. Salve seus arquivos em workspace/AHKSkil/fleasion.json ou fleasion.txt.")
end, function(e) Log("Erro na aba Fleasion: " .. tostring(e)) end)

-- Aba Flags
xpcall(function()
	local s1 = Tab.Flags:Section(1, "Flags (cole aqui)")
	local lineLbl = s1:Status("0 / " .. MAX_FLAGS .. " linhas")
	local holder = s1:Custom(150)

	local scroll = newInst("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(14, 14, 20),
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 4,
	}, holder)
	round(scroll, 6)

	local flagBox = newInst("TextBox", {
		Size = UDim2.new(1, -8, 0, 140),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Text = FS.readRoot(FLAGS_SAVE) or "",
		PlaceholderText = 'Cole as flags (JSON ou Nome=Valor)\n{ "FFlagExemplo": "true" }',
		TextColor3 = Theme.text,
		PlaceholderColor3 = Theme.dim,
		Font = Enum.Font.Code,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		MultiLine = true,
		ClearTextOnFocus = false,
		TextWrapped = true,
		ZIndex = 5,
	}, scroll)
	newInst("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4) }, flagBox)

	local function updateLines()
		local count = 0
		for _ in flagBox.Text:gmatch("[^\n]+") do
			count = count + 1
		end
		lineLbl.Set(("%d / %d linhas"):format(count, MAX_FLAGS), count > MAX_FLAGS and Theme.bad or Theme.dim)
	end
	bind(flagBox:GetPropertyChangedSignal("Text"), updateLines)
	updateLines()

	local s3 = Tab.Flags:Section(2, "Opções")
	s3:Toggle({ label = "Só flags que existem", key = "flags.exist", default = true, onChange = function(v) Flags.opts.onlyExisting = v end })
	s3:Toggle({ label = "Usar lista oficial (internet)", key = "flags.official", default = true, onChange = function(v) Flags.opts.useOfficial = v end })
	s3:Toggle({ label = "Confirmar valor aplicado", key = "flags.verify", default = true, onChange = function(v) Flags.opts.verify = v end })
	s3:Toggle({ label = "Bloquear flags de crash", key = "flags.risky", default = true, onChange = function(v) Flags.opts.blockRisky = v end })
	s3:Toggle({ label = "Modo seguro (1 por vez, anti-crash)", key = "flags.safe", default = true, onChange = function(v) Flags.opts.safeMode = v end })

	local s4 = Tab.Flags:Section(2, "Resultado")
	local resStatus = s4:Status("Aguardando injeção...")
	if Flags.lastCrash then
		resStatus.Set("⚠ O jogo fechou na flag: " .. Flags.lastCrash .. "\nEla foi bloqueada automaticamente. Injete de novo.", Theme.gold)
	end
	local barHolder = s4:Custom(8)
	local barBg = newInst("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(32, 32, 38),
		BorderSizePixel = 0,
		ZIndex = 4,
	}, barHolder)
	round(barBg, 4)
	local bar = newInst("Frame", {
		Size = UDim2.fromScale(0, 1),
		BackgroundColor3 = Theme.accent,
		BorderSizePixel = 0,
		ZIndex = 5,
	}, barBg)
	round(bar, 4)

	local s5 = Tab.Flags:Section(2, "Falhas")
	local failHolder = s5:Custom(130)
	local failList = newInst("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(14, 14, 20),
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 4,
	}, failHolder)
	round(failList, 6)
	newInst("UIListLayout", { Padding = UDim.new(0, 1), SortOrder = Enum.SortOrder.LayoutOrder }, failList)

	local shown = 0
	local function clearFails()
		for _, c in ipairs(failList:GetChildren()) do
			if c:IsA("TextLabel") then
				c:Destroy()
			end
		end
		shown = 0
	end

	local function addFail(res)
		if shown >= 400 then
			return
		end
		shown = shown + 1
		local lbl = makeLabel(failList, ("%s = %s  (%s)"):format(res.name, tostring(res.val), tostring(res.reason)), 10, Theme.bad, Enum.Font.Code, {
			Size = UDim2.new(1, -6, 0, 13),
			ZIndex = 5,
			TextTruncate = Enum.TextTruncate.AtEnd,
			LayoutOrder = shown,
		})
		lbl.Position = UDim2.fromOffset(4, 0)
	end

	local function showStats(st, done)
		local lines = {
			("Únicas: %d   Duplicadas removidas: %d"):format(st.total, st.dup),
			("Aplicadas OK: %d   Confirmadas: %d"):format(st.ok, st.confirmed),
			("Inexistentes: %d   Risco: %d   Recusadas: %d"):format(st.missing, st.risky, st.refused),
			("Já crasharam: %d   Valor inválido: %d"):format(st.crash or 0, st.invalid or 0),
			"Lista oficial: " .. (st.official and ("sim (" .. Flags.OfficialCount .. " nomes)") or "indisponível (uso getfflag)"),
		}
		if st.extra > 0 then
			lines[#lines + 1] = "+" .. st.extra .. " acima do limite ignoradas"
		end
		resStatus.Set(table.concat(lines, "\n"), done and (st.ok > 0 and Theme.good or Theme.gold) or Theme.dim)
	end

	local function runFlags(detailed)
		if Flags.Busy then
			return
		end
		local content = flagBox.Text
		if trim(content) == "" then
			resStatus.Set("Nenhuma flag colada!", Theme.bad)
			return
		end
		FS.writeRoot(FLAGS_SAVE, content)
		Flags.Busy = true
		clearFails()
		bar.Size = UDim2.fromScale(0, 1)
		resStatus.Set("Preparando (modo seguro contra crash)...", Theme.dim)

		task.spawn(function()
			local ok, err = pcall(function()
				local st = Flags.run(content, function(i, n, res, stats)
					bar.Size = UDim2.fromScale(i / math.max(1, n), 1)
					if res.status ~= "ok" then
						addFail(res)
					end
					if detailed or i % 25 == 0 or i == n then
						showStats(stats, false)
					end
				end)
				bar.Size = UDim2.fromScale(1, 1)
				showStats(st, true)
				Log(("flags: %d OK de %d"):format(st.ok, st.total))
			end)
			if not ok then
				resStatus.Set("Erro: " .. tostring(err), Theme.bad)
			end
			Flags.Busy = false
		end)
	end

	local s2 = Tab.Flags:Section(1, "Ações")
	s2:Button({ label = "Injetar tudo", primary = true, onClick = function() runFlags(false) end })
	s2:Button({ label = "Linha a linha (detalhado)", onClick = function() runFlags(true) end })
	s2:Button({ label = "Copiar só as válidas", onClick = function()
		local out, n = Flags.exportValid()
		if n == 0 then
			resStatus.Set("Nenhuma flag válida ainda: injete primeiro.", Theme.gold)
			return
		end
		FS.write("flags_validas.json", out)
		local ok = pcall(function() setclipboard(out) end)
		resStatus.Set(("%d flags válidas %s (AHKSkil/flags_validas.json)."):format(n, ok and "copiadas" or "salvas"), Theme.good)
	end })
	s2:Button({ label = "Copiar falhas", onClick = function()
		local out = ""
		for _, r in ipairs(Flags.Results) do
			if r.status ~= "ok" then
				out = out .. ("%s = %s  (%s)\n"):format(r.name, tostring(r.val), tostring(r.reason))
			end
		end
		if out == "" then
			out = "Nenhuma falha."
		end
		pcall(function() setclipboard(out) end)
	end })
	s2:Button({ label = "Limpar lista anti-crash", onClick = function()
		Flags.clearCrashed()
		resStatus.Set("Lista de flags que fecharam o jogo foi limpa.", Theme.dim)
	end })
	s2:Button({ label = "Limpar", onClick = function()
		if Flags.Busy then
			return
		end
		flagBox.Text = ""
		clearFails()
		Flags.Results = {}
		bar.Size = UDim2.fromScale(0, 1)
		resStatus.Set("Limpo!", Theme.dim)
		pcall(function()
			if delfile then
				delfile(FLAGS_SAVE)
			end
		end)
	end })

	local s6 = Tab.Flags:Section(1, "Por que nem todas passam")
	s6:Status("Modo seguro aplica 1 flag por vez e anota qual está sendo aplicada. Se o jogo fechar, ao abrir de novo essa flag entra numa lista e é pulada. Flags de crash/scheduler/física pesada e valores de tipo errado também são filtrados.")
end, function(e) Log("Erro na aba Flags: " .. tostring(e)) end)

-- Aba Config
xpcall(function()
	local s1 = Tab.Cfg:Section(1, "Interface e teclas")
	s1:Keybind({ label = "Abrir / fechar menu", key = "cfg.key.menu", default = "RightShift", onPress = function()
		Main.Visible = not Main.Visible
		Popup.close()
	end })
	s1:Slider({ label = "Tamanho do menu %", key = "cfg.scale", min = 60, max = 130, step = 5, default = 100, onChange = function(v)
		UserScale = v / 100
		fitScale()
	end })
	s1:Button({ label = "Resetar perfil atual", onClick = function()
		Store.profiles[Store.current] = {}
		Store.dirty = true
		loadProfile(Store.current)
	end })
	s1:Button({ label = "Fechar script", onClick = function()
		if genv.AHKSkilCleanup then
			pcall(genv.AHKSkilCleanup)
		end
	end })

	local s2 = Tab.Cfg:Section(2, "Botões do jogo (Z X C V F)")
	local slotInfo = s2:Status("...")
	local function refreshSlots()
		local lines = {}
		for _, n in ipairs({ "Z", "X", "C", "V", "F" }) do
			local s = Skills.slots[n]
			local st = s.obj and "auto" or "não achado"
			lines[#lines + 1] = n .. ": " .. st
		end
		slotInfo.Set(table.concat(lines, "   "), Theme.dim)
	end
	Skills.onSlotChange = refreshSlots
	refreshSlots()
	s2:Button({ label = "Detectar botões agora", onClick = function()
		Skills.autoScan()
		refreshSlots()
	end })

	local s3 = Tab.Cfg:Section(2, "Log")
	local logBox = s3:Status(table.concat(LogLines, "\n"))
	LogHook = function(txt) logBox.Set(txt) end
end, function(e) Log("Erro na aba Config: " .. tostring(e)) end)

setTab("Legit")
Main.Visible = false

genv.AHKSkilCleanup = function()
	Alive = false
	Popup.close()
	for _, c in ipairs(Connections) do
		pcall(function() c:Disconnect() end)
	end
	Connections = {}
	for i = #Cleanups, 1, -1 do
		pcall(Cleanups[i])
	end
	Cleanups = {}
	if Gui and Gui.Parent then
		Gui:Destroy()
	end
	if genv.AHKSkilCleanup then
		genv.AHKSkilCleanup = nil
	end
end

Log("pronto (mobile)")
end, function(err)
	warn("[AHK SKIL FATAL] " .. tostring(err))
end)

if not __ok then
	warn("[AHK SKIL] Falha ao iniciar: " .. tostring(__err))
end
