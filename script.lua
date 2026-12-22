
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Teams = game:GetService("Teams")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Camera = workspace.CurrentCamera

local old = playerGui:FindFirstChild("ScriptEditorUI")
if old then old:Destroy() end

local HAS_MISC_ACCESS = true

local viewed_player = nil

task.spawn(function()
    while task.wait() do
        if viewed_player then
            if viewed_player.Character then
                local target_hum = viewed_player.Character:FindFirstChildOfClass("Humanoid")
                if target_hum and target_hum.Health > 0 then
                    if Camera.CameraSubject ~= target_hum then
                        Camera.CameraSubject = target_hum
                    end
                else
                    local self_hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
                    if self_hum and Camera.CameraSubject ~= self_hum then
                        Camera.CameraSubject = self_hum
                    end
                end
            end
        end
    end
end)

task.spawn(function()
    if game.GameId == 73885730 then
        local cars = workspace:WaitForChild("CarContainer", 10)
        if not cars then return end
        local to_revert = {}
        local function handle_descendant(descendant)
            if descendant:IsA("BasePart") and not to_revert[descendant] then 
                local is_seat = descendant:IsA("Seat") or descendant:IsA("VehicleSeat")
                if (descendant.CanCollide or is_seat) then
                    to_revert[descendant] = true
                    descendant.CanCollide = false
                    if is_seat then
                        descendant.Disabled = true
                    end
                end
            end
        end
        for _, car in cars:GetDescendants() do
            handle_descendant(car)
        end
        cars.DescendantAdded:Connect(handle_descendant)
        cars.DescendantRemoving:Connect(function(descendant)
            to_revert[descendant] = nil
        end)
    end
end)

local THEME = {
    label = "Synapse",
    barbedWire = true,
    palette = {
        window = Color3.fromRGB(32, 32, 34),
        top = Color3.fromRGB(50, 50, 54),
        tab = Color3.fromRGB(60, 60, 65),
        editor = Color3.fromRGB(22, 22, 24),
        outline = Color3.fromRGB(150, 150, 155),
        text = Color3.fromRGB(245, 245, 245),
        muted = Color3.fromRGB(170, 170, 175),
        accent = Color3.fromRGB(255, 255, 255),
        button = Color3.fromRGB(60, 60, 65),
        scrollThumb = Color3.fromRGB(150, 150, 155),
        fadeDark = Color3.fromRGB(28, 28, 30),
        fadeLight = Color3.fromRGB(70, 70, 75),
        caret = Color3.fromRGB(255, 255, 255),
        select = Color3.fromRGB(100, 100, 105),
    },
    assets = {
        von = "rbxassetid://103270930738656",
        menuDecal = "rbxassetid://103270930738656",
        windowDecal = "rbxassetid://103270930738656",
        sound = "rbxassetid://135244211779631",
    },
    decal = {
        anchor = Vector2.new(0.5, 0.5),
        position = UDim2.new(0.5, 0, 0.5, 0),
        size = UDim2.new(0.8, 0, 0.8, 0),
        scaleType = Enum.ScaleType.Fit,
    },
}

local C = THEME.palette

local function make(className, props, parent)
	local obj = Instance.new(className)
	for key, value in pairs(props) do
		obj[key] = value
	end
	obj.Parent = parent
	return obj
end

local function squareCorners(obj)
	return make("UICorner", { CornerRadius = UDim.new(0, 0) }, obj)
end

local function outline(obj)
	return make("UIStroke", {
		Color = C.outline,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, obj)
end

local function applyVerticalFade(obj)
	local gradient = make("UIGradient", { Rotation = 90 }, obj)
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0.0, C.fadeDark),
		ColorSequenceKeypoint.new(0.5, C.fadeLight),
		ColorSequenceKeypoint.new(1.0, C.fadeDark),
	})
	return gradient
end

local gui = make("ScreenGui", {
	Name = "ScriptEditorUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 20,
	Enabled = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)

local WINDOW_W = 600
local WINDOW_H = 340
local TOP_HEIGHT = 22

local VON_SIZE = 100
local VON_MARGIN = 12

local SPIN_SPEED = 0.5
local SPIN_TILT = 0

local WIRE_IMAGE = "rbxassetid://131276017327535"
local WIRE_TRANSPARENCY = 0.5

local window = make("Frame", {
	Name = "MainWindow",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	Size = UDim2.fromOffset(WINDOW_W, WINDOW_H),
	BackgroundColor3 = C.window,
	BackgroundTransparency = 0.35,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Visible = false,
}, gui)
squareCorners(window)
local windowStroke = outline(window)

local openSound = make("Sound", {
	Name = "OpenSound",
	SoundId = THEME.assets.sound,
	Volume = 1,
	Looped = false,
}, game:GetService("SoundService"))

local vonVideo = make("ImageLabel", {
	Name = "VonVideo",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0, VON_MARGIN + VON_SIZE / 2, 1, -VON_MARGIN - VON_SIZE / 2),
	Size = UDim2.fromOffset(VON_SIZE, VON_SIZE),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Image = THEME.assets.von,
	ScaleType = Enum.ScaleType.Fit,
	ZIndex = 49,
}, gui)
squareCorners(vonVideo)

task.spawn(function()
	local last = os.clock()
	local spinPhase = 0
	while vonVideo.Parent do
		local now = os.clock()
		local dt = now - last
		last = now
		spinPhase += dt * SPIN_SPEED * math.pi * 2

		vonVideo.Visible = true
		vonVideo.ScaleType = Enum.ScaleType.Stretch
		vonVideo.Rotation = SPIN_TILT
		local w = math.abs(math.cos(spinPhase))
		vonVideo.Size = UDim2.fromOffset(math.max(2, VON_SIZE * w), VON_SIZE)
		
		task.wait()
	end
end)

local von = make("ImageButton", {
	Name = "Von",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(0, VON_MARGIN + VON_SIZE / 2, 1, -VON_MARGIN - VON_SIZE / 2),
	Size = UDim2.fromOffset(VON_SIZE, VON_SIZE),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	AutoButtonColor = false,
	Image = "",
	ImageTransparency = 1,
	ZIndex = 50,
}, gui)

local vonDragging = false
local vonDragged = false
local vonDragInput = nil
local vonDragStart = nil
local vonStartPos = nil

von.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		vonDragging = true
		vonDragged = false
		vonDragInput = input
		vonDragStart = input.Position
		vonStartPos = von.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				if vonDragInput == input then
					vonDragging = false
					vonDragInput = nil
				end
			end
		end)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input == vonDragInput then
		vonDragging = false
		vonDragInput = nil
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not vonDragging or not vonDragStart or not vonStartPos then return end
	local isDragMove = (input == vonDragInput and input.UserInputType == Enum.UserInputType.Touch)
		or (input.UserInputType == Enum.UserInputType.MouseMovement and vonDragInput and vonDragInput.UserInputType == Enum.UserInputType.MouseButton1)
	if isDragMove then
		local delta = input.Position - vonDragStart
		if delta.Magnitude > 6 then
			vonDragged = true
		end
		if vonDragged then
			local newPos = UDim2.new(
				vonStartPos.X.Scale, vonStartPos.X.Offset + delta.X,
				vonStartPos.Y.Scale, vonStartPos.Y.Offset + delta.Y
			)
			von.Position = newPos
			vonVideo.Position = newPos
		end
	end
end)

von.Activated:Connect(function()
	if vonDragged then
		vonDragged = false
		return
	end
	local wasOpen = window.Visible
	window.Visible = not window.Visible
	if not wasOpen then
		openSound:Play()
	end
end)

von.Visible = true
vonVideo.Visible = true

local initialDecal = THEME.decal
local windowDecal = make("ImageLabel", {
	Name = "WindowDecal",
	AnchorPoint = initialDecal.anchor,
	Position = initialDecal.position,
	Size = initialDecal.size,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Image = THEME.assets.windowDecal,
	ImageColor3 = Color3.fromRGB(255, 255, 255),
	ImageTransparency = 0.3,
	ScaleType = initialDecal.scaleType,
	ZIndex = 1,
}, window)

local topbar = make("Frame", {
	Name = "Topbar",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(1, 0, 0, TOP_HEIGHT),
	BackgroundColor3 = Color3.fromRGB(255, 255, 255),
	BorderSizePixel = 0,
	Active = true,
	ZIndex = 3,
}, window)
local topbarGradient = applyVerticalFade(topbar)

local topWire = make("ImageLabel", {
	Name = "BarbedWire",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Image = WIRE_IMAGE,
	ImageTransparency = WIRE_TRANSPARENCY,
	ScaleType = Enum.ScaleType.Stretch,
	Visible = true,
	ZIndex = 4,
}, topbar)

local menu = make("Frame", {
	Name = "Menu",
	Position = UDim2.fromOffset(6, 0),
	Size = UDim2.new(1, -12, 1, 0),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 5,
}, topbar)

local menuDecal = make("ImageLabel", {
	Name = "MenuDecal",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.fromOffset(TOP_HEIGHT, TOP_HEIGHT),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Image = THEME.assets.menuDecal,
	ScaleType = Enum.ScaleType.Fit,
	ZIndex = 7,
}, menu)

local function menuButton(parent, name, x, width, text)
	return make("TextButton", {
		Name = name,
		Position = UDim2.fromOffset(x, 0),
		Size = UDim2.fromOffset(width, TOP_HEIGHT),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = text,
		Font = Enum.Font.Ubuntu,
		TextSize = 10,
		TextColor3 = C.text,
		AutoButtonColor = true,
		ZIndex = 7,
	}, parent)
end

local mainButton = menuButton(menu, "Main", 26, 37, "main")
local visualsButton = menuButton(menu, "Visuals", 65, 52, "visuals")

local miscButton
if HAS_MISC_ACCESS then
    miscButton = menuButton(menu, "Misc", 119, 40, "misc")
end

local selectionOverlay = make("Frame", {
	Name = "SelectionOverlay",
	BackgroundColor3 = C.select,
	BackgroundTransparency = 0.55,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 8,
}, menu)
local selectionStroke = make("UIStroke", {
	Color = C.select,
	Thickness = 1,
	Transparency = 0,
	ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, selectionOverlay)

local selActive = false
local selMoved = false
local selStartX, selStartY = 0, 0
local DRAG_THRESHOLD = 6

local function menuContains(x, y)
	local abs = menu.AbsolutePosition
	local sz = menu.AbsoluteSize
	return x >= abs.X and x <= abs.X + sz.X and y >= abs.Y and y <= abs.Y + sz.Y
end

local function toMenuLocal(x, y)
	local abs = menu.AbsolutePosition
	return x - abs.X, y - abs.Y
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1
		and input.UserInputType ~= Enum.UserInputType.Touch then return end
	if not window.Visible then return end
	if not menuContains(input.Position.X, input.Position.Y) then return end
	selActive = true
	selMoved = false
	selStartX, selStartY = toMenuLocal(input.Position.X, input.Position.Y)
	selectionOverlay.Position = UDim2.fromOffset(selStartX, selStartY)
	selectionOverlay.Size = UDim2.fromOffset(1, 1)
	selectionOverlay.Visible = false
end)

UserInputService.InputChanged:Connect(function(input)
	if not selActive then return end
	if input.UserInputType ~= Enum.UserInputType.MouseMovement
		and input.UserInputType ~= Enum.UserInputType.Touch then return end
	local cx, cy = toMenuLocal(input.Position.X, input.Position.Y)
	local dx = cx - selStartX
	local dy = cy - selStartY
	if not selMoved and (dx * dx + dy * dy) >= DRAG_THRESHOLD * DRAG_THRESHOLD then
		selMoved = true
		selectionOverlay.Visible = true
	end
	if selMoved then
		local x1 = math.min(selStartX, cx)
		local y1 = math.min(selStartY, cy)
		local x2 = math.max(selStartX, cx)
		local y2 = math.max(selStartY, cy)
		selectionOverlay.Position = UDim2.fromOffset(x1, y1)
		selectionOverlay.Size = UDim2.fromOffset(math.max(1, x2 - x1), math.max(1, y2 - y1))
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType ~= Enum.UserInputType.MouseButton1
		and input.UserInputType ~= Enum.UserInputType.Touch then return end
	if selActive then
		selActive = false
		selectionOverlay.Visible = false
	end
end)

local function wasDrag()
	return selMoved
end

local content = make("Frame", {
	Name = "Content",
	Position = UDim2.fromOffset(0, TOP_HEIGHT),
	Size = UDim2.new(1, 0, 1, -TOP_HEIGHT),
	BackgroundColor3 = C.window,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ClipsDescendants = true,
}, window)

local leftHalf = make("Frame", {
	Name = "LeftHalf",
	Position = UDim2.fromOffset(6, 6),
	Size = UDim2.new(0.5, -9, 1, -12),
	BackgroundColor3 = C.editor,
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	ZIndex = 2,
}, content)
squareCorners(leftHalf)
outline(leftHalf)

local rightHalf = make("Frame", {
	Name = "RightHalf",
	Position = UDim2.new(0.5, 3, 0, 6),
	Size = UDim2.new(0.5, -9, 1, -12),
	BackgroundColor3 = C.editor,
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	ZIndex = 2,
}, content)
squareCorners(rightHalf)
outline(rightHalf)

local function makeRowToggle(parent, text, order, callback, default_state)
	local row = make("TextButton", {
		Size = UDim2.new(1, 0, 0, 26),
		BackgroundColor3 = C.tab,
		BackgroundTransparency = 0.5,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = order,
		ZIndex = 12,
	}, parent)
	squareCorners(row)
	outline(row)
	
	local dot = make("Frame", {
		Position = UDim2.fromOffset(8, 9),
		Size = UDim2.fromOffset(8, 8),
		BackgroundColor3 = C.muted,
		BorderSizePixel = 0,
		ZIndex = 13,
	}, row)
	squareCorners(dot)
	
	local label = make("TextLabel", {
		Position = UDim2.fromOffset(22, 0),
		Size = UDim2.new(1, -22, 1, 0),
		BackgroundTransparency = 1,
		Text = text,
		Font = Enum.Font.Ubuntu,
		TextSize = 11,
		TextColor3 = C.muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 13,
	}, row)
	
	local state = { value = default_state or false, row = row }
	
	local function update_visual()
		dot.BackgroundColor3 = state.value and C.accent or C.muted
		label.TextColor3 = state.value and C.accent or C.muted
		TweenService:Create(row, TweenInfo.new(0.1), { BackgroundTransparency = state.value and 0.2 or 0.5 }):Play()
		local s = row:FindFirstChildOfClass("UIStroke")
		if s then 
			s.Color = state.value and C.accent or C.outline
			s.Transparency = state.value and 0 or 0.4 
		end
	end
	
	function state:set(val, skip_callback)
		self.value = val
		update_visual()
		if not skip_callback and callback then
			callback(val)
		end
	end
	
	row.MouseEnter:Connect(function()
		TweenService:Create(row, TweenInfo.new(0.1), { BackgroundTransparency = 0.3 }):Play()
	end)
	row.MouseLeave:Connect(function()
		if not state.value then
			TweenService:Create(row, TweenInfo.new(0.1), { BackgroundTransparency = 0.5 }):Play()
		end
	end)
	
	row.Activated:Connect(function()
		state:set(not state.value)
	end)
	
	update_visual()
	
	return state
end

local visualsView = make("Frame", {
	Name = "VisualsView",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = C.window,
	BackgroundTransparency = 0.1,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Visible = false,
	ZIndex = 10,
}, content)
squareCorners(visualsView)

local visualsTitle = make("TextLabel", {
	Name = "VisualsTitle",
	Position = UDim2.fromOffset(12, 8),
	Size = UDim2.new(1, -24, 0, 20),
	BackgroundTransparency = 1,
	Text = "ESP SETTINGS",
	Font = Enum.Font.Ubuntu,
	TextSize = 14,
	TextColor3 = C.accent,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 11,
}, visualsView)

local visualsDivider = make("Frame", {
	Position = UDim2.fromOffset(12, 30),
	Size = UDim2.new(1, -24, 0, 1),
	BackgroundColor3 = C.outline,
	BackgroundTransparency = 0.6,
	BorderSizePixel = 0,
	ZIndex = 11,
}, visualsView)

local espScroll = make("ScrollingFrame", {
	Name = "EspScroll",
	Position = UDim2.fromOffset(12, 36),
	Size = UDim2.new(1, -24, 1, -42),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = C.scrollThumb,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ZIndex = 11,
}, visualsView)

local espLayout = make("UIListLayout", {
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 4),
}, espScroll)

local here_settings = {
    use_highlights = true,
    use_billboards = true,
    team_esp = true,
    enemy_esp = true,
    player_esp = false,
}

local GOLD_COLOR = Color3.fromRGB(255, 215, 0)
local HttpService = game:GetService("HttpService")
local MOK_PRESENCE_FILE = "mok_presence.json"
local mokUsers = {} -- [userId] = { ts = number, antiKick = boolean }

local function isMokUser(plr)
    local uid = plr and plr.UserId
    local info = uid and mokUsers[uid]
    if not info then return nil end
    if (os.time() - (info.ts or 0)) > 20 then
        mokUsers[uid] = nil
        return nil
    end
    return info
end

local function writeMokPresence()
    if type(isfile) ~= "function" or type(readfile) ~= "function" or type(writefile) ~= "function" then
        return
    end
    local data = {}
    local okExists, exists = pcall(isfile, MOK_PRESENCE_FILE)
    if okExists and exists then
        local okRead, raw = pcall(readfile, MOK_PRESENCE_FILE)
        if okRead and type(raw) == "string" and raw ~= "" then
            local okDec, parsed = pcall(HttpService.JSONDecode, HttpService, raw)
            if okDec and type(parsed) == "table" then
                data = parsed
            end
        end
    end
    local now = os.time()
    for k, v in pairs(data) do
        if type(v) ~= "table" or (now - (tonumber(v.ts) or 0)) > 20 then
            data[k] = nil
        end
    end
    if player then
        data[tostring(player.UserId)] = {
            ts = now,
            antiKick = _G.loop == true,
        }
    end
    for k, v in pairs(data) do
        local uid = tonumber(k)
        if uid and type(v) == "table" then
            mokUsers[uid] = { ts = tonumber(v.ts) or now, antiKick = v.antiKick == true }
        end
    end
    local okEnc, encoded = pcall(HttpService.JSONEncode, HttpService, data)
    if okEnc and type(encoded) == "string" then
        pcall(writefile, MOK_PRESENCE_FILE, encoded)
    end
end

do
    local mokAlive = true
    local mokThread = task.spawn(function()
        while mokAlive do
            writeMokPresence()
            task.wait(4)
        end
    end)

    gui.Destroying:Connect(function()
        mokAlive = false
        if mokThread then pcall(task.cancel, mokThread) end
        table.clear(mokUsers)
    end)
end

local function team_check(team)
    local LocalPlayer = Players.LocalPlayer
    return (here_settings.team_esp and team == LocalPlayer.Team) or (here_settings.enemy_esp and team ~= LocalPlayer.Team)
end

-- ===== Carl Team ESP (Highlight outline + Tools / Name / [Distance] [HP/MaxHP] Billboard + Mok Gold/AntiKick) =====
local refreshEspAll
do
    local espRoot = nil
    local entries = {} -- [Player] = { hl, bb, tagLbl, toolsLbl, nameLbl, statLbl, char, toolsStr, nextToolScanAt, conns }
    local espConns = {}
    local renderConn = nil
    local MAX_HIGHLIGHTS = 28

    local TEAM_COLORS = {
        Guards    = Color3.fromRGB(70, 160, 255),
        Inmates   = Color3.fromRGB(255, 145, 45),
        Criminals = Color3.fromRGB(235, 65, 65),
    }

    local function getEspColor(plr)
        if isMokUser(plr) then
            return GOLD_COLOR
        end
        local t = plr and plr.Team
        local tName = t and t.Name or ""
        if TEAM_COLORS[tName] then
            return TEAM_COLORS[tName]
        end
        if plr and plr.TeamColor then
            local c = plr.TeamColor.Color
            return Color3.new(
                math.clamp(c.R * 1.15 + 0.08, 0, 1),
                math.clamp(c.G * 1.15 + 0.08, 0, 1),
                math.clamp(c.B * 1.15 + 0.08, 0, 1)
            )
        end
        return Color3.fromRGB(240, 230, 140)
    end

    local function getToolsSummary(plr)
        local seen = {}
        local list = {}
        local ch = plr.Character
        if ch then
            for _, inst in ipairs(ch:GetChildren()) do
                if inst:IsA("Tool") and not seen[inst.Name] then
                    seen[inst.Name] = true
                    table.insert(list, inst.Name)
                end
            end
        end
        local bp = plr:FindFirstChildOfClass("Backpack")
        if bp then
            for _, inst in ipairs(bp:GetChildren()) do
                if inst:IsA("Tool") and not seen[inst.Name] then
                    seen[inst.Name] = true
                    table.insert(list, inst.Name)
                end
            end
        end
        table.sort(list, function(a, b) return string.lower(a) < string.lower(b) end)
        return table.concat(list, "+")
    end

    local function getOrCreateRoot()
        if espRoot and espRoot.Parent then return espRoot end
        local parentGui = (gethui and gethui()) or nil
        if not parentGui then
            pcall(function() parentGui = game:GetService("CoreGui") end)
        end
        if not parentGui then
            local lp = Players.LocalPlayer
            parentGui = lp and lp:FindFirstChildOfClass("PlayerGui")
        end
        if not parentGui then return nil end
        local oldRoot = parentGui:FindFirstChild("leanwar container esp")
        if oldRoot then oldRoot:Destroy() end
        espRoot = Instance.new("Folder")
        espRoot.Name = "leanwar container esp"
        espRoot.Parent = parentGui
        return espRoot
    end

    local function destroyEntry(plr)
        local e = entries[plr]
        if not e then return end
        entries[plr] = nil
        for _, c in ipairs(e.conns) do
            pcall(function() c:Disconnect() end)
        end
        if e.hl then pcall(function() e.hl:Destroy() end) end
        if e.bb then pcall(function() e.bb:Destroy() end) end
    end

    local function ensureEntry(plr)
        if not here_settings.player_esp or not plr or plr == Players.LocalPlayer then return nil end
        local root = getOrCreateRoot()
        if not root then return nil end
        local e = entries[plr]
        if e and e.bb and e.bb.Parent then return e end
        destroyEntry(plr)

        local hl = Instance.new("Highlight")
        hl.Name = "ESPHighlight_" .. tostring(plr.UserId)
        hl.FillTransparency = 1
        hl.OutlineTransparency = 0
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Enabled = false
        hl.Parent = root

        local bb = Instance.new("BillboardGui")
        bb.Name = "ESPBillboard_" .. tostring(plr.UserId)
        bb.AlwaysOnTop = true
        bb.ResetOnSpawn = false
        bb.MaxDistance = math.huge
        bb.Size = UDim2.fromOffset(240, 56)
        bb.StudsOffset = Vector3.new(0, 2.75, 0)
        bb.Enabled = false
        bb.Parent = root

        local stack = Instance.new("Frame")
        stack.Size = UDim2.new(1, 0, 1, 0)
        stack.BackgroundTransparency = 1
        stack.Parent = bb

        local layout = Instance.new("UIListLayout")
        layout.SortOrder = Enum.SortOrder.LayoutOrder
        layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
        layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
        layout.Padding = UDim.new(0, 0)
        layout.Parent = stack

        local function makeRow(order, textSize)
            local lbl = Instance.new("TextLabel")
            lbl.Size = UDim2.new(1, 0, 0, 13)
            lbl.BackgroundTransparency = 1
            lbl.Font = Enum.Font.Code
            lbl.TextSize = textSize
            lbl.TextStrokeColor3 = Color3.new(0, 0, 0)
            lbl.TextStrokeTransparency = 0
            lbl.TextXAlignment = Enum.TextXAlignment.Center
            lbl.TextTruncate = Enum.TextTruncate.AtEnd
            lbl.Text = ""
            lbl.LayoutOrder = order
            lbl.Parent = stack
            return lbl
        end

        e = {
            hl = hl,
            bb = bb,
            tagLbl = makeRow(0, 11),
            toolsLbl = makeRow(1, 11),
            nameLbl = makeRow(2, 12),
            statLbl = makeRow(3, 12),
            toolsStr = "",
            nextToolScanAt = 0,
            conns = {},
        }
        e.nameLbl.Text = plr.Name
        local function markToolsDirty()
            e.nextToolScanAt = 0
        end
        table.insert(e.conns, plr.ChildAdded:Connect(function(ch)
            if ch:IsA("Backpack") then
                markToolsDirty()
                table.insert(e.conns, ch.ChildAdded:Connect(markToolsDirty))
                table.insert(e.conns, ch.ChildRemoved:Connect(markToolsDirty))
            end
        end))
        local bp = plr:FindFirstChildOfClass("Backpack")
        if bp then
            table.insert(e.conns, bp.ChildAdded:Connect(markToolsDirty))
            table.insert(e.conns, bp.ChildRemoved:Connect(markToolsDirty))
        end
        table.insert(e.conns, plr.CharacterAdded:Connect(function(ch)
            e.char = ch
            markToolsDirty()
            table.insert(e.conns, ch.ChildAdded:Connect(function(inst)
                if inst:IsA("Tool") then markToolsDirty() end
            end))
            table.insert(e.conns, ch.ChildRemoved:Connect(function(inst)
                if inst:IsA("Tool") then markToolsDirty() end
            end))
        end))
        if plr.Character then
            e.char = plr.Character
            table.insert(e.conns, plr.Character.ChildAdded:Connect(function(inst)
                if inst:IsA("Tool") then markToolsDirty() end
            end))
            table.insert(e.conns, plr.Character.ChildRemoved:Connect(function(inst)
                if inst:IsA("Tool") then markToolsDirty() end
            end))
        end

        entries[plr] = e
        return e
    end

    local function stopEsp()
        if renderConn then
            pcall(function() renderConn:Disconnect() end)
            renderConn = nil
        end
        for _, c in ipairs(espConns) do
            pcall(function() c:Disconnect() end)
        end
        table.clear(espConns)
        for plr in pairs(entries) do
            destroyEntry(plr)
        end
        if espRoot then
            pcall(function() espRoot:Destroy() end)
            espRoot = nil
        end
    end

    local function startEsp()
        if renderConn then return end
        getOrCreateRoot()

        for _, plr in ipairs(Players:GetPlayers()) do
            ensureEntry(plr)
        end
        table.insert(espConns, Players.PlayerAdded:Connect(function(plr)
            ensureEntry(plr)
        end))
        table.insert(espConns, Players.PlayerRemoving:Connect(function(plr)
            destroyEntry(plr)
        end))

        local highlightSortBuf = {}
        renderConn = RunService.RenderStepped:Connect(function()
            if not here_settings.player_esp then
                stopEsp()
                return
            end
            local now = os.clock()
            local cam = workspace.CurrentCamera
            local lp = Players.LocalPlayer
            local lpChar = lp and lp.Character
            local lpRoot = lpChar and lpChar:FindFirstChild("HumanoidRootPart")
            local originPos = (lpRoot and lpRoot:IsA("BasePart") and lpRoot.Position)
                or (cam and cam.CFrame.Position)
                or Vector3.zero

            table.clear(highlightSortBuf)
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr ~= lp then
                    local e = ensureEntry(plr)
                    local ch = plr.Character
                    local hum = ch and ch:FindFirstChildOfClass("Humanoid")
                    local head = ch and ch:FindFirstChild("Head")
                    local rootPart = (ch and ch:FindFirstChild("HumanoidRootPart")) or head
                    local showTeam = team_check(plr.Team)
                    if e and showTeam and ch and hum and hum.Health > 0 and rootPart and rootPart:IsA("BasePart") then
                        local mokInfo = isMokUser(plr)
                        local col = getEspColor(plr)
                        local dist = math.floor((rootPart.Position - originPos).Magnitude + 0.5)
                        if now >= e.nextToolScanAt then
                            e.nextToolScanAt = now + 0.35
                            e.toolsStr = getToolsSummary(plr)
                        end
                        if mokInfo then
                            e.tagLbl.Text = mokInfo.antiKick and "[MOK | ANTIKICK ON]" or "[MOK USER]"
                            e.tagLbl.TextColor3 = GOLD_COLOR
                            e.tagLbl.Visible = true
                            e.hl.FillColor = GOLD_COLOR
                            e.hl.FillTransparency = 0.8
                        else
                            e.tagLbl.Text = ""
                            e.tagLbl.Visible = false
                            e.hl.FillTransparency = 1
                        end
                        e.toolsLbl.Text = e.toolsStr
                        e.toolsLbl.Visible = e.toolsStr ~= ""
                        e.toolsLbl.TextColor3 = col
                        e.nameLbl.Text = plr.Name
                        e.nameLbl.TextColor3 = col
                        e.statLbl.Text = string.format("[%dm] [%d/%d]",
                            dist,
                            math.max(0, math.floor(hum.Health + 0.5)),
                            math.max(1, math.floor(hum.MaxHealth + 0.5))
                        )
                        e.statLbl.TextColor3 = col

                        e.bb.Adornee = head or rootPart
                        e.bb.Enabled = here_settings.use_billboards
                        e.hl.Adornee = ch
                        e.hl.OutlineColor = col
                        if here_settings.use_highlights then
                            table.insert(highlightSortBuf, { entry = e, dist = dist })
                        else
                            e.hl.Enabled = false
                        end
                    elseif e then
                        e.bb.Enabled = false
                        e.hl.Enabled = false
                    end
                end
            end

            table.sort(highlightSortBuf, function(a, b) return a.dist < b.dist end)
            for idx, item in ipairs(highlightSortBuf) do
                item.entry.hl.Enabled = idx <= MAX_HIGHLIGHTS
            end
        end)
    end

    refreshEspAll = function()
        if here_settings.player_esp then
            startEsp()
        else
            stopEsp()
        end
    end

    gui.Destroying:Connect(stopEsp)
end

local playerEspToggle = makeRowToggle(espScroll, "player esp", 1, function(val)
    here_settings.player_esp = val
    refreshEspAll()
end, here_settings.player_esp)

local infoToggle = makeRowToggle(espScroll, "show info", 2, function(val)
    here_settings.use_billboards = val
end, here_settings.use_billboards)

local highlightToggle = makeRowToggle(espScroll, "highlight", 3, function(val)
    here_settings.use_highlights = val
end, here_settings.use_highlights)

local teamToggle = makeRowToggle(espScroll, "team esp", 4, function(val)
    here_settings.team_esp = val
end, here_settings.team_esp)

local enemyToggle = makeRowToggle(espScroll, "enemy esp", 5, function(val)
    here_settings.enemy_esp = val
end, here_settings.enemy_esp)

local miscView
if HAS_MISC_ACCESS then
    miscView = make("Frame", {
        Name = "MiscView",
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = C.window,
        BackgroundTransparency = 0.1,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Visible = false,
        ZIndex = 10,
    }, content)
    squareCorners(miscView)

    local miscTitle = make("TextLabel", {
        Name = "MiscTitle",
        Position = UDim2.fromOffset(12, 8),
        Size = UDim2.new(1, -24, 0, 20),
        BackgroundTransparency = 1,
        Text = "MISC SETTINGS",
        Font = Enum.Font.Ubuntu,
        TextSize = 14,
        TextColor3 = C.accent,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 11,
    }, miscView)

    local miscDivider = make("Frame", {
        Position = UDim2.fromOffset(12, 30),
        Size = UDim2.new(1, -24, 0, 1),
        BackgroundColor3 = C.outline,
        BackgroundTransparency = 0.6,
        BorderSizePixel = 0,
        ZIndex = 11,
    }, miscView)

    local miscScroll = make("ScrollingFrame", {
        Name = "MiscScroll",
        Position = UDim2.fromOffset(12, 36),
        Size = UDim2.new(1, -24, 1, -42),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = C.scrollThumb,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ZIndex = 11,
    }, miscView)

    local miscLayout = make("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 4),
    }, miscScroll)

    local bypassToggle = makeRowToggle(miscScroll, "Anti Kick", 1, function(val)
        _G.loop = val
        writeMokPresence()
        
        if val then
            task.spawn(function()
                while _G.loop do
                    setsimulationradius(0)
                    task.wait()
                end
            end)
        end
    end, false)

    local bypassWarning = make("TextLabel", {
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundTransparency = 1,
        Text = "Disabled on default - make sure to disable this once you want to kick other people again, else it won't work.",
        Font = Enum.Font.Ubuntu,
        TextSize = 10,
        TextColor3 = C.muted,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        LayoutOrder = 2,
        ZIndex = 12,
    }, miscScroll)

    local AUTOREJOIN_FILE = "mok_autorejoin.txt"
    local function loadAutoRejoinState()
        if type(isfile) == "function" and type(readfile) == "function" then
            local ok, exists = pcall(isfile, AUTOREJOIN_FILE)
            if ok and exists then
                local okRead, content = pcall(readfile, AUTOREJOIN_FILE)
                if okRead and type(content) == "string" then
                    return content:match("^%s*(.-)%s*$") == "1"
                end
            end
        end
        return false
    end

    local function saveAutoRejoinState(enabled)
        if type(writefile) == "function" then
            pcall(writefile, AUTOREJOIN_FILE, enabled and "1" or "0")
        end
    end

    local autoRejoinEnabled = loadAutoRejoinState()
    local TeleportService = game:GetService("TeleportService")
    local GuiService = game:GetService("GuiService")
    local CoreGui = game:GetService("CoreGui")

    local arSavedPlaceId = game.PlaceId
    local arSavedJobId = game.JobId
    local arTriggered = false
    local arAttempts = 0
    local arInitFailedCount = 0
    local arThread = nil
    local arPollThread = nil
    local arPromptThread = nil
    local arConns = {}

    local function arClearConns()
        for _, c in ipairs(arConns) do pcall(function() c:Disconnect() end) end
        table.clear(arConns)
    end

    local function arCaptureServerIds()
        local pid = game.PlaceId
        if pid and pid ~= 0 then arSavedPlaceId = pid end
        local jid = game.JobId
        if type(jid) == "string" and jid ~= "" then arSavedJobId = jid end
    end

    local function arIsNormalLeaveMsg(msg)
        if type(msg) ~= "string" then return false end
        local l = string.lower(msg)
        return l:find("disconnectclientinitiated", 1, true) ~= nil
            or l:find("clientinitiated", 1, true) ~= nil
    end

    local function arTriggerRejoin()
        if not autoRejoinEnabled or arTriggered then return end
        arCaptureServerIds()
        arTriggered = true
        arAttempts = 0
        arInitFailedCount = 0
        if arThread then pcall(task.cancel, arThread); arThread = nil end
        arThread = task.spawn(function()
            while autoRejoinEnabled and arTriggered do
                arAttempts += 1
                local lp = Players.LocalPlayer
                local ok = false
                if lp and arSavedPlaceId and arSavedPlaceId ~= 0 then
                    if type(arSavedJobId) == "string" and arSavedJobId ~= "" and arAttempts <= 2 and arInitFailedCount < 2 then
                        ok = pcall(TeleportService.TeleportToPlaceInstance, TeleportService, arSavedPlaceId, arSavedJobId, lp)
                    else
                        ok = pcall(TeleportService.Teleport, TeleportService, arSavedPlaceId, lp)
                    end
                end
                task.wait(2.5)
            end
        end)
    end

    local function arInspectErrorState()
        if not autoRejoinEnabled or arTriggered then return end
        local okMsg, msg = pcall(function() return GuiService:GetErrorMessage() end)
        if okMsg and type(msg) == "string" and msg ~= "" then
            if arIsNormalLeaveMsg(msg) then return end
            arTriggerRejoin()
            return
        end
        local okCode, code = pcall(function() return GuiService:GetErrorCode() end)
        if okCode and code and code ~= Enum.ConnectionError.OK then
            local codeStr = tostring(code)
            if string.lower(codeStr):find("disconnectlua", 1, true) then return end
            arTriggerRejoin()
            return
        end
        local okPrompt, hasPrompt = pcall(function()
            local rpg = CoreGui:FindFirstChild("RobloxPromptGui")
            local overlay = rpg and rpg:FindFirstChild("promptOverlay")
            local ep = overlay and overlay:FindFirstChild("ErrorPrompt")
            return ep ~= nil and (not ep:IsA("GuiObject") or ep.Visible)
        end)
        if okPrompt and hasPrompt then
            arTriggerRejoin()
        end
    end

    local function stopAutoRejoin()
        arTriggered = false
        arAttempts = 0
        arInitFailedCount = 0
        if arThread then pcall(task.cancel, arThread); arThread = nil end
        if arPollThread then pcall(task.cancel, arPollThread); arPollThread = nil end
        if arPromptThread then pcall(task.cancel, arPromptThread); arPromptThread = nil end
        arClearConns()
    end

    local function startAutoRejoin()
        stopAutoRejoin()
        if not autoRejoinEnabled then return end
        arCaptureServerIds()
        table.insert(arConns, GuiService.ErrorMessageChanged:Connect(function()
            local okMsg, msg = pcall(function() return GuiService:GetErrorMessage() end)
            if okMsg and type(msg) == "string" and msg ~= "" and not arIsNormalLeaveMsg(msg) then
                arTriggerRejoin()
            end
        end))
        table.insert(arConns, TeleportService.TeleportInitFailed:Connect(function()
            if autoRejoinEnabled then
                arInitFailedCount += 1
            end
        end))
        arPromptThread = task.spawn(function()
            local okOv, overlay = pcall(function()
                local rpg = CoreGui:WaitForChild("RobloxPromptGui", 10)
                return rpg and rpg:WaitForChild("promptOverlay", 10)
            end)
            if okOv and overlay and autoRejoinEnabled then
                table.insert(arConns, overlay.ChildAdded:Connect(function(child)
                    if child and child.Name == "ErrorPrompt" then
                        arTriggerRejoin()
                    end
                end))
                arInspectErrorState()
            end
        end)
        arPollThread = task.spawn(function()
            while autoRejoinEnabled do
                if not arTriggered then
                    arCaptureServerIds()
                end
                arInspectErrorState()
                task.wait(0.4)
            end
        end)
    end

    local autoRejoinToggle = makeRowToggle(miscScroll, "Auto Rejoin", 3, function(val)
        autoRejoinEnabled = val
        saveAutoRejoinState(val)
        if val then
            startAutoRejoin()
        else
            stopAutoRejoin()
        end
    end, autoRejoinEnabled)

    if autoRejoinEnabled then
        startAutoRejoin()
    end

    gui.Destroying:Connect(stopAutoRejoin)
end

local plView = make("Frame", {
	Name = "PLView",
	Position = UDim2.fromOffset(0, 0),
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = C.window,
	BackgroundTransparency = 0.1,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Visible = false,
	ZIndex = 10,
}, content)
squareCorners(plView)

local plTitle = make("TextLabel", {
	Name = "PLTitle",
	Position = UDim2.fromOffset(12, 8),
	Size = UDim2.new(1, -24, 0, 20),
	BackgroundTransparency = 1,
	Text = "PRISON LIFE",
	Font = Enum.Font.Ubuntu,
	TextSize = 14,
	TextColor3 = C.accent,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 11,
}, plView)

local plDivider = make("Frame", {
	Position = UDim2.fromOffset(12, 30),
	Size = UDim2.new(1, -24, 0, 1),
	BackgroundColor3 = C.outline,
	BackgroundTransparency = 0.6,
	BorderSizePixel = 0,
	ZIndex = 11,
}, plView)

local targetInputContainer = make("Frame", {
	Position = UDim2.fromOffset(12, 36),
	Size = UDim2.new(1, -24, 0, 28),
	BackgroundColor3 = C.tab,
	BackgroundTransparency = 0.4,
	BorderSizePixel = 0,
	ZIndex = 11,
}, plView)
squareCorners(targetInputContainer)
outline(targetInputContainer)

local targetInput = make("TextBox", {
	Position = UDim2.fromOffset(6, 0),
	Size = UDim2.new(1, -12, 1, 0),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	Text = "",
	PlaceholderText = "target player name (3+ chars to autofill)...",
	PlaceholderColor3 = C.muted,
	Font = Enum.Font.Ubuntu,
	TextSize = 11,
	TextColor3 = C.text,
	TextXAlignment = Enum.TextXAlignment.Left,
	ZIndex = 12,
}, targetInputContainer)

local autofillDropdown = make("Frame", {
	Position = UDim2.fromOffset(12, 66),
	Size = UDim2.new(1, -24, 0, 0),
	BackgroundColor3 = C.editor,
	BackgroundTransparency = 0.1,
	BorderSizePixel = 0,
	Visible = false,
	ZIndex = 30,
}, plView)
squareCorners(autofillDropdown)
outline(autofillDropdown)

local autofillLayout = make("UIListLayout", {
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 2),
}, autofillDropdown)

local autofillPadding = make("UIPadding", {
	PaddingTop = UDim.new(0, 4),
	PaddingBottom = UDim.new(0, 4),
	PaddingLeft = UDim.new(0, 4),
	PaddingRight = UDim.new(0, 4),
}, autofillDropdown)

local function hideAutofill()
	autofillDropdown.Visible = false
	for _, child in ipairs(autofillDropdown:GetChildren()) do
		if child:IsA("TextButton") then child:Destroy() end
	end
end

local function showAutofill(query)
	hideAutofill()
	if #query < 3 then return end
	local matches = {}
	local lowerQuery = query:lower()
	for _, p in ipairs(Players:GetPlayers()) do
		if p == player then continue end
		if p.Name:lower():sub(1, #lowerQuery) == lowerQuery or p.DisplayName:lower():sub(1, #lowerQuery) == lowerQuery then
			table.insert(matches, p)
		end
	end
	if #matches == 0 then return end
	local height = math.min(#matches, 5) * 22 + 8
	autofillDropdown.Size = UDim2.new(1, -24, 0, height)
	autofillDropdown.Visible = true
	for i, p in ipairs(matches) do
		if i > 5 then break end
		local item = make("TextButton", {
			Size = UDim2.new(1, 0, 0, 20),
			BackgroundColor3 = C.tab,
			BackgroundTransparency = 0.6,
			BorderSizePixel = 0,
			Text = p.DisplayName .. " (@" .. p.Name .. ")",
			Font = Enum.Font.Ubuntu,
			TextSize = 10,
			TextColor3 = C.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			AutoButtonColor = false,
			LayoutOrder = i,
			ZIndex = 31,
		}, autofillDropdown)
		squareCorners(item)
		make("UIPadding", { PaddingLeft = UDim.new(0, 6) }, item)
		
		item.MouseEnter:Connect(function()
			TweenService:Create(item, TweenInfo.new(0.1), { BackgroundTransparency = 0.3 }):Play()
		end)
		item.MouseLeave:Connect(function()
			TweenService:Create(item, TweenInfo.new(0.1), { BackgroundTransparency = 0.6 }):Play()
		end)
		item.Activated:Connect(function()
			targetInput.Text = p.Name
			hideAutofill()
		end)
	end
end

targetInput:GetPropertyChangedSignal("Text"):Connect(function()
	if targetInput.Text == "" then
		hideAutofill()
		return
	end
	showAutofill(targetInput.Text)
end)

local plScroll = make("ScrollingFrame", {
	Name = "PLScroll",
	Position = UDim2.fromOffset(12, 70),
	Size = UDim2.new(1, -24, 1, -76),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 3,
	ScrollBarImageColor3 = C.scrollThumb,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ZIndex = 11,
}, plView)

local plLayout = make("UIListLayout", {
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 4),
}, plScroll)

local hrps = {}
local function get_hrps()
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Character then
            local hrp = p.Character:FindFirstChild("HumanoidRootPart")
            if hrp then hrps[p] = hrp end
        end
        p.CharacterAdded:Connect(function(char)
            local hrp = char:WaitForChild("HumanoidRootPart", 10)
            if hrp then hrps[p] = hrp end
        end)
        p.CharacterRemoving:Connect(function()
            hrps[p] = nil
        end)
    end
end
task.spawn(get_hrps)

local LocalChar = player.Character
local LocalHumanoid = LocalChar and LocalChar:FindFirstChildOfClass("Humanoid")
player.CharacterAdded:Connect(function(char)
    LocalChar = char
    LocalHumanoid = char:WaitForChild("Humanoid", 30)
end)
player.CharacterRemoving:Connect(function()
    LocalChar = nil
    LocalHumanoid = nil
end)

local prison_life_teams = {
    Guards = Teams:FindFirstChild("Guards"),
    Inmates = Teams:FindFirstChild("Inmates"),
    Criminals = Teams:FindFirstChild("Criminals"),
    Neutral = Teams:FindFirstChild("Neutral")
}

local BLACKLIST = {
	[11473894241] = true,
	[12070703723] = true,
}

local function is_blacklisted(plr)
	if not plr then return false end
	return BLACKLIST[plr.UserId] == true
end

local kick_attach_relatively
local kick_perform
local kick_start
local kick_stop
local kick_get_target

do
	local kickRunning = false
	local kickTargetPlayer = nil
	local kickTargetName = nil
	local kickToken = 0
	local kickThread = nil
	local kickAttemptThread = nil
	local kickPerformThread = nil
	local kickConns = {}
	local kickPerformConns = {}
	local kickSelfSitAllowed = false
	local kickGraceUntil = 0
	local kickLastTriggerAt = 0
	local kickOnStop = nil

	local function kick_clearConns()
		for _, c in ipairs(kickConns) do pcall(function() c:Disconnect() end) end
		table.clear(kickConns)
	end

	local function kick_clearPerformConns()
		for _, c in ipairs(kickPerformConns) do pcall(function() c:Disconnect() end) end
		table.clear(kickPerformConns)
	end

	local function kick_unsit(humanoid, useRemote)
		if not humanoid or not humanoid.Parent then return end
		pcall(function()
			local seatPart = humanoid.SeatPart
			if useRemote and replicatesignal and seatPart then
				local okSig, sig = pcall(function() return seatPart.RemoteDestroySeatWeld end)
				if okSig and sig then pcall(replicatesignal, sig) end
			end
			if useRemote and replicatesignal then
				local chair = workspace:FindFirstChild("woodchair")
				local woodSeat = chair and chair:FindFirstChild("Seat")
				if woodSeat and (seatPart == woodSeat or woodSeat.Occupant == humanoid) then
					local okWS, wSig = pcall(function() return woodSeat.RemoteDestroySeatWeld end)
					if okWS and wSig then pcall(replicatesignal, wSig) end
				end
			end
			local wasSeated = (seatPart ~= nil or humanoid.Sit)
			if humanoid.PlatformStand then
				humanoid.PlatformStand = false
			end
			humanoid.Sit = false
			if wasSeated then
				humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
				humanoid.Jump = true
				task.defer(function()
					if humanoid and humanoid.Parent and not humanoid.SeatPart then
						pcall(function() humanoid.Jump = false end)
					end
				end)
			else
				humanoid.Jump = false
			end
		end)
	end

	local function kick_stop_session()
		local was = kickRunning
		local recentTrigger = (os.clock() - kickLastTriggerAt) < 1.5
		local stopCb = kickOnStop
		kickRunning = false
		kickSelfSitAllowed = false
		kickGraceUntil = 0
		kickTargetPlayer = nil
		kickTargetName = nil
		kickOnStop = nil
		kickToken += 1
		if kickPerformThread then pcall(task.cancel, kickPerformThread); kickPerformThread = nil end
		if kickAttemptThread then pcall(task.cancel, kickAttemptThread); kickAttemptThread = nil end
		if kickThread then pcall(task.cancel, kickThread); kickThread = nil end
		kick_clearPerformConns()
		kick_clearConns()
		if was then
			if type(setsimulationradius) == "function" then
				pcall(setsimulationradius, 1000)
			elseif type(sethiddenproperty) == "function" then
				pcall(sethiddenproperty, player, "SimulationRadius", 1000)
				pcall(sethiddenproperty, player, "MaximumSimulationRadius", 1000)
			end
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local hrp = character and character:FindFirstChild("HumanoidRootPart")
		if hrp and was then
			pcall(function()
				hrp.AssemblyLinearVelocity = Vector3.zero
				hrp.AssemblyAngularVelocity = Vector3.zero
			end)
		end
		if humanoid and (was or humanoid.Sit or humanoid.SeatP
... (48 KB left)
