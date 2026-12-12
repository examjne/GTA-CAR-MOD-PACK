-- Stand Lua script. Every contract target and guard is a local Story Mode NPC.
util.require_natives(1681379138)

local sites = {
    {name = "Elysian Island", x = 150.0, y = -3104.0, z = 5.9, heading = 180},
    {name = "La Mesa", x = 894.3, y = -1036.9, z = 35.1, heading = 0},
    {name = "Sandy Shores", x = 1700.3, y = 3592.2, z = 35.5, heading = 30},
    {name = "Paleto Bay", x = -114.1, y = 6343.0, z = 31.5, heading = 45},
    {name = "Great Chaparral", x = -317.8, y = 2814.9, z = 59.4, heading = 180},
}
local ranks = {
    {name = "Contractor", guards = 1, armor = 0, accuracy = 18,
        guard = "s_m_m_security_01", arms = {"WEAPON_PISTOL"}},
    {name = "Enforcer", guards = 3, armor = 25, accuracy = 28,
        guard = "s_m_m_highsec_01", arms = {"WEAPON_COMBATPISTOL", "WEAPON_MICROSMG"}},
    {name = "Specialist", guards = 5, armor = 55, accuracy = 39, backup = 2, car = "kuruma2",
        guard = "s_m_y_blackops_01", arms = {"WEAPON_CARBINERIFLE", "WEAPON_PUMPSHOTGUN"}},
    {name = "Expert", guards = 7, armor = 95, accuracy = 47, backup = 3, car = "insurgent",
        guard = "s_m_y_blackops_02", arms = {"WEAPON_SPECIALCARBINE", "WEAPON_ASSAULTSMG", "WEAPON_COMBATMG"}},
}
local target_models = {"a_m_y_business_02", "a_m_m_business_01", "a_m_y_vinewood_03"}
local white = {r = 0.96, g = 0.97, b = 1, a = 1}
local red = {r = 1, g = 0.37, b = 0.33, a = 1}
local shadow = {r = 0.02, g = 0.02, b = 0.03, a = 0.85}
local completed, previous_site = 0, 0
local job, ground_buffer

local function story_mode()
    return not util.is_session_started() and not util.is_session_transition_active()
        and not NETWORK.NETWORK_IS_SESSION_ACTIVE()
end

local function exists(handle)
    return handle and handle ~= 0 and ENTITY.DOES_ENTITY_EXIST(handle)
end

local function alive(ped)
    return exists(ped) and not ENTITY.IS_ENTITY_DEAD(ped, false)
end

local function distance(a, b)
    return math.sqrt((a.x - b.x)^2 + (a.y - b.y)^2 + (a.z - b.z)^2)
end

local function rank_index()
    return math.min(#ranks, 1 + completed // 2)
end

local function draw(title, detail)
    directx.draw_text(0.047, 0.249, title, 0, 0.85, shadow, false)
    directx.draw_text(0.046, 0.247, title, 0, 0.85, red, false)
    directx.draw_text(0.047, 0.285, detail, 0, 0.60, shadow, false)
    directx.draw_text(0.046, 0.283, detail, 0, 0.60, white, false)
end

local function clear_pin()
    if job.blip and job.blip ~= 0 then
        util.remove_blip(job.blip)
        job.blip = nil
    end
end

local function name_pin(name, sprite)
    if job.blip ~= 0 then
        HUD.SET_BLIP_SPRITE(job.blip, sprite)
        HUD.SET_BLIP_COLOUR(job.blip, 1)
        HUD.BEGIN_TEXT_COMMAND_SET_BLIP_NAME("STRING")
        HUD.ADD_TEXT_COMPONENT_SUBSTRING_PLAYER_NAME(name)
        HUD.END_TEXT_COMMAND_SET_BLIP_NAME(job.blip)
    end
end

local function cleanup()
    if not job then
        return
    end
    clear_pin()
    for _, hash in ipairs(job.models) do
        STREAMING.SET_MODEL_AS_NO_LONGER_NEEDED(hash)
    end
    for _, ped in ipairs(job.guards) do
        if exists(ped) then
            entities.delete_by_handle(ped)
        end
    end
    if exists(job.target) then
        entities.delete_by_handle(job.target)
    end
    if exists(job.car) then
        entities.delete_by_handle(job.car)
    end
    job = nil
end

local function finish(message)
    cleanup()
    util.toast(message)
end

local function next_contract()
    if not story_mode() then
        return
    end
    if job then
        util.toast("Finish or cancel your active contract first.")
        return
    end

    local ped = PLAYER.PLAYER_PED_ID()
    local position = ENTITY.GET_ENTITY_COORDS(ped, false)
    local choices = {}
    for index, site in ipairs(sites) do
        if index ~= previous_site and distance(position, site) > 80 then
            choices[#choices + 1] = index
        end
    end
    previous_site = #choices > 0 and choices[math.random(#choices)] or previous_site % #sites + 1
    local site, rank = sites[previous_site], ranks[rank_index()]
    job = {site = site, rank = rank, models = {}, guards = {}, phase = "travel"}
    job.blip = HUD.ADD_BLIP_FOR_COORD(site.x, site.y, site.z)
    name_pin("Hitman: " .. site.name, 161)
    if job.blip ~= 0 then
        HUD.SET_BLIP_ROUTE(job.blip, true)
    end
    util.toast(("New %s contract. Head to %s."):format(rank.name, site.name))
end

local function load_models(now)
    job.phase, job.deadline = "loading", now + 8500
    job.target_hash = util.joaat(target_models[math.random(#target_models)])
    job.guard_hash = util.joaat(job.rank.guard)
    job.models = {job.target_hash, job.guard_hash}
    if job.rank.car then
        local hash = util.joaat(job.rank.car)
        if STREAMING.IS_MODEL_IN_CDIMAGE(hash) then
            job.car_hash = hash
            job.models[#job.models + 1] = hash
        end
    end
    for _, hash in ipairs(job.models) do
        STREAMING.REQUEST_MODEL(hash)
    end
end

local function ground_z(x, y, origin)
    ground_buffer = ground_buffer or memory.alloc(4)
    if MISC.GET_GROUND_Z_FOR_3D_COORD(x, y, origin + 12.0, ground_buffer, true, false) then
        local z = memory.read_float(ground_buffer)
        if math.abs(z - origin) < 7 then
            return z + 0.15
        end
    end
    return origin + 0.25
end

local function make_ped(hash, x, y, heading)
    local ped = PED.CREATE_PED(26, hash, x, y, ground_z(x, y, job.site.z), heading, false, true)
    if ped ~= 0 then
        PED.SET_BLOCKING_OF_NON_TEMPORARY_EVENTS(ped, true)
        PED.SET_PED_KEEP_TASK(ped, true)
        WEAPON.SET_PED_DROPS_WEAPONS_WHEN_DEAD(ped, false)
        TASK.TASK_STAND_STILL(ped, -1)
    end
    return ped
end

local function spawn_guard(index, total, radius)
    local site = job.site
    local angle = index * 2 * math.pi / total
    local x, y = site.x + math.cos(angle) * radius, site.y + math.sin(angle) * radius
    local ped = make_ped(job.guard_hash, x, y, math.deg(angle))
    if ped == 0 then
        return
    end
    local rank = job.rank
    job.guards[#job.guards + 1] = ped
    PED.SET_PED_ARMOUR(ped, rank.armor)
    PED.SET_PED_ACCURACY(ped, rank.accuracy)
    PED.SET_PED_COMBAT_ABILITY(ped, rank.backup and 2 or 1)
    PED.SET_PED_COMBAT_MOVEMENT(ped, 2)
    PED.SET_PED_COMBAT_ATTRIBUTES(ped, 5, true)
    PED.SET_PED_AS_ENEMY(ped, true)
    WEAPON.GIVE_WEAPON_TO_PED(ped, util.joaat(rank.arms[math.random(#rank.arms)]), 160, false, true)
    return ped
end

local function spawn_site(now)
    local site, rank = job.site, job.rank
    job.target = make_ped(job.target_hash, site.x, site.y, site.heading)
    if job.target == 0 then
        finish("The target couldn't be placed. Accept a new contract.")
        return
    end
    PED.SET_PED_ARMOUR(job.target, rank.armor)
    if rank.backup then
        PED.SET_PED_MAX_HEALTH(job.target, 240)
        ENTITY.SET_ENTITY_HEALTH(job.target, 240, 0)
    end
    if job.car_hash then
        local x, y = site.x + 8, site.y - 3
        job.car = VEHICLE.CREATE_VEHICLE(job.car_hash, x, y, ground_z(x, y, site.z),
            site.heading, false, true, false)
        if job.car ~= 0 then
            VEHICLE.SET_VEHICLE_ON_GROUND_PROPERLY(job.car, 5.0)
            VEHICLE.SET_VEHICLE_CUSTOM_PRIMARY_COLOUR(job.car, 29, 34, 45)
            VEHICLE.SET_VEHICLE_TYRES_CAN_BURST(job.car, false)
            VEHICLE.SET_VEHICLE_DOORS_LOCKED(job.car, 2)
        end
    end
    for index = 1, rank.guards do
        spawn_guard(index, rank.guards, 7 + index % 3)
    end

    clear_pin()
    job.blip = HUD.ADD_BLIP_FOR_ENTITY(job.target)
    name_pin("Contract target", 303)
    job.phase, job.deadline = "hunt", now + 360000
end

local function alert_guards(player, now)
    job.alerted = true
    for _, guard in ipairs(job.guards) do
        if alive(guard) then
            TASK.TASK_COMBAT_PED(guard, player, 0, 16)
        end
    end
    if alive(job.target) then
        TASK.TASK_SMART_FLEE_PED(job.target, player, 85.0, 30000, true, false)
    end
    if job.rank.backup then
        job.backup_at = now + 12000
    end
end

local function update_contract(player, position, now)
    local range = distance(position, job.site)
    if job.phase == "travel" then
        draw(job.rank.name:upper() .. " CONTRACT", ("Go to %s  |  %d m"):format(job.site.name, math.floor(range)))
        if range < 100 then
            load_models(now)
        end
    elseif job.phase == "loading" then
        if range > 150 then
            finish("Contract cancelled. You left the area.")
        elseif now >= job.deadline then
            finish("Contract models didn't load. Try another contract.")
        else
            for _, hash in ipairs(job.models) do
                if not STREAMING.HAS_MODEL_LOADED(hash) then
                    draw("SETTING UP CONTRACT", "Approach the site when the target marker appears.")
                    return
                end
            end
            spawn_site(now)
        end
    elseif job.phase == "hunt" then
        if now >= job.deadline or range > 300 or not exists(job.target) then
            finish("Contract failed. The target got away.")
            return
        end
        if ENTITY.IS_ENTITY_DEAD(job.target, false) then
            local source = PED.GET_PED_SOURCE_OF_DEATH(job.target)
            local vehicle = PED.GET_VEHICLE_PED_IS_IN(player, false)
            if source ~= player and not (vehicle ~= 0 and source == vehicle)
                and not ENTITY.HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY(job.target, player, true) then
                finish("Contract failed. The target died before you could take them out.")
                return
            end
            job.phase = "escape"
            job.escape = ENTITY.GET_ENTITY_COORDS(job.target, false)
            clear_pin()
            if not job.alerted then
                alert_guards(player, now)
            end
            util.toast("Target down. Leave the area to complete the contract.")
            return
        end
        local target_range = distance(position, ENTITY.GET_ENTITY_COORDS(job.target, false))
        if not job.alerted and (target_range < 23
            or (target_range < 85 and PED.IS_PED_SHOOTING(player))
            or ENTITY.HAS_ENTITY_BEEN_DAMAGED_BY_ENTITY(job.target, player, true)) then
            alert_guards(player, now)
        end
        if job.backup_at and now >= job.backup_at then
            job.backup_at = nil
            for index = 1, job.rank.backup do
                local guard = spawn_guard(index, job.rank.backup, 22)
                if guard then
                    TASK.TASK_COMBAT_PED(guard, player, 0, 16)
                end
            end
            util.toast("Security reinforcements arrived.")
        end
        draw("CONTRACT TARGET", ("%d m   |   %s"):format(math.floor(target_range),
            job.alerted and "Security alerted" or "Approach undetected"))
    elseif distance(position, job.escape) > 110 then
        completed = completed + 1
        finish(("Contract complete  |  %s rank  |  %d completed"):format(ranks[rank_index()].name, completed))
    else
        draw("TARGET DOWN", "Leave the area.")
    end
end

local root = menu.list(menu.my_root(), "Hitman", {}, "Escalating Story Mode NPC contracts")
menu.action(root, "Accept contract", {"hitmanaccept"}, "Pick a nearby or regional contract.", next_contract)
menu.action(root, "Cancel contract", {"hitmancancel"}, "Remove the current contract and its NPCs.", function()
    if job then finish("Contract cancelled.") end
end)
menu.action(root, "Contract record", {"hitmanrecord"}, "Check your rank and contracts completed this session.", function()
    util.toast(("%s rank  |  %d contracts completed"):format(ranks[rank_index()].name, completed))
end)

util.on_stop(function()
    cleanup()
    if ground_buffer then
        memory.free(ground_buffer)
    end
end)
util.create_tick_handler(function()
    if not story_mode() then
        cleanup()
        return
    end
    if not job or HUD.IS_PAUSE_MENU_ACTIVE() then
        return
    end
    local ped = PLAYER.PLAYER_PED_ID()
    if not alive(ped) then
        finish("Contract failed. You were taken out.")
        return
    end
    update_contract(ped, ENTITY.GET_ENTITY_COORDS(ped, false), util.current_time_millis())
end)
