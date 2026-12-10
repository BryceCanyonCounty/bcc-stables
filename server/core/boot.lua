-- Install the Feather schema before enabling gameplay.
local F=Stables.Feather
local health={state='starting',schemaVersion=1,features={call=false,whistle=false,care=false,commerce=false,menus=false}}
local function start()
    for _,resource in ipairs({'feather-core','feather-assets'}) do
        local ready=F.Call(resource,'AwaitReady',15000); if not ready.ok then return ready end
        local caps=F.Call(resource,'GetCapabilities')
        if not caps.ok then return caps end
        if type(caps.value)~='table' or caps.value.contract~=1 or caps.value.state~='ready' then
            return F.Error('unsupported_contract',resource..' Contract 1 is required.')
        end
    end
    if Stables.Checkout and Stables.Checkout.Enabled() then
        local ready=F.Call('feather-economy','AwaitReady',15000);if not ready.ok then return ready end
        for _,code in ipairs({'dollars','gold'}) do
            local currency=F.Call('feather-economy','GetCurrency',code)
            if not currency.ok then return currency end
            if currency.value.precision~=2 then return F.Error('unsupported_currency','Checkout requires precision 2.') end
        end
    end
    if not DB.awaitReady(15000) then return F.Error('database_unavailable','Feather MySQL is not ready.') end
    local installed=Stables.Database.Start(); if not installed.ok then return installed end
    health.database=installed.value
    if Stables.Feeding and Stables.Feeding.Enabled() then
        local probe=Stables.Feeding.Probe();if not probe.ok then return probe end
    end
    if Stables.Tack then local tack=Stables.Tack.Start();if not tack.ok then return tack end end
    if Stables.Saddlebags then local bags=Stables.Saddlebags.Start();if not bags.ok then return bags end end
    if Stables.HorseResale then local sales=Stables.HorseResale.Start();if not sales.ok then return sales end end
    if Stables.HorseTrade then local trades=Stables.HorseTrade.Start();if not trades.ok then return trades end end
    if Stables.Bonding then local bonding=Stables.Bonding.Start();if not bonding.ok then return bonding end end
    if Stables.Training then local training=Stables.Training.Start();if not training.ok then return training end end
    if Stables.WorldCare then local world=Stables.WorldCare.Start();if not world.ok then return world end end
    if Stables.Feeding then
        local feed=Stables.Feeding.Start();if not feed.ok then return feed end
    end
    if Stables.Injuries then local injury=Stables.Injuries.Start();if not injury.ok then return injury end end
    local installed=Stables.HorseController.Install()
    if not installed.ok then return installed end
    if Stables.Checkout then Stables.Checkout.Start() end
    if Stables.StableMenu then return Stables.StableMenu.Install() end
    return installed
end
exports('GetHealth',function()
    return F.Ok({state=health.state,code=health.code,schemaVersion=health.schemaVersion,database=health.database,
        features={call=health.features.call,whistle=health.features.whistle,care=health.features.care,commerce=health.features.commerce,menus=health.features.menus,tack=health.features.tack}})
end)
RegisterCommand('BccStablesStatus',function(source)
    if source~=0 then return end
    print('[bcc-stables] '..json.encode({state=health.state,code=health.code,
        schemaVersion=health.schemaVersion,database=health.database,features=health.features,calls=Stables.HorseController.Status(),purchases=Stables.Checkout and Stables.Checkout.Status() or nil,
        tack=Stables.Tack and Stables.Tack.Status() or nil,horseSales=Stables.HorseResale and Stables.HorseResale.Status() or nil,
        horseTrades=Stables.HorseTrade and Stables.HorseTrade.Status() or nil,bonding=Stables.Bonding and Stables.Bonding.Status() or nil,
        worldCare={enabled=Config.worldCare and Config.worldCare.enabled==true},
        injuries={enabled=Stables.Injuries and Stables.Injuries.Enabled() or false,permanentDeath=false},
        training=Stables.Training and Stables.Training.Status() or nil}))
end,true)
CreateThread(function()
    local called,result=pcall(start)
    if not called then result=F.Error('startup_failed','Provider or schema startup failed; no new calls are enabled.') end
    if not result.ok then
        health.state,health.code='failed',result.code
        print('[bcc-stables] startup failed ['..result.code..']: '..result.message)
        return
    end
    health.state,health.features.call,health.features.whistle='ready',true,true
    health.features.menus=Stables.StableMenu~=nil
    health.features.commerce=Stables.Checkout and Stables.Checkout.Enabled() or false
    health.features.care=Stables.Feeding and Stables.Feeding.Enabled() or false
    health.features.tack=Stables.Tack and Stables.Tack.Enabled() or false
    print('[bcc-stables] Feather horse lifecycle and menus ready; checkout and feeding follow configuration.')
end)
AddEventHandler('onResourceStop',function(resource)
    if resource==GetCurrentResourceName() or resource=='feather-core' or resource=='feather-mysql' or resource=='feather-assets' or resource=='feather-inventory' then
        health.state,health.features.call,health.features.whistle='stopped',false,false
    end
end)
