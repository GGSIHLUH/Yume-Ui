--[[
	MELOW UI LIBRARY v3.0  (gaya Yume Hub)
	Fitur: header (logo, tombol Theme / Webhook / Chat Global, judul, badge, minimize, close) | sidebar Search + tab + kartu Welcome
	       Section lipat (collapsible) | tombol "-" jadi icon melayang (asset saja, tanpa latar) | icon Lucide | 12 tema
	Element: Toggle, Button, Slider, Dropdown, MultiDropdown, Finder, Input, Keybind, ColorPicker, Label, Paragraph, Section
	CATATAN: belum diuji langsung di Roblox. Icon Lucide dimuat dari loader luar (Melow.Config.IconSource);
	         kalau gagal, icon diganti simbol teks. Lucide tidak punya logo Discord, jadi pakai asset id sendiri untuk itu.

	CHAT GLOBAL (sesama pemakai script, beda server pun bisa) butuh database milikmu. Cara setup gratis (Firebase):
	  1. console.firebase.google.com -> Create project -> Build -> Realtime Database -> Create database
	  2. Tab Rules, ganti dengan:
	     { "rules": { "melowchat": {
	         ".read": true,
	         "$id": { ".write": "!data.exists()",
	                  ".validate": "newData.child('m').isString() && newData.child('m').val().length <= 200 && newData.child('n').isString()" }
	     } } }
	  3. Salin URL database (https://xxxx-default-rtdb.firebaseio.com), lalu di scriptmu:
	     MelowLib.Config.Chat.DatabaseUrl = "https://xxxx-default-rtdb.firebaseio.com"
	Catatan: pesan terlihat oleh semua pemakai script. Tambahkan moderasi sendiri kalau chat ramai.
]]
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Stats = game:GetService("Stats")
local Marketplace = game:GetService("MarketplaceService")
local LP = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G

if env.__MelowLib and type(env.__MelowLib.Destroy) == "function" then pcall(function() env.__MelowLib:Destroy() end) end

local Melow = {}
Melow.__index = Melow
Melow.Version = "3.0.0"

-- ============================================================ CONFIG
Melow.Config = {
	Logo   = "rbxassetid://95111391861836",   -- icon Melow Hub (juga dipakai sebagai icon melayang)
	Folder = "MelowHub",
	Chat   = { DatabaseUrl = "", Room = "melowchat", Poll = 3, MaxLen = 200, Cooldown = 2 },
	-- loader icon Lucide (harus mengembalikan tabel dengan fungsi Icon(name)). Bisa kamu ganti sendiri.
	IconSource = "https://raw.githubusercontent.com/Footagesus/Icons/main/Main-v2.lua",
}

-- ============================================================ UTIL
local function new(class, props, parent)
	local o = Instance.new(class)
	if props then for k, v in pairs(props) do o[k] = v end end
	if parent then o.Parent = parent end
	return o
end
local function round(o, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function stroke(o, color, th, tr)
	return new("UIStroke", { Color = color or Color3.new(1, 1, 1), Thickness = th or 1, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end
local function pad(o, t, r, b, l)
	return new("UIPadding", { PaddingTop = UDim.new(0, t or 0), PaddingRight = UDim.new(0, r or 0), PaddingBottom = UDim.new(0, b or 0), PaddingLeft = UDim.new(0, l or 0) }, o)
end
local function tw(o, props, t, style, dir)
	local x = TweenService:Create(o, TweenInfo.new(t or 0.2, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end
local function rndName(n) local s = {} for i = 1, n do s[i] = string.char(math.random(97, 122)) end return table.concat(s) end
local function safe(cb, ...)
	if type(cb) ~= "function" then return end
	local ok, err = pcall(cb, ...)
	if not ok then warn("[Melow] callback error: " .. tostring(err)) end
end
local function guiParent()
	local ok, p = pcall(function() return (gethui and gethui()) or game:GetService("CoreGui") end)
	if ok and p then return p end
	return LP:WaitForChild("PlayerGui")
end
local function newGui(name)
	local g = new("ScreenGui", { Name = name or rndName(10), ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 9999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	pcall(function() if syn and syn.protect_gui then syn.protect_gui(g) end end)
	g.Parent = guiParent()
	return g
end
local function viewport()
	local cam = workspace.CurrentCamera
	return cam and cam.ViewportSize or Vector2.new(1280, 720)
end
local function copy(text)
	local f = setclipboard or toclipboard or (syn and syn.write_clipboard)
	if f then pcall(f, text) return true end
	return false
end
local function httpGet(url)
	local ok, res = pcall(function() return game:HttpGet(url) end)
	if ok and type(res) == "string" then return res end
	local req = (syn and syn.request) or request or http_request or (http and http.request)
	if req then
		local ok2, r = pcall(req, { Url = url, Method = "GET" })
		if ok2 and r and r.Body then return r.Body end
	end
end
local function fs(fn, ...)
	if type(fn) ~= "function" then return nil end
	local ok, r = pcall(fn, ...)
	if ok then return r end
end
local function ensureFolder()
	if makefolder and isfolder and not isfolder(Melow.Config.Folder) then pcall(makefolder, Melow.Config.Folder) end
end

-- ============================================================ TEMA (25)
local function C(h) return Color3.fromHex(h) end
local Themes, ThemeOrder = {}, {}
local function T(name, bg, panel, card, a, b, mid, light)
	local cardC = C(card)
	local ac, bc = C(a), C(b)
	Themes[name] = {
		Name = name, Bg = C(bg), Panel = C(panel), Card = cardC,
		Stroke = cardC:Lerp(light and Color3.new(0, 0, 0) or Color3.new(1, 1, 1), 0.14),
		Text = light and C("#1b1f2e") or C("#f1f4ff"),
		Sub = light and C("#5d6480") or C("#9aa3c0"),
		A = ac, B = bc, Mid = mid and C(mid) or ac:Lerp(bc, 0.5), Light = light or false,
	}
	table.insert(ThemeOrder, name)
end
-- default: Yume (hitam + ungu)
T("Yume",         "#0c0c0e", "#121214", "#1b1b1f", "#8b3dff", "#c9a0ff")
T("Melow",        "#0e1220", "#121829", "#182036", "#8fd0ff", "#ffb3dd", "#c4a8ff")
T("Midnight",     "#0b0e17", "#10141f", "#161b2a", "#5b8cff", "#8a6bff")
T("Ocean",        "#08131f", "#0b1a2a", "#102338", "#38bdf8", "#2563eb")
T("Rose",         "#1a0f16", "#20131c", "#291a25", "#ff7eb6", "#ff4f9a")
T("Mint",         "#0d1a16", "#102019", "#162a22", "#7dffc4", "#3ddc97")
T("Crimson",      "#1a0c0e", "#201013", "#2a1519", "#ff5a5f", "#c81d4e")
T("Gold",         "#1a160c", "#201b10", "#2a2315", "#ffd166", "#f59e0b")
T("Cyber",        "#0a0a14", "#0f0f1c", "#161628", "#00f0ff", "#ff00e5")
T("Sakura",       "#1d1219", "#24171f", "#2e1f29", "#ffc2e2", "#ffa0c5")
T("Slate",        "#12151a", "#171b22", "#1f242d", "#94a3b8", "#64748b")
T("Snow",         "#f3f5fb", "#ffffff", "#eef1f9", "#6c8cff", "#c084fc", nil, true)
Melow.Themes, Melow.ThemeOrder = Themes, ThemeOrder
local THEME_ALIAS = { Blue = "Ocean", Purple = "Yume", Pink = "Rose", Green = "Mint", Red = "Crimson", Default = "Yume" }

local Theme = Themes.Yume
local subs = {}
local function col(o, props, anim)
	if anim then tw(o, props, 0.25) else for k, v in pairs(props) do o[k] = v end end
end
local function reg(owner, fn)
	fn(Theme, false)
	subs[#subs + 1] = { o = owner, f = fn }
end
local function setTheme(name)
	name = THEME_ALIAS[name] or name
	local t = Themes[name]
	if not t then return false end
	Theme = t
	local alive = {}
	for _, s in ipairs(subs) do
		if not s.o or s.o.Parent then alive[#alive + 1] = s; pcall(s.f, t, true) end
	end
	subs = alive
	return true
end
local function gradSeq(t) return ColorSequence.new({ ColorSequenceKeypoint.new(0, t.A), ColorSequenceKeypoint.new(0.5, t.Mid), ColorSequenceKeypoint.new(1, t.B) }) end
local function accentGradient(owner, rotation)
	local g = new("UIGradient", { Rotation = rotation or 0 }, owner)
	reg(g, function(t) g.Color = gradSeq(t) end)
	return g
end

-- ============================================================ ICON (Lucide)
local GLYPH = {
	["house"] = "⌂", ["home"] = "⌂", ["settings"] = "⚙", ["search"] = "⌕", ["x"] = "✕", ["check"] = "✓", ["chevron-down"] = "⌄",
	["palette"] = "◐", ["info"] = "ⓘ", ["swords"] = "⚔", ["sword"] = "⚔", ["star"] = "★", ["user"] = "☺", ["users"] = "☺",
	["circle-check"] = "✓", ["circle-x"] = "✕", ["triangle-alert"] = "!", ["key-round"] = "⚿", ["key"] = "⚿", ["bug"] = "✱",
	["send"] = "➤", ["copy"] = "⧉", ["refresh-cw"] = "↻", ["eye"] = "◉", ["zap"] = "ϟ", ["package"] = "▣", ["menu"] = "≡",
}
local DARK_TXT = Color3.fromRGB(14, 18, 30)
local iconLib, iconTried
local iconCache = {}
local function loadIconLib()
	if iconTried then return iconLib end
	iconTried = true
	local src = httpGet(Melow.Config.IconSource)
	if src then
		local ok, lib = pcall(function() return loadstring(src)() end)
		if ok and type(lib) == "table" then
			pcall(function() if lib.SetIconsType then lib.SetIconsType("lucide") end end)
			iconLib = lib
		end
	end
	return iconLib
end
local function asImage(v)
	if type(v) == "number" then return "rbxassetid://" .. v end
	v = tostring(v)
	if tonumber(v) then return "rbxassetid://" .. v end
	return v
end
local function resolveIcon(name)
	if not name or name == "" then return nil end
	if iconCache[name] ~= nil then return iconCache[name] or nil end
	local res = false
	if type(name) == "number" or tostring(name):find("rbxasset") or tonumber(tostring(name)) then
		res = { Image = asImage(name) }
	else
		local lib = loadIconLib()
		if lib then
			local ok, r = pcall(function()
				if lib.Icon then return lib.Icon(name) end
				if lib.GetIcon then return lib.GetIcon(name) end
			end)
			if ok and r then
				if type(r) == "table" then
					local img = r[1] or r.Image or r.Id or r.Url
					local d = r[2] or r
					local size = d.ImageRectSize or d.Size
					local off = d.ImageRectPosition or d.ImageRectOffset or d.Position
					if img then res = { Image = asImage(img), Size = size, Offset = off } end
				elseif type(r) == "string" or type(r) == "number" then
					res = { Image = asImage(r) }
				end
			end
		end
	end
	iconCache[name] = res
	return res or nil
end
Melow.SetIconProvider = function(fn) -- fn(name) -> {Image=, Size=, Offset=}
	iconLib = { Icon = function(n) local r = fn(n) return r and { r.Image, { ImageRectSize = r.Size, ImageRectPosition = r.Offset } } end }
	iconTried = true
	table.clear(iconCache)
end
local function icon(parent, name, size, ckey, props)
	local img = new("ImageLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size), ScaleType = Enum.ScaleType.Fit }, parent)
	if props then for k, v in pairs(props) do img[k] = v end end
	local data = resolveIcon(name)
	local lbl
	if data then
		img.Image = data.Image
		if data.Size then img.ImageRectSize = data.Size end
		if data.Offset then img.ImageRectOffset = data.Offset end
	else
		lbl = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = GLYPH[name or ""] or "•", Font = Enum.Font.GothamBold, TextSize = math.max(size - 4, 10) }, img)
	end
	reg(img, function(t, a)
		local c = (ckey == "_dark") and DARK_TXT or t[ckey or "Sub"]
		col(img, { ImageColor3 = c }, a)
		if lbl then col(lbl, { TextColor3 = c }, a) end
	end)
	return img
end

-- ============================================================ WEBHOOK (milik pemakai) + GLOBAL CHAT
local function httpReq(method, url, body)
	local req = (syn and syn.request) or request or http_request or (http and http.request)
	if not req then return nil end
	local ok, res = pcall(req, { Url = url, Method = method, Headers = { ["Content-Type"] = "application/json" }, Body = body })
	if ok and res and (res.StatusCode == nil or res.StatusCode < 300) then return res.Body or "" end
	return nil
end
local function clip(s, n) s = tostring(s or ""); if #s > n then return s:sub(1, n - 3) .. "..." end return s end
local function gameName()
	local ok, info = pcall(function() return Marketplace:GetProductInfo(game.PlaceId) end)
	return (ok and info and info.Name) or tostring(game.PlaceId)
end
local function executorName()
	local ok, a, b = pcall(function() return identifyexecutor and identifyexecutor() end)
	if ok and a then return tostring(a) .. (b and (" " .. tostring(b)) or "") end
	return "unknown"
end

local function whPath() return Melow.Config.Folder .. "/webhook.json" end
local function whLoad()
	local ok, r = pcall(function()
		if readfile and isfile and isfile(whPath()) then return HttpService:JSONDecode(readfile(whPath())) end
	end)
	return (ok and type(r) == "table") and r or {}
end
local function whSave(t)
	if not writefile then return false end
	ensureFolder()
	return pcall(writefile, whPath(), HttpService:JSONEncode(t))
end

-- kirim ke webhook pemakai: Lib:SendWebhook({ title=, description=, fields={{name=,value=,inline=}} })
function Melow:SendWebhook(e)
	local cfg = whLoad()
	local url = cfg.url
	if type(url) ~= "string" or not url:find("^https://") then return false, "Webhook belum diatur" end
	e = e or {}
	local body = HttpService:JSONEncode({
		username = "Melow Hub",
		allowed_mentions = { parse = {} },
		embeds = { {
			title = clip(e.title or "Melow Hub", 200), description = clip(e.description or "", 1500), color = 0xA855F7,
			fields = e.fields, timestamp = DateTime.now():ToIsoDate(),
		} },
	})
	local ok = httpReq("POST", url, body)
	if ok == nil then return false, "Gagal kirim" end
	return true
end
function Melow:SendExecuteSignal(hubName)
	local cfg = whLoad()
	if not cfg.url or cfg.execute == false then return end
	self:SendWebhook({ title = "Script Executed", description = clip(hubName or "Melow Hub", 80), fields = {
		{ name = "Player", value = clip(LP.Name, 60), inline = true },
		{ name = "Game", value = clip(gameName(), 100), inline = true },
		{ name = "Executor", value = clip(executorName(), 60), inline = true },
	} })
end

-- Global chat: sesama pemakai script (lewat Firebase Realtime Database milikmu)
function Melow:ChatReady()
	local c = Melow.Config.Chat
	return type(c.DatabaseUrl) == "string" and c.DatabaseUrl:find("^https://") ~= nil
end
local function chatUrl(suffix)
	local c = Melow.Config.Chat
	return (c.DatabaseUrl:gsub("/+$", "")) .. "/" .. c.Room .. ".json" .. (suffix or "")
end
function Melow:ChatSend(text)
	local c = Melow.Config.Chat
	if not self:ChatReady() then return false, "Database chat belum diatur" end
	text = tostring(text or ""):gsub("%c", " ")
	text = text:gsub("^%s+", ""):gsub("%s+$", "")
	if #text == 0 then return false, "Pesan kosong" end
	if #text > c.MaxLen then text = text:sub(1, c.MaxLen) end
	if os.clock() - (self._lastChat or -99) < c.Cooldown then return false, "Tunggu sebentar sebelum kirim lagi" end
	self._lastChat = os.clock()
	local body = HttpService:JSONEncode({ n = LP.Name, d = LP.DisplayName, m = text, t = { [".sv"] = "timestamp" } })
	if httpReq("POST", chatUrl(), body) == nil then return false, "Gagal kirim (cek URL database / rules)" end
	return true
end
function Melow:ChatFetch(afterKey)
	local body = httpReq("GET", chatUrl("?orderBy=%22%24key%22&limitToLast=40"))
	if not body then return nil end
	local ok, d = pcall(function() return HttpService:JSONDecode(body) end)
	if not ok or type(d) ~= "table" then return {} end
	local list = {}
	for k, v in pairs(d) do
		if type(v) == "table" and type(v.m) == "string" and (not afterKey or k > afterKey) then
			list[#list + 1] = { key = k, name = tostring(v.n or "?"), display = tostring(v.d or v.n or "?"), text = v.m }
		end
	end
	table.sort(list, function(a, b) return a.key < b.key end)
	return list
end

-- ============================================================ TOAST
local function makeToaster(gui, enabledFn)
	local holder = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -14), Size = UDim2.fromOffset(292, 420), ZIndex = 30 }, gui)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 8) }, holder)
	local n = 0
	return function(o)
		if enabledFn and not enabledFn() then return end
		o = type(o) == "table" and o or { Title = tostring(o) }
		local typ = o.Type or "info"
		local dur = o.Duration or 4
		local colr = ({ success = Color3.fromRGB(80, 220, 150), error = Color3.fromRGB(255, 90, 110), warning = Color3.fromRGB(255, 190, 80) })[typ] or Theme.A
		local iname = ({ success = "circle-check", error = "circle-x", warning = "triangle-alert" })[typ] or "info"
		n += 1
		local wrap = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = n }, holder)
		local card = new("Frame", { BackgroundColor3 = Theme.Panel, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.new(1, 320, 0, 0), ClipsDescendants = true }, wrap)
		round(card, 12)
		stroke(card, colr, 1.2, 0.35)
		local ic = icon(card, o.Icon or iname, 20, nil, { Position = UDim2.fromOffset(12, 12) })
		ic.ImageColor3 = colr
		local box = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -52, 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, card)
		new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, box)
		pad(box, 11, 0, 14, 0)
		new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), Text = tostring(o.Title or "Melow"), Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1 }, box)
		if o.Description and o.Description ~= "" then
			new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = tostring(o.Description), Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = Theme.Sub, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2 }, box)
		end
		local bar = new("Frame", { BackgroundColor3 = colr, BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 2) }, card)
		tw(card, { Position = UDim2.new(0, 0, 0, 0) }, 0.35, Enum.EasingStyle.Back)
		tw(bar, { Size = UDim2.new(0, 0, 0, 2) }, dur, Enum.EasingStyle.Linear)
		task.delay(dur, function()
			if not card.Parent then return end
			local t2 = tw(card, { Position = UDim2.new(1, 320, 0, 0) }, 0.3)
			t2.Completed:Wait()
			wrap:Destroy()
		end)
	end
end

-- ============================================================ ELEMENTS (Tab)
local Tab = {}
Tab.__index = Tab
function Tab:NextOrder() self.order += 1 return self.order end


-- kartu dasar: [icon] Judul / penjelasan ......... [kontrol di kanan]
local function cardBase(tab, o, controlW)
	local card = new("Frame", { BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = tab:NextOrder() }, tab.Page)
	round(card, 8)
	local st = stroke(card)
	reg(card, function(t, a) col(card, { BackgroundColor3 = t.Card }, a); col(st, { Color = t.Stroke }, a) end)
	local x = 14
	if o.Icon then
		icon(card, o.Icon, 20, "A", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0) })
		x = 46
	end
	local rightW = controlW and (controlW + 26) or 14
	local info = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(x, 0), Size = UDim2.new(1, -(x + rightW), 0, 0), AutomaticSize = Enum.AutomaticSize.Y }, card)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3) }, info)
	pad(info, 12, 0, 12, 0)
	local titleL = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 18), Text = tostring(o.Title or ""), Font = Enum.Font.GothamMedium, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, LayoutOrder = 1 }, info)
	local hasDesc = o.Description ~= nil and o.Description ~= ""
	local descL = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = tostring(o.Description or ""), Font = Enum.Font.Gotham, TextSize = 12, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = 2, Visible = hasDesc }, info)
	reg(card, function(t, a) col(titleL, { TextColor3 = t.Text }, a); col(descL, { TextColor3 = t.Sub }, a) end)
	local ctl
	if controlW then
		ctl = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), Size = UDim2.fromOffset(controlW, 32) }, card)
	end
	return card, { info = info, title = titleL, desc = descL, ctl = ctl }
end

local function common(tab, card, o, refs)
	local entry = { card = card, text = ((o.Title or "") .. " " .. (o.Description or "")):lower(), hidden = false, matched = true, title = tostring(o.Title or "") }
	table.insert(tab.Elements, entry)
	local obj = { Card = card, Tab = tab }
	function obj:SetVisible(v) entry.hidden = not v; card.Visible = v and entry.matched end
	function obj:SetTitle(s) refs.title.Text = tostring(s); entry.title = tostring(s); entry.text = (tostring(s) .. " " .. refs.desc.Text):lower() end
	function obj:SetDescription(s) s = tostring(s or ""); refs.desc.Text = s; refs.desc.Visible = s ~= "" end
	function obj:Destroy()
		for i, e in ipairs(tab.Elements) do if e == entry then table.remove(tab.Elements, i) break end end
		card:Destroy()
	end
	return obj
end
local function flagIt(tab, o, obj)
	if o.Flag and tab.Win then tab.Win.Flags[o.Flag] = obj end
end

-- ---------- Toggle
function Tab:CreateToggle(o)
	o = o or {}
	local card, refs = cardBase(self, o, 50)
	local state = o.Default == true
	local track = new("TextButton", { AutoButtonColor = false, Text = "", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(46, 24), BorderSizePixel = 0 }, refs.ctl)
	round(track, 12)
	local tg = accentGradient(track, 0)
	local knob = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Size = UDim2.fromOffset(18, 18), BorderSizePixel = 0, Position = UDim2.new(0, 3, 0.5, 0) }, track)
	round(knob, 9)
	local obj = common(self, card, o, refs)
	local function paint(anim)
		local t = Theme
		tg.Enabled = state
		col(track, { BackgroundColor3 = state and Color3.new(1, 1, 1) or t.Stroke }, anim)
		col(knob, { BackgroundColor3 = state and t.Bg or t.Sub, Position = state and UDim2.new(1, -21, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }, anim)
	end
	reg(track, function(_, a) paint(a) end)
	function obj:Set(v, silent)
		v = v and true or false
		if v == state then return end
		state = v
		paint(true)
		if not silent then safe(o.Callback, state) end
	end
	function obj:Get() return state end
	track.Activated:Connect(function() obj:Set(not state) end)
	flagIt(self, o, obj)
	if state and o.CallInit ~= false then task.defer(safe, o.Callback, true) end
	return obj
end

-- ---------- Button (baris penuh, teks di tengah)
function Tab:CreateButton(o)
	if type(o) == "string" then o = { Title = o } end
	o = o or {}
	o.Title = o.Title or o.Text or "Button"
	local card = new("TextButton", { AutoButtonColor = false, Text = "", BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 42), LayoutOrder = self:NextOrder() }, self.Page)
	round(card, 8)
	local lbl = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = tostring(o.Title), Font = Enum.Font.GothamBold, TextSize = 13 }, card)
	if o.Icon then icon(card, o.Icon, 18, "A", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0) }) end
	reg(card, function(t, a) col(card, { BackgroundColor3 = t.Card }, a); col(lbl, { TextColor3 = t.Text }, a) end)
	card.MouseEnter:Connect(function() tw(card, { BackgroundColor3 = Theme.Stroke }, 0.12) end)
	card.MouseLeave:Connect(function() tw(card, { BackgroundColor3 = Theme.Card }, 0.12) end)
	local obj = common(self, card, o, { title = lbl, desc = { Text = tostring(o.Description or ""), Visible = false } })
	function obj:Fire() safe(o.Callback) end
	function obj:SetText(s) obj:SetTitle(s) end
	card.Activated:Connect(function()
		tw(card, { BackgroundColor3 = Theme.A, BackgroundTransparency = 0.6 }, 0.07)
		task.delay(0.09, function() tw(card, { BackgroundColor3 = Theme.Card, BackgroundTransparency = 0 }, 0.25) end)
		safe(o.Callback)
	end)
	return obj
end

-- ---------- Slider
function Tab:CreateSlider(o)
	o = o or {}
	local win = self.Win
	local min, max = o.Min or 0, o.Max or 100
	local inc = o.Increment or 1
	local val = math.clamp(o.Default or min, min, max)
	local card, refs = cardBase(self, o, nil)
	local decimals = 0
	local s = tostring(inc)
	local dp = s:find("%.")
	if dp then decimals = #s - dp end
	local function fmt(v) return (decimals > 0 and string.format("%." .. decimals .. "f", v) or tostring(math.floor(v + 0.5))) .. (o.Suffix or "") end
	local valBox = new("TextBox", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 10), Size = UDim2.fromOffset(80, 22), Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right, ClearTextOnFocus = true, Text = "" }, card)
	local row = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = 3, Active = true }, refs.info)
	local bar = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.new(1, 0, 0, 6), BorderSizePixel = 0 }, row)
	round(bar, 3)
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1) }, bar)
	round(fill, 3)
	accentGradient(fill, 0)
	local knob = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(14, 14), Position = UDim2.fromScale(0, 0.5), BorderSizePixel = 0 }, bar)
	round(knob, 7)
	local kst = stroke(knob, nil, 2)
	reg(bar, function(t, a)
		col(bar, { BackgroundColor3 = t.Stroke }, a); col(knob, { BackgroundColor3 = t.Text }, a)
		col(kst, { Color = t.A }, a); col(valBox, { TextColor3 = t.A }, a)
	end)
	local obj = common(self, card, o, refs)
	local function setVal(v, silent)
		v = math.clamp(math.floor((v - min) / inc + 0.5) * inc + min, min, max)
		if decimals > 0 then v = tonumber(string.format("%." .. decimals .. "f", v)) end
		val = v
		local p = (max == min) and 0 or (v - min) / (max - min)
		fill.Size = UDim2.fromScale(p, 1)
		knob.Position = UDim2.fromScale(p, 0.5)
		valBox.Text = fmt(v)
		if not silent then safe(o.Callback, v) end
	end
	function obj:Set(v, silent) setVal(tonumber(v) or val, silent) end
	function obj:Get() return val end
	setVal(val, true)
	local dragging = false
	local function fromInput(pos)
		local w = bar.AbsoluteSize.X
		if w <= 0 then return end
		setVal(min + (max - min) * math.clamp((pos.X - bar.AbsolutePosition.X) / w, 0, 1))
	end
	row.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			self.Root.ScrollingEnabled = false
			fromInput(i.Position)
		end
	end)
	win:Bind(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then fromInput(i.Position) end
	end)
	win:Bind(UIS.InputEnded, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			self.Root.ScrollingEnabled = true
		end
	end)
	valBox.FocusLost:Connect(function()
		local n = tonumber((valBox.Text:gsub("[^%d%.%-]", "")))
		setVal(n or val)
	end)
	flagIt(self, o, obj)
	return obj
end

-- ---------- Dropdown (single / multi / finder)
local function listPopup(win, anchor, opts, isSel, onPick, multi, searchable)
	local count = #opts
	local rowH = 30
	local listH = count == 0 and 34 or math.min(count * rowH + 8, 200)
	local searchH = searchable and 40 or 0
	local width = math.max(anchor.AbsoluteSize.X, 190)
	win:OpenPopup(anchor, width, listH + searchH, function(pop)
		local t = Theme
		local box
		if searchable then
			local sb = new("Frame", { Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 28), BackgroundColor3 = t.Bg, BorderSizePixel = 0 }, pop)
			round(sb, 7)
			icon(sb, "search", 14, "Sub", { Position = UDim2.fromOffset(8, 7) })
			box = new("TextBox", { BackgroundTransparency = 1, Position = UDim2.fromOffset(28, 0), Size = UDim2.new(1, -34, 1, 0), PlaceholderText = "Search...", Text = "", ClearTextOnFocus = false, Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = t.Text, PlaceholderColor3 = t.Sub, TextXAlignment = Enum.TextXAlignment.Left }, sb)
		end
		local sc = new("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, searchH), Size = UDim2.new(1, 0, 1, -searchH), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollBarImageColor3 = t.A }, pop)
		new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, sc)
		pad(sc, 4, 6, 4, 6)
		if count == 0 then
			new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), Text = "Tidak ada pilihan", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = t.Sub }, sc)
			return
		end
		local rows = {}
		local function build(filter)
			for _, r in ipairs(rows) do r:Destroy() end
			table.clear(rows)
			filter = (filter or ""):lower()
			for idx, name in ipairs(opts) do
				if filter == "" or name:lower():find(filter, 1, true) then
					local row = new("TextButton", { AutoButtonColor = false, Text = "", Size = UDim2.new(1, 0, 0, 28), BackgroundColor3 = t.Stroke, BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = idx }, sc)
					round(row, 7)
					local l = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -38, 1, 0), Text = name, Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, row)
					local chk = icon(row, "check", 14, "A", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0) })
					local function paintRow()
						local s = isSel(name)
						l.TextColor3 = s and t.A or t.Text
						chk.Visible = s
					end
					paintRow()
					row.MouseEnter:Connect(function() tw(row, { BackgroundTransparency = 0.55 }, 0.1) end)
					row.MouseLeave:Connect(function() tw(row, { BackgroundTransparency = 1 }, 0.1) end)
					row.Activated:Connect(function()
						onPick(name)
						if multi then paintRow() else win:ClosePopup() end
					end)
					rows[#rows + 1] = row
				end
			end
		end
		build("")
		if box then box:GetPropertyChangedSignal("Text"):Connect(function() build(box.Text) end) end
	end, true)
end

local function dropdownCore(tab, o, multi, searchable)
	o = o or {}
	local win = tab.Win
	local card, refs = cardBase(tab, o, 156)
	local anchor = new("TextButton", { AutoButtonColor = false, Text = "", Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, refs.ctl)
	round(anchor, 8)
	local st = stroke(anchor)
	local lbl = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -34, 1, 0), Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, anchor)
	icon(anchor, "chevron-down", 16, "Sub", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0) })
	reg(anchor, function(t, a) col(anchor, { BackgroundColor3 = t.Bg }, a); col(st, { Color = t.Stroke }, a); col(lbl, { TextColor3 = t.Text }, a) end)
	local obj = common(tab, card, o, refs)
	local function options()
		local l = o.Options
		if type(l) == "function" then local ok, r = pcall(l); l = ok and r or {} end
		local out = {}
		for _, v in ipairs(l or {}) do out[#out + 1] = tostring(v) end
		return out
	end
	local selSingle, selSet = nil, {}
	local function arr()
		local out = {}
		for _, name in ipairs(options()) do if selSet[name] then out[#out + 1] = name end end
		return out
	end
	local function display()
		if multi then
			local a = arr()
			lbl.Text = #a == 0 and (o.Placeholder or "Select...") or table.concat(a, ", ")
		else
			lbl.Text = selSingle or (o.Placeholder or "Select...")
		end
	end
	if multi then
		for _, v in ipairs(o.Default or {}) do selSet[tostring(v)] = true end
	elseif o.Default ~= nil then
		selSingle = tostring(o.Default)
	end
	display()
	function obj:Get() if multi then return arr() end return selSingle end
	function obj:Set(v, silent)
		if multi then
			selSet = {}
			for _, x in ipairs(type(v) == "table" and v or {}) do selSet[tostring(x)] = true end
		else
			selSingle = v ~= nil and tostring(v) or nil
		end
		display()
		if not silent then safe(o.Callback, obj:Get()) end
	end
	function obj:Refresh(list)
		o.Options = list
		if multi then
			local keep = {}
			for _, name in ipairs(options()) do if selSet[name] then keep[name] = true end end
			selSet = keep
		else
			local ok = false
			for _, name in ipairs(options()) do if name == selSingle then ok = true end end
			if not ok then selSingle = nil end
		end
		display()
	end
	obj.SetOptions = obj.Refresh
	anchor.Activated:Connect(function()
		local opts = options()
		listPopup(win, anchor, opts, function(n) if multi then return selSet[n] == true end return n == selSingle end, function(n)
			if multi then
				selSet[n] = not selSet[n] or nil
				display()
				safe(o.Callback, arr())
			else
				selSingle = n
				display()
				safe(o.Callback, n)
			end
		end, multi, searchable or o.Searchable or #opts > 8)
	end)
	flagIt(tab, o, obj)
	return obj
end
function Tab:CreateDropdown(o) return dropdownCore(self, o, false, false) end
function Tab:CreateMultiDropdown(o) return dropdownCore(self, o, true, false) end
function Tab:CreateFinder(o) return dropdownCore(self, o, false, true) end
function Tab:CreatePlayerDropdown(o)
	o = o or {}
	o.Options = function()
		local l = {}
		for _, p in ipairs(Players:GetPlayers()) do if p ~= LP then l[#l + 1] = p.Name end end
		return l
	end
	return dropdownCore(self, o, false, true)
end

-- ---------- Input / Textbox
function Tab:CreateInput(o)
	o = o or {}
	local card, refs = cardBase(self, o, 156)
	local box = new("TextBox", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, Text = tostring(o.Default or ""), PlaceholderText = o.Placeholder or "Type here...", ClearTextOnFocus = false, Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, refs.ctl)
	round(box, 8)
	pad(box, 0, 8, 0, 10)
	local st = stroke(box)
	reg(box, function(t, a) col(box, { BackgroundColor3 = t.Bg, TextColor3 = t.Text, PlaceholderColor3 = t.Sub }, a); col(st, { Color = t.Stroke }, a) end)
	box.Focused:Connect(function() tw(st, { Color = Theme.A }, 0.15) end)
	local obj = common(self, card, o, refs)
	box.FocusLost:Connect(function()
		tw(st, { Color = Theme.Stroke }, 0.15)
		local txt = box.Text
		if o.Numeric then
			local n = tonumber(txt)
			if not n then box.Text = "" return end
			txt = n
		end
		safe(o.Callback, txt)
		if o.ClearOnEnter then box.Text = "" end
	end)
	function obj:Get() return box.Text end
	function obj:Set(v, silent) box.Text = tostring(v or ""); if not silent then safe(o.Callback, box.Text) end end
	flagIt(self, o, obj)
	return obj
end
Tab.CreateTextbox = Tab.CreateInput

-- ---------- Keybind
function Tab:CreateKeybind(o)
	o = o or {}
	local win = self.Win
	local card, refs = cardBase(self, o, 96)
	local key = o.Default
	local btn = new("TextButton", { AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 12, Text = "" }, refs.ctl)
	round(btn, 8)
	local st = stroke(btn)
	reg(btn, function(t, a) col(btn, { BackgroundColor3 = t.Bg, TextColor3 = t.A }, a); col(st, { Color = t.Stroke }, a) end)
	local obj = common(self, card, o, refs)
	local listening = false
	local function show() btn.Text = key and key.Name or "None" end
	show()
	btn.Activated:Connect(function() listening = true; win.Listening = true; btn.Text = "..." end)
	win:Bind(UIS.InputBegan, function(i, gp)
		if listening then
			if i.UserInputType == Enum.UserInputType.Keyboard then
				listening = false
				win.Listening = false
				key = (i.KeyCode ~= Enum.KeyCode.Escape) and i.KeyCode or nil
				show()
				safe(o.Changed, key)
			end
			return
		end
		if gp or UIS:GetFocusedTextBox() then return end
		if key and i.KeyCode == key then safe(o.Callback, key) end
	end)
	function obj:Get() return key end
	function obj:Set(v, silent)
		if type(v) == "string" then v = Enum.KeyCode[v] end
		key = v
		show()
		if not silent then safe(o.Changed, key) end
	end
	flagIt(self, o, obj)
	return obj
end

-- ---------- ColorPicker
local function hex(c) return string.format("#%02X%02X%02X", math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)) end
function Tab:CreateColorPicker(o)
	o = o or {}
	local win = self.Win
	local card, refs = cardBase(self, o, 44)
	local color = o.Default or Color3.fromRGB(255, 255, 255)
	local sw = new("TextButton", { AutoButtonColor = false, Text = "", Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BorderSizePixel = 0 }, refs.ctl)
	round(sw, 8)
	local st = stroke(sw)
	reg(sw, function(t, a) col(st, { Color = t.Stroke }, a) end)
	local obj = common(self, card, o, refs)
	function obj:Get() return color end
	function obj:Set(c, silent) color = c; sw.BackgroundColor3 = c; if not silent then safe(o.Callback, c) end end
	sw.Activated:Connect(function()
		win:OpenPopup(sw, 212, 182, function(pop)
			local t = Theme
			local h, s, v = color:ToHSV()
			local svBase = new("Frame", { Position = UDim2.fromOffset(9, 9), Size = UDim2.fromOffset(194, 108), BorderSizePixel = 0, BackgroundColor3 = Color3.fromHSV(h, 1, 1), ClipsDescendants = true }, pop)
			round(svBase, 6)
			local wf = new("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1) }, svBase)
			new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }) }, wf)
			local bf = new("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = Color3.new(0, 0, 0) }, svBase)
			new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }) }, bf)
			local cur = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(12, 12), BackgroundTransparency = 1 }, svBase)
			round(cur, 6)
			stroke(cur, Color3.new(1, 1, 1), 2)
			local hueBar = new("Frame", { Position = UDim2.fromOffset(9, 125), Size = UDim2.fromOffset(194, 12), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1) }, pop)
			round(hueBar, 6)
			local kp = {}
			for i = 0, 6 do kp[#kp + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(math.min(i / 6, 0.999), 1, 1)) end
			new("UIGradient", { Color = ColorSequence.new(kp) }, hueBar)
			local hcur = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(6, 16), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, hueBar)
			round(hcur, 3)
			stroke(hcur, Color3.new(0, 0, 0), 1, 0.5)
			local hexBox = new("TextBox", { Position = UDim2.fromOffset(9, 147), Size = UDim2.fromOffset(194, 26), BackgroundColor3 = t.Bg, BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 12, TextColor3 = t.Text, ClearTextOnFocus = false, Text = hex(color) }, pop)
			round(hexBox, 7)
			local function refresh(fire)
				color = Color3.fromHSV(h, s, v)
				sw.BackgroundColor3 = color
				svBase.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
				cur.Position = UDim2.fromScale(s, 1 - v)
				hcur.Position = UDim2.fromScale(h, 0.5)
				hexBox.Text = hex(color)
				if fire then safe(o.Callback, color) end
			end
			refresh(false)
			local dragSV, dragH = false, false
			local function upSV(p)
				s = math.clamp((p.X - svBase.AbsolutePosition.X) / svBase.AbsoluteSize.X, 0, 1)
				v = 1 - math.clamp((p.Y - svBase.AbsolutePosition.Y) / svBase.AbsoluteSize.Y, 0, 1)
				refresh(true)
			end
			local function upH(p)
				h = math.clamp((p.X - hueBar.AbsolutePosition.X) / hueBar.AbsoluteSize.X, 0, 0.999)
				refresh(true)
			end
			local function isPress(i) return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch end
			svBase.InputBegan:Connect(function(i) if isPress(i) then dragSV = true; upSV(i.Position) end end)
			hueBar.InputBegan:Connect(function(i) if isPress(i) then dragH = true; upH(i.Position) end end)
			win:PopupBind(UIS.InputChanged, function(i)
				if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
					if dragSV then upSV(i.Position) elseif dragH then upH(i.Position) end
				end
			end)
			win:PopupBind(UIS.InputEnded, function(i) if isPress(i) then dragSV, dragH = false, false end end)
			hexBox.FocusLost:Connect(function()
				local ok, c = pcall(Color3.fromHex, hexBox.Text)
				if ok and c then h, s, v = c:ToHSV(); refresh(true) else hexBox.Text = hex(color) end
			end)
		end)
	end)
	flagIt(self, o, obj)
	return obj
end

-- ---------- Label / Paragraph / Section / Divider
function Tab:CreateLabel(o)
	if type(o) == "string" then o = { Title = o } end
	o = o or {}
	o.Title = o.Title or o.Text
	local card, refs = cardBase(self, o, nil)
	local obj = common(self, card, o, refs)
	function obj:Set(s) obj:SetTitle(s) end
	return obj
end
function Tab:CreateParagraph(o) return self:CreateLabel(o) end
function Tab:CreateSection(o)
	if type(o) == "string" then o = { Title = o } end
	o = o or {}
	local head = new("TextButton", { AutoButtonColor = false, Text = "", Size = UDim2.new(1, 0, 0, 38), BorderSizePixel = 0, LayoutOrder = self:NextOrder() }, self.Page)
	round(head, 6)
	local lbl = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -46, 1, 0), Text = tostring(o.Title or o.Text or "Section"), Font = Enum.Font.GothamBold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left }, head)
	local arrow = icon(head, "chevron-right", 14, "Sub", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0) })
	reg(head, function(t, a) col(head, { BackgroundColor3 = t.Card }, a); col(lbl, { TextColor3 = t.Text }, a) end)
	local line = new("Frame", { Size = UDim2.new(1, 0, 0, 2), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), LayoutOrder = self:NextOrder() }, self.Page)
	accentGradient(line, 0)
	local content = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = self:NextOrder() }, self.Page)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, content)
	local sec = setmetatable({ Win = self.Win, Page = content, Root = self.Root, Elements = self.Elements, Sections = self.Sections, order = 0 }, Tab)
	local rec = { open = o.Open ~= false }
	function rec.Apply(q)
		head.Visible = q == ""
		line.Visible = q == ""
		content.Visible = (q ~= "") or rec.open
	end
	table.insert(self.Sections, rec)
	function sec:SetOpen(v)
		rec.open = v and true or false
		content.Visible = rec.open
		tw(arrow, { Rotation = rec.open and 90 or 0 }, 0.2)
	end
	function sec:Toggle() sec:SetOpen(not rec.open) end
	arrow.Rotation = rec.open and 90 or 0
	content.Visible = rec.open
	head.Activated:Connect(function() sec:Toggle() end)
	return sec
end
function Tab:CreateDivider()
	local f = new("Frame", { BackgroundTransparency = 0.5, Size = UDim2.new(1, 0, 0, 1), BorderSizePixel = 0, LayoutOrder = self:NextOrder() }, self.Page)
	reg(f, function(t, a) col(f, { BackgroundColor3 = t.Stroke }, a) end)
	table.insert(self.Sections, { Apply = function(q) f.Visible = q == "" end })
	return f
end

-- ============================================================ WINDOW
local Win = {}
Win.__index = Win

function Win:Bind(sig, fn) local c = sig:Connect(fn); table.insert(self.Conns, c); return c end
function Win:PopupBind(sig, fn) local c = sig:Connect(fn); table.insert(self.PopConns, c); return c end
function Win:Notify(o) if self._toast then self._toast(o) end end

function Win:ClosePopup()
	local p = self.PopupObj
	if not p then return end
	self.PopupObj = nil
	for _, c in ipairs(self.PopConns) do pcall(function() c:Disconnect() end) end
	table.clear(self.PopConns)
	p.blocker:Destroy()
	tw(p.pop, { Size = UDim2.fromOffset(p.pop.AbsoluteSize.X, 0) }, 0.12)
	task.delay(0.14, function() p.pop:Destroy() end)
end

function Win:OpenPopup(anchor, width, height, build, alignRight)
	self:ClosePopup()
	local ov = self.Overlay
	local blocker = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 1 }, ov)
	local ap, as, op, ovs = anchor.AbsolutePosition, anchor.AbsoluteSize, ov.AbsolutePosition, ov.AbsoluteSize
	local x = ap.X - op.X
	if alignRight then x = x + as.X - width end
	x = math.clamp(x, 6, math.max(ovs.X - width - 6, 6))
	local y = ap.Y - op.Y + as.Y + 6
	if y + height > ovs.Y - 6 then y = ap.Y - op.Y - height - 6 end
	y = math.max(y, 6)
	local pop = new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, 0), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, ClipsDescendants = true, ZIndex = 2 }, ov)
	round(pop, 8)
	stroke(pop, Theme.Stroke, 1)
	tw(pop, { Size = UDim2.fromOffset(width, height) }, 0.18)
	self.PopupObj = { pop = pop, blocker = blocker }
	blocker.Activated:Connect(function() self:ClosePopup() end)
	build(pop)
end

-- panel di tengah (dipakai Tema / Webhook / Chat)
function Win:ClosePanel()
	local p = self.PanelObj
	if not p then return end
	self.PanelObj = nil
	if p.OnClose then pcall(p.OnClose) end
	tw(p.Dim, { BackgroundTransparency = 1 }, 0.15)
	tw(p.Scale, { Scale = 0.92 }, 0.15)
	task.delay(0.17, function() p.Dim:Destroy() end)
end
function Win:OpenPanel(o)
	self:ClosePanel()
	self:ClosePopup()
	local ov = self.Overlay
	local dim = new("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 20 }, ov)
	tw(dim, { BackgroundTransparency = 0.45 }, 0.2)
	local w = math.min(o.Width or 360, ov.AbsoluteSize.X - 24)
	local h = math.min(o.Height or 300, ov.AbsoluteSize.Y - 24)
	local p = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, h), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, ClipsDescendants = true, Active = true }, dim)
	round(p, 12)
	stroke(p, Theme.Stroke, 1.2)
	local sc = new("UIScale", { Scale = 0.92 }, p)
	tw(sc, { Scale = 1 }, 0.28, Enum.EasingStyle.Back)
	icon(p, o.Icon or "circle", 18, "A", { Position = UDim2.fromOffset(14, 11) })
	new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -90, 0, 40), Text = tostring(o.Title or ""), Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = Theme.Text, TextXAlignment = Enum.TextXAlignment.Left }, p)
	local x = new("TextButton", { AutoButtonColor = false, Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 7), Size = UDim2.fromOffset(26, 26) }, p)
	icon(x, "x", 16, "Text", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
	new("Frame", { BackgroundColor3 = Theme.Stroke, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 1) }, p)
	local body = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 41), Size = UDim2.new(1, 0, 1, -41) }, p)
	local obj = { Dim = dim, Frame = p, Body = body, Scale = sc }
	self.PanelObj = obj
	dim.Activated:Connect(function() self:ClosePanel() end)
	x.Activated:Connect(function() self:ClosePanel() end)
	return obj
end
-- tab mini (supaya element library bisa dipakai di dalam panel)
function Win:_miniTab(parent)
	local sf = new("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.A }, parent)
	pad(sf, 12, 14, 12, 14)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) }, sf)
	return setmetatable({ Win = self, Page = sf, Root = sf, Elements = {}, Sections = {}, order = 0 }, Tab)
end

function Win:OpenThemePanel()
	local p = self:OpenPanel({ Title = "Theme", Icon = "palette", Width = 300, Height = 330 })
	local mini = self:_miniTab(p.Body)
	for _, name in ipairs(ThemeOrder) do
		local th = Themes[name]
		local row = new("TextButton", { AutoButtonColor = false, Text = "", Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = th.Card, BorderSizePixel = 0, LayoutOrder = mini:NextOrder() }, mini.Page)
		round(row, 8)
		stroke(row, name == Theme.Name and th.A or th.Stroke, name == Theme.Name and 1.6 or 1)
		for k, c in ipairs({ th.A, th.Mid, th.B }) do
			round(new("Frame", { BackgroundColor3 = c, BorderSizePixel = 0, Position = UDim2.fromOffset(12 + (k - 1) * 17, 12), Size = UDim2.fromOffset(14, 14) }, row), 7)
		end
		new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(70, 0), Size = UDim2.new(1, -80, 1, 0), Text = name, Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = th.Text, TextXAlignment = Enum.TextXAlignment.Left }, row)
		row.Activated:Connect(function() self:SetTheme(name); self:ClosePanel() end)
	end
end

function Win:OpenWebhookPanel()
	local lib = self.Lib
	local p = self:OpenPanel({ Title = "Webhook", Icon = "webhook", Width = 380, Height = 330 })
	local mini = self:_miniTab(p.Body)
	local cfg = whLoad()
	local urlBox = mini:CreateInput({ Title = "Webhook URL", Icon = "link", Description = "Discord webhook milikmu. Disimpan di folder " .. Melow.Config.Folder, Placeholder = "https://discord.com/api/webhooks/...", Default = cfg.url or "" })
	local sig = mini:CreateToggle({ Title = "Sinyal saat execute", Icon = "radio", Description = "Kirim pesan ke webhook tiap script dijalankan", Default = cfg.execute ~= false, CallInit = false })
	mini:CreateButton({ Title = "Simpan", Icon = "save", Callback = function()
		local url = urlBox:Get()
		if url ~= "" and not url:find("^https://") then self:Notify({ Title = "URL tidak valid", Description = "Harus diawali https://", Type = "error" }) return end
		local ok = whSave({ url = url ~= "" and url or nil, execute = sig:Get() })
		self:Notify({ Title = ok and "Webhook disimpan" or "Gagal menyimpan", Description = ok and "" or "Executor tidak mendukung writefile", Type = ok and "success" or "error" })
	end })
	mini:CreateButton({ Title = "Kirim Tes", Icon = "send", Callback = function()
		whSave({ url = urlBox:Get() ~= "" and urlBox:Get() or nil, execute = sig:Get() })
		task.spawn(function()
			local ok, why = lib:SendWebhook({ title = "Tes Webhook", description = "Halo dari " .. self.Title, fields = { { name = "Player", value = LP.Name, inline = true } } })
			self:Notify({ Title = ok and "Tes terkirim" or "Gagal", Description = ok and "Cek channel Discord-mu" or tostring(why), Type = ok and "success" or "error" })
		end)
	end })
end

function Win:OpenChatPanel()
	local lib = self.Lib
	local p = self:OpenPanel({ Title = "Global Chat", Icon = "message-circle", Width = 420, Height = 340 })
	local body = p.Body
	if not lib:ChatReady() then
		local t = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -32, 1, -24), Text = "Chat global belum diatur.\n\nChat ini memakai Firebase Realtime Database milikmu supaya pemakai script dari server mana pun bisa saling chat.\n\nIsi di script:\nMelowLib.Config.Chat.DatabaseUrl = \"https://NAMA-PROJECT-default-rtdb.firebaseio.com\"\n\nLangkah lengkap ada di komentar paling atas Melow_Library.lua.", Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = Theme.Sub, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, body)
		return
	end
	local list = new("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 1, -52), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.A }, body)
	pad(list, 8, 12, 8, 12)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, list)
	local inRow = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 52) }, body)
	local box = new("TextBox", { BackgroundColor3 = Theme.Card, BorderSizePixel = 0, Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -92, 0, 34), PlaceholderText = "Tulis pesan...", PlaceholderColor3 = Theme.Sub, Text = "", TextColor3 = Theme.Text, ClearTextOnFocus = false, Font = Enum.Font.Gotham, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left }, inRow)
	round(box, 8)
	pad(box, 0, 8, 0, 10)
	local send = new("TextButton", { AutoButtonColor = false, Text = "Kirim", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 8), Size = UDim2.fromOffset(68, 34), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = DARK_TXT }, inRow)
	round(send, 8)
	accentGradient(send, 0)
	local alive = true
	p.OnClose = function() alive = false end
	local order, lastKey = 0, nil
	local function add(m)
		order += 1
		local mine = m.name == LP.Name
		local f = new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order }, list)
		new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 1) }, f)
		new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 14), Text = (mine and "You" or m.display) .. "  @" .. m.name, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = mine and Theme.A or Theme.Sub, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1, RichText = false }, f)
		new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = clip(m.text, 300), Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = Theme.Text, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2, RichText = false }, f)
	end
	task.spawn(function()
		while alive and not self.Destroyed do
			local msgs = lib:ChatFetch(lastKey)
			if msgs and alive then
				for _, m in ipairs(msgs) do add(m); lastKey = m.key end
				if #msgs > 0 then task.defer(function() list.CanvasPosition = Vector2.new(0, 1e6) end) end
			end
			task.wait(Melow.Config.Chat.Poll)
		end
	end)
	local function doSend()
		local text = box.Text
		if text == "" then return end
		task.spawn(function()
			local ok, why = lib:ChatSend(text)
			if ok then box.Text = "" else self:Notify({ Title = "Chat", Description = tostring(why), Type = "warning" }) end
		end)
	end
	send.Activated:Connect(doSend)
	box.FocusLost:Connect(function(enter) if enter then doSend() end end)
end

function Win:SetTheme(name)
	if setTheme(name) then
		self.ThemeName = Theme.Name
		ensureFolder()
		if writefile then pcall(writefile, Melow.Config.Folder .. "/theme.txt", Theme.Name) end
	end
end

function Win:SetOpen(v)
	if self.Destroyed then return end
	self.Visible = v
	self:ClosePopup()
	self._openTok = (self._openTok or 0) + 1
	local my = self._openTok
	if v then
		self.Main.Visible = true
		tw(self.Main, { GroupTransparency = 0 }, 0.25)
		tw(self.Scale, { Scale = 1 }, 0.32, Enum.EasingStyle.Back)
	else
		tw(self.Main, { GroupTransparency = 1 }, 0.2)
		tw(self.Scale, { Scale = 0.92 }, 0.2)
		task.delay(0.22, function() if self._openTok == my and not self.Visible then self.Main.Visible = false end end)
	end
end

-- minimize: jendela hilang, tinggal icon melayang (asset saja, tanpa latar)
function Win:Minimize(min)
	if self.Destroyed then return end
	self.Minimized = min
	if min then
		local ap = self.Main.AbsolutePosition
		self.Fab.Position = UDim2.fromOffset(ap.X, ap.Y)
		self.Fab.Visible = true
		self.FabScale.Scale = 0.4
		tw(self.FabScale, { Scale = 1 }, 0.35, Enum.EasingStyle.Back)
		tw(self.Fab, { ImageTransparency = 0 }, 0.25)
		self:SetOpen(false)
	else
		tw(self.FabScale, { Scale = 0.4 }, 0.15)
		tw(self.Fab, { ImageTransparency = 1 }, 0.15)
		task.delay(0.16, function() if not self.Minimized then self.Fab.Visible = false end end)
		self:SetOpen(true)
	end
end
function Win:Toggle() self:Minimize(not self.Minimized) end

function Win:Destroy()
	if self.Destroyed then return end
	self.Destroyed = true
	for _, c in ipairs(self.Conns) do pcall(function() c:Disconnect() end) end
	for _, c in ipairs(self.PopConns) do pcall(function() c:Disconnect() end) end
	pcall(function() self.Gui:Destroy() end)
end

-- config (save/load)
local function ser(v)
	if typeof(v) == "Color3" then return { __c = { v.R, v.G, v.B } } end
	if typeof(v) == "EnumItem" then return { __k = v.Name } end
	return v
end
local function de(v)
	if type(v) == "table" then
		if v.__c then return Color3.new(v.__c[1], v.__c[2], v.__c[3]) end
		if v.__k then return Enum.KeyCode[v.__k] end
	end
	return v
end
function Win:SaveConfig(name)
	name = (name and name ~= "") and name or "default"
	ensureFolder()
	local data = { __theme = Theme.Name }
	for f, obj in pairs(self.Flags) do
		if obj.Get then
			local ok, v = pcall(obj.Get, obj)
			if ok and v ~= nil then data[f] = ser(v) end
		end
	end
	local ok, js = pcall(function() return HttpService:JSONEncode(data) end)
	if not ok or not writefile then return false end
	return pcall(writefile, Melow.Config.Folder .. "/" .. name .. ".json", js)
end
function Win:LoadConfig(name)
	name = (name and name ~= "") and name or "default"
	local path = Melow.Config.Folder .. "/" .. name .. ".json"
	if not (readfile and isfile and isfile(path)) then return false end
	local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
	if not ok or type(data) ~= "table" then return false end
	if data.__theme then self:SetTheme(data.__theme) end
	for f, v in pairs(data) do
		local obj = self.Flags[f]
		if obj and obj.Set then pcall(obj.Set, obj, de(v)) end
	end
	return true
end

-- drag
local function makeDraggable(win, handle, target, onClick)
	local dragging, moved, start, startPos = false, false, nil, nil
	handle.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, moved, start, startPos = true, false, i.Position, target.Position
			local c
			c = i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then
					c:Disconnect()
					dragging = false
					if not moved and onClick then onClick() end
				end
			end)
		end
	end)
	win:Bind(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - start
			if d.Magnitude > 6 then moved = true end
			if moved then target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y) end
		end
	end)
end

-- tabs
function Win:_paintTab(tab, anim)
	local sel = self.Current == tab
	col(tab.Button, { BackgroundTransparency = sel and 0 or 1, BackgroundColor3 = Theme.Card }, anim)
	col(tab.Label, { TextColor3 = sel and Theme.Text or Theme.Sub }, anim)
	col(tab.IconImg, { ImageColor3 = sel and Theme.A or Theme.Sub }, anim)
	tw(tab.Bar, { Size = UDim2.fromOffset(3, sel and 20 or 0) }, 0.2)
end
function Win:CreateTab(o)
	if type(o) == "string" then o = { Title = o } end
	o = o or {}
	self.TabOrder += 1
	local btn = new("TextButton", { AutoButtonColor = false, Text = "", Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1, BorderSizePixel = 0, LayoutOrder = self.TabOrder }, self.TabList)
	round(btn, 6)
	local bar = new("Frame", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(3, 0), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1) }, btn)
	round(bar, 2)
	accentGradient(bar, 90)
	local ic = icon(btn, o.Icon or "circle", 18, "Sub", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0) })
	local lb = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -46, 1, 0), Text = tostring(o.Title or "Tab"), Font = Enum.Font.GothamBold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, btn)
	local page = new("ScrollingFrame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, Visible = false }, self.Pages)
	pad(page, 4, 20, 16, 20)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) }, page)
	reg(page, function(t) page.ScrollBarImageColor3 = t.A end)
	local tab = setmetatable({ Win = self, Page = page, Root = page, Elements = {}, Sections = {}, order = 0, Button = btn, Bar = bar, Label = lb, IconImg = ic, Title = tostring(o.Title or "Tab") }, Tab)
	reg(btn, function(_, a) self:_paintTab(tab, a) end)
	btn.MouseEnter:Connect(function() if self.Current ~= tab then tw(btn, { BackgroundTransparency = 0.6, BackgroundColor3 = Theme.Card }, 0.12) end end)
	btn.MouseLeave:Connect(function() if self.Current ~= tab then tw(btn, { BackgroundTransparency = 1 }, 0.12) end end)
	btn.Activated:Connect(function() self:SelectTab(tab) end)
	table.insert(self.Tabs, tab)
	if not self.Current then self:SelectTab(tab) end
	return tab
end

function Win:SelectTab(tab)
	if self.Current == tab then return end
	self.Current = tab
	self:ClosePopup()
	for _, t in ipairs(self.Tabs) do
		if t ~= tab then t.Page.Visible = false end
		self:_paintTab(t, true)
	end
	tab.Page.Position = UDim2.fromOffset(0, 12)
	tab.Page.Visible = true
	tw(tab.Page, { Position = UDim2.fromOffset(0, 0) }, 0.28)
	self.HTitle.Text = tab.Title
end

local function applySearch(win, q)
	q = (q or ""):lower()
	local first
	for _, tab in ipairs(win.Tabs) do
		local any = false
		for _, e in ipairs(tab.Elements) do
			e.matched = q == "" or e.text:find(q, 1, true) ~= nil
			e.card.Visible = e.matched and not e.hidden
			if e.matched then any = true end
		end
		for _, s in ipairs(tab.Sections) do s.Apply(q) end
		tab.Button.Visible = q == "" or any
		if any and not first then first = tab end
	end
	if q ~= "" and first and (not win.Current or not win.Current.Button.Visible) then win:SelectTab(first) end
end

-- ============================================================ CREATE WINDOW
function Melow.new()
	local lib = setmetatable({ Guis = {}, Windows = {} }, Melow)
	env.__MelowLib = lib
	return lib
end

function Melow:CreateWindow(o)
	o = o or {}
	-- tema tersimpan (kalau pernah diganti lewat tombol Theme)
	local savedTheme
	if readfile and isfile then
		pcall(function() local p = Melow.Config.Folder .. "/theme.txt"; if isfile(p) then savedTheme = readfile(p) end end)
	end
	setTheme((savedTheme and Themes[savedTheme]) and savedTheme or (o.Theme or "Yume"))

	local win = setmetatable({ Lib = self, Tabs = {}, Flags = {}, Conns = {}, PopConns = {}, Visible = true, Minimized = false, TabOrder = 0,
		ToggleKey = o.ToggleKey or Enum.KeyCode.RightShift, Title = tostring(o.Title or "Melow Hub"), Game = tostring(o.Game or o.Subtitle or "Game Name") }, Win)
	local gui = newGui()
	win.Gui = gui
	table.insert(self.Guis, gui)
	table.insert(self.Windows, win)

	local vp = viewport()
	local size = o.Size or Vector2.new(580, 350)
	size = Vector2.new(math.min(size.X, vp.X - 20), math.min(size.Y, vp.Y - 40))
	local SW = size.X < 480 and 130 or 170
	local HH = 44
	local logoId = asImage(o.Icon or Melow.Config.Logo)
	win._toast = makeToaster(gui, function() return true end)

	-- ===== jendela
	local main = new("CanvasGroup", { Name = "Main", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size.X, size.Y), BorderSizePixel = 0, GroupTransparency = 1, BackgroundTransparency = 0.03 }, gui)
	round(main, 12)
	local mst = stroke(main, nil, 1.2)
	local scale = new("UIScale", { Scale = 0.92 }, main)
	reg(main, function(t, a) col(main, { BackgroundColor3 = t.Bg }, a); col(mst, { Color = t.Stroke }, a) end)
	win.Main, win.Scale = main, scale

	-- ===== header
	local header = new("Frame", { Size = UDim2.new(1, 0, 0, HH), BorderSizePixel = 0, Active = true }, main)
	reg(header, function(t, a) col(header, { BackgroundColor3 = t.Bg:Lerp(Color3.new(0, 0, 0), t.Light and 0.05 or 0.45) }, a) end)
	new("ImageLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(28, 28), Image = logoId, ScaleType = Enum.ScaleType.Fit }, header)
	-- tombol pojok kiri atas: Theme | Webhook | Chat Global
	local function cornerBtn(iname, x, tip, fn)
		local b = new("TextButton", { AutoButtonColor = false, Text = "", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, 9), Size = UDim2.fromOffset(26, 26) }, header)
		round(b, 6)
		local ic = icon(b, iname, 16, "Sub", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		b.MouseEnter:Connect(function() tw(b, { BackgroundTransparency = 0.75, BackgroundColor3 = Theme.A }, 0.12); tw(ic, { ImageColor3 = Theme.A }, 0.12) end)
		b.MouseLeave:Connect(function() tw(b, { BackgroundTransparency = 1 }, 0.12); tw(ic, { ImageColor3 = Theme.Sub }, 0.12) end)
		b.Activated:Connect(fn)
		return b
	end
	cornerBtn("palette", 44, "Theme", function() win:OpenThemePanel() end)
	cornerBtn("webhook", 72, "Webhook", function() win:OpenWebhookPanel() end)
	cornerBtn("message-circle", 100, "Chat", function() win:OpenChatPanel() end)

	local titleRow = new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(134, 0), Size = UDim2.new(1, -134 - 150, 1, 0), ClipsDescendants = true }, header)
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, titleRow)
	local tt = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = win.Title, Font = Enum.Font.GothamBold, TextSize = 15, TextColor3 = Color3.new(1, 1, 1), LayoutOrder = 1 }, titleRow)
	accentGradient(tt, 0)
	local sepL = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = "|", Font = Enum.Font.GothamBold, TextSize = 15, LayoutOrder = 2 }, titleRow)
	local gl = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = win.Game, Font = Enum.Font.GothamMedium, TextSize = 13, LayoutOrder = 3 }, titleRow)
	reg(header, function(t, a) col(sepL, { TextColor3 = t.Sub }, a); col(gl, { TextColor3 = t.Sub }, a) end)

	local badge = new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -84, 0.5, 0), Size = UDim2.fromOffset(74, 26), BorderSizePixel = 0 }, header)
	round(badge, 13)
	local bst = stroke(badge)
	local bl = new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = tostring(o.Badge or "Keyless"), Font = Enum.Font.GothamBold, TextSize = 12 }, badge)
	reg(badge, function(t, a) col(badge, { BackgroundColor3 = t.Card }, a); col(bst, { Color = t.Stroke }, a); col(bl, { TextColor3 = t.Text }, a) end)

	local function hBtn(iname, xOff, fn)
		local b = new("TextButton", { AutoButtonColor = false, Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, xOff, 0.5, 0), Size = UDim2.fromOffset(30, 30) }, header)
		round(b, 6)
		icon(b, iname, 16, "Text", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
		b.MouseEnter:Connect(function() tw(b, { BackgroundTransparency = 0.8, BackgroundColor3 = Theme.Sub }, 0.12) end)
		b.MouseLeave:Connect(function() tw(b, { BackgroundTransparency = 1 }, 0.12) end)
		b.Activated:Connect(fn)
	end
	hBtn("minus", -42, function() win:Minimize(true) end)
	hBtn("x", -8, function() win:SetOpen(false); task.delay(0.3, function() win:Destroy() end) end)
	local hline = new("Frame", { Position = UDim2.fromOffset(0, HH), Size = UDim2.new(1, 0, 0, 1), BorderSizePixel = 0 }, main)
	reg(hline, function(t, a) col(hline, { BackgroundColor3 = t.Stroke }, a) end)

	-- ===== sidebar
	local side = new("Frame", { Position = UDim2.fromOffset(0, HH + 1), Size = UDim2.new(0, SW, 1, -(HH + 1)), BackgroundTransparency = 1 }, main)
	local sbox = new("Frame", { Position = UDim2.fromOffset(10, 12), Size = UDim2.new(1, -20, 0, 34), BorderSizePixel = 0 }, side)
	round(sbox, 6)
	icon(sbox, "search", 16, "Sub", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0) })
	local search = new("TextBox", { BackgroundTransparency = 1, Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -40, 1, 0), PlaceholderText = "Search...", Text = "", ClearTextOnFocus = false, Font = Enum.Font.GothamMedium, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left }, sbox)
	reg(sbox, function(t, a) col(sbox, { BackgroundColor3 = t.Card }, a); col(search, { TextColor3 = t.Text, PlaceholderColor3 = t.Sub }, a) end)
	search:GetPropertyChangedSignal("Text"):Connect(function() applySearch(win, search.Text) end)

	local tabList = new("ScrollingFrame", { Position = UDim2.fromOffset(10, 54), Size = UDim2.new(1, -20, 1, -54 - 74), BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 0 }, side)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) }, tabList)
	win.TabList = tabList

	-- kartu user (Welcome, nama)
	local user = new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -10), Size = UDim2.new(1, -20, 0, 56), BorderSizePixel = 0 }, side)
	round(user, 8)
	reg(user, function(t, a) col(user, { BackgroundColor3 = t.Card }, a) end)
	local av = new("ImageLabel", { BackgroundColor3 = Color3.fromRGB(40, 40, 46), Position = UDim2.fromOffset(8, 9), Size = UDim2.fromOffset(38, 38), BorderSizePixel = 0 }, user)
	round(av, 19)
	local avs = stroke(av, nil, 2)
	reg(av, function(t, a) col(avs, { Color = t.A }, a) end)
	task.spawn(function()
		local ok, img = pcall(function() return Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100) end)
		if ok and img and av.Parent then av.Image = img end
	end)
	local wl = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(54, 0), Size = UDim2.new(1, -58, 1, 0), Text = "Welcome,\n" .. LP.DisplayName, Font = Enum.Font.GothamBold, TextSize = 11, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, user)
	reg(wl, function(t, a) col(wl, { TextColor3 = t.Text }, a) end)

	local vline = new("Frame", { Position = UDim2.new(0, SW, 0, HH + 1), Size = UDim2.new(0, 1, 1, -(HH + 1)), BorderSizePixel = 0 }, main)
	reg(vline, function(t, a) col(vline, { BackgroundColor3 = t.Stroke }, a) end)

	-- ===== konten
	local content = new("Frame", { Position = UDim2.fromOffset(SW + 1, HH + 1), Size = UDim2.new(1, -(SW + 1), 1, -(HH + 1)), BackgroundTransparency = 1, ClipsDescendants = true }, main)
	local ht = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(20, 10), Size = UDim2.new(1, -40, 0, 34), Text = "", Font = Enum.Font.GothamBold, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, content)
	reg(ht, function(t, a) col(ht, { TextColor3 = t.Text }, a) end)
	win.HTitle = ht
	win.Pages = new("Frame", { Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 1, -52), BackgroundTransparency = 1, ClipsDescendants = true }, content)

	-- ===== overlay + floating icon (asset saja, tanpa latar)
	win.Overlay = new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 10 }, gui)
	local fab = new("ImageLabel", { BackgroundTransparency = 1, Image = logoId, ImageTransparency = 1, ScaleType = Enum.ScaleType.Fit, AnchorPoint = Vector2.new(0, 0), Size = UDim2.fromOffset(58, 58), Position = UDim2.new(0, 24, 0.4, 0), Visible = false, Active = true, ZIndex = 8 }, gui)
	local fabScale = new("UIScale", { Scale = 1 }, fab)
	win.Fab, win.FabScale = fab, fabScale
	makeDraggable(win, fab, fab, function() win:Minimize(false) end)
	makeDraggable(win, header, main)

	win:Bind(UIS.InputBegan, function(i, gp)
		if gp or win.Listening or UIS:GetFocusedTextBox() then return end
		if i.KeyCode == win.ToggleKey then win:Toggle() end
	end)

	win:SetOpen(true)
	task.spawn(function() self:SendExecuteSignal(win.Title) end)
	return win
end

return Melow
