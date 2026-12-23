-- DST loads this file for enabled server mods after reading their settings.
-- Translate only Yuna's own metadata. Leave the native window and buttons alone.
local function Translate(info)
    if not (info and info.yuna_menu_text and info.configuration_options) then return end
    local language
    for _, option in ipairs(info.configuration_options) do
        if option.name == "YUNA_LANGUAGE" then
            language = option.saved
            break
        end
    end
    if language ~= "pt_BR" and language ~= "en" then return end

    local translations = info.yuna_menu_text
    if language == "en" then
        translations = {}
        for en, pt in pairs(info.yuna_menu_text) do translations[pt] = en end
    end
    local function text(value)
        return translations[value] or value
    end
    info.name = text(info.name)
    info.description = text(info.description)
    for _, option in ipairs(info.configuration_options) do
        option.label = text(option.label)
        option.hover = text(option.hover)
        for _, choice in ipairs(option.options) do
            choice.description = text(choice.description)
            choice.hover = text(choice.hover)
        end
    end
end

Translate(modinfo)

-- Apply updates the saved values in place. The host can reopen the gear
-- without changing slots, which would otherwise leave stale labels.
local path = "screens/redux/modconfigurationscreen"
local ConfigScreen = require(path)
if not ConfigScreen._yuna_language_hook then
    ConfigScreen._yuna_language_hook = true
    AddClassPostConstruct(path, function(screen)
        local info = GLOBAL.KnownModIndex:GetModInfo(screen.modname)
        if screen.client_config or not (info and info.yuna_menu_text) then return end
        local apply = screen.Apply
        screen.Apply = function(self, ...)
            apply(self, ...)
            Translate(info)
        end
    end)
end
