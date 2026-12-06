local english=Locales.en_us
local function register()
    for locale,dictionary in pairs(Locales) do
        local translations={}
        for name,value in pairs(dictionary) do translations['stables_'..name]=value end
        exports['feather-core']:RegisterLocale(locale,translations)
    end
end
register()
function Stables.Client.Text(key,...)
    local args=table.pack(...)
    local ok,result=pcall(function()
        return exports['feather-core']:TranslateLocale(0,'stables_'..key,table.unpack(args,1,args.n))
    end)
    -- Missing files/keys are text errors inside Core's successful envelope.
    if ok and type(result)=='table' and result.ok and type(result.value)=='string'
        and not result.value:match('^Translation %[') and not result.value:match('^Locale %[') then return result.value end
    return string.format(english[key] or key,table.unpack(args,1,args.n))
end
AddEventHandler('onClientResourceStart',function(resource) if resource=='feather-core' then register() end end)
