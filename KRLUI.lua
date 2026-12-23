--[[
	KRL UI Library
	Style: Obsidian / Dandy's World inspired (flat dark, soft accent, rounded corners)
	Target: Standard executors (Kawaii, etc.) via loadstring, parented to CoreGui / gethui()

	Usage:
		local KRL = loadstring(game:HttpGet("URL_HERE"))()
		local Window = KRL:CreateWindow({ Title = "My Script", SubTitle = "v1.0" })
		local Tab = Window:CreateTab("Main")
		Tab:CreateButton({ Title = "Click me", Callback = function() print("clicked") end })
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local HttpService = game:GetService("HttpService")

local function getGuiParent()
	local ok, hui = pcall(function() return gethui() end)
	if ok and hui then return hui end
	return CoreGui
end

local function hasFileFns()
	return writefile and readfile and isfile
end

local Themes = {
	Obsidian = {
		Background = Color3.fromRGB(24, 24, 28),
		Surface = Color3.fromRGB(32, 32, 38),
		SurfaceLight = Color3.fromRGB(40, 40, 47),
		Stroke = Color3.fromRGB(55, 55, 63),
		Accent = Color3.fromRGB(167, 120, 255),
		AccentDark = Color3.fromRGB(120, 85, 200),
		Text = Color3.fromRGB(235, 235, 240),
		SubText = Color3.fromRGB(150, 150, 160),
		Success = Color3.fromRGB(95, 200, 125),
		Danger = Color3.fromRGB(220, 90, 90),
	},
	Dandy = {
		Background = Color3.fromRGB(18, 16, 22),
		Surface = Color3.fromRGB(28, 24, 34),
		SurfaceLight = Color3.fromRGB(38, 32, 46),
		Stroke = Color3.fromRGB(60, 50, 72),
		Accent = Color3.fromRGB(255, 140, 90),
		AccentDark = Color3.fromRGB(200, 100, 60),
		Text = Color3.fromRGB(240, 235, 235),
		SubText = Color3.fromRGB(160, 150, 155),
		Success = Color3.fromRGB(95, 200, 125),
		Danger = Color3.fromRGB(220, 90, 90),
	},
}

local Theme = {}
for k, v in pairs(Themes.Obsidian) do Theme[k] = v end
Theme.Font = Enum.Font.GothamMedium
Theme.FontBold = Enum.Font.GothamBold
Theme.CornerRadius = UDim.new(0, 8)
Theme.CornerRadiusSm = UDim.new(0, 6)

local function applyTheme(name)
	local set = Themes[name]
	if not set then return end
	for k, v in pairs(set) do Theme[k] = v end
end

local function create(class, props, children)
	local inst = Instance.new(class)
	for k, v in pairs(props or {}) do
		inst[k] = v
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	return inst
end

local function corner(radius)
	return create("UICorner", { CornerRadius = radius or Theme.CornerRadius })
end

local function stroke(color, thickness)
	return create("UIStroke", {
		Color = color or Theme.Stroke,
		Thickness = thickness or 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function padding(all)
	return create("UIPadding", {
		PaddingTop = UDim.new(0, all), PaddingBottom = UDim.new(0, all),
		PaddingLeft = UDim.new(0, all), PaddingRight = UDim.new(0, all),
	})
end

local function tween(obj, props, duration, style, dir)
	local t = TweenService:Create(obj, TweenInfo.new(
		duration or 0.18,
		style or Enum.EasingStyle.Quad,
		dir or Enum.EasingDirection.Out
	), props)
	t:Play()
	return t
end

local function makeDraggable(frame, dragHandle)
	local dragging, dragStart, startPos
	dragHandle = dragHandle or frame

	dragHandle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = frame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)

	dragHandle.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			frame.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
		end
	end)
end

local KRL = {}
KRL.__index = KRL
KRL.Flags = {}
KRL.Connections = {}
KRL._configFolder = "KRLUI"
KRL._configFile = "KRLUI/config.json"

function KRL:SetTheme(name)
	applyTheme(name)
end

function KRL:SaveConfig(path)
	if not hasFileFns() then
		warn("[KRL] File functions not supported by this executor; config not saved.")
		return false
	end
	path = path or self._configFile
	if makefolder and not isfolder(self._configFolder) then
		makefolder(self._configFolder)
	end
	local ok, encoded = pcall(function() return HttpService:JSONEncode(KRL.Flags) end)
	if not ok then return false end
	writefile(path, encoded)
	return true
end

function KRL:LoadConfig(path)
	if not hasFileFns() then
		warn("[KRL] File functions not supported by this executor; config not loaded.")
		return false
	end
	path = path or self._configFile
	if not isfile(path) then return false end
	local ok, decoded = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
	if not ok then return false end
	for k, v in pairs(decoded) do
		KRL.Flags[k] = v
	end
	return true
end

function KRL:CheckKey(validKeys, savePath)
	validKeys = validKeys or {}
	savePath = savePath or (self._configFolder .. "/key.txt")

	if hasFileFns() and isfile(savePath) then
		local saved = readfile(savePath)
		for _, k in ipairs(validKeys) do
			if saved == k then return true end
		end
	end

	local parent = getGuiParent()
	local resultEvent = Instance.new("BindableEvent")
	local verified = false

	local ScreenGui = create("ScreenGui", {
		Name = "KRLKeySystem",
		ResetOnSpawn = false,
		Parent = parent,
	})

	local Box = create("Frame", {
		Size = UDim2.fromOffset(340, 180),
		Position = UDim2.new(0.5, -170, 0.5, -90),
		BackgroundColor3 = Theme.Background,
		Parent = ScreenGui,
	}, { corner(UDim.new(0, 10)), stroke(Theme.Stroke, 1) })

	create("TextLabel", {
		Text = "Key Required",
		Font = Theme.FontBold,
		TextSize = 18,
		TextColor3 = Theme.Text,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -20, 0, 30),
		Position = UDim2.new(0, 10, 0, 16),
		Parent = Box,
	})

	local Input = create("TextBox", {
		PlaceholderText = "Enter key...",
		Text = "",
		Font = Theme.Font,
		TextSize = 14,
		TextColor3 = Theme.Text,
		PlaceholderColor3 = Theme.SubText,
		BackgroundColor3 = Theme.Surface,
		Size = UDim2.new(1, -40, 0, 36),
		Position = UDim2.new(0, 20, 0, 60),
		ClearTextOnFocus = false,
		Parent = Box,
	}, { corner(Theme.CornerRadiusSm), padding(8) })

	local Status = create("TextLabel", {
		Text = "",
		Font = Theme.Font,
		TextSize = 12,
		TextColor3 = Theme.Danger,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -40, 0, 20),
		Position = UDim2.new(0, 20, 0, 102),
		Parent = Box,
	})

	local Submit = create("TextButton", {
		Text = "Submit",
		Font = Theme.FontBold,
		TextSize = 14,
		TextColor3 = Theme.Text,
		BackgroundColor3 = Theme.Accent,
		Size = UDim2.new(1, -40, 0, 34),
		Position = UDim2.new(0, 20, 1, -50),
		Parent = Box,
	}, { corner(Theme.CornerRadiusSm) })

	Submit.MouseButton1Click:Connect(function()
		local entered = Input.Text
		local valid = false
		for _, k in ipairs(validKeys) do
			if entered == k then valid = true break end
		end
		if valid then
			verified = true
			if hasFileFns() then
				if makefolder and not isfolder(self._configFolder) then makefolder(self._configFolder) end
				writefile(savePath, entered)
			end
			ScreenGui:Destroy()
			resultEvent:Fire(true)
		else
			Status.Text = "Invalid key."
		end
	end)

	if verified then
		ScreenGui:Destroy()
		return true
	end

	resultEvent.Event:Wait()
	return verified
end

function KRL:CreateWindow(opts)
	opts = opts or {}
	local title = opts.Title or "KRL UI"
	local subtitle = opts.SubTitle or ""
	local size = opts.Size or UDim2.fromOffset(560, 380)

	local ScreenGui = create("ScreenGui", {
		Name = "KRLUI_" .. HttpService:GenerateGUID(false),
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = getGuiParent(),
	})

	local Main = create("Frame", {
		Name = "Main",
		Size = size,
		Position = UDim2.new(0.5, -size.X.Offset / 2, 0.5, -size.Y.Offset / 2),
		BackgroundColor3 = Theme.Background,
		BorderSizePixel = 0,
		Parent = ScreenGui,
	}, { corner(UDim.new(0, 10)), stroke(Theme.Stroke, 1) })

	local TopBar = create("Frame", {
		Name = "TopBar",
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundColor3 = Theme.Surface,
		BorderSizePixel = 0,
		Parent = Main,
	}, { corner(UDim.new(0, 10)) })

	create("Frame", {
		Size = UDim2.new(1, 0, 0, 10),
		Position = UDim2.new(0, 0, 1, -10),
		BackgroundColor3 = Theme.Surface,
		BorderSizePixel = 0,
		ZIndex = 1,
		Parent = TopBar,
	})

	create("TextLabel", {
		Text = title,
		Font = Theme.FontBold,
		TextSize = 16,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -120, 0, 20),
		Position = UDim2.new(0, 16, 0, 6),
		Parent = TopBar,
	})

	create("TextLabel", {
		Text = subtitle,
		Font = Theme.Font,
		TextSize = 12,
		TextColor3 = Theme.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -120, 0, 14),
		Position = UDim2.new(0, 16, 0, 24),
		Parent = TopBar,
	})

	local ThemeBtn = create("TextButton", {
		Text = "◐",
		Font = Theme.FontBold,
		TextSize = 16,
		TextColor3 = Theme.SubText,
		BackgroundColor3 = Theme.SurfaceLight,
		Size = UDim2.fromOffset(28, 28),
		Position = UDim2.new(1, -74, 0, 8),
		Parent = TopBar,
	}, { corner(UDim.new(0, 6)) })

	local themeNames = { "Obsidian", "Dandy" }
	local themeIdx = 1
	ThemeBtn.MouseButton1Click:Connect(function()
		themeIdx = themeIdx % #themeNames + 1
		applyTheme(themeNames[themeIdx])
		Main.BackgroundColor3 = Theme.Background
		TopBar.BackgroundColor3 = Theme.Surface
	end)

	local CloseBtn = create("TextButton", {
		Text = "×",
		Font = Theme.FontBold,
		TextSize = 20,
		TextColor3 = Theme.SubText,
		BackgroundColor3 = Theme.SurfaceLight,
		Size = UDim2.fromOffset(28, 28),
		Position = UDim2.new(1, -38, 0, 8),
		Parent = TopBar,
	}, { corner(UDim.new(0, 6)) })

	CloseBtn.MouseButton1Click:Connect(function()
		tween(Main, { Size = UDim2.fromOffset(0, 0), Position = Main.Position + UDim2.fromOffset(size.X.Offset / 2, size.Y.Offset / 2) }, 0.2)
		task.wait(0.2)
		ScreenGui:Destroy()
	end)
	CloseBtn.MouseEnter:Connect(function() tween(CloseBtn, { TextColor3 = Theme.Danger }, 0.12) end)
	CloseBtn.MouseLeave:Connect(function() tween(CloseBtn, { TextColor3 = Theme.SubText }, 0.12) end)

	makeDraggable(Main, TopBar)

	local TabBar = create("Frame", {
		Name = "TabBar",
		Size = UDim2.new(0, 130, 1, -44),
		Position = UDim2.new(0, 0, 0, 44),
		BackgroundColor3 = Theme.Surface,
		BorderSizePixel = 0,
		Parent = Main,
	})

	local TabList = create("UIListLayout", {
		Padding = UDim.new(0, 4),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	TabList.Parent = TabBar
	padding(8).Parent = TabBar

	local ContentArea = create("Frame", {
		Name = "ContentArea",
		Size = UDim2.new(1, -130, 1, -44),
		Position = UDim2.new(0, 130, 0, 44),
		BackgroundColor3 = Theme.Background,
		BorderSizePixel = 0,
		Parent = Main,
	})

	UserInputService.InputBegan:Connect(function(input, gpe)
		if gpe then return end
		if input.KeyCode == Enum.KeyCode.RightShift then
			Main.Visible = not Main.Visible
		end
	end)

	local Window = setmetatable({
		ScreenGui = ScreenGui,
		Main = Main,
		TabBar = TabBar,
		ContentArea = ContentArea,
		Tabs = {},
		_firstTab = nil,
	}, { __index = KRL.WindowMethods })

	return Window
end

KRL.WindowMethods = {}
KRL.WindowMethods.__index = KRL.WindowMethods

function KRL.WindowMethods:CreateTab(name, icon)
	local TabButton = create("TextButton", {
		Text = name,
		Font = Theme.Font,
		TextSize = 13,
		TextColor3 = Theme.SubText,
		BackgroundColor3 = Theme.SurfaceLight,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 32),
		Parent = self.TabBar,
	}, { corner(Theme.CornerRadiusSm) })

	local Page = create("ScrollingFrame", {
		Name = name .. "Page",
		Size = UDim2.new(1, -24, 1, -24),
		Position = UDim2.new(0, 12, 0, 12),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = Theme.Accent,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
		Parent = self.ContentArea,
	})

	create("UIListLayout", {
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}).Parent = Page

	local Tab = setmetatable({ Page = Page, Button = TabButton }, { __index = KRL.TabMethods })

	TabButton.MouseButton1Click:Connect(function()
		for _, t in pairs(self.Tabs) do
			t.Page.Visible = false
			tween(t.Button, { BackgroundTransparency = 1, TextColor3 = Theme.SubText }, 0.15)
		end
		Page.Visible = true
		tween(TabButton, { BackgroundTransparency = 0, TextColor3 = Theme.Text }, 0.15)
	end)

	table.insert(self.Tabs, Tab)
	if not self._firstTab then
		self._firstTab = Tab
		Page.Visible = true
		TabButton.BackgroundTransparency = 0
		TabButton.TextColor3 = Theme.Text
	end

	return Tab
end

KRL.TabMethods = {}
KRL.TabMethods.__index = KRL.TabMethods

local function baseCard(parent, height)
	return create("Frame", {
		Size = UDim2.new(1, 0, 0, height or 40),
		BackgroundColor3 = Theme.Surface,
		BorderSizePixel = 0,
		Parent = parent,
	}, { corner(Theme.CornerRadiusSm) })
end

function KRL.TabMethods:CreateSection(title)
	create("TextLabel", {
		Text = title,
		Font = Theme.FontBold,
		TextSize = 13,
		TextColor3 = Theme.Accent,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 20),
		Parent = self.Page,
	})
end

function KRL.TabMethods:CreateButton(opts)
	opts = opts or {}
	local card = baseCard(self.Page, 38)
	local btn = create("TextButton", {
		Text = opts.Title or "Button",
		Font = Theme.Font,
		TextSize = 13,
		TextColor3 = Theme.Text,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 1, 0),
		Parent = card,
	})
	btn.MouseButton1Click:Connect(function()
		tween(card, { BackgroundColor3 = Theme.AccentDark }, 0.1)
		task.wait(0.1)
		tween(card, { BackgroundColor3 = Theme.Surface }, 0.15)
		if opts.Callback then
			local ok, err = pcall(opts.Callback)
			if not ok then warn("[KRL] Button callback error: " .. tostring(err)) end
		end
	end)
	return card
end

function KRL.TabMethods:CreateToggle(opts)
	opts = opts or {}
	local state = opts.Default or false
	local card = baseCard(self.Page, 38)

	create("TextLabel", {
		Text = opts.Title or "Toggle",
		Font = Theme.Font,
		TextSize = 13,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -60, 1, 0),
		Position = UDim2.new(0, 12, 0, 0),
		Parent = card,
	})

	local Switch = create("Frame", {
		Size = UDim2.fromOffset(38, 20),
		Position = UDim2.new(1, -50, 0.5, -10),
		BackgroundColor3 = state and Theme.Accent or Theme.SurfaceLight,
		Parent = card,
	}, { corner(UDim.new(1, 0)) })

	local Dot = create("Frame", {
		Size = UDim2.fromOffset(16, 16),
		Position = state and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		Parent = Switch,
	}, { corner(UDim.new(1, 0)) })

	local clickArea = create("TextButton", {
		Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), Parent = card,
	})

	local function set(v)
		state = v
		tween(Switch, { BackgroundColor3 = state and Theme.Accent or Theme.SurfaceLight }, 0.15)
		tween(Dot, { Position = state and UDim2.new(1, -18, 0.5, -8) or UDim2.new(0, 2, 0.5, -8) }, 0.15)
		if opts.Flag then KRL.Flags[opts.Flag] = state end
		if opts.Callback then pcall(opts.Callback, state) end
	end

	clickArea.MouseButton1Click:Connect(function() set(not state) end)
	if opts.Flag then KRL.Flags[opts.Flag] = state end

	return { Set = set, Get = function() return state end }
end

function KRL.TabMethods:CreateSlider(opts)
	opts = opts or {}
	local min, max = opts.Min or 0, opts.Max or 100
	local value = math.clamp(opts.Default or min, min, max)

	local card = baseCard(self.Page, 50)

	create("TextLabel", {
		Text = opts.Title or "Slider",
		Font = Theme.Font,
		TextSize = 13,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -60, 0, 20),
		Position = UDim2.new(0, 12, 0, 4),
		Parent = card,
	})

	local ValueLabel = create("TextLabel", {
		Text = tostring(value),
		Font = Theme.FontBold,
		TextSize = 13,
		TextColor3 = Theme.Accent,
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 50, 0, 20),
		Position = UDim2.new(1, -60, 0, 4),
		Parent = card,
	})

	local Track = create("Frame", {
		Size = UDim2.new(1, -24, 0, 6),
		Position = UDim2.new(0, 12, 1, -16),
		BackgroundColor3 = Theme.SurfaceLight,
		Parent = card,
	}, { corner(UDim.new(1, 0)) })

	local Fill = create("Frame", {
		Size = UDim2.new((value - min) / (max - min), 0, 1, 0),
		BackgroundColor3 = Theme.Accent,
		Parent = Track,
	}, { corner(UDim.new(1, 0)) })

	local dragging = false
	local function setFromX(xpos)
		local rel = math.clamp((xpos - Track.AbsolutePosition.X) / Track.AbsoluteSize.X, 0, 1)
		value = math.floor(min + (max - min) * rel)
		Fill.Size = UDim2.new(rel, 0, 1, 0)
		ValueLabel.Text = tostring(value)
		if opts.Flag then KRL.Flags[opts.Flag] = value end
		if opts.Callback then pcall(opts.Callback, value) end
	end

	Track.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	if opts.Flag then KRL.Flags[opts.Flag] = value end

	return {
		Set = function(v) setFromX(Track.AbsolutePosition.X + (v - min) / (max - min) * Track.AbsoluteSize.X) end,
		Get = function() return value end,
	}
end

function KRL.TabMethods:CreateDropdown(opts)
	opts = opts or {}
	local options = opts.Options or {}
	local selected = opts.Default

	local card = baseCard(self.Page, 38)
	card.ClipsDescendants = false

	create("TextLabel", {
		Text = opts.Title or "Dropdown",
		Font = Theme.Font,
		TextSize = 13,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -90, 1, 0),
		Position = UDim2.new(0, 12, 0, 0),
		Parent = card,
	})

	local SelectedLabel = create("TextLabel", {
		Text = selected or "Select...",
		Font = Theme.Font,
		TextSize = 12,
		TextColor3 = Theme.SubText,
		TextXAlignment = Enum.TextXAlignment.Right,
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 70, 1, 0),
		Position = UDim2.new(1, -84, 0, 0),
		Parent = card,
	})

	local Arrow = create("TextLabel", {
		Text = "▾",
		Font = Theme.Font,
		TextSize = 12,
		TextColor3 = Theme.SubText,
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(16, 38),
		Position = UDim2.new(1, -16, 0, 0),
		Parent = card,
	})

	local ListFrame = create("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		Position = UDim2.new(0, 0, 1, 4),
		BackgroundColor3 = Theme.SurfaceLight,
		ClipsDescendants = true,
		Visible = false,
		ZIndex = 5,
		Parent = card,
	}, { corner(Theme.CornerRadiusSm) })

	local ListLayout = create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder })
	ListLayout.Parent = ListFrame

	local clickArea = create("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), ZIndex = 2, Parent = card })

	local open = false
	local function rebuild()
		for _, c in ipairs(ListFrame:GetChildren()) do
			if c:IsA("TextButton") then c:Destroy() end
		end
		for _, optName in ipairs(options) do
			local optBtn = create("TextButton", {
				Text = optName,
				Font = Theme.Font,
				TextSize = 12,
				TextColor3 = Theme.Text,
				BackgroundColor3 = Theme.SurfaceLight,
				Size = UDim2.new(1, 0, 0, 28),
				ZIndex = 6,
				Parent = ListFrame,
			})
			optBtn.MouseButton1Click:Connect(function()
				selected = optName
				SelectedLabel.Text = optName
				open = false
				ListFrame.Visible = false
				ListFrame.Size = UDim2.new(1, 0, 0, 0)
				if opts.Flag then KRL.Flags[opts.Flag] = selected end
				if opts.Callback then pcall(opts.Callback, selected) end
			end)
		end
	end
	rebuild()

	clickArea.MouseButton1Click:Connect(function()
		open = not open
		ListFrame.Visible = open
		local target = open and math.min(#options * 28, 140) or 0
		tween(ListFrame, { Size = UDim2.new(1, 0, 0, target) }, 0.15)
		tween(Arrow, { Rotation = open and 180 or 0 }, 0.15)
	end)

	if opts.Flag and selected then KRL.Flags[opts.Flag] = selected end

	return {
		Set = function(v) selected = v; SelectedLabel.Text = v end,
		Get = function() return selected end,
		Refresh = function(newOptions) options = newOptions; rebuild() end,
	}
end

function KRL.TabMethods:CreateTextbox(opts)
	opts = opts or {}
	local card = baseCard(self.Page, 38)

	create("TextLabel", {
		Text = opts.Title or "Input",
		Font = Theme.Font,
		TextSize = 13,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Size = UDim2.new(0.4, 0, 1, 0),
		Position = UDim2.new(0, 12, 0, 0),
		Parent = card,
	})

	local Box = create("TextBox", {
		Text = opts.Default or "",
		PlaceholderText = opts.Placeholder or "...",
		Font = Theme.Font,
		TextSize = 13,
		TextColor3 = Theme.Text,
		PlaceholderColor3 = Theme.SubText,
		BackgroundColor3 = Theme.SurfaceLight,
		Size = UDim2.new(0.5, -12, 0, 26),
		Position = UDim2.new(0.5, 0, 0.5, -13),
		ClearTextOnFocus = false,
		Parent = card,
	}, { corner(Theme.CornerRadiusSm), padding(6) })

	Box.FocusLost:Connect(function(enterPressed)
		if opts.Flag then KRL.Flags[opts.Flag] = Box.Text end
		if opts.Callback then pcall(opts.Callback, Box.Text, enterPressed) end
	end)

	if opts.Flag then KRL.Flags[opts.Flag] = Box.Text end

	return { Set = function(v) Box.Text = v end, Get = function() return Box.Text end }
end

function KRL.TabMethods:CreateLabel(text)
	local lbl = create("TextLabel", {
		Text = text,
		Font = Theme.Font,
		TextSize = 13,
		TextColor3 = Theme.SubText,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 20),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = self.Page,
	})
	return { Set = function(t) lbl.Text = t end }
end

function KRL:Notify(opts)
	opts = opts or {}
	local gui = create("ScreenGui", {
		Name = "KRLNotif",
		ResetOnSpawn = false,
		Parent = getGuiParent(),
	})

	local Holder = create("Frame", {
		Size = UDim2.fromOffset(260, 60),
		Position = UDim2.new(1, 20, 1, -80),
		BackgroundColor3 = Theme.Surface,
		Parent = gui,
	}, { corner(), stroke(Theme.Accent, 1) })

	create("TextLabel", {
		Text = opts.Title or "Notification",
		Font = Theme.FontBold,
		TextSize = 13,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -20, 0, 20),
		Position = UDim2.new(0, 10, 0, 6),
		Parent = Holder,
	})

	create("TextLabel", {
		Text = opts.Content or "",
		Font = Theme.Font,
		TextSize = 12,
		TextColor3 = Theme.SubText,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -20, 0, 30),
		Position = UDim2.new(0, 10, 0, 26),
		Parent = Holder,
	})

	tween(Holder, { Position = UDim2.new(1, -280, 1, -80) }, 0.25)
	task.delay(opts.Duration or 3, function()
		tween(Holder, { Position = UDim2.new(1, 20, 1, -80) }, 0.25)
		task.wait(0.25)
		gui:Destroy()
	end)
end

return KRL
