--[[
  🐓 PETUH HUB v2 — LocalScript для ТВОЕЙ игры в Roblox Studio

  КУДА ВСТАВИТЬ:
    StarterPlayer → StarterPlayerScripts → Insert Object → LocalScript → вставь весь код.

  ВКЛАДКИ (справа): ESP | AIM | VISUAL | MEMORY | КИРЮХА | НАСТР.
  Иконка: чёрный квадрат с петухом. Тап — меню. Иконку и меню можно таскать пальцем.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

local lp = Players.LocalPlayer
local PlayerGui = lp:WaitForChild("PlayerGui")
local cam = Workspace.CurrentCamera

----------------------------------------------------------------
-- НАСТРОЙКИ
----------------------------------------------------------------
local CROW_SOUND_ID = ""  -- свой звук кукареканья: "rbxassetid://123456789"
local ICON_IMAGE = ""     -- своя картинка зелёного петуха: "rbxassetid://123456789" (пусто = эмодзи 🐓)

local THEMES = {
	{ "Зелёный", Color3.fromRGB(57, 255, 106) },
	{ "Фиолетовый", Color3.fromRGB(176, 96, 255) },
	{ "Голубой", Color3.fromRGB(0, 204, 255) },
	{ "Красный", Color3.fromRGB(255, 72, 72) },
	{ "Золотой", Color3.fromRGB(255, 200, 50) },
}
local ACCENT = THEMES[1][2]

local BLACK = Color3.fromRGB(0, 0, 0)
local WHITE = Color3.fromRGB(255, 255, 255)
local PANEL = Color3.fromRGB(16, 16, 20)
local ROW = Color3.fromRGB(27, 27, 34)
local OFFC = Color3.fromRGB(62, 62, 74)
local FONT = Enum.Font.GothamBold

local HP_GREEN = Color3.fromRGB(60, 255, 90)
local HP_YELLOW = Color3.fromRGB(255, 225, 40)
local HP_RED = Color3.fromRGB(255, 50, 50)

----------------------------------------------------------------
-- СОСТОЯНИЕ
----------------------------------------------------------------
local S = {
	-- ESP
	esp = false, espBox = true, espFill = false, espName = true, espDist = true, espHp = true,
	espHpText = false, espTool = true, espSkel = true, espTracer = true, espTracerFrom = "bottom",
	espHead = false, espArrows = true, espTeam = false, espColor = "theme", espMaxDist = 1500,
	chams = false, chamsFill = 0.6,
	radar = false, radarSize = 130, radarRange = 200,
	-- AIM
	aim = false, aimMode = "hard", aimTrigger = "always", aimPart = "Head", aimPriority = "screen",
	aimFov = 180, aimSmooth = 0.35, aimPred = 0, aimMaxDist = 1000, aimShowFov = true,
	aimTeam = false, aimWall = false, aimAutoSwitch = true, aimAutoFire = false, aimButton = true,
	-- VISUAL
	cross = false, crossSize = 10, crossGap = 4, crossSpin = false, crossRgb = false,
	fovOn = false, fov = 90,
	fullbright = false, nofog = false, customTime = false, clock = 14,
	cc = "off", bloom = false,
	rgbChar = false, zoom = false, zoomDist = 400,
	-- MEMORY
	fly = false, flySpeed = 70, noclip = false, speed = false, walkSpeed = 40, infJump = false,
	hiJump = false, jumpPower = 100, lowGrav = false, gravity = 60, spin = false, spinSpeed = 20,
	bhop = false, clickTp = false,
	-- КИРЮХА
	fedya = false, fedyaRate = 8, crowVolume = 1,
	-- НАСТРОЙКИ
	menuScale = 1, menuAlpha = 0, theme = 1,
}

local running = true
local conns = {}
local restorers = {}
local themeHooks = {}

local function connect(signal, fn)
	local c = signal:Connect(fn)
	table.insert(conns, c)
	return c
end

local function getChar() return lp.Character end
local function getHum()
	local c = lp.Character
	return c and c:FindFirstChildOfClass("Humanoid")
end
local function getHrp()
	local c = lp.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end
local function sameTeam(plr) return plr.Team ~= nil and plr.Team == lp.Team end

----------------------------------------------------------------
-- GUI: базовые функции
----------------------------------------------------------------
for _, n in ipairs({ "PetuhMenu", "PetuhFx", "PetuhEsp" }) do
	local old = PlayerGui:FindFirstChild(n)
	if old then old:Destroy() end
end

local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	o.Parent = parent
	return o
end
local function corner(o, r) return new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, o) end
local function acc(obj, prop)
	local function apply() obj[prop] = ACCENT end
	apply()
	table.insert(themeHooks, apply)
end
local function label(parent, props)
	local p = {
		BackgroundTransparency = 1, Font = FONT, TextColor3 = WHITE, TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for k, v in pairs(props) do p[k] = v end
	return new("TextLabel", p, parent)
end

local gui = new("ScreenGui", {
	Name = "PetuhMenu", ResetOnSpawn = false, IgnoreGuiInset = true,
	DisplayOrder = 20, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, PlayerGui)
local fxGui = new("ScreenGui", {
	Name = "PetuhFx", ResetOnSpawn = false, IgnoreGuiInset = true,
	DisplayOrder = 10, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, PlayerGui)
local espGui = new("ScreenGui", {
	Name = "PetuhEsp", ResetOnSpawn = false, IgnoreGuiInset = true,
	DisplayOrder = 5, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, PlayerGui)

local function toast(text)
	if not running then return end
	local t = label(fxGui, {
		AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 50),
		Size = UDim2.fromOffset(280, 28), Text = text, TextXAlignment = Enum.TextXAlignment.Center,
		BackgroundTransparency = 0.25, BackgroundColor3 = BLACK, TextColor3 = ACCENT,
	})
	corner(t, 8)
	task.delay(1.4, function()
		if t.Parent then
			TweenService:Create(t, TweenInfo.new(0.4), { BackgroundTransparency = 1, TextTransparency = 1 }):Play()
		end
	end)
	Debris:AddItem(t, 2)
end

local function makeDraggable(handle, target, onTap)
	local dragging, moved, startInput, startPos = false, false, nil, nil
	connect(handle.InputBegan, function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
			dragging, moved = true, false
			startInput, startPos = input.Position, target.Position
			local ch
			ch = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					ch:Disconnect()
					dragging = false
					if not moved and onTap then onTap() end
				end
			end)
		end
	end)
	connect(UIS.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			local d = input.Position - startInput
			if d.Magnitude > 6 then moved = true end
			if moved then
				target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
					startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end
	end)
end

----------------------------------------------------------------
-- Иконка
----------------------------------------------------------------
local icon = new("TextButton", {
	Name = "Icon", Size = UDim2.fromOffset(48, 48), Position = UDim2.new(0, 12, 0.35, 0),
	BackgroundColor3 = BLACK, Text = ICON_IMAGE == "" and "🐓" or "", TextSize = 28,
	Font = FONT, AutoButtonColor = false, ZIndex = 50,
}, gui)
corner(icon, 8)
acc(new("UIStroke", { Thickness = 2 }, icon), "Color")
if ICON_IMAGE ~= "" then
	new("ImageLabel", {
		Size = UDim2.new(1, -10, 1, -10), Position = UDim2.fromOffset(5, 5),
		BackgroundTransparency = 1, Image = ICON_IMAGE,
	}, icon)
end

----------------------------------------------------------------
-- Меню
----------------------------------------------------------------
local MW, MH = 440, 310
local menu = new("Frame", {
	Name = "Menu", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(MW, MH), BackgroundColor3 = PANEL, Visible = false, Active = true, ZIndex = 40,
}, gui)
corner(menu, 14)
acc(new("UIStroke", { Thickness = 2 }, menu), "Color")
new("UIGradient", {
	Color = ColorSequence.new(Color3.fromRGB(26, 26, 34), Color3.fromRGB(10, 10, 13)), Rotation = 90,
}, menu)
local menuScale = new("UIScale", { Scale = 1 }, menu)

local function updateScale()
	local vp = cam.ViewportSize
	local base = math.min(1, (vp.X - 20) / MW, (vp.Y - 20) / MH)
	menuScale.Scale = math.max(0.4, base) * S.menuScale
end
updateScale()
connect(cam:GetPropertyChangedSignal("ViewportSize"), updateScale)

local header = new("Frame", {
	Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, Active = true,
}, menu)
local title = label(header, {
	Size = UDim2.new(0, 200, 1, 0), Position = UDim2.fromOffset(14, 0),
	Text = "🐓 PETUH HUB", TextSize = 18, Font = Enum.Font.GothamBlack,
})
local titleGrad = new("UIGradient", {}, title)
table.insert(themeHooks, function() titleGrad.Color = ColorSequence.new(ACCENT, WHITE) end)
titleGrad.Color = ColorSequence.new(ACCENT, WHITE)

local fpsLbl = label(header, {
	Size = UDim2.fromOffset(80, 38), Position = UDim2.new(1, -128, 0, 0),
	Text = "FPS 60", TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right,
	TextColor3 = Color3.fromRGB(150, 150, 160),
})
local closeBtn = new("TextButton", {
	Size = UDim2.fromOffset(30, 26), Position = UDim2.new(1, -40, 0, 6), BackgroundColor3 = ROW,
	Text = "✕", TextColor3 = WHITE, Font = FONT, TextSize = 14,
}, header)
corner(closeBtn, 8)
connect(closeBtn.Activated, function() menu.Visible = false end)

makeDraggable(icon, icon, function() menu.Visible = not menu.Visible end)
makeDraggable(header, menu)

local BODY_Y, BODY_H = 44, MH - 44 - 8
local SIDE_W = 92

-- сайдбар справа
local sidebar = new("Frame", {
	Size = UDim2.fromOffset(SIDE_W, BODY_H), Position = UDim2.fromOffset(MW - SIDE_W - 8, BODY_Y),
	BackgroundColor3 = Color3.fromRGB(12, 12, 16),
}, menu)
corner(sidebar, 10)
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, sidebar)
new("UIPadding", {
	PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5),
	PaddingLeft = UDim.new(0, 5), PaddingRight = UDim.new(0, 5),
}, sidebar)

local pages, tabBtns, tabStrokes = {}, {}, {}
local currentTab = "ESP"
local tabs = {
	{ "ESP", "👁" }, { "AIM", "🎯" }, { "VISUAL", "✨" },
	{ "MEMORY", "⚡" }, { "КИРЮХА", "🐓" }, { "НАСТР.", "⚙" },
}

local function selectTab(name)
	currentTab = name
	for n, p in pairs(pages) do p.Visible = (n == name) end
	for n, b in pairs(tabBtns) do
		local on = (n == name)
		b.BackgroundColor3 = on and ACCENT:Lerp(BLACK, 0.62) or ROW
		b.TextColor3 = on and WHITE or Color3.fromRGB(170, 170, 180)
		tabStrokes[n].Color = on and ACCENT or Color3.fromRGB(40, 40, 50)
		tabStrokes[n].Thickness = on and 1.6 or 1
	end
end
table.insert(themeHooks, function() selectTab(currentTab) end)

local PAGE_W = MW - SIDE_W - 8 - 8 - 6
for i, t in ipairs(tabs) do
	local name = t[1]
	local b = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = ROW, Text = t[2] .. "  " .. name,
		TextColor3 = WHITE, Font = FONT, TextSize = 12, AutoButtonColor = false, LayoutOrder = i,
	}, sidebar)
	corner(b, 8)
	tabStrokes[name] = new("UIStroke", { Color = Color3.fromRGB(40, 40, 50), Thickness = 1 }, b)
	tabBtns[name] = b
	pages[name] = new("ScrollingFrame", {
		Size = UDim2.fromOffset(PAGE_W, BODY_H), Position = UDim2.fromOffset(8, BODY_Y),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
	}, menu)
	acc(pages[name], "ScrollBarImageColor3")
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, pages[name])
	connect(b.Activated, function() selectTab(name) end)
end

----------------------------------------------------------------
-- Элементы интерфейса
----------------------------------------------------------------
local function baseRow(page, h)
	local r = new("Frame", { Size = UDim2.new(1, -8, 0, h or 34), BackgroundColor3 = ROW }, page)
	corner(r, 8)
	return r
end

local function addSection(page, text)
	local l = label(page, { Size = UDim2.new(1, -8, 0, 18), Text = "  " .. text, TextSize = 11 })
	acc(l, "TextColor3")
end

local function addToggle(page, text, key, cb)
	local row = baseRow(page)
	label(row, { Size = UDim2.new(1, -62, 1, 0), Position = UDim2.fromOffset(10, 0), Text = text })
	local sw = new("Frame", {
		Size = UDim2.fromOffset(40, 20), Position = UDim2.new(1, -48, 0.5, -10), BackgroundColor3 = OFFC,
	}, row)
	corner(sw, 10)
	local knob = new("Frame", {
		Size = UDim2.fromOffset(16, 16), Position = UDim2.new(0, 2, 0.5, -8), BackgroundColor3 = WHITE,
	}, sw)
	corner(knob, 8)
	local function refresh()
		local on = S[key]
		sw.BackgroundColor3 = on and ACCENT or OFFC
		TweenService:Create(knob, TweenInfo.new(0.12), {
			Position = on and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8),
		}):Play()
	end
	refresh()
	table.insert(themeHooks, refresh)
	local btn = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, row)
	connect(btn.Activated, function()
		S[key] = not S[key]
		refresh()
		if cb then cb(S[key]) end
	end)
end

local function addSlider(page, text, key, min, max, step, cb, fmt)
	local row = baseRow(page, 46)
	label(row, { Size = UDim2.new(1, -80, 0, 18), Position = UDim2.fromOffset(10, 4), Text = text })
	local val = label(row, {
		Size = UDim2.fromOffset(70, 18), Position = UDim2.new(1, -78, 0, 4),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	acc(val, "TextColor3")
	local track = new("Frame", {
		Size = UDim2.new(1, -20, 0, 6), Position = UDim2.fromOffset(10, 32), BackgroundColor3 = OFFC,
	}, row)
	corner(track, 3)
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1) }, track)
	acc(fill, "BackgroundColor3")
	corner(fill, 3)
	local knob = new("Frame", {
		Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = WHITE,
	}, track)
	corner(knob, 7)
	local function refresh()
		local f = (S[key] - min) / (max - min)
		fill.Size = UDim2.fromScale(f, 1)
		knob.Position = UDim2.fromScale(f, 0.5)
		val.Text = fmt and fmt(S[key]) or tostring(S[key])
	end
	refresh()
	local function setFromX(x)
		local f = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		local v = min + f * (max - min)
		v = math.clamp(math.floor(v / step + 0.5) * step, min, max)
		v = math.floor(v * 1000 + 0.5) / 1000
		S[key] = v
		refresh()
		if cb then cb(v) end
	end
	local dragging = false
	local hit = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 28), Position = UDim2.fromOffset(0, 20),
		BackgroundTransparency = 1, Text = "",
	}, row)
	connect(hit.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true
			page.ScrollingEnabled = false
			setFromX(input.Position.X)
		end
	end)
	connect(UIS.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseMovement) then
			setFromX(input.Position.X)
		end
	end)
	connect(UIS.InputEnded, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1) then
			dragging = false
			page.ScrollingEnabled = true
		end
	end)
end

local function addChoice(page, text, key, options, cb)
	local row = baseRow(page)
	label(row, { Size = UDim2.new(0.5, 0, 1, 0), Position = UDim2.fromOffset(10, 0), Text = text })
	local val = label(row, {
		Size = UDim2.new(0.5, -14, 1, 0), Position = UDim2.new(0.5, 0, 0, 0),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	acc(val, "TextColor3")
	local idx = 1
	for i, o in ipairs(options) do if o[2] == S[key] then idx = i end end
	local function refresh() val.Text = "‹ " .. options[idx][1] .. " ›" end
	refresh()
	local btn = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, row)
	connect(btn.Activated, function()
		idx = idx % #options + 1
		S[key] = options[idx][2]
		refresh()
		if cb then cb(S[key]) end
	end)
end

local function addButton(page, text, color, cb)
	local b = new("TextButton", {
		Size = UDim2.new(1, -8, 0, 38), BackgroundColor3 = color, TextColor3 = WHITE,
		Font = FONT, TextSize = 13, Text = text,
	}, page)
	corner(b, 8)
	connect(b.Activated, function() cb(b) end)
	return b
end

----------------------------------------------------------------
-- Тема
----------------------------------------------------------------
local function setTheme(i)
	ACCENT = THEMES[i][2]
	for _, h in ipairs(themeHooks) do h() end
end

----------------------------------------------------------------
-- ESP: рисование через GUI
----------------------------------------------------------------
local espObjs = {}

local radar = new("Frame", {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10),
	Size = UDim2.fromOffset(S.radarSize, S.radarSize), BackgroundColor3 = BLACK,
	BackgroundTransparency = 0.35, Visible = false,
}, fxGui)
corner(radar, 9999)
acc(new("UIStroke", { Thickness = 2 }, radar), "Color")
new("Frame", {
	Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromScale(0, 0.5),
	BackgroundColor3 = Color3.fromRGB(90, 90, 100), BackgroundTransparency = 0.5, BorderSizePixel = 0,
}, radar)
new("Frame", {
	Size = UDim2.new(0, 1, 1, 0), Position = UDim2.fromScale(0.5, 0),
	BackgroundColor3 = Color3.fromRGB(90, 90, 100), BackgroundTransparency = 0.5, BorderSizePixel = 0,
}, radar)
local radarMe = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(6, 6), BorderSizePixel = 0,
}, radar)
acc(radarMe, "BackgroundColor3")
corner(radarMe, 3)

local function hpColor(f)
	f = math.clamp(f, 0, 1)
	if f > 0.5 then return HP_YELLOW:Lerp(HP_GREEN, (f - 0.5) * 2) end
	return HP_RED:Lerp(HP_YELLOW, f * 2)
end

local function setLine(l, a, b, th, col)
	local d = b - a
	l.Visible = true
	l.Size = UDim2.fromOffset(d.Magnitude, th)
	l.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
	l.Rotation = math.deg(math.atan2(d.Y, d.X))
	l.BackgroundColor3 = col
end

local function mkLine(parent)
	return new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, Visible = false,
	}, parent)
end
local function mkText(parent, size)
	return new("TextLabel", {
		BackgroundTransparency = 1, Font = FONT, TextSize = size, TextStrokeTransparency = 0.4,
		Size = UDim2.fromOffset(200, 14), AnchorPoint = Vector2.new(0.5, 0),
		TextXAlignment = Enum.TextXAlignment.Center, Visible = false,
	}, parent)
end

local function createEsp(plr)
	local c = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, espGui)
	local o = { container = c }
	o.box = new("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false }, c)
	o.boxStroke = new("UIStroke", { Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o.box)
	o.hpBg = new("Frame", {
		BackgroundColor3 = BLACK, BackgroundTransparency = 0.25, BorderSizePixel = 0, Visible = false,
	}, c)
	o.hpFill = new("Frame", {
		BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 1, 1, -1),
		Size = UDim2.new(1, -2, 0, 10),
	}, o.hpBg)
	o.name = mkText(c, 13)
	o.dist = mkText(c, 11)
	o.tool = mkText(c, 11)
	o.hpTxt = mkText(c, 10)
	o.hpTxt.AnchorPoint = Vector2.new(1, 0.5)
	o.hpTxt.Size = UDim2.fromOffset(34, 10)
	o.hpTxt.TextXAlignment = Enum.TextXAlignment.Right
	o.tracer = mkLine(c)
	o.skel = {}
	for i = 1, 14 do o.skel[i] = mkLine(c) end
	o.head = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Visible = false,
	}, c)
	corner(o.head, 9999)
	o.headStroke = new("UIStroke", { Thickness = 1.5 }, o.head)
	o.arrow = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(26, 26), BackgroundTransparency = 1,
		Text = "▲", Font = Enum.Font.GothamBlack, TextSize = 24, Visible = false,
		TextStrokeTransparency = 0.3,
	}, c)
	o.dot = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(6, 6), BorderSizePixel = 0, Visible = false,
	}, radar)
	corner(o.dot, 3)
	espObjs[plr] = o
	return o
end

local function destroyEsp(plr)
	local o = espObjs[plr]
	if o then
		if o.hl then o.hl:Destroy() end
		o.container:Destroy()
		o.dot:Destroy()
		espObjs[plr] = nil
	end
end
connect(Players.PlayerRemoving, destroyEsp)

local function hideParts(o)
	o.box.Visible = false
	o.hpBg.Visible = false
	o.name.Visible = false
	o.dist.Visible = false
	o.tool.Visible = false
	o.hpTxt.Visible = false
	o.tracer.Visible = false
	o.head.Visible = false
	for _, l in ipairs(o.skel) do l.Visible = false end
	o.arrow.Visible = false
end

local R15_BONES = {
	{ "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
	{ "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
	{ "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
	{ "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
	{ "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}
local R6_BONES = {
	{ "Head", "Torso" }, { "Torso", "Left Arm" }, { "Torso", "Right Arm" },
	{ "Torso", "Left Leg" }, { "Torso", "Right Leg" },
}

local function espColor(plr, rainbow)
	local m = S.espColor
	if m == "red" then return Color3.fromRGB(255, 60, 60) end
	if m == "white" then return WHITE end
	if m == "rainbow" then return rainbow end
	if m == "team" and plr.Team then return plr.TeamColor.Color end
	return ACCENT
end

local function showArrow(o, hrp, col, vp, center, camCF)
	local rel = camCF:PointToObjectSpace(hrp.Position)
	local dir = Vector2.new(rel.X, -rel.Y)
	if dir.Magnitude < 0.001 then dir = Vector2.new(0, 1) end
	dir = dir.Unit
	local radius = math.min(vp.X, vp.Y) / 2 - 60
	local p = center + dir * radius
	o.arrow.Position = UDim2.fromOffset(p.X, p.Y)
	o.arrow.Rotation = math.deg(math.atan2(dir.X, -dir.Y))
	o.arrow.TextColor3 = col
	o.arrow.Visible = true
end

local function drawEsp(o, plr, char, hum, hrp, head, col, dist, vp, center, camCF)
	o.container.Visible = true
	local feetOff = (hum.RigType == Enum.HumanoidRigType.R15) and (hum.HipHeight + hrp.Size.Y / 2) or 3
	local hp = hrp.Position
	local topV = cam:WorldToViewportPoint(Vector3.new(hp.X, head.Position.Y + head.Size.Y / 2 + 0.15, hp.Z))
	local botV = cam:WorldToViewportPoint(hp - Vector3.new(0, feetOff, 0))

	local behind = topV.Z <= 0 or botV.Z <= 0
	local h = math.max(botV.Y - topV.Y, 6)
	local w = h * 0.55
	local cx = (topV.X + botV.X) / 2
	local offscreen = behind or cx < -w or cx > vp.X + w or botV.Y < 0 or topV.Y > vp.Y

	if offscreen then
		hideParts(o)
		if S.espArrows then showArrow(o, hrp, col, vp, center, camCF) end
		return
	end
	o.arrow.Visible = false

	local x0, y0 = cx - w / 2, topV.Y
	local frac = hum.Health / math.max(hum.MaxHealth, 1)

	-- бокс
	o.box.Visible = S.espBox
	if S.espBox then
		o.box.Position = UDim2.fromOffset(x0, y0)
		o.box.Size = UDim2.fromOffset(w, h)
		o.boxStroke.Color = col
		o.box.BackgroundColor3 = col
		o.box.BackgroundTransparency = S.espFill and 0.85 or 1
	end

	-- полоска HP сбоку (слева от бокса)
	o.hpBg.Visible = S.espHp
	o.hpTxt.Visible = S.espHp and S.espHpText
	if S.espHp then
		o.hpBg.Position = UDim2.fromOffset(x0 - 7, y0 - 1)
		o.hpBg.Size = UDim2.fromOffset(4, h + 2)
		local c = hpColor(frac)
		o.hpFill.BackgroundColor3 = c
		o.hpFill.Size = UDim2.new(1, -2, 0, math.max(1, math.floor(h * math.clamp(frac, 0, 1))))
		if S.espHpText then
			o.hpTxt.Position = UDim2.fromOffset(x0 - 10, y0 + h * (1 - math.clamp(frac, 0, 1)))
			o.hpTxt.Text = tostring(math.floor(hum.Health))
			o.hpTxt.TextColor3 = c
		end
	end

	-- текст
	o.name.Visible = S.espName
	if S.espName then
		o.name.Position = UDim2.fromOffset(cx, y0 - 16)
		o.name.Text = plr.DisplayName
		o.name.TextColor3 = col
	end
	local ty = y0 + h + 2
	o.dist.Visible = S.espDist
	if S.espDist then
		o.dist.Position = UDim2.fromOffset(cx, ty)
		o.dist.Text = "[" .. math.floor(dist) .. "м]"
		o.dist.TextColor3 = WHITE
		ty += 12
	end
	local tool = char:FindFirstChildOfClass("Tool")
	o.tool.Visible = S.espTool and tool ~= nil
	if S.espTool and tool then
		o.tool.Position = UDim2.fromOffset(cx, ty)
		o.tool.Text = "🔫 " .. tool.Name
		o.tool.TextColor3 = Color3.fromRGB(255, 220, 120)
	end

	-- трейсер
	if S.espTracer then
		local origin
		if S.espTracerFrom == "center" then origin = center
		elseif S.espTracerFrom == "top" then origin = Vector2.new(vp.X / 2, 0)
		else origin = Vector2.new(vp.X / 2, vp.Y) end
		setLine(o.tracer, origin, Vector2.new(cx, botV.Y), 1.5, col)
	else
		o.tracer.Visible = false
	end

	-- скелетон
	if S.espSkel then
		local bones = (hum.RigType == Enum.HumanoidRigType.R15) and R15_BONES or R6_BONES
		for i = 1, #o.skel do
			local line = o.skel[i]
			local drawn = false
			local b = bones[i]
			if b then
				local pa, pb = char:FindFirstChild(b[1]), char:FindFirstChild(b[2])
				if pa and pb then
					local va = cam:WorldToViewportPoint(pa.Position)
					local vb = cam:WorldToViewportPoint(pb.Position)
					if va.Z > 0 and vb.Z > 0 then
						setLine(line, Vector2.new(va.X, va.Y), Vector2.new(vb.X, vb.Y), 1.5, col)
						drawn = true
					end
				end
			end
			if not drawn then line.Visible = false end
		end
	else
		for _, l in ipairs(o.skel) do l.Visible = false end
	end

	-- кружок головы
	if S.espHead then
		local hv = cam:WorldToViewportPoint(head.Position)
		if hv.Z > 0 then
			local d = math.max(h * 0.13, 4)
			o.head.Position = UDim2.fromOffset(hv.X, hv.Y)
			o.head.Size = UDim2.fromOffset(d, d)
			o.headStroke.Color = col
			o.head.Visible = true
		else
			o.head.Visible = false
		end
	else
		o.head.Visible = false
	end
end

-- прицел
local crossFrame = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(200, 200), BackgroundTransparency = 1, Visible = false,
}, fxGui)
local crossLines = {}
for i = 1, 4 do
	crossLines[i] = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0 }, crossFrame)
end
local crossDot = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(4, 4), BorderSizePixel = 0,
}, crossFrame)
corner(crossDot, 2)

local function updateCrosshair()
	crossFrame.Visible = S.cross
	if not S.cross then return end
	local col = S.crossRgb and Color3.fromHSV((os.clock() * 0.5) % 1, 1, 1) or ACCENT
	crossFrame.Rotation = S.crossSpin and (os.clock() * 180) % 360 or 0
	local g, L = S.crossGap, S.crossSize
	local d = {
		{ 0, -(g + L / 2), 2, L }, { 0, g + L / 2, 2, L },
		{ -(g + L / 2), 0, L, 2 }, { g + L / 2, 0, L, 2 },
	}
	for i, l in ipairs(crossLines) do
		l.Position = UDim2.new(0.5, d[i][1], 0.5, d[i][2])
		l.Size = UDim2.fromOffset(d[i][3], d[i][4])
		l.BackgroundColor3 = col
	end
	crossDot.BackgroundColor3 = col
end

local function mainStep()
	cam = Workspace.CurrentCamera
	if S.fovOn then cam.FieldOfView = S.fov end
	updateCrosshair()

	local rainbow = Color3.fromHSV((os.clock() * 0.25) % 1, 1, 1)
	local vp = cam.ViewportSize
	local center = vp / 2
	local camCF = cam.CFrame
	local myHrp = getHrp()
	local myPos = myHrp and myHrp.Position or camCF.Position

	local lookFlat = Vector3.new(camCF.LookVector.X, 0, camCF.LookVector.Z)
	local rightFlat = Vector3.new(camCF.RightVector.X, 0, camCF.RightVector.Z)
	lookFlat = lookFlat.Magnitude > 0.01 and lookFlat.Unit or Vector3.new(0, 0, -1)
	rightFlat = rightFlat.Magnitude > 0.01 and rightFlat.Unit or Vector3.new(1, 0, 0)

	radar.Visible = S.radar
	local R = S.radarSize / 2 - 5

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= lp then
			local char = plr.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local head = char and char:FindFirstChild("Head")
			local valid = hum and hrp and head and hum.Health > 0
			local o = espObjs[plr]

			if valid then
				local dist = (hrp.Position - myPos).Magnitude
				local col = espColor(plr, rainbow)
				local teamHide = S.espTeam and sameTeam(plr)
				local wantEsp = S.esp and dist <= S.espMaxDist and not teamHide
				local wantCh = S.chams and dist <= S.espMaxDist and not teamHide
				local wantRadar = S.radar and myHrp ~= nil and dist <= S.radarRange
				if (wantEsp or wantCh or wantRadar) and not o then o = createEsp(plr) end

				if o then
					-- chams
					if wantCh then
						if not o.hl or o.hl.Parent ~= char then
							if o.hl then o.hl:Destroy() end
							o.hl = new("Highlight", {
								Adornee = char, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
							}, char)
						end
						o.hl.FillColor = col
						o.hl.OutlineColor = col
						o.hl.FillTransparency = S.chamsFill
						o.hl.Enabled = true
					elseif o.hl then
						o.hl.Enabled = false
					end

					-- радар
					if wantRadar then
						local rel = hrp.Position - myPos
						local v = Vector2.new(rel:Dot(rightFlat), -rel:Dot(lookFlat)) / S.radarRange * R
						if v.Magnitude > R then v = v.Unit * R end
						o.dot.Position = UDim2.new(0.5, v.X, 0.5, v.Y)
						o.dot.BackgroundColor3 = col
						o.dot.Visible = true
					else
						o.dot.Visible = false
					end

					-- esp
					if wantEsp then
						drawEsp(o, plr, char, hum, hrp, head, col, dist, vp, center, camCF)
					else
						o.container.Visible = false
					end
				end
			elseif o then
				o.container.Visible = false
				o.dot.Visible = false
				if o.hl then o.hl.Enabled = false end
			end
		end
	end
end

RunService:BindToRenderStep("PetuhMain", Enum.RenderPriority.Last.Value, mainStep)

----------------------------------------------------------------
-- AIM
----------------------------------------------------------------
local lockedPlr = nil
local aimHeldBtn, aimHeldKey = false, false
local lastFire = 0
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local fovCircle = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(S.aimFov * 2, S.aimFov * 2), BackgroundTransparency = 1, Visible = false,
}, fxGui)
corner(fovCircle, 9999)
acc(new("UIStroke", { Thickness = 1.5 }, fovCircle), "Color")

local lockMark = label(fxGui, {
	AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(40, 40), Text = "◎", TextSize = 34,
	TextXAlignment = Enum.TextXAlignment.Center, Visible = false, TextStrokeTransparency = 0.3,
})
acc(lockMark, "TextColor3")

local aimBtn = new("TextButton", {
	AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -20, 0.36, 0), Size = UDim2.fromOffset(62, 62),
	BackgroundColor3 = BLACK, BackgroundTransparency = 0.15, Text = "🎯", TextSize = 28,
	AutoButtonColor = false, Visible = false,
}, gui)
corner(aimBtn, 9999)
acc(new("UIStroke", { Thickness = 2 }, aimBtn), "Color")
connect(aimBtn.InputBegan, function(i)
	if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
		aimHeldBtn = true
	end
end)
connect(aimBtn.InputEnded, function(i)
	if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
		aimHeldBtn = false
	end
end)
connect(aimBtn.Activated, function()
	if S.aimTrigger == "always" then
		lockedPlr = nil -- тап по кнопке в режиме "всегда" = отпустить цель / выбрать новую
		toast("🔓 Цель сброшена")
	end
end)
connect(UIS.InputBegan, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then aimHeldKey = true end
end)
connect(UIS.InputEnded, function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then aimHeldKey = false end
end)

local function visible(part, char)
	rayParams.FilterDescendantsInstances = { lp.Character }
	local origin = cam.CFrame.Position
	local res = Workspace:Raycast(origin, part.Position - origin, rayParams)
	return res == nil or res.Instance:IsDescendantOf(char)
end

local function pickPart(char)
	local head = char:FindFirstChild("Head")
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
		or char:FindFirstChild("HumanoidRootPart")
	if S.aimPart == "Head" then return head or torso end
	if S.aimPart == "Torso" then return torso end
	local best, bd = head or torso, math.huge
	for _, p in ipairs({ head, torso }) do
		if p then
			local v = cam:WorldToViewportPoint(p.Position)
			local d = (Vector2.new(v.X, v.Y) - cam.ViewportSize / 2).Magnitude
			if v.Z > 0 and d < bd then best, bd = p, d end
		end
	end
	return best
end

-- возвращает part, позиция цели, score
local function evaluate(plr, fovLimit, ignoreChecks)
	if plr == lp or plr.Parent ~= Players then return end
	local char = plr.Character
	if not char then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return end
	if not ignoreChecks and S.aimTeam and sameTeam(plr) then return end
	local part = pickPart(char)
	if not part then return end
	local pos = part.Position + part.AssemblyLinearVelocity * S.aimPred
	local v = cam:WorldToViewportPoint(pos)
	local sd = (Vector2.new(v.X, v.Y) - cam.ViewportSize / 2).Magnitude
	local wd = (pos - cam.CFrame.Position).Magnitude
	if not ignoreChecks then
		if v.Z <= 0 or sd > fovLimit or wd > S.aimMaxDist then return end
		if S.aimWall and not visible(part, char) then return end
	end
	local score
	if S.aimPriority == "dist" then score = wd
	elseif S.aimPriority == "hp" then score = hum.Health
	else score = sd end
	return part, pos, score
end

local function aimStep()
	cam = Workspace.CurrentCamera
	fovCircle.Visible = S.aim and S.aimShowFov
	aimBtn.Visible = S.aim and S.aimButton
	lockMark.Visible = false

	local active = S.aim and (S.aimTrigger == "always" or aimHeldBtn or aimHeldKey)
	if not active then lockedPlr = nil return end

	local mode = S.aimMode
	local part, pos

	-- держим старую цель
	if lockedPlr and mode ~= "soft" then
		part, pos = evaluate(lockedPlr, math.huge, mode == "hard")
		if not part then
			local waitRespawn = (mode == "hard" and not S.aimAutoSwitch and lockedPlr.Parent == Players)
			if not waitRespawn then lockedPlr = nil end
		end
	end

	-- ищем новую
	local holdingDead = (lockedPlr ~= nil and mode == "hard" and not S.aimAutoSwitch)
	if not part and not holdingDead then
		local bestPlr, bestPart, bestPos, bestScore
		for _, plr in ipairs(Players:GetPlayers()) do
			local p, ps, sc = evaluate(plr, S.aimFov, false)
			if p and (bestScore == nil or sc < bestScore) then
				bestPlr, bestPart, bestPos, bestScore = plr, p, ps, sc
			end
		end
		part, pos = bestPart, bestPos
		if mode ~= "soft" then
			if bestPlr and bestPlr ~= lockedPlr then toast("🔒 Цель: " .. bestPlr.DisplayName) end
			lockedPlr = bestPlr
		else
			lockedPlr = nil
		end
	end

	if part then
		local camPos = cam.CFrame.Position
		local alpha = (mode == "hard") and 1 or S.aimSmooth
		cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(camPos, pos), alpha)

		local v = cam:WorldToViewportPoint(pos)
		if v.Z > 0 then
			lockMark.Position = UDim2.fromOffset(v.X, v.Y)
			lockMark.Visible = true
		end

		if S.aimAutoFire and os.clock() - lastFire > 0.08 then
			local dot = cam.CFrame.LookVector:Dot((pos - camPos).Unit)
			if dot > 0.9995 then
				local tool = lp.Character and lp.Character:FindFirstChildOfClass("Tool")
				if tool then
					lastFire = os.clock()
					tool:Activate()
				end
			end
		end
	end
end

RunService:BindToRenderStep("PetuhAim", Enum.RenderPriority.Camera.Value + 1, aimStep)

----------------------------------------------------------------
-- MEMORY
----------------------------------------------------------------
local flyBV = nil
local flyUp, flyDown = false, false
local origWalk, origJump, origUseJP, origGrav = nil, nil, nil, nil
local noclipOrig = setmetatable({}, { __mode = "k" })

local flyPad = new("Frame", {
	AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -20, 0.6, 0),
	Size = UDim2.fromOffset(56, 120), BackgroundTransparency = 1, Visible = false,
}, gui)
local function padBtn(text, y, setter)
	local b = new("TextButton", {
		Size = UDim2.fromOffset(56, 56), Position = UDim2.fromOffset(0, y), BackgroundColor3 = BLACK,
		BackgroundTransparency = 0.2, Text = text, Font = FONT, TextSize = 24, AutoButtonColor = false,
	}, flyPad)
	acc(b, "TextColor3")
	corner(b, 10)
	acc(new("UIStroke", { Thickness = 1.5 }, b), "Color")
	connect(b.InputBegan, function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			setter(true)
		end
	end)
	connect(b.InputEnded, function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			setter(false)
		end
	end)
end
padBtn("▲", 0, function(v) flyUp = v end)
padBtn("▼", 64, function(v) flyDown = v end)

local function flyStep()
	local hrp, hum = getHrp(), getHum()
	if S.fly and hrp and hum then
		if not flyBV or flyBV.Parent ~= hrp then
			if flyBV then flyBV:Destroy() end
			flyBV = new("BodyVelocity", { MaxForce = Vector3.new(1e9, 1e9, 1e9), Velocity = Vector3.zero }, hrp)
		end
		local dir = Vector3.zero
		local md = hum.MoveDirection
		if md.Magnitude > 0.01 then
			local look, right = cam.CFrame.LookVector, cam.CFrame.RightVector
			local fl = Vector3.new(look.X, 0, look.Z)
			local fr = Vector3.new(right.X, 0, right.Z)
			if fl.Magnitude > 0.05 and fr.Magnitude > 0.05 then
				dir = look * md:Dot(fl.Unit) + right * md:Dot(fr.Unit)
			else
				dir = md
			end
		end
		local up = (flyUp and 1 or 0) - (flyDown and 1 or 0)
		if UIS:IsKeyDown(Enum.KeyCode.E) then up += 1 end
		if UIS:IsKeyDown(Enum.KeyCode.Q) then up -= 1 end
		dir += Vector3.new(0, up, 0)
		flyBV.Velocity = dir * S.flySpeed
	elseif flyBV then
		flyBV:Destroy()
		flyBV = nil
	end
end

local function noclipStep()
	if not S.noclip then return end
	local char = getChar()
	if not char then return end
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") then
			if noclipOrig[p] == nil then noclipOrig[p] = p.CanCollide end
			p.CanCollide = false
		end
	end
end
connect(RunService.Stepped, noclipStep)

local function restoreNoclip()
	for p, v in pairs(noclipOrig) do
		if p.Parent then p.CanCollide = v end
		noclipOrig[p] = nil
	end
end
local function restoreSpeed()
	local hum = getHum()
	if hum and origWalk then hum.WalkSpeed = origWalk end
	origWalk = nil
end
local function restoreJump()
	local hum = getHum()
	if hum and origJump then
		hum.UseJumpPower = origUseJP
		hum.JumpPower = origJump
	end
	origJump, origUseJP = nil, nil
end
local function restoreGravity()
	if origGrav then Workspace.Gravity = origGrav end
	origGrav = nil
end
table.insert(restorers, restoreNoclip)
table.insert(restorers, restoreSpeed)
table.insert(restorers, restoreJump)
table.insert(restorers, restoreGravity)

connect(UIS.JumpRequest, function()
	if S.infJump then
		local hum = getHum()
		if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
	end
end)

-- ТП по тапу
local function tpTo(pos)
	local hrp = getHrp()
	if hrp then hrp.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)) end
end
connect(UIS.TouchTapInWorld, function(pos, processed)
	if processed or not S.clickTp then return end
	local ray = cam:ScreenPointToRay(pos.X, pos.Y)
	rayParams.FilterDescendantsInstances = { lp.Character }
	local res = Workspace:Raycast(ray.Origin, ray.Direction * 3000, rayParams)
	if res then tpTo(res.Position) end
end)
connect(UIS.InputBegan, function(input, processed)
	if processed or not S.clickTp then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 and UIS:IsKeyDown(Enum.KeyCode.LeftControl) then
		local loc = UIS:GetMouseLocation()
		local ray = cam:ViewportPointToRay(loc.X, loc.Y)
		rayParams.FilterDescendantsInstances = { lp.Character }
		local res = Workspace:Raycast(ray.Origin, ray.Direction * 3000, rayParams)
		if res then tpTo(res.Position) end
	end
end)

----------------------------------------------------------------
-- VISUAL: свет, цветокор, радужный персонаж, зум
----------------------------------------------------------------
local lightOrig = {}
local function saveL(p) if lightOrig[p] == nil then lightOrig[p] = Lighting[p] end end
local function restoreL(list)
	for _, p in ipairs(list) do
		if lightOrig[p] ~= nil then
			Lighting[p] = lightOrig[p]
			lightOrig[p] = nil
		end
	end
end
local FB_PROPS = { "Ambient", "OutdoorAmbient", "Brightness", "GlobalShadows" }
local FOG_PROPS = { "FogEnd", "FogStart" }
local TIME_PROPS = { "ClockTime" }
table.insert(restorers, function() restoreL(FB_PROPS) restoreL(FOG_PROPS) restoreL(TIME_PROPS) end)

local function lightingStep()
	if S.fullbright then
		for _, p in ipairs(FB_PROPS) do saveL(p) end
		Lighting.Ambient = WHITE
		Lighting.OutdoorAmbient = WHITE
		Lighting.Brightness = 2
		Lighting.GlobalShadows = false
	end
	if S.nofog then
		for _, p in ipairs(FOG_PROPS) do saveL(p) end
		Lighting.FogEnd = 1e9
		Lighting.FogStart = 1e9
	end
	if S.customTime then
		saveL("ClockTime")
		Lighting.ClockTime = S.clock
	end
end

local ccEffect, bloomEffect
local CC_PRESETS = {
	neon = { 0, 0.2, 0.6, Color3.fromRGB(235, 205, 255) },
	night = { -0.08, 0.1, -0.25, Color3.fromRGB(150, 170, 255) },
	sunset = { 0, 0.1, 0.3, Color3.fromRGB(255, 190, 150) },
	bw = { 0, 0.1, -1, WHITE },
}
local function applyCC(mode)
	if mode == "off" then
		if ccEffect then ccEffect.Enabled = false end
		return
	end
	ccEffect = ccEffect or new("ColorCorrectionEffect", { Name = "PetuhCC" }, Lighting)
	local p = CC_PRESETS[mode]
	ccEffect.Brightness, ccEffect.Contrast, ccEffect.Saturation, ccEffect.TintColor = p[1], p[2], p[3], p[4]
	ccEffect.Enabled = true
end
local function applyBloom(on)
	if on then
		bloomEffect = bloomEffect or new("BloomEffect", {
			Name = "PetuhBloom", Intensity = 1, Size = 28, Threshold = 0.8,
		}, Lighting)
		bloomEffect.Enabled = true
	elseif bloomEffect then
		bloomEffect.Enabled = false
	end
end

local rgbOrig = setmetatable({}, { __mode = "k" })
local function rgbStep()
	if not S.rgbChar then return end
	local char = getChar()
	if not char then return end
	local col = Color3.fromHSV((os.clock() * 0.4) % 1, 1, 1)
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			if not rgbOrig[p] then rgbOrig[p] = { p.Color, p.Material } end
			p.Color = col
			p.Material = Enum.Material.Neon
		end
	end
end
local function restoreRgb()
	for p, o in pairs(rgbOrig) do
		if p.Parent then
			p.Color = o[1]
			p.Material = o[2]
		end
		rgbOrig[p] = nil
	end
end
table.insert(restorers, restoreRgb)

local fovOrig, zoomOrig = nil, nil
local function restoreFov()
	if fovOrig then cam.FieldOfView = fovOrig end
	fovOrig = nil
end
local function restoreZoom()
	if zoomOrig then lp.CameraMaxZoomDistance = zoomOrig end
	zoomOrig = nil
end
table.insert(restorers, restoreFov)
table.insert(restorers, restoreZoom)

----------------------------------------------------------------
-- Общий Heartbeat
----------------------------------------------------------------
local fpsAcc, fpsFrames = 0, 0
connect(RunService.Heartbeat, function(dt)
	fpsAcc += dt
	fpsFrames += 1
	if fpsAcc >= 0.5 then
		fpsLbl.Text = "FPS " .. math.floor(fpsFrames / fpsAcc + 0.5)
		fpsAcc, fpsFrames = 0, 0
	end

	flyStep()
	lightingStep()
	rgbStep()

	local hum, hrp = getHum(), getHrp()
	if hum then
		if S.speed then hum.WalkSpeed = S.walkSpeed end
		if S.hiJump then
			hum.UseJumpPower = true
			hum.JumpPower = S.jumpPower
		end
		if S.bhop and hum.MoveDirection.Magnitude > 0.1 and hum.FloorMaterial ~= Enum.Material.Air then
			hum.Jump = true
		end
	end
	if S.lowGrav then Workspace.Gravity = S.gravity end
	if S.spin and hrp then
		hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(S.spinSpeed), 0)
	end
end)

----------------------------------------------------------------
-- КИРЮХА: петухи
----------------------------------------------------------------
local crowSound = nil
if CROW_SOUND_ID ~= "" then
	crowSound = new("Sound", { SoundId = CROW_SOUND_ID, Volume = S.crowVolume }, fxGui)
end

local function crow()
	if crowSound then
		crowSound.Volume = S.crowVolume
		crowSound:Play()
	end
	local t = new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromScale(0.9, 0.14), BackgroundTransparency = 1, Text = "КУКАРЕКУУУ!!! 🐓",
		TextColor3 = ACCENT, TextStrokeTransparency = 0, TextScaled = true, Font = Enum.Font.GothamBlack,
	}, fxGui)
	TweenService:Create(t, TweenInfo.new(1.3), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(t, 1.4)
end

local function spawnRooster()
	local size = math.random(40, 95)
	local x = math.random()
	local r = new("TextLabel", {
		Text = "🐓", TextSize = size, BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size),
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 1.1),
		Rotation = math.random(-30, 30),
	}, fxGui)
	local t = math.random(40, 70) / 10
	TweenService:Create(r, TweenInfo.new(t, Enum.EasingStyle.Sine), {
		Position = UDim2.fromScale(math.clamp(x + math.random(-20, 20) / 100, 0, 1), -0.15),
		Rotation = math.random(-60, 60),
	}):Play()
	Debris:AddItem(r, t + 0.1)
end

local fedyaThread = nil
local function setFedya(on)
	if on and not fedyaThread then
		fedyaThread = task.spawn(function()
			local lastCrow = 0
			while S.fedya and running do
				spawnRooster()
				if os.clock() - lastCrow > 3 then
					lastCrow = os.clock()
					crow()
				end
				task.wait(1 / math.max(S.fedyaRate, 1))
			end
			fedyaThread = nil
		end)
	end
end

----------------------------------------------------------------
-- Выключение скрипта
----------------------------------------------------------------
local function shutdown()
	if not running then return end
	running = false
	for k, v in pairs(S) do
		if type(v) == "boolean" then S[k] = false end
	end
	pcall(function() RunService:UnbindFromRenderStep("PetuhMain") end)
	pcall(function() RunService:UnbindFromRenderStep("PetuhAim") end)
	for _, c in ipairs(conns) do c:Disconnect() end
	if flyBV then flyBV:Destroy() flyBV = nil end
	for plr in pairs(espObjs) do destroyEsp(plr) end
	for _, r in ipairs(restorers) do pcall(r) end
	if ccEffect then ccEffect:Destroy() end
	if bloomEffect then bloomEffect:Destroy() end
	gui:Destroy()
	fxGui:Destroy()
	espGui:Destroy()
end

----------------------------------------------------------------
-- Наполнение вкладок
----------------------------------------------------------------
local PgESP, PgAIM, PgVIS, PgMEM, PgKIR, PgSET =
	pages["ESP"], pages["AIM"], pages["VISUAL"], pages["MEMORY"], pages["КИРЮХА"], pages["НАСТР."]

local function meters(v) return v .. "м" end
local function percent(v) return math.floor(v * 100 + 0.5) .. "%" end

-- ESP
addSection(PgESP, "ГЛАВНОЕ")
addToggle(PgESP, "ESP (все игроки)", "esp")
addSlider(PgESP, "Дальность ESP", "espMaxDist", 100, 5000, 100, nil, meters)
addChoice(PgESP, "Цвет", "espColor", {
	{ "Тема", "theme" }, { "Красный", "red" }, { "Белый", "white" },
	{ "Команда", "team" }, { "Радуга", "rainbow" },
})
addToggle(PgESP, "Скрыть свою команду", "espTeam")
addSection(PgESP, "ЭЛЕМЕНТЫ")
addToggle(PgESP, "Бокс", "espBox")
addToggle(PgESP, "Заливка бокса", "espFill")
addToggle(PgESP, "HP-бар сбоку (зел/жёлт/красн)", "espHp")
addToggle(PgESP, "Цифры HP", "espHpText")
addToggle(PgESP, "Ник", "espName")
addToggle(PgESP, "Дистанция", "espDist")
addToggle(PgESP, "Оружие в руках", "espTool")
addToggle(PgESP, "Скелетон", "espSkel")
addToggle(PgESP, "Кружок головы", "espHead")
addToggle(PgESP, "Трейсеры", "espTracer")
addChoice(PgESP, "Трейсер из", "espTracerFrom", {
	{ "Снизу", "bottom" }, { "Центра", "center" }, { "Сверху", "top" },
})
addToggle(PgESP, "Стрелки за экраном", "espArrows")
addSection(PgESP, "ДОПОЛНИТЕЛЬНО")
addToggle(PgESP, "Chams (свечение сквозь стены)", "chams")
addSlider(PgESP, "Прозрачность chams", "chamsFill", 0, 1, 0.05, nil, percent)
addToggle(PgESP, "Радар", "radar")
addSlider(PgESP, "Размер радара", "radarSize", 90, 220, 10, function(v)
	radar.Size = UDim2.fromOffset(v, v)
end)
addSlider(PgESP, "Дальность радара", "radarRange", 50, 800, 10, nil, meters)

-- AIM
addSection(PgAIM, "ГЛАВНОЕ")
addToggle(PgAIM, "Аим", "aim")
addChoice(PgAIM, "Режим", "aimMode", {
	{ "ХАРД ЛОК", "hard" }, { "Прилипание", "sticky" }, { "Мягкий", "soft" },
})
addChoice(PgAIM, "Активация", "aimTrigger", { { "Всегда", "always" }, { "Удержание кнопки", "hold" } })
addToggle(PgAIM, "Кнопка 🎯 на экране", "aimButton")
addToggle(PgAIM, "Авто-смена цели после смерти", "aimAutoSwitch")
addSection(PgAIM, "ЦЕЛЬ")
addChoice(PgAIM, "Куда целиться", "aimPart", { { "Голова", "Head" }, { "Тело", "Torso" }, { "Авто", "Auto" } })
addChoice(PgAIM, "Приоритет", "aimPriority", {
	{ "К прицелу", "screen" }, { "Ближайший", "dist" }, { "Меньше HP", "hp" },
})
addSlider(PgAIM, "FOV (радиус захвата)", "aimFov", 30, 600, 10, function(v)
	fovCircle.Size = UDim2.fromOffset(v * 2, v * 2)
end)
addSlider(PgAIM, "Дальность аима", "aimMaxDist", 50, 3000, 50, nil, meters)
addSlider(PgAIM, "Сила наводки (не хард)", "aimSmooth", 0.05, 1, 0.05, nil, percent)
addSlider(PgAIM, "Упреждение цели", "aimPred", 0, 0.3, 0.01)
addSection(PgAIM, "ПРОВЕРКИ И ДОП.")
addToggle(PgAIM, "Круг FOV", "aimShowFov")
addToggle(PgAIM, "Не целиться в своих", "aimTeam")
addToggle(PgAIM, "Проверка стен (при захвате)", "aimWall")
addToggle(PgAIM, "Авто-огонь (Tool)", "aimAutoFire")
addButton(PgAIM, "🔓 Сбросить цель", Color3.fromRGB(40, 40, 52), function()
	lockedPlr = nil
	toast("🔓 Цель сброшена")
end)

-- VISUAL
addSection(PgVIS, "ПРИЦЕЛ")
addToggle(PgVIS, "Свой прицел", "cross")
addSlider(PgVIS, "Размер", "crossSize", 4, 30, 1)
addSlider(PgVIS, "Зазор", "crossGap", 0, 20, 1)
addToggle(PgVIS, "Вращение", "crossSpin")
addToggle(PgVIS, "Радужный", "crossRgb")
addSection(PgVIS, "КАМЕРА")
addToggle(PgVIS, "Свой FOV камеры", "fovOn", function(on)
	if on then fovOrig = fovOrig or cam.FieldOfView else restoreFov() end
end)
addSlider(PgVIS, "FOV камеры", "fov", 30, 120, 1)
addToggle(PgVIS, "Снять лимит зума", "zoom", function(on)
	if on then
		zoomOrig = zoomOrig or lp.CameraMaxZoomDistance
		lp.CameraMaxZoomDistance = S.zoomDist
	else
		restoreZoom()
	end
end)
addSlider(PgVIS, "Макс. зум", "zoomDist", 20, 1000, 10, function(v)
	if S.zoom then lp.CameraMaxZoomDistance = v end
end)
addSection(PgVIS, "СВЕТ И ЦВЕТ")
addToggle(PgVIS, "Fullbright", "fullbright", function(on) if not on then restoreL(FB_PROPS) end end)
addToggle(PgVIS, "Без тумана", "nofog", function(on) if not on then restoreL(FOG_PROPS) end end)
addToggle(PgVIS, "Своё время суток", "customTime", function(on) if not on then restoreL(TIME_PROPS) end end)
addSlider(PgVIS, "Час", "clock", 0, 24, 0.5)
addChoice(PgVIS, "Цветокор", "cc", {
	{ "Выкл", "off" }, { "Неон", "neon" }, { "Ночь", "night" }, { "Закат", "sunset" }, { "Ч/Б", "bw" },
}, applyCC)
addToggle(PgVIS, "Bloom (свечение)", "bloom", applyBloom)
addSection(PgVIS, "ПЕРСОНАЖ")
addToggle(PgVIS, "Радужный неон-персонаж", "rgbChar", function(on) if not on then restoreRgb() end end)

-- MEMORY
addSection(PgMEM, "ДВИЖЕНИЕ")
addToggle(PgMEM, "Fly (полёт)", "fly", function(on) flyPad.Visible = on end)
addSlider(PgMEM, "Скорость полёта", "flySpeed", 10, 300, 10)
addToggle(PgMEM, "Noclip", "noclip", function(on) if not on then restoreNoclip() end end)
addToggle(PgMEM, "Speed", "speed", function(on)
	local hum = getHum()
	if on then
		if hum and not origWalk then origWalk = hum.WalkSpeed end
	else
		restoreSpeed()
	end
end)
addSlider(PgMEM, "Скорость бега", "walkSpeed", 16, 250, 2)
addSection(PgMEM, "ПРЫЖКИ И ФИЗИКА")
addToggle(PgMEM, "Infinite Jump", "infJump")
addToggle(PgMEM, "Высокий прыжок", "hiJump", function(on)
	local hum = getHum()
	if on then
		if hum and not origJump then origJump, origUseJP = hum.JumpPower, hum.UseJumpPower end
	else
		restoreJump()
	end
end)
addSlider(PgMEM, "Сила прыжка", "jumpPower", 50, 400, 5)
addToggle(PgMEM, "Банихоп (авто-прыжки)", "bhop")
addToggle(PgMEM, "Низкая гравитация", "lowGrav", function(on)
	if on then origGrav = origGrav or Workspace.Gravity else restoreGravity() end
end)
addSlider(PgMEM, "Гравитация", "gravity", 0, 196, 2)
addSection(PgMEM, "ПРИКОЛЫ")
addToggle(PgMEM, "Спин (вращение)", "spin")
addSlider(PgMEM, "Скорость спина", "spinSpeed", 2, 80, 2)
addToggle(PgMEM, "ТП по тапу (Ctrl+клик на ПК)", "clickTp")
addButton(PgMEM, "📍 ТП к ближайшему игроку", Color3.fromRGB(40, 40, 52), function()
	local me = getHrp()
	if not me then return end
	local best, bd
	for _, plr in ipairs(Players:GetPlayers()) do
		local h = plr ~= lp and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if h then
			local d = (h.Position - me.Position).Magnitude
			if not bd or d < bd then best, bd = h, d end
		end
	end
	if best then me.CFrame = best.CFrame * CFrame.new(0, 0, 4) end
end)

-- КИРЮХА
addSection(PgKIR, "ПЕТУШИНЫЙ РЕЖИМ")
addToggle(PgKIR, "🐓 Федя петух", "fedya", setFedya)
addSlider(PgKIR, "Петухов в секунду", "fedyaRate", 1, 25, 1)
addSlider(PgKIR, "Громкость кукареканья", "crowVolume", 0, 3, 0.1, function(v)
	if crowSound then crowSound.Volume = v end
end)
addButton(PgKIR, "🐓 Кирил петух (выключить скрипт)", Color3.fromRGB(150, 30, 30), shutdown)

-- НАСТРОЙКИ
addSection(PgSET, "ВНЕШНИЙ ВИД")
do
	local opts = {}
	for i, t in ipairs(THEMES) do opts[i] = { t[1], i } end
	addChoice(PgSET, "Цвет темы", "theme", opts, setTheme)
end
addSlider(PgSET, "Размер меню", "menuScale", 0.6, 1.4, 0.05, updateScale, percent)
addSlider(PgSET, "Прозрачность меню", "menuAlpha", 0, 0.7, 0.05, function(v)
	menu.BackgroundTransparency = v
end, percent)

selectTab("ESP")
toast("🐓 Petuh Hub загружен")
