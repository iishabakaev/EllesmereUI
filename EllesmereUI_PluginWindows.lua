if EUI_CLIENT_BLOCKED then return end
local E = EllesmereUI
local Window = {}
Window.__index = Window

local function Position(point, relative, x, y)
    return { point = point, relPoint = relative, x = x, y = y }
end

local anchors = { TOPLEFT=true, TOP=true, TOPRIGHT=true, LEFT=true, CENTER=true,
    RIGHT=true, BOTTOMLEFT=true, BOTTOM=true, BOTTOMRIGHT=true }

function Window:Prefs()
    return self.db.profile
end

function Window:Load()
    local pos = self:Prefs().position
    if type(pos) ~= "string" then return end
    local point, rel, x, y = pos:match("^(%u+) (%u+) (%-?%d+) (%-?%d+)$")
    x, y = tonumber(x), tonumber(y)
    if anchors[point] and anchors[rel] and x and y and math.abs(x) < 32768 and math.abs(y) < 32768 then
        return Position(point, rel, x, y)
    end
end

function Window:Place()
    if not self.frame then return end
    local pos = self:Load() or self.home
    self.frame:ClearAllPoints()
    self.frame:SetPoint(pos.point, UIParent, pos.relPoint, pos.x, pos.y)
end

function Window:Store(point, rel, x, y)
    self:Prefs().position = point and ("%s %s %.0f %.0f"):format(point, rel, x, y) or ""
    self:Place()
end

function Window:Update()
    local f = self.frame
    if not f then return end
    local p = self:Prefs()
    f:SetScale(math.min(math.max(.6, math.min(1.5, p.scale / 100)),
        UIParent:GetWidth() / (self.width + 20), UIParent:GetHeight() / (self.height + 20)))
    f:SetAlpha(math.max(.5, math.min(1, p.opacity / 100)))
    self:Place()
end

function Window:Reset(parent)
    local function Change() self:Store() end
    if E._UndoDo then
        E._UndoDo(parent, self.label, EllesmereUI.L("Reset window position"),
            function() return self:Prefs() end, function() self:Place() end, Change)
    else
        Change()
    end
end

function Window:Attach(frame)
    self.frame = frame
    self.width, self.height = frame:GetSize()
    local point, _, rel, x, y = frame:GetPoint(1)
    self.home = Position(point, rel or point, x, y)
    frame:SetScript("OnDragStart", function(f)
        if not self:Prefs().locked then self.moving = true; f:StartMoving() end
    end)
    local function Stop(f)
        if not self.moving then return end
        self.moving = nil
        f:StopMovingOrSizing()
        local a, _, b, dx, dy = f:GetPoint(1)
        if a then self:Store(a, b or a, dx, dy) end
    end
    frame:SetScript("OnDragStop", Stop)
    frame:HookScript("OnHide", Stop)
    frame:HookScript("OnShow", function() self:Update() end)
    if not E.RegisterUnlockElements then return end
    E:RegisterUnlockElements({ E.MakeUnlockElement({
        key = self.id .. "_Window", label = E.L(self.label), group = self.label, order = 1,
        getFrame = function() return frame end,
        getSize = function() return frame:GetSize() end,
        isHidden = function() return not frame:IsShown() end,
        savePos = function(_, a, b, dx, dy) self:Store(a, b or a, dx, dy) end,
        loadPos = function() return self:Load() end,
        clearPos = function() self:Store() end,
        applyPos = function() self:Place() end,
        noInitHook = true, noAnchorTo = true, noAnchorTarget = true,
        elementOptions = { module = E.GetPluginModuleKey(self.id, self.module), page = self.page },
    }) }, self.id)
end

function Window:Font(fs, size)
    if not self.fonts then
        self.fonts = {}
        local path = E.GetFontPath("essentials")
        local flags = E.GetFontOutlineFlag("essentials")
        E:RegisterOnHide(function()
            local nextPath = E.GetFontPath("essentials")
            local nextFlags = E.GetFontOutlineFlag("essentials")
            if nextPath == path and nextFlags == flags then return end
            path, flags = nextPath, nextFlags
            for label, height in pairs(self.fonts) do
                E.ApplyModuleFont(label, path, height, "essentials", flags)
            end
        end)
    end
    self.fonts[fs] = size
    E.ApplyModuleFont(fs, nil, size, "essentials")
end

function Window:Accent(fs)
    fs:SetTextColor(E.GetAccentColor())
    E.RegAccent({ type = "callback", fn = function(r, g, b) fs:SetTextColor(r, g, b) end })
end

function Window:Option(kind, key, title, opts)
    local cfg = opts or {}
    cfg.type, cfg.text = kind, title
    cfg.getValue = function() return self:Prefs()[key] end
    cfg.setValue = function(v)
        self:Prefs()[key] = v
        if key == "scale" or key == "opacity" then self:Update()
        elseif key ~= "locked" and self.apply then self.apply(key) end
    end
    return cfg
end

function Window:Rows(parent, y)
    local W = E.Widgets
    local _, h = W:SectionHeader(parent, "WINDOW", y)
    y = y - h
    _, h = W:DualRow(parent, y,
        self:Option("slider", "scale", "Window scale (%)", { min=60, max=150, step=5 }),
        self:Option("slider", "opacity", "Window opacity (%)", { min=50, max=100, step=5 }))
    y = y - h
    _, h = W:DualRow(parent, y,
        self:Option("toggle", "locked", "Lock window dragging"),
        { type="button", text="Reset window position", noCapture=true, onClick=function() self:Reset(parent) end })
    return math.abs(y - h)
end

function E.NewPluginWindow(id, module, page, label, defaults, apply, migrate, validate)
    defaults.scale, defaults.opacity, defaults.locked, defaults.position = 100, 100, false, ""
    local view = setmetatable({ id=id, module=module, page=page, label=label, apply=apply }, Window)
    view.db = E.RegisterPluginProfile(id, module, label, defaults, function()
        if not view.db then return end
        view:Update()
        if apply then apply() end
    end, migrate, function(key, v)
        if key == "scale" then return v >= 60 and v <= 150 end
        if key == "opacity" then return v >= 50 and v <= 100 end
        if validate then return validate(key, v) end
        return true
    end)
    if not view.db then return end
    if E.RegisterSyncExclusions then
        E.RegisterSyncExclusions(view.db.folder, { "position", "scale" })
    end
    return view
end
