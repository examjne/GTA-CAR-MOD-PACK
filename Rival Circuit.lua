-- Stand Lua script for GTA V Story Mode.
util.require_natives(1681379138)

local venues = {
    {name = "Sandy Shores Airfield", x = 1436.0, y = 3121.0, z = 40.5, radius = 380, length = 402.3},
    {name = "LSIA", x = -1336.0, y = -3044.0, z = 13.9, radius = 480, length = 402.3},
    {name = "Terminal", x = 873.0, y = -3118.0, z = 5.9, radius = 120, length = 200, heading = 90},
    {name = "Grapeseed", x = 1692.0, y = 4939.0, z = 42.1, radius = 120, length = 200, heading = 55},
}
local ranks = {
    {name = "Street", wins = 0, cars = {"sultan", "futo", "gauntlet", "dominator"}, tune = 8},
    {name = "Pro", wins = 2, cars = {"elegy2", "jester", "comet2", "buffalo2"}, tune = 18},
    {name = "Elite", wins = 5, cars = {"zentorno", "turismor", "t20", "banshee2"}, tune = 30},
    {name = "Champion", wins = 9, cars = {"vagner", "xa21", "nero", "italigtb"}, tune = 42},
}
local paint = {{255, 92, 55}, {63, 181, 245}, {172, 104, 247}, {204, 239, 70}, {240, 239, 228}}
local driver_hash = util.joaat("s_m_y_xmech_02")
local white = {r = 0.96, g = 0.97, b = 1, a = 1}
local orange = {r = 1, g = 0.56, b = 0.28, a = 1}
local shadow = {r = 0.02, g = 0.02, b = 0.03, a = 0.85}
local wins, losses, blips = 0, 0, {}
local race, rival, result, result_until
local next_rival_search = 0

local function story_mode()
    return not util.is_session_started() and not util.is_session_transition_active()
        and not NETWORK.NETWORK_IS_SESSION_ACTIVE()
end

local function exists(handle)
    return handle and handle ~= 0 and ENTITY.DOES_ENTITY_EXIST(handle)
end

local function horizontal_distance(a, b)
    return math.sqrt((a.x - b.x)^2 + (a.y - b.y)^2)
end

local function rank_index()
    for index = #ranks, 1, -1 do
        if wins >= ranks[index].wins then
            return index
        end
    end
end

local function nearest_venue(position)
    local closest, distance = nil, math.huge
    for _, venue in ipairs(venues) do
        local range = horizontal_distance(position, venue)
        if range < venue.radius and math.abs(position.z - venue.z) < 15 and range < distance then
            closest, distance = venue, range
        end
    end
    return closest
end

local function map_pin(position, name, sprite)
    local blip = HUD.ADD_BLIP_FOR_COORD(position.x, position.y, position.z)
    if blip ~= 0 then
        HUD.SET_BLIP_SPRITE(blip, sprite)
        HUD.SET_BLIP_COLOUR(blip, 17)
        HUD.BEGIN_TEXT_COMMAND_SET_BLIP_NAME("STRING")
        HUD.ADD_TEXT_COMPONENT_SUBSTRING_PLAYER_NAME(name)
        HUD.END_TEXT_COMMAND_SET_BLIP_NAME(blip)
    end
    return blip
end

local function remove_pin(blip)
    if blip and blip ~= 0 then
        util.remove_blip(blip)
    end
end

local function draw(title, detail)
    directx.draw_text(0.047, 0.146, title, 0, 0.94, shadow, false)
    directx.draw_text(0.046, 0.144, title, 0, 0.94, orange, false)
    directx.draw_text(0.047, 0.186, detail, 0, 0.60, shadow, false)
    directx.draw_text(0.046, 0.184, detail, 0, 0.60, white, false)
end

local function release_models(entry)
    if entry.loading then
        STREAMING.SET_MODEL_AS_NO_LONGER_NEEDED(entry.hash)
        STREAMING.SET_MODEL_AS_NO_LONGER_NEEDED(driver_hash)
        entry.loading = false
    end
end

local function delete_entry(entry)
    if not entry then
        return
    end
    release_models(entry)
    remove_pin(entry.finish_blip)
    if exists(entry.driver) then
        entities.delete_by_handle(entry.driver)
    end
    if exists(entry.vehicle) then
        entities.delete_by_handle(entry.vehicle)
    end
end

local function load_rival(venue, now)
    local index = rank_index()
    local profile = ranks[index]
    local model = profile.cars[math.random(#profile.cars)]
    local hash = util.joaat(model)
    if not STREAMING.IS_MODEL_IN_CDIMAGE(hash) then
        model, hash = "sultan", util.joaat("sultan")
    end
    STREAMING.REQUEST_MODEL(hash)
    STREAMING.REQUEST_MODEL(driver_hash)
    return {venue = venue, index = index, model = model, hash = hash, loading = true,
        deadline = now + 8000, color = paint[math.random(#paint)]}
end

local function spawn_rival(entry, position, heading)
    if not STREAMING.HAS_MODEL_LOADED(entry.hash) or not STREAMING.HAS_MODEL_LOADED(driver_hash) then
        return false
    end
    entry.vehicle = VEHICLE.CREATE_VEHICLE(entry.hash, position.x, position.y, position.z, heading, false, true, false)
    if entry.vehicle == 0 then
        release_models(entry)
        return false
    end
    entry.driver = PED.CREATE_PED_INSIDE_VEHICLE(entry.vehicle, 26, driver_hash, -1, false, true)
    release_models(entry)
    if entry.driver == 0 then
        return false
    end

    local vehicle, color = entry.vehicle, entry.color
    VEHICLE.SET_VEHICLE_ON_GROUND_PROPERLY(vehicle, 5.0)
    VEHICLE.SET_VEHICLE_MOD_KIT(vehicle, 0)
    for _, slot in ipairs({0, 1, 2, 3, 7, 11, 13, 23}) do
        local count = VEHICLE.GET_NUM_VEHICLE_MODS(vehicle, slot)
        if count > 0 then
            local mod = (slot == 11 or slot == 13) and math.min(entry.index - 1, count - 1)
                or math.random(0, count - 1)
            VEHICLE.SET_VEHICLE_MOD(vehicle, slot, mod, false)
        end
    end
    VEHICLE.TOGGLE_VEHICLE_MOD(vehicle, 18, entry.index >= 2)
    VEHICLE.SET_VEHICLE_CUSTOM_PRIMARY_COLOUR(vehicle, color[1], color[2], color[3])
    VEHICLE.SET_VEHICLE_NUMBER_PLATE_TEXT(vehicle, "RIVAL" .. entry.index)
    VEHICLE.MODIFY_VEHICLE_TOP_SPEED(vehicle, ranks[entry.index].tune)
    VEHICLE.SET_VEHICLE_ENGINE_ON(vehicle, true, true, false)
    PED.SET_PED_KEEP_TASK(entry.driver, true)
    return true
end

local function finish_race(message, win)
    if win ~= nil then
        if win then
            wins = wins + 1
        else
            losses = losses + 1
        end
    end
    delete_entry(race)
    race = nil
    result, result_until = message, util.current_time_millis() + 4800
    util.toast(message)
end

local function stage_opponent(now)
    ENTITY.FREEZE_ENTITY_POSITION(race.vehicle, true)
    race.go_at = now + 3300
    local finish = {x = race.start.x + race.dx * race.venue.length,
        y = race.start.y + race.dy * race.venue.length, z = race.start.z}
    race.finish_blip = map_pin(finish, "Drag finish", 38)
end

local function begin_race()
    if not story_mode() or race then
        return
    end
    local ped = PLAYER.PLAYER_PED_ID()
    local vehicle = PED.GET_VEHICLE_PED_IS_IN(ped, false)
    local position = ENTITY.GET_ENTITY_COORDS(ped, false)
    local venue = nearest_venue(position)
    if not venue then
        util.toast("Go to a Rival Circuit marker to start a race.")
        return
    end
    if vehicle == 0 or VEHICLE.GET_PED_IN_VEHICLE_SEAT(vehicle, -1, false) ~= ped
        or not VEHICLE.IS_THIS_MODEL_A_CAR(ENTITY.GET_ENTITY_MODEL(vehicle)) then
        util.toast("Bring a car and get in the driver seat.")
        return
    end
    if ENTITY.GET_ENTITY_SPEED(vehicle) > 1 then
        util.toast("Stop and point your car down a clear straight before staging.")
        return
    end

    local now = util.current_time_millis()
    local use_parked_rival = rival and rival.venue == venue and not rival.loading
        and exists(rival.vehicle) and exists(rival.driver) and rival.vehicle ~= vehicle
        and VEHICLE.GET_PED_IN_VEHICLE_SEAT(rival.vehicle, -1, false) == rival.driver
        and horizontal_distance(position, ENTITY.GET_ENTITY_COORDS(rival.vehicle, false)) < 40
    if use_parked_rival then
        race = rival
    else
        delete_entry(rival)
        race = load_rival(venue, now)
    end
    rival = nil
    race.player = vehicle
    race.start = ENTITY.GET_ENTITY_COORDS(vehicle, false)
    race.heading = ENTITY.GET_ENTITY_HEADING(vehicle)
    local angle = math.rad(race.heading)
    race.dx, race.dy = -math.sin(angle), math.cos(angle)
    race.lane = {x = race.start.x + race.dy * 4.8, y = race.start.y - race.dx * 4.8, z = race.start.z}
    if use_parked_rival then
        ENTITY.SET_ENTITY_COORDS_NO_OFFSET(race.vehicle, race.lane.x, race.lane.y, race.lane.z, false, false, false)
        ENTITY.SET_ENTITY_HEADING(race.vehicle, race.heading)
        VEHICLE.SET_VEHICLE_ON_GROUND_PROPERLY(race.vehicle, 5.0)
        stage_opponent(now)
    end
end

local function progress(vehicle)
    local position = ENTITY.GET_ENTITY_COORDS(vehicle, false)
    local x, y = position.x - race.start.x, position.y - race.start.y
    return x * race.dx + y * race.dy, x * race.dy - y * race.dx
end

local function update_race(ped, now)
    if not exists(race.player) or ENTITY.IS_ENTITY_DEAD(ped, false)
        or VEHICLE.GET_PED_IN_VEHICLE_SEAT(race.player, -1, false) ~= ped then
        finish_race("Race cancelled. You left the driver seat.")
        return
    end
    local driven, lane = progress(race.player)
    if race.loading then
        if now >= race.deadline then
            finish_race("The opponent's model did not load.")
        elseif spawn_rival(race, race.lane, race.heading) then
            stage_opponent(now)
        elseif not race.loading then
            finish_race("Couldn't stage the opponent. Try a clear space.")
        else
            draw("STAGING", "Keep your car still.")
        end
        return
    end

    if not exists(race.vehicle) or not exists(race.driver) or ENTITY.IS_ENTITY_DEAD(race.driver, false)
        or not VEHICLE.IS_VEHICLE_DRIVEABLE(race.vehicle, false)
        or race.rival_health and VEHICLE.GET_VEHICLE_BODY_HEALTH(race.vehicle) < race.rival_health - 150 then
        finish_race("Opponent wrecked. No win awarded.")
        return
    end
    if not race.launched then
        if driven > 3 or driven < -5 or math.abs(lane) > 5 then
            finish_race("False start. Wait for GO.", false)
        elseif now < race.go_at then
            draw(tostring(math.ceil((race.go_at - now) / 1000)), race.model:upper() .. "  /  " .. ranks[race.index].name)
        else
            race.launched, race.ends_at = now, now + 45000
            race.rival_health = VEHICLE.GET_VEHICLE_BODY_HEALTH(race.vehicle)
            ENTITY.FREEZE_ENTITY_POSITION(race.vehicle, false)
            TASK.TASK_VEHICLE_TEMP_ACTION(race.driver, race.vehicle, 23, 45000)
        end
        return
    end

    local rival_distance, rival_lane = progress(race.vehicle)
    if math.abs(lane) > 20 or driven < -12 then
        finish_race("You left the drag strip.", false)
    elseif math.abs(rival_lane - 4.8) > 22 then
        finish_race("The rival left the strip. Race void.")
    elseif driven >= race.venue.length or rival_distance >= race.venue.length then
        local beat_rival = driven >= race.venue.length and driven >= rival_distance
        local elapsed = (now - race.launched) / 1000
        finish_race(("%s  %.2f s"):format(beat_rival and "Drag win" or "Rival wins", elapsed), beat_rival)
    elseif now >= race.ends_at then
        finish_race("Time ran out.", false)
    else
        local text = now - race.launched < 900 and "GO" or ("%.2f s"):format((now - race.launched) / 1000)
        draw(text, ("%d / %d m   |   Rival %d m"):format(math.max(0, math.floor(driven)),
            math.floor(race.venue.length), math.max(0, math.floor(rival_distance))))
    end
end

local function update_parked_rival(position, now)
    if rival then
        if horizontal_distance(position, rival.venue) > 170
            or (not rival.loading and (not exists(rival.vehicle) or not exists(rival.driver)
                or ENTITY.IS_ENTITY_DEAD(rival.driver, false)
                or not VEHICLE.IS_VEHICLE_DRIVEABLE(rival.vehicle, false))) then
            delete_entry(rival)
            rival = nil
            next_rival_search = now + 12000
        elseif rival.loading then
            if now >= rival.deadline or (not spawn_rival(rival, rival.venue, rival.venue.heading) and not rival.loading) then
                delete_entry(rival)
                rival = nil
                next_rival_search = now + 12000
            end
        elseif horizontal_distance(position, ENTITY.GET_ENTITY_COORDS(rival.vehicle, false)) < 35 then
            draw("RIVAL NEARBY", rival.model:upper() .. "  /  Stop in your car and choose Stage drag race")
        end
        return
    end
    if now < next_rival_search then
        return
    end
    next_rival_search = now + 800
    for _, venue in ipairs(venues) do
        if venue.heading and horizontal_distance(position, venue) < 85 and math.abs(position.z - venue.z) < 10 then
            rival = load_rival(venue, now)
            return
        end
    end
end

local function cleanup()
    delete_entry(race)
    delete_entry(rival)
    race, rival, result = nil, nil, nil
    for _, blip in ipairs(blips) do
        remove_pin(blip)
    end
    blips = {}
end

local root = menu.list(menu.my_root(), "Rival Circuit", {}, "Story Mode NPC drag races and rival meets")
menu.action(root, "Stage drag race", {"rivalstage"}, "Stop near a race marker and aim down a clear straight.", begin_race)
menu.action(root, "Cancel race", {"rivalcancel"}, "Remove the staged opponent and finish marker.", function()
    if race then finish_race("Race cancelled.") end
end)
menu.action(root, "Tournament standings", {"rivalstandings"}, "View your rank, wins, and losses for this session.", function()
    util.toast(("%s rank  |  %d wins  %d losses"):format(ranks[rank_index()].name, wins, losses))
end)

util.on_stop(cleanup)
util.create_tick_handler(function()
    if not story_mode() then
        cleanup()
        return
    end
    if #blips == 0 then
        for _, venue in ipairs(venues) do
            blips[#blips + 1] = map_pin(venue, "Rival Circuit: " .. venue.name, 38)
        end
    end
    if HUD.IS_PAUSE_MENU_ACTIVE() then
        return
    end
    local now = util.current_time_millis()
    local ped = PLAYER.PLAYER_PED_ID()
    if race then
        update_race(ped, now)
    elseif result and now < result_until then
        draw(result, ("%s rank   %d W / %d L"):format(ranks[rank_index()].name, wins, losses))
    else
        update_parked_rival(ENTITY.GET_ENTITY_COORDS(ped, false), now)
    end
end)
