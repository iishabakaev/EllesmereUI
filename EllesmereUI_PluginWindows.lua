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

function Window:Load(field)
    local pos = self:Prefs()[field or "position"]
    if type(pos) ~= "string" then return end
    local point, rel, x, y = pos:match("^(%u+) (%u+) (%-?%d+) (%-?%d+)$")
    x, y = tonumber(x), tonumber(y)
    if anchors[point] and anchors[rel] and x and y and math.abs(x) < 32768 and math.abs(y) < 32768 then
        return Position(point, rel, x, y)
    end
end

function Window:Place()
    if not self.frame or self.embedded then return end
    local pos = self:Load() or self.home
    self.frame:ClearAllPoints()
    self.frame:SetPoint(pos.point, UIParent, pos.relPoint, pos.x, pos.y)
end

function Window:Store(point, rel, x, y, field)
    self:Prefs()[field or "position"] = point and ("%s %s %.0f %.0f"):format(point, rel, x, y) or ""
    if not field then self:Place() end
end

function Window:Update()
    local f = self.frame
    if not f or self.embedded then return end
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
    -- Above the options panel (DIALOG), below confirmation popups.
    frame:SetFrameStrata("FULLSCREEN")
    frame:SetToplevel(true)
    self.width, self.height = frame:GetSize()
    local point, _, rel, x, y = frame:GetPoint(1)
    self.home = Position(point, rel or point, x, y)
    frame:SetScript("OnDragStart", function(f)
        if not self.embedded and not self:Prefs().locked then self.moving = true; f:StartMoving() end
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
    frame:HookScript("OnShow", function(f)
        self:Update()
        f:Raise()
    end)
    if not E.RegisterUnlockElements then return end
    E:RegisterUnlockElements({ E.MakeUnlockElement({
        key = self.id .. "_Window", label = E.L(self.label), group = self.label, order = 1,
        getFrame = function() return frame end,
        getSize = function() return frame:GetSize() end,
        isHidden = function() return self.embedded or not frame:IsShown() end,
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

function E.UpdatePluginPager(previous, nextButton, offset, visible, total)
    local back, forward = offset > 0, offset + visible < total
    previous:SetEnabled(back)
    previous:SetAlpha(back and 1 or .35)
    nextButton:SetEnabled(forward)
    nextButton:SetAlpha(forward and 1 or .35)
end

-- Match the profile's window look, including the shared custom background.
function E.SkinPluginWindow(frame, bg, headerHeight)
    local wash = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    wash:SetAllPoints()
    local bar = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
    bar:SetPoint("TOPLEFT")
    bar:SetPoint("TOPRIGHT")
    bar:SetHeight(headerHeight or 42)
    local rule = frame:CreateTexture(nil, "BORDER")
    rule:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 5, 0)
    rule:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", -5, 0)
    rule:SetHeight(1)
    local outline, ring
    local queueKey = "EUIPluginSkin:" .. tostring(frame)
    local function Paint()
        if InCombatLockdown() then
            E.CombatQueue.Defer(queueKey, Paint)
            return
        end
        local db = EllesmereUIDB
        local look = E.ProfileWindowSkinLook and E.ProfileWindowSkinLook(E.GetActiveProfileData(), db and db.fonts)
        local bronze = E.IS_FOREVER and (look == "forever" or (not look and E.ForeverLookMajority()))
        local custom = E.BlizzWindowCustomBackground and E.BlizzWindowCustomBackground("plugins")
        local c = custom and db and db.blizzWindowModernDefault
        local r, g, b = E.GetAccentColor()
        bg:SetTexCoord(0, 1, 0, 1)
        bg:SetVertexColor(1, 1, 1)
        if custom then
            bg:SetColorTexture(c and c.r or .067, c and c.g or .067, c and c.b or .067, c and c.a or .97)
            wash:Hide()
        else
            if bronze or look == "classic" or look == "blizzard" then
                bg:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock")
                bg:SetVertexColor(.55, .55, .55)
            else
                bg:SetTexture(E.MEDIA_PATH .. "modern_blizz.png")
                bg:SetTexCoord(.25, 1, 0, .75)
            end
            wash:SetColorTexture(0, 0, 0, bronze and .40 or .62)
            wash:Show()
        end
        bar:SetColorTexture(.08 * r, .08 * g, .08 * b, .68)
        rule:SetColorTexture(r, g, b, .45)
        if bronze and E.ForeverBorderOK() then
            if not ring then
                ring = E.ForeverBorder(frame, "ARTWORK", 1, nil, "slim")
                E.ForeverBorderSeat(ring, frame)
            end
            E.ForeverBorderShown(ring, true)
            if outline then outline:SetShown(false) end
        else
            if ring then E.ForeverBorderShown(ring, false) end
            if not outline then
                outline = E.MakeRoundedBorder(frame, r, g, b, .5, bg)
                local mask = E.RoundBody(frame, wash)
                bar:AddMaskTexture(mask)
            end
            outline:SetColor(r, g, b, .5)
            outline:SetShown(true)
        end
    end
    Paint()
    E.RegAccent({ type = "callback", fn = Paint })
    E:RegisterOnHide(Paint)
    frame:HookScript("OnShow", Paint)
end
