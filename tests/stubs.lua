local now = 100
local secretOperations = 0
local secretValues = setmetatable({}, {__mode = "k"})
local function secretOperation()
    secretOperations = secretOperations + 1
    error("attempt to operate on a secret value")
end
local function Secret()
    local value = setmetatable({}, {
        __add = secretOperation, __sub = secretOperation,
        __lt = secretOperation, __le = secretOperation,
        __concat = secretOperation, __tostring = secretOperation,
    })
    secretValues[value] = true
    return value
end
function issecretvalue(value) return secretValues[value] == true end
local realType = type
function type(value)
    if issecretvalue(value) then return "number" end
    return realType(value)
end
local Methods = {}
local frames = {}
function CreateFrame(kind, name, parent, template)
    assert(kind ~= "Cooldown", "secret cooldown frame fallback must not be used")
    local frame = setmetatable({scripts = {}, parent = parent}, {__index = Methods})
    table.insert(frames, frame)
    if name then _G[name] = frame end
    if template == "OptionsSliderTemplate" then
        for _, suffix in ipairs({"Text", "Low", "High"}) do
            _G[name .. suffix] = CreateFrame("FontString")
        end
    end
    return frame
end
setmetatable(Methods, {__index = function(_, method)
    if method:match("^Set") or method:match("^Register") or method:match("^Enable") or
       method:match("^Unregister") or method == "Show" or method == "Hide" then
        return function() end
    end
end})
function Methods:SetScript(name, callback)
    self.scripts[name] = callback
    if callback and (name == "OnMouseUp" or name == "OnMouseDown" or name == "OnEnter" or name == "OnLeave") then
        self.mouseEnabled = true
    end
end
function Methods:CreateTexture() return CreateFrame("Texture", nil, self) end
function Methods:CreateMaskTexture() return CreateFrame("MaskTexture", nil, self) end
function Methods:AddMaskTexture(mask)
    if not rawget(self, "masks") then self.masks = {} end
    self.masks[mask] = true
end
function Methods:RemoveMaskTexture(mask)
    if rawget(self, "masks") then self.masks[mask] = nil end
end
function Methods:CreateFontString() return CreateFrame("FontString", nil, self) end
function Methods:GetWidth() return rawget(self, "width") or 1920 end
function Methods:GetHeight() return rawget(self, "height") or 1080 end
function Methods:SetWidth(value) self.width = value end
function Methods:SetHeight(value) self.height = value end
function Methods:GetLeft() return rawget(self, "left") or 0 end
function Methods:GetBottom() return rawget(self, "bottom") or 0 end
function Methods:StopMovingOrSizing() end
function Methods:GetEffectiveScale() return 1 end
function Methods:IsMouseEnabled() return self.mouseEnabled == true end
function Methods:EnableMouse(value) self.mouseEnabled = value == true end
function Methods:ClearAllPoints() end
function Methods:SetTexture(value)
    assert(value == nil or type(value) == "string" or type(value) == "number")
    self.texture = value
end
function Methods:GetTexture() return self.texture end
function Methods:SetTexCoord(...) self.texCoord = {...} end
function Methods:GetTexCoord() return unpack(rawget(self, "texCoord") or {0, 1, 0, 1}) end
function Methods:SetNormalTexture() self.normalTexture = CreateFrame("Texture") end
function Methods:GetNormalTexture() return self.normalTexture end
function Methods:SetText(value) self.text = value end
function Methods:GetText() return self.text end
function Methods:SetChecked(value) self.checked = value == true end
function Methods:GetChecked() return self.checked end
function Methods:SetValue(value)
    self.value = value
    if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self, value) end
end
function Methods:GetValue() return self.value end
function Methods:GetParent() return self.parent end
UIParent = CreateFrame("Frame")
STANDARD_TEXT_FONT = "stub"
SlashCmdList = {}
UISpecialFrames = {}
getglobal = function(name) return _G[name] end
format, ceil = string.format, math.ceil
local playedSounds = {}
function PlaySound(id, channel) table.insert(playedSounds, {id = id, channel = channel}) end
function GetTime() return now end
function wipe(t) for k in pairs(t) do t[k] = nil end end
tinsert, tremove = table.insert, table.remove
function strtrim(s) return s:match("^%s*(.-)%s*$") end
function strsplit(_, s)
    local parts = {}
    for part in (s .. ","):gmatch("(.-),") do table.insert(parts, part) end
    return unpack(parts)
end
local hooks = {}
function hooksecurefunc(owner, method, callback)
    if type(owner) == "string" then hooks[owner] = method
    else hooks[method] = callback end
end
local spells, items, slots = {}, {}, {}
local spellNames = {}
C_Spell = {
    GetSpellInfo = function(id)
        assert(not issecretvalue(id))
        if spellNames[id] == false then return nil end
        return {name = spellNames[id] or ("Spell " .. id), iconID = id}
    end,
    GetSpellCooldown = function(id) return spells[id] end,
}
C_Item = {
    GetItemCooldown = function(id) return unpack(items[id] or {0, 0, true}) end,
    GetItemNameByID = function(id) return "Item " .. id end,
    GetItemIconByID = function(id) return id end,
}
function GetInventoryItemID(_, slot) return slots[slot] and slots[slot].id end
function GetInventoryItemTexture(_, slot) return GetInventoryItemID(nil, slot) end
function GetInventoryItemCooldown(_, slot)
    return unpack(slots[slot].cooldown or {0, 0, true})
end
local actionType, actionID
function GetActionInfo() return actionType, actionID end
local inCombat = false
function InCombatLockdown() return inCombat end

function Methods:GetScript(name) return self.scripts[name] end
function Methods:SetParent(parent) self.parent = parent end
function Methods:SetScrollChild(child) self.scrollChild = child end
function Methods:GetFrameStrata() return "MEDIUM" end
function Methods:SetAlpha(value) self.alpha = value end
function Methods:IsShown() return self.shown == true end
function Methods:SetShown(shown) if shown then self:Show() else self:Hide() end end
function Methods:SetEnabled(value) self.enabled = value end
function Methods:Show() self.shown = true end
function Methods:Hide() self.shown = false end
Enum = {SpellBookSpellBank = {Player = 0, Pet = 1}}
C_SpellBook = {
    GetSpellBookItemInfo = function() return nil end,
    HasPetSpells = function() return 0 end,
}
GameTooltip = {
    SetOwner = function() end, SetText = function() end, AddLine = function() end,
    Show = function() end, Hide = function() end,
    SetSpellByID = function() end, SetItemByID = function() end,
}
function GetCursorInfo() return nil end
function ClearCursor() end
local registeredSettings = {}
local openedSettingsID, settingsClosed
local function EnableSettings()
    SettingsPanel = CreateFrame("Frame")
    GameMenuFrame = CreateFrame("Frame")
    GameMenuFrame:Hide()
    function SettingsPanel:Close(skipTransitionBackToOpeningPanel)
        settingsClosed = true
        self:Hide()
        if not skipTransitionBackToOpeningPanel then GameMenuFrame:Show() end
    end
    Settings = {
        RegisterCanvasLayoutCategory = function(panel, name)
            local category = {panel = panel, name = name, id = #registeredSettings + 100}
            function category:GetID() return self.id end
            table.insert(registeredSettings, category)
            return category
        end,
        RegisterAddOnCategory = function(category) category.registered = true end,
        OpenToCategory = function(id)
            assert(type(id) == "number", "expected native numeric category ID")
            openedSettingsID = id
            SettingsPanel:Show()
        end,
    }
end

function Methods:ClearFocus() self.focused = false end
function Methods:HasFocus() return rawget(self, "focused") == true end
function Methods:SetFocus() self.focused = true end
function Methods:SetVertexColor(r, g, b, a) self.vertexColor = {r, g, b, a} end
