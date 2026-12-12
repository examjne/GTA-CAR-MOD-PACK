-- Stand Lua script for GTA V Story Mode.
util.require_natives(1681379138)

local venues = {
    {name = "Sandy Shores Airfield", x = 1436.0, y = 3121.0, z = 40.5, radius = 380, length = 402.3},
    {name = "LSIA", x = -1336.0, y = -3044.0, z = 13.9, radius = 480, length = 402.3},
    {name = "Terminal", x = 873.0, y = -3118.0, z = 5.9, radius = 120, length = 200, heading = 90},
    {name = "Grapeseed", x = 1692.0, y = 4939.0, z = 42.1, radius = 120, length = 200, heading = 55},
}
local ranks = {
    {name = "Street", wins = 0, tune = 8,
        cars = {"sultan", "futo", "gauntlet", "dominator", "penumbra", "ruiner", "baller", "prairie", "buffalo", "felon"}},
    {name = "Pro", wins = 2, tune = 18,
        cars = {"elegy2", "jester", "comet2", "buffalo2", "calico", "remus", "zr350", "euros", "sultan3", "cypher"}},
    {name = "Elite", wins = 5, tune = 30,
        cars = {"zentorno", "turismor", "t20", "banshee2", "growler", "jester4", "comet6", "jugular", "komoda", "italigto"}},
    {name = "Champion", wins = 9, tune = 40,
        cars = {"vagner", "xa21", "nero", "italigtb", "krieger", "emerus", "thrax", "tempesta", "tigon", "osiris"}},
}
local wildcards = {"s95", "ignus", "lm87", "torero2", "weaponizedignus", "virtue", "turismo3",
    "niobe", "stingertt", "le7b", "entity3", "deveste", "champion", "omnis", "futo2"}
local paint = {{255, 92, 55}, {63, 181, 245}, {172, 104, 247}, {204, 239, 70}, {240, 239, 228}, {32, 37, 45}}
local driver_hash = util.joaat("s_m_y_xmech_02")
local horn_mode = util.joaat("HELDDOWN")
local wave_dict, wave_clip = "anim@mp_player_intcelebrationfemale@wave", "wave"
local CHALLENGE_KEY = 0x4A
local CRUISE_STYLE = 786603
local DRAG_STYLE = 16777216 | 1 | 2 | 8 | 32
local white = {r = 0.96, g = 0.97, b = 1, a = 1}
local orange = {r = 1, g = 0.56, b = 0.28, a = 1}
local shadow = {r = 0.02, g = 0.02, b = 0.03, a = 0.85}
local wins, losses, streak, best_streak = 0, 0, 0, 0
local race, rival, result, result_until
local blips, next_rival_search = {}, 0
local max_builds, roaming, wave_requested = false, true, false
local challenge_held = util.is_key_down(CHALLENGE_KEY)
local buffers = {}

local function story_mode()
    return not util.is_session_started() and not util.is_session_transition_active()
        and not NETWORK.NETWORK_IS_SESSION_ACTIVE()
end

local function exists(handle)
    return handle and handle ~= 0 and ENTITY.DOES_ENTITY_EXIST(handle)
end

local function buffer(name, size)
    if not buffers[name] then
        buffers[name] = memory.alloc(size)
    end
    return buffers[name]
end

local function clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

local function heading_delta(target, current)
    return (target - current + 180) % 360 - 180
end

local function horizontal_distance(a, b)
    return math.sqrt((a.x - b.x)^2 + (a.y - b.y)^2)
end

local function point_along(origin, dx, dy, forward, side)
    return {x = origin.x + dx * forward + dy * side, y = origin.y + dy * forward - dx * side, z = origin.z}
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

local function label_pin(blip, name)
    if blip and blip ~= 0 then
        HUD.SET_BLIP_SPRITE(blip, 38)
        HUD.SET_BLIP_COLOUR(blip, 17)
        HUD.BEGIN_TEXT_COMMAND_SET_BLIP_NAME("STRING")
        HUD.ADD_TEXT_COMPONENT_SUBSTRING_PLAYER_NAME(name)
        HUD.END_TEXT_COMMAND_SET_BLIP_NAME(blip)
    end
    return blip
end

local function map_pin(position, name)
    return label_pin(HUD.ADD_BLIP_FOR_COORD(position.x, position.y, position.z), name)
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
    remove_pin(entry.blip)
    remove_pin(entry.finish_blip)
    if exists(entry.driver) then
        entities.delete_by_handle(entry.driver)
    end
    if exists(entry.vehicle) then
        local occupied = PED.GET_VEHICLE_PED_IS_IN(PLAYER.PLAYER_PED_ID(), false) == entry.vehicle
        if occupied then
            VEHICLE.SET_VEHICLE_FULLBEAM(entry.vehicle, false)
            VEHICLE.SET_VEHICLE_BRAKE(entry.vehicle, false)
            ENTITY.FREEZE_ENTITY_POSITION(entry.vehicle, false)
            local handle = buffer("release_vehicle", 4)
            memory.write_int(handle, entry.vehicle)
            ENTITY.SET_VEHICLE_AS_NO_LONGER_NEEDED(handle)
        else
            entities.delete_by_handle(entry.vehicle)
        end
    end
end

local function choose_car(pool)
    local start = math.random(#pool)
    for offset = 0, #pool - 1 do
        local model = pool[(start + offset - 1) % #pool + 1]
        local hash = util.joaat(model)
        if STREAMING.IS_MODEL_IN_CDIMAGE(hash) and VEHICLE.IS_THIS_MODEL_A_CAR(hash) then
            return model, hash
        end
    end
    return "sultan", util.joaat("sultan")
end

local function load_rival(venue, now)
    local index = rank_index()
    local wild = max_builds or streak >= 3
    local model, hash = choose_car(wild and wildcards or ranks[index].cars)
    STREAMING.REQUEST_MODEL(hash)
    STREAMING.REQUEST_MODEL(driver_hash)
    return {venue = venue, index = index, model = model, hash = hash, wild = wild, loading = true,
        deadline = now + 8000, color = paint[math.random(#paint)], trim = paint[math.random(#paint)]}
end

local function customize(entry)
    local vehicle, color, trim = entry.vehicle, entry.color, entry.trim
    local performance = entry.wild and 5 or entry.index
    VEHICLE.SET_VEHICLE_MOD_KIT(vehicle, 0)
    for _, slot in ipairs({0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 23, 25, 27, 28, 48}) do
        local count = VEHICLE.GET_NUM_VEHICLE_MODS(vehicle, slot)
        if count > 0 then
            VEHICLE.SET_VEHICLE_MOD(vehicle, slot, math.random(0, count - 1), false)
        end
    end
    for _, slot in ipairs({11, 12, 13, 15, 16}) do
        local count = VEHICLE.GET_NUM_VEHICLE_MODS(vehicle, slot)
        if count > 0 and performance > 1 then
            local level = entry.wild and count - 1 or math.min(performance - 2, count - 1)
            VEHICLE.SET_VEHICLE_MOD(vehicle, slot, level, false)
        end
    end
    VEHICLE.SET_VEHICLE_CUSTOM_PRIMARY_COLOUR(vehicle, color[1], color[2], color[3])
    VEHICLE.SET_VEHICLE_CUSTOM_SECONDARY_COLOUR(vehicle, trim[1], trim[2], trim[3])
    VEHICLE.SET_VEHICLE_EXTRA_COLOURS(vehicle, math.random(0, 135), math.random(0, 135))
    VEHICLE.TOGGLE_VEHICLE_MOD(vehicle, 18, performance >= 2)
    if performance >= 3 then
        VEHICLE.TOGGLE_VEHICLE_MOD(vehicle, 22, true)
        VEHICLE.SET_VEHICLE_NEON_COLOUR(vehicle, trim[1], trim[2], trim[3])
        for side = 0, 3 do
            VEHICLE.SET_VEHICLE_NEON_ENABLED(vehicle, side, true)
        end
    end
    local plate = (entry.wild and "WILD" or "RIVAL") .. math.random(10, 99)
    VEHICLE.SET_VEHICLE_NUMBER_PLATE_TEXT(vehicle, plate)
    VEHICLE.MODIFY_VEHICLE_TOP_SPEED(vehicle, entry.wild and 48 or ranks[entry.index].tune)
    VEHICLE.SET_VEHICLE_REDUCE_GRIP(vehicle, false)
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
    VEHICLE.SET_VEHICLE_ON_GROUND_PROPERLY(entry.vehicle, 5.0)
    customize(entry)
    VEHICLE.SET_VEHICLE_ENGINE_ON(entry.vehicle, true, true, false)
    PED.SET_PED_KEEP_TASK(entry.driver, true)
    PED.SET_DRIVER_ABILITY(entry.driver, 1.0)
    PED.SET_DRIVER_AGGRESSIVENESS(entry.driver, 0.12)
    return true
end

local function rival_available(entry)
    return entry and not entry.loading and exists(entry.vehicle) and exists(entry.driver)
        and not ENTITY.IS_ENTITY_DEAD(entry.driver, false)
        and VEHICLE.GET_PED_IN_VEHICLE_SEAT(entry.vehicle, -1, false) == entry.driver
        and VEHICLE.IS_VEHICLE_DRIVEABLE(entry.vehicle, false)
end

local function finish_race(message, win)
    if win then
        wins, streak = wins + 1, streak + 1
        best_streak = math.max(streak, best_streak)
    elseif win == false then
        losses, streak = losses + 1, 0
    end
    delete_entry(race)
    race = nil
    local now = util.current_time_millis()
    result, result_until = message, now + 4800
    next_rival_search = now + 8000
    util.toast(message)
end

local function stage_opponent(now)
    remove_pin(race.blip)
    race.blip = nil
    VEHICLE.SET_VEHICLE_FULLBEAM(race.vehicle, false)
    ENTITY.FREEZE_ENTITY_POSITION(race.vehicle, true)
    race.go_at = now + 3300
    race.destination = point_along(race.start, race.dx, race.dy, race.venue.length + 18, race.lane_offset)
    race.finish_blip = map_pin(point_along(race.start, race.dx, race.dy, race.venue.length, 0), "Drag finish")
end

local function lane_available(position, parked)
    if parked then
        local parked_position = ENTITY.GET_ENTITY_COORDS(parked.vehicle, false)
        if horizontal_distance(position, parked_position) < 2.2 and math.abs(position.z - parked_position.z) < 2 then
            return true
        end
    end
    return not VEHICLE.IS_ANY_VEHICLE_NEAR_POINT(position.x, position.y, position.z, 2.35)
end

local function read_road_node(sample, index)
    local coords = buffer("road_pos", 24)
    local direction = buffer("road_heading", 4)
    local lanes = buffer("road_lanes", 4)
    if PATHFIND.GET_NTH_CLOSEST_VEHICLE_NODE_WITH_HEADING(sample.x, sample.y, sample.z, index,
        coords, direction, lanes, 0, 3.0, 6.0) then
        return memory.read_vector3(coords), memory.read_float(direction), memory.read_int(lanes)
    end
end

local function road_course(start, dx, dy, heading, vehicle, parked)
    for _, length in ipairs({220, 145}) do
        for _, side in ipairs({3.9, -3.9, 5.0, -5.0}) do
            local lane = point_along(start, dx, dy, 0, side)
            if lane_available(lane, parked) then
                local clear = true
                for _, fraction in ipairs({0, 0.2, 0.45, 0.7, 1}) do
                    local left = point_along(start, dx, dy, length * fraction, 0)
                    local right = point_along(start, dx, dy, length * fraction, side)
                    local node, direction = read_road_node(right, 1)
                    local confirmed_wrong_way = node and horizontal_distance(node, right) < 2.7
                        and math.abs(node.z - right.z) < 4 and math.abs(heading_delta(direction, heading)) > 95
                    if confirmed_wrong_way or not PATHFIND.IS_POINT_ON_ROAD(left.x, left.y, left.z, vehicle)
                        or not PATHFIND.IS_POINT_ON_ROAD(right.x, right.y, right.z, vehicle) then
                        clear = false
                        break
                    end
                end
                if clear then
                    return {name = "Road challenge", length = length}, lane, side
                end
            end
        end
    end
end

local function driver_car(ped)
    local vehicle = PED.GET_VEHICLE_PED_IS_IN(ped, false)
    if vehicle ~= 0 and VEHICLE.GET_PED_IN_VEHICLE_SEAT(vehicle, -1, false) == ped
        and VEHICLE.IS_THIS_MODEL_A_CAR(ENTITY.GET_ENTITY_MODEL(vehicle)) then
        return vehicle
    end
    return 0
end

local function begin_race(vehicle, venue, parked, now)
    local position = ENTITY.GET_ENTITY_COORDS(vehicle, false)
    local heading = ENTITY.GET_ENTITY_HEADING(vehicle)
    local angle = math.rad(heading)
    local dx, dy = -math.sin(angle), math.cos(angle)
    local lane, side
    if venue then
        side = 4.8
        lane = point_along(position, dx, dy, 0, side)
        if not lane_available(lane, parked) then
            side = -side
            lane = point_along(position, dx, dy, 0, side)
        end
        if not lane_available(lane, parked) then
            return false, "Leave room for the other car beside you."
        end
    else
        venue, lane, side = road_course(position, dx, dy, heading, vehicle, parked)
        if not venue then
            return false, "Use a wider, straighter stretch of road."
        end
    end

    if parked then
        race = parked
    else
        delete_entry(rival)
        race = load_rival(venue, now)
    end
    rival = nil
    race.venue, race.player, race.start, race.heading = venue, vehicle, position, heading
    race.dx, race.dy, race.lane_offset, race.lane = dx, dy, side, lane
    if parked then
        ENTITY.SET_ENTITY_COORDS_NO_OFFSET(race.vehicle, lane.x, lane.y, lane.z, false, false, false)
        ENTITY.SET_ENTITY_HEADING(race.vehicle, heading)
        VEHICLE.SET_VEHICLE_ON_GROUND_PROPERLY(race.vehicle, 5.0)
        stage_opponent(now)
    end
    return true
end

local function challenge()
    if not story_mode() or race then
        return
    end
    local ped = PLAYER.PLAYER_PED_ID()
    local vehicle = driver_car(ped)
    if vehicle == 0 then
        util.toast("Get in the driver's seat of a car to race.")
        return
    end
    local now = util.current_time_millis()
    local position = ENTITY.GET_ENTITY_COORDS(vehicle, false)
    local venue = nearest_venue(position)
    local parked
    if rival_available(rival) and rival.vehicle ~= vehicle then
        local other = ENTITY.GET_ENTITY_COORDS(rival.vehicle, false)
        if horizontal_distance(position, other) < 65 and math.abs(position.z - other.z) < 7 then
            parked = rival
        end
    end
    if parked and not venue then
        parked.accepted_until, parked.retry_at = now + 36000, now
        parked.stage_hint = nil
        TASK.SET_DRIVE_TASK_CRUISE_SPEED(parked.driver, 8.0)
        util.toast("Challenge accepted. Slow down and stop on a clear straight.")
        return
    end
    if not venue then
        util.toast("Wait for a nearby rival or go to a Rival Circuit map marker.")
        return
    end
    if ENTITY.GET_ENTITY_SPEED(vehicle) > 1 then
        util.toast("Stop and aim down a clear straight before staging.")
        return
    end
    local started, reason = begin_race(vehicle, venue, parked, now)
    if not started then
        util.toast(reason)
    end
end

local function progress(entry, position)
    local x, y = position.x - entry.start.x, position.y - entry.start.y
    return x * entry.dx + y * entry.dy, x * entry.dy - y * entry.dx
end

local function drive_to_finish(entry, speed)
    local destination = entry.destination
    TASK.TASK_VEHICLE_DRIVE_TO_COORD(entry.driver, entry.vehicle, destination.x, destination.y, destination.z,
        speed, 0, entry.hash, DRAG_STYLE, 2.5, 250.0)
    TASK.SET_DRIVE_TASK_MAX_CRUISE_SPEED(entry.driver, entry.cruise)
end

local function check_ahead(entry, position, speed, now)
    if entry.probe then
        local hit = buffer("probe_hit", 4)
        local status = SHAPETEST.GET_SHAPE_TEST_RESULT(entry.probe, hit,
            buffer("probe_end", 24), buffer("probe_normal", 24), buffer("probe_entity", 4))
        if status ~= 1 then
            entry.probe = nil
            entry.obstacle = status == 2 and memory.read_int(hit) ~= 0
        end
    end
    if not entry.probe and now >= (entry.next_probe or 0) then
        local heading = ENTITY.GET_ENTITY_FORWARD_VECTOR(entry.vehicle)
        local distance = clamp(11 + speed * 0.85, 14, 49)
        local handle = SHAPETEST.START_SHAPE_TEST_CAPSULE(
            position.x + heading.x * 3.2, position.y + heading.y * 3.2, position.z + 0.72,
            position.x + heading.x * distance, position.y + heading.y * distance, position.z + 0.72,
            0.85, 2 | 4 | 16, entry.vehicle, 7)
        entry.probe = handle ~= 0 and handle or nil
        entry.next_probe = now + 110
    end
    return entry.obstacle
end

local function control_opponent(now, position, along, lateral)
    local vehicle, driver = race.vehicle, race.driver
    local speed = ENTITY.GET_ENTITY_SPEED(vehicle)
    local error = lateral - race.lane_offset
    local correction = math.deg(math.atan(error, 12 + speed * 0.75))
    local heading = ENTITY.GET_ENTITY_HEADING(vehicle)
    local yaw = heading_delta(race.heading + correction, heading)
    local velocity = ENTITY.GET_ENTITY_SPEED_VECTOR(vehicle, false)
    local sideways = velocity.x * race.dy - velocity.y * race.dx
    local obstacle = check_ahead(race, position, speed, now)
    local brake = obstacle == true
    if race.braking ~= brake then
        VEHICLE.SET_VEHICLE_BRAKE(vehicle, brake)
        race.braking = brake
    end

    -- Keep the rival in its lane. Leave obstacle avoidance to the game while braking.
    if not brake and VEHICLE.IS_VEHICLE_ON_ALL_WHEELS(vehicle) then
        local steer = yaw * 0.021 + sideways * 0.024
        local authority = clamp(0.5 - speed * 0.005, 0.21, 0.50)
        VEHICLE.SET_VEHICLE_STEER_BIAS(vehicle, clamp(steer, -authority, authority))
    end
    local bend = math.abs(yaw) * 0.014 + math.abs(error) * 0.12
    local target = brake and 0.5 or race.cruise * clamp(1 - bend, 0.24, 1)
    if not race.last_target or math.abs(target - race.last_target) >= 1.0 then
        TASK.SET_DRIVE_TASK_CRUISE_SPEED(driver, target)
        race.last_target = target
    end

    if along > (race.last_progress or -1) + 1 then
        race.last_progress, race.stalled_since = along, now
    end
    if now - race.stalled_since >= 2000 and speed < 1.5 and not brake and race.retries < 2 then
        race.retries = race.retries + 1
        race.stalled_since = now
        drive_to_finish(race, target)
    end
    return now - race.stalled_since < (brake and 6200 or 4700)
end

local function update_race(ped, now)
    if not exists(race.player) or ENTITY.IS_ENTITY_DEAD(ped, false)
        or VEHICLE.GET_PED_IN_VEHICLE_SEAT(race.player, -1, false) ~= ped then
        finish_race("Race cancelled. You left the driver seat.")
        return
    end
    local driven, lane = progress(race, ENTITY.GET_ENTITY_COORDS(race.player, false))
    if race.loading then
        if now >= race.deadline then
            finish_race("The opponent's model did not load. Try another race.")
        elseif spawn_rival(race, race.lane, race.heading) then
            stage_opponent(now)
        elseif not race.loading then
            finish_race("Couldn't stage the opponent. Try a clear space.")
        else
            draw("STAGING", "Keep your car still.")
        end
        return
    end

    if not rival_available(race)
        or race.rival_health and VEHICLE.GET_VEHICLE_BODY_HEALTH(race.vehicle) < race.rival_health - 150 then
        finish_race("Opponent wrecked. No win awarded.")
        return
    end
    if not race.launched then
        if driven > 3 or driven < -5 or math.abs(lane) > 5 then
            finish_race("False start. Wait for GO.", false)
        elseif now < race.go_at then
            local opponent = race.wild and "MAX BUILD" or ranks[race.index].name
            draw(tostring(math.ceil((race.go_at - now) / 1000)), race.model:upper() .. "  /  " .. opponent)
        else
            race.launched, race.ends_at = now, now + 45000
            race.rival_health = VEHICLE.GET_VEHICLE_BODY_HEALTH(race.vehicle)
            race.stalled_since, race.retries = now, 0
            local estimated = VEHICLE.GET_VEHICLE_ESTIMATED_MAX_SPEED(race.vehicle)
            race.cruise = clamp(estimated, 28, race.wild and 68 or 45 + race.index * 5)
            ENTITY.FREEZE_ENTITY_POSITION(race.vehicle, false)
            drive_to_finish(race, race.cruise)
        end
        return
    end

    local position = ENTITY.GET_ENTITY_COORDS(race.vehicle, false)
    local rival_distance, rival_lane = progress(race, position)
    if math.abs(lane) > 17 or driven < -12 then
        finish_race("You left the drag strip.", false)
    elseif math.abs(rival_lane - race.lane_offset) > 15 then
        finish_race("The rival lost the lane. Race void.")
    elseif driven >= race.venue.length or rival_distance >= race.venue.length then
        local beat_rival = driven >= race.venue.length and driven >= rival_distance
        local elapsed = (now - race.launched) / 1000
        finish_race(("%s  %.2f s"):format(beat_rival and "Drag win" or "Rival wins", elapsed), beat_rival)
    elseif now >= race.ends_at then
        finish_race("Time ran out.", false)
    elseif not control_opponent(now, position, rival_distance, rival_lane) then
        finish_race("The rival's lane is blocked. Race void.")
    else
        local text = now - race.launched < 900 and "GO" or ("%.2f s"):format((now - race.launched) / 1000)
        draw(text, ("%d / %d m   |   Rival %d m"):format(math.max(0, math.floor(driven)),
            math.floor(race.venue.length), math.max(0, math.floor(rival_distance))))
    end
end

local function find_road_spawn(car, position)
    local forward = ENTITY.GET_ENTITY_FORWARD_VECTOR(car)
    local heading = ENTITY.GET_ENTITY_HEADING(car)
    local distance = clamp(32 + ENTITY.GET_ENTITY_SPEED(car) * 2.2, 58, 108)
    for _, offset in ipairs({distance, distance + 22, distance - 20}) do
        local sample = point_along(position, forward.x, forward.y, offset, 0)
        for index = 1, 3 do
            local node, node_heading, lanes = read_road_node(sample, index)
            if node then
                local range = horizontal_distance(node, position)
                if range > 35 and range < 150 and math.abs(node.z - position.z) < 9
                    and math.abs(heading_delta(node_heading, heading)) < 62
                    and not VEHICLE.IS_ANY_VEHICLE_NEAR_POINT(node.x, node.y, node.z, 4.5) then
                    return {x = node.x, y = node.y, z = node.z, heading = node_heading,
                        highway = lanes >= 4}
                end
            end
        end
    end
end

local function signal(entry, now)
    if now < (entry.next_signal or 0) then
        return
    end
    entry.next_signal, entry.flash_until = now + 6500, now + 400
    VEHICLE.START_VEHICLE_HORN(entry.vehicle, 330, horn_mode, false)
    VEHICLE.SET_VEHICLE_FULLBEAM(entry.vehicle, true)
    if not wave_requested then
        STREAMING.REQUEST_ANIM_DICT(wave_dict)
        wave_requested = true
    end
    if STREAMING.HAS_ANIM_DICT_LOADED(wave_dict) then
        TASK.TASK_PLAY_ANIM(entry.driver, wave_dict, wave_clip, 5.0, -5.0, 1300, 48, 1.0, false, false, false)
    end
end

local function retire_rival(now)
    delete_entry(rival)
    rival = nil
    next_rival_search = now + math.random(9000, 18000)
end

local function spawn_encounter(now)
    local entry = rival
    local origin = entry.road or entry.venue
    if now >= entry.deadline then
        retire_rival(now)
        return
    end
    if entry.road and VEHICLE.IS_ANY_VEHICLE_NEAR_POINT(origin.x, origin.y, origin.z, 4.0) then
        return
    end
    if not spawn_rival(entry, origin, origin.heading) then
        if not entry.loading then retire_rival(now) end
        return
    end
    entry.despawn_at = now + 90000
    entry.blip = label_pin(HUD.ADD_BLIP_FOR_ENTITY(entry.vehicle), entry.road and "Roaming rival" or "Parked rival")
    if entry.road then
        local cruise = entry.road.highway and 21.0 or 13.0
        VEHICLE.SET_VEHICLE_FORWARD_SPEED(entry.vehicle, cruise * 0.6)
        TASK.TASK_VEHICLE_DRIVE_WANDER(entry.driver, entry.vehicle, cruise, CRUISE_STYLE)
    end
end

local function update_encounter(position, car, now)
    if rival then
        if rival.loading then
            local origin = rival.road or rival.venue
            if horizontal_distance(position, origin) > 175 then
                retire_rival(now)
            else
                spawn_encounter(now)
            end
            return
        end
        if not rival_available(rival) or now >= rival.despawn_at then
            retire_rival(now)
            return
        end

        local other = ENTITY.GET_ENTITY_COORDS(rival.vehicle, false)
        local range = horizontal_distance(position, other)
        if rival.flash_until and now >= rival.flash_until then
            VEHICLE.SET_VEHICLE_FULLBEAM(rival.vehicle, false)
            rival.flash_until = nil
        end
        if range > (rival.accepted_until and 310 or 190) then
            retire_rival(now)
        elseif rival.accepted_until then
            if now >= rival.accepted_until then
                util.toast("The rival moved on. Watch for another challenge.")
                retire_rival(now)
            elseif car ~= 0 and range < 120 and math.abs(position.z - other.z) < 7
                and ENTITY.GET_ENTITY_SPEED(car) <= 1 and now >= rival.retry_at then
                local entry = rival
                entry.retry_at = now + 1200
                local started, reason = begin_race(car, nil, entry, now)
                if not started then entry.stage_hint = reason end
            else
                draw("RIVAL CHALLENGE", rival.stage_hint or "Stop on a clear straight to stage.")
            end
        elseif car ~= 0 and range < 48 and math.abs(position.z - other.z) < 7 then
            signal(rival, now)
            draw(rival.road and "RIVAL SIGNALING" or "RIVAL NEARBY",
                rival.model:upper() .. "  /  Press J to challenge")
        end
        return
    end

    if now < next_rival_search then
        return
    end
    next_rival_search = now + 1400
    for _, venue in ipairs(venues) do
        if venue.heading and horizontal_distance(position, venue) < 85 and math.abs(position.z - venue.z) < 10 then
            rival = load_rival(venue, now)
            return
        end
    end
    if roaming and car ~= 0 and ENTITY.GET_ENTITY_SPEED(car) >= 5 then
        local road = find_road_spawn(car, position)
        if road then
            rival = load_rival(nil, now)
            rival.road = road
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
    if wave_requested then
        STREAMING.REMOVE_ANIM_DICT(wave_dict)
        wave_requested = false
    end
end

local root = menu.list(menu.my_root(), "Rival Circuit", {}, "Story Mode drag races and roaming rivals")
menu.action(root, "Stage drag race", {"rivalstage"}, "Challenge a nearby rival or stage at a marked venue. Default: J.", challenge)
menu.action(root, "Look for a rival", {"rivalfind"}, "Check the road ahead for a roaming rival.", function()
    if not story_mode() or race or rival then
        return
    end
    if not roaming then
        util.toast("Enable Roaming rivals to find road challenges.")
        return
    end
    next_rival_search = 0
    util.toast("Looking for a rival. Keep driving.")
end)
menu.action(root, "Cancel race", {"rivalcancel"}, "Remove the staged opponent and finish marker.", function()
    if race then
        finish_race("Race cancelled.")
    elseif rival and rival.accepted_until then
        retire_rival(util.current_time_millis())
    end
end)
menu.toggle(root, "Roaming rivals", {}, "Find challengers on city roads, highways, and country roads.", function(value)
    roaming = value
    if not value and rival and rival.road then
        retire_rival(util.current_time_millis())
    end
end, true)
menu.toggle(root, "Max-build rivals", {}, "Use the wildcard car pool and max performance mods at any rank.", function(value)
    max_builds = value
end, false)
menu.action(root, "Tournament standings", {"rivalstandings"}, "View your rank, wins, losses, and streak.", function()
    util.toast(("%s rank  |  %d W / %d L  |  Streak %d, best %d"):format(
        ranks[rank_index()].name, wins, losses, streak, best_streak))
end)

util.on_stop(function()
    cleanup()
    for _, pointer in pairs(buffers) do
        memory.free(pointer)
    end
end)
util.create_tick_handler(function()
    local held = util.is_key_down(CHALLENGE_KEY)
    local pressed = held and not challenge_held
    challenge_held = held
    if not story_mode() then
        cleanup()
        return
    end
    if #blips == 0 then
        for _, venue in ipairs(venues) do
            blips[#blips + 1] = map_pin(venue, "Rival Circuit: " .. venue.name)
        end
    end
    if HUD.IS_PAUSE_MENU_ACTIVE() then
        return
    end
    if pressed and not menu.is_open() then
        challenge()
    end
    local now = util.current_time_millis()
    local ped = PLAYER.PLAYER_PED_ID()
    if race then
        update_race(ped, now)
    elseif result and now < result_until then
        draw(result, ("%s rank   %d W / %d L   |   %d streak"):format(ranks[rank_index()].name, wins, losses, streak))
    else
        update_encounter(ENTITY.GET_ENTITY_COORDS(ped, false), driver_car(ped), now)
    end
end)
