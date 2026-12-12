-- Stand Lua script. Night drag tournaments with local Story Mode NPCs.
util.require_natives(1681379138)

local VERSION = "1.4"

-- Sandy Shores 28L/11R centerline, oriented east for the drag strip.
local CENTER = {x = 1319.28, y = 3146.99, z = 40.55}
local SHOW_CENTER = {x = 1336.32, y = 3083.85, z = 40.55}
local HEADING, DISTANCE = 285.077, 402.3
local DX, DY = -math.sin(math.rad(HEADING)), math.cos(math.rad(HEADING))
local PLAYER_LANE, RIVAL_LANE, FINISH_HALF_WIDTH = -3.65, 3.65, 26
local OPEN_HOUR, CLOSE_HOUR = 20, 4
local STAGE_KEY = 0x4A
local driver_hash = util.joaat("s_m_y_xmech_02")
local spectator_hash = util.joaat("a_m_y_hipster_02")
local fallback_hash = util.joaat("elegy2")
local seat_animations = {
    {dict = "anim@heists@fleeca_bank@ig_7_jetski_owner", clip = "owner_idle"},
    {dict = "timetable@jimmy@mics3_ig_15@", clip = "mics3_15_base_jimmy"},
}
local cheer_dict, cheer_clip = "amb@world_human_cheering@male_a", "base"
local driveby_weapon = util.joaat("WEAPON_MICROSMG")
local driveby_pattern = util.joaat("FIRING_PATTERN_BURST_FIRE_DRIVEBY")
local paint = {{255, 92, 55}, {63, 181, 245}, {172, 104, 247}, {204, 239, 70}, {240, 239, 228}, {32, 37, 45}}
local car_pools = {
    {"calico", "remus", "zr350", "jester4", "cypher", "sultan3", "elegy2", "buffalo4"},
    {"zentorno", "comet6", "jugular", "italigto", "vagner", "xa21", "growler", "thrax"},
    {"krieger", "emerus", "s95", "ignus", "torero2", "deveste", "virtue", "entity3"},
    {"lm87", "turismo3", "niobe", "stingertt", "weaponizedignus", "tezeract", "thrax", "champion"},
}
local scenarios = {"WORLD_HUMAN_CHEERING", "WORLD_HUMAN_DRINKING", "WORLD_HUMAN_SMOKING", "WORLD_HUMAN_LEANING"}
local round_names = {[8] = "Quarterfinal", [4] = "Semifinal", [2] = "Final"}
local player_entry = {name = "You"}
local white = {r = 0.96, g = 0.97, b = 1, a = 1}
local orange = {r = 1, g = 0.56, b = 0.28, a = 1}
local shadow = {r = 0.02, g = 0.02, b = 0.03, a = 0.85}
local meet, bracket, race, map_blip
local defeated_rival, pending_payback, pursuit
local payback_enabled = true
local result, result_until
local wins, losses, titles, streak = 0, 0, 0, 0
local chaos, stage_held = false, util.is_key_down(STAGE_KEY)
local buffers = {}

local function course_point(along, side)
    local distance = along - 205
    return {x = CENTER.x + DX * distance + DY * side,
        y = CENTER.y + DY * distance - DX * side, z = CENTER.z}
end

local function show_point(along, side)
    local distance = along - 184
    return {x = SHOW_CENTER.x + DX * distance + DY * side,
        y = SHOW_CENTER.y + DY * distance - DX * side, z = SHOW_CENTER.z}
end

local launch = course_point(0, 0)
local meet_point = show_point(28, 0)
local finish_line = course_point(DISTANCE, 0)

local function story_mode()
    return not util.is_session_started() and not util.is_session_transition_active()
        and not NETWORK.NETWORK_IS_SESSION_ACTIVE()
end

local function event_open()
    local hour = CLOCK.GET_CLOCK_HOURS()
    return hour >= OPEN_HOUR or hour < CLOSE_HOUR
end

local function clamp(n, low, high)
    return math.max(low, math.min(n, high))
end

local function near(a, b, radius)
    return (a.x - b.x)^2 + (a.y - b.y)^2 < radius^2 and math.abs(a.z - b.z) < 15
end

local function exists(handle)
    return handle and handle ~= 0 and ENTITY.DOES_ENTITY_EXIST(handle)
end

local function remove_pin(blip)
    if blip and blip ~= 0 then
        util.remove_blip(blip)
    end
end

local function dispose(handle)
    if exists(handle) then
        entities.delete_by_handle(handle)
    end
end

local function buffer(name, size)
    if not buffers[name] then buffers[name] = memory.alloc(size) end
    return buffers[name]
end

local function driver_car(ped)
    local car = PED.GET_VEHICLE_PED_IS_IN(ped, false)
    if car ~= 0 and VEHICLE.GET_PED_IN_VEHICLE_SEAT(car, -1, false) == ped
        and VEHICLE.IS_THIS_MODEL_A_CAR(ENTITY.GET_ENTITY_MODEL(car)) then
        return car
    end
    return 0
end

local function map_pin(position, name, colour)
    local blip = HUD.ADD_BLIP_FOR_COORD(position.x, position.y, position.z)
    if blip ~= 0 then
        HUD.SET_BLIP_SPRITE(blip, 38)
        HUD.SET_BLIP_COLOUR(blip, colour)
        HUD.BEGIN_TEXT_COMMAND_SET_BLIP_NAME("STRING")
        HUD.ADD_TEXT_COMPONENT_SUBSTRING_PLAYER_NAME(name)
        HUD.END_TEXT_COMMAND_SET_BLIP_NAME(blip)
    end
    return blip
end

local function draw(title, detail)
    directx.draw_text(0.047, 0.146, title, 0, 0.94, shadow, false)
    directx.draw_text(0.046, 0.144, title, 0, 0.94, orange, false)
    directx.draw_text(0.047, 0.186, detail, 0, 0.61, shadow, false)
    directx.draw_text(0.046, 0.184, detail, 0, 0.61, white, false)
end

local function choose_entry(index, tier)
    local pool = car_pools[tier]
    local first = math.random(#pool)
    local model, hash = "elegy2", fallback_hash
    for offset = 0, #pool - 1 do
        local candidate = pool[(first + offset - 1) % #pool + 1]
        local candidate_hash = util.joaat(candidate)
        if STREAMING.IS_MODEL_IN_CDIMAGE(candidate_hash) and VEHICLE.IS_THIS_MODEL_A_CAR(candidate_hash) then
            model, hash = candidate, candidate_hash
            break
        end
    end
    return {index = index, tier = tier, name = model:upper(), hash = hash,
        color = paint[math.random(#paint)], trim = paint[math.random(#paint)],
        plate = ("ND%02d%02d"):format(index, math.random(10, 99)), style = math.random(1000)}
end

local function tune_car(car, entry)
    local color, trim = entry.color, entry.trim
    local max_build = entry.tier >= 3
    VEHICLE.SET_VEHICLE_MOD_KIT(car, 0)
    for _, slot in ipairs({0, 1, 2, 3, 4, 7, 8, 10, 23, 48}) do
        local count = VEHICLE.GET_NUM_VEHICLE_MODS(car, slot)
        if count > 0 then
            VEHICLE.SET_VEHICLE_MOD(car, slot, (entry.style + slot * 7) % count, false)
        end
    end
    for _, slot in ipairs({11, 12, 13, 15, 16}) do
        local count = VEHICLE.GET_NUM_VEHICLE_MODS(car, slot)
        if count > 0 then
            VEHICLE.SET_VEHICLE_MOD(car, slot, max_build and count - 1 or math.min(entry.tier - 1, count - 1), false)
        end
    end
    VEHICLE.TOGGLE_VEHICLE_MOD(car, 18, true)
    VEHICLE.TOGGLE_VEHICLE_MOD(car, 22, true)
    VEHICLE.SET_VEHICLE_CUSTOM_PRIMARY_COLOUR(car, color[1], color[2], color[3])
    VEHICLE.SET_VEHICLE_CUSTOM_SECONDARY_COLOUR(car, trim[1], trim[2], trim[3])
    VEHICLE.SET_VEHICLE_NEON_COLOUR(car, trim[1], trim[2], trim[3])
    for side = 0, 3 do
        VEHICLE.SET_VEHICLE_NEON_ENABLED(car, side, true)
    end
    VEHICLE.SET_VEHICLE_NUMBER_PLATE_TEXT(car, entry.plate)
end

local function make_car(entry, position, heading)
    local car = VEHICLE.CREATE_VEHICLE(entry.hash, position.x, position.y, position.z + 0.2,
        heading, false, true, false)
    if car ~= 0 then
        VEHICLE.SET_VEHICLE_ON_GROUND_PROPERLY(car, 5.0)
        tune_car(car, entry)
    end
    return car
end

local function request_model(hash)
    if not meet.models[hash] then
        STREAMING.REQUEST_MODEL(hash)
        meet.models[hash] = true
    end
end

local function open_meet(now)
    meet = {entrants = {}, slots = {}, models = {}, next_slot = 1, next_spawn = now,
        spawn_deadline = now + 11000}
    local raise = (chaos or titles > 0 or streak >= 3) and 1 or 0
    for index, tier in ipairs({2, 2, 2, 3, 3, 4, 4}) do
        local entry = choose_entry(index, math.min(4, tier + raise))
        meet.entrants[index] = entry
        request_model(entry.hash)
    end
    request_model(fallback_hash)
    request_model(driver_hash)
    request_model(spectator_hash)
    for _, animation in ipairs(seat_animations) do STREAMING.REQUEST_ANIM_DICT(animation.dict) end
    STREAMING.REQUEST_ANIM_DICT(cheer_dict)
    STREAMING.REQUEST_COLLISION_AT_COORD(meet_point.x, meet_point.y, meet_point.z)
end

local function ground_z(point)
    local output = buffer("ground", 4)
    if MISC.GET_GROUND_Z_FOR_3D_COORD(point.x, point.y, point.z + 8, output, true, false) then
        local height = memory.read_float(output)
        if math.abs(height - point.z) < 4 then
            return height
        end
    end
end

local function parking_spot(index)
    local along = (index - 1) * 9
    for _, side in ipairs({0, 3.0, -3.0}) do
        local spot = show_point(along, side)
        local low, high = math.huge, -math.huge
        local supports = {{0, 0}, {-2, -1.12}, {-2, 1.12}, {2, -1.12}, {2, 1.12}}
        for _, offset in ipairs(supports) do
            local height = ground_z(show_point(along + offset[1], side + offset[2]))
            if not height then
                high = math.huge
                break
            end
            low, high = math.min(low, height), math.max(high, height)
        end
        if high - low <= 0.38 and high < math.huge
            and not VEHICLE.IS_ANY_VEHICLE_NEAR_POINT(spot.x, spot.y, high, 2.8) then
            spot.z = high
            return spot
        end
    end
end

local function new_spectator(position, heading, model)
    local ped = PED.CREATE_PED(26, model, position.x, position.y, position.z, heading, false, true)
    if ped ~= 0 then
        PED.SET_BLOCKING_OF_NON_TEMPORARY_EVENTS(ped, true)
    end
    return ped
end

local function seat_on_car(car)
    local animation
    for _, candidate in ipairs(seat_animations) do
        if STREAMING.HAS_ANIM_DICT_LOADED(candidate.dict) then
            animation = candidate
            break
        end
    end
    if not animation then return nil end

    local forward, height = 1.38, 0.67
    local bonnet = ENTITY.GET_ENTITY_BONE_INDEX_BY_NAME(car, "bonnet")
    if bonnet >= 0 then
        local bone = ENTITY.GET_WORLD_POSITION_OF_ENTITY_BONE(car, bonnet)
        local offset = ENTITY.GET_OFFSET_FROM_ENTITY_GIVEN_WORLD_COORDS(car, bone.x, bone.y, bone.z)
        forward = clamp(offset.y, 0.80, 1.72)
        height = clamp(offset.z + 0.06, 0.24, 0.86)
    end
    local position = ENTITY.GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS(car, 0, forward, height)
    local ped = new_spectator(position, ENTITY.GET_ENTITY_HEADING(car), driver_hash)
    if ped == 0 then return nil end

    ENTITY.ATTACH_ENTITY_TO_ENTITY(ped, car, -1, 0, forward, height,
        0, 0, 0, false, false, false, true, 2, true, 0)
    if not ENTITY.IS_ENTITY_ATTACHED_TO_ENTITY(ped, car) then
        -- The display car is already frozen. Keep the seat on its hood until the car is removed.
        ENTITY.SET_ENTITY_COLLISION(ped, false, false)
        ENTITY.SET_ENTITY_COORDS_NO_OFFSET(ped, position.x, position.y, position.z, false, false, false)
        ENTITY.FREEZE_ENTITY_POSITION(ped, true)
    end
    TASK.TASK_PLAY_ANIM(ped, animation.dict, animation.clip, 4.0, -4.0, -1, 1, 1.0, false, false, false)
    return ped
end

local function act_spectator(ped, scenario)
    if scenario == "WORLD_HUMAN_CHEERING" and STREAMING.HAS_ANIM_DICT_LOADED(cheer_dict) then
        TASK.TASK_PLAY_ANIM(ped, cheer_dict, cheer_clip, 5.0, -4.0, -1, 1, 1.0, false, false, false)
    else
        TASK.TASK_START_SCENARIO_IN_PLACE(ped, scenario, 0, true)
    end
end

local function spawn_slot(index, entry, position, now)
    local heading = (HEADING + 180) % 360
    local slot = {spectators = {}, ready_at = now + 420, settle_until = now + 2700, seat_until = now + 8500}
    meet.slots[index] = slot
    if not entry.taken and position then
        slot.car = make_car(entry, position, heading)
        if exists(slot.car) then
            VEHICLE.SET_VEHICLE_HANDBRAKE(slot.car, true)
            VEHICLE.SET_VEHICLE_DOORS_LOCKED(slot.car, 2)
            VEHICLE.SET_VEHICLE_LIGHTS(slot.car, 2)
        end
    end

    for spectator = 1, 2 do
        local spot = show_point((index - 1) * 9 + (spectator == 1 and -2.45 or 2.45), -5.8)
        local z = ground_z(spot)
        if z then
            spot.z = z + 0.05
            local model = STREAMING.HAS_MODEL_LOADED(spectator_hash) and spectator_hash or driver_hash
            local face = math.deg(math.atan(spot.x - launch.x, launch.y - spot.y)) % 360
            local ped = new_spectator(spot, face, model)
            if ped ~= 0 then
                local scenario = scenarios[(index + spectator - 2) % #scenarios + 1]
                slot.spectators[#slot.spectators + 1] = {ped = ped, scenario = scenario}
                act_spectator(ped, scenario)
            end
        end
    end
end

local function crowd_reaction(now)
    if not meet then return end
    meet.cheer_until = now + 4200
    local voices = 0
    for index, slot in pairs(meet.slots) do
        for j, spectator in ipairs(slot.spectators) do
            if (index + j) % 3 ~= 0 and exists(spectator.ped) and not ENTITY.IS_ENTITY_DEAD(spectator.ped, false) then
                TASK.CLEAR_PED_TASKS(spectator.ped)
                act_spectator(spectator.ped, "WORLD_HUMAN_CHEERING")
                if voices < 3 then
                    AUDIO.PLAY_PED_AMBIENT_SPEECH_NATIVE(spectator.ped, "GENERIC_CHEER", "SPEECH_PARAMS_SHOUTED", 0)
                    voices = voices + 1
                end
            end
        end
    end
end

local function update_meet(now)
    for _, slot in pairs(meet.slots) do
        if slot.perched and not exists(slot.car) then
            dispose(slot.perched)
            slot.perched = nil
        end
        if slot.ready_at and now >= slot.ready_at then
            slot.ready_at = nil
            if exists(slot.car) then
                local rotation = ENTITY.GET_ENTITY_ROTATION(slot.car, 2)
                if ENTITY.GET_ENTITY_SPEED(slot.car) < 0.65
                    and not ENTITY.IS_ENTITY_IN_AIR(slot.car)
                    and math.abs(rotation.x) < 9 and math.abs(rotation.y) < 9 then
                    ENTITY.FREEZE_ENTITY_POSITION(slot.car, true)
                    slot.seat_at = now
                elseif now < slot.settle_until then
                    slot.ready_at = now + 250
                else
                    dispose(slot.car)
                    slot.car = nil
                end
            end
        end
        if slot.seat_at and now >= slot.seat_at then
            slot.seat_at = nil
            if exists(slot.car) then
                slot.perched = seat_on_car(slot.car)
                if not slot.perched and now < slot.seat_until then slot.seat_at = now + 350 end
            end
        end
    end
    if meet.cheer_until and now >= meet.cheer_until then
        meet.cheer_until = nil
        for _, slot in pairs(meet.slots) do
            for _, spectator in ipairs(slot.spectators) do
                if exists(spectator.ped) and not ENTITY.IS_ENTITY_DEAD(spectator.ped, false) then
                    TASK.CLEAR_PED_TASKS(spectator.ped)
                    act_spectator(spectator.ped, spectator.scenario)
                end
            end
        end
    end

    if now < meet.next_spawn or meet.next_slot > #meet.entrants then return end
    local index = meet.next_slot
    local entry = meet.entrants[index]
    local position = not entry.taken and parking_spot(index) or nil
    if not position and not entry.taken and now < meet.spawn_deadline then
        meet.next_spawn = now + 250
        return
    end
    if not STREAMING.HAS_MODEL_LOADED(entry.hash) and now >= meet.spawn_deadline then
        entry.hash, entry.name = fallback_hash, "ELEGY2"
    end
    if STREAMING.HAS_MODEL_LOADED(entry.hash) and STREAMING.HAS_MODEL_LOADED(driver_hash) then
        spawn_slot(index, entry, position, now)
    elseif now < meet.spawn_deadline then
        return
    end
    meet.next_slot, meet.next_spawn = index + 1, now + 220
end

local function take_car(entry)
    local slot = meet.slots[entry.index]
    entry.taken = true
    if not slot then return nil end
    dispose(slot.perched)
    slot.perched = nil
    local car = slot.car
    slot.car = nil
    if car == race.player then
        ENTITY.FREEZE_ENTITY_POSITION(car, false)
        VEHICLE.SET_VEHICLE_DOORS_LOCKED(car, 1)
        VEHICLE.SET_VEHICLE_LIGHTS(car, 0)
        return nil
    end
    return car
end

local function clear_race()
    if not race then return end
    dispose(race.driver)
    dispose(race.opponent)
    remove_pin(race.blip)
    race = nil
end

local function close_meet()
    clear_race()
    if not meet then return end
    for _, slot in pairs(meet.slots) do
        dispose(slot.perched)
        for _, spectator in ipairs(slot.spectators) do dispose(spectator.ped) end
        dispose(slot.car)
    end
    for hash in pairs(meet.models) do STREAMING.SET_MODEL_AS_NO_LONGER_NEEDED(hash) end
    for _, animation in ipairs(seat_animations) do STREAMING.REMOVE_ANIM_DICT(animation.dict) end
    STREAMING.REMOVE_ANIM_DICT(cheer_dict)
    meet = nil
end

local function clear_pursuit()
    if not pursuit then return end
    dispose(pursuit.gunner)
    dispose(pursuit.driver)
    dispose(pursuit.car)
    if pursuit.loading then
        STREAMING.SET_MODEL_AS_NO_LONGER_NEEDED(pursuit.entry.hash)
        STREAMING.SET_MODEL_AS_NO_LONGER_NEEDED(driver_hash)
    end
    pursuit = nil
end

local function queue_payback(now)
    if payback_enabled and defeated_rival and not pending_payback and not pursuit
        and math.random(1, 100) <= math.min(65, 38 + streak * 5) then
        pending_payback = defeated_rival
        pending_payback.check_at = now + math.random(26000, 52000)
        pending_payback.expires = now + 480000
    end
    defeated_rival = nil
end

local function approach_road(car, position)
    local forward = ENTITY.GET_ENTITY_FORWARD_VECTOR(car)
    local heading = ENTITY.GET_ENTITY_HEADING(car)
    local coords, direction, lanes = buffer("road", 24), buffer("road_dir", 4), buffer("lanes", 4)
    for _, back in ipairs({72, 92, 114}) do
        local x, y = position.x - forward.x * back, position.y - forward.y * back
        for index = 1, 3 do
            if PATHFIND.GET_NTH_CLOSEST_VEHICLE_NODE_WITH_HEADING(x, y, position.z, index,
                coords, direction, lanes, 0, 3.0, 6.0) then
                local point = memory.read_vector3(coords)
                local road_heading = memory.read_float(direction)
                local difference = math.abs((road_heading - heading + 180) % 360 - 180)
                if difference < 80 and near(position, point, 145) and not near(position, point, 48)
                    and (point.x - position.x) * forward.x + (point.y - position.y) * forward.y < -35
                    and not VEHICLE.IS_ANY_VEHICLE_NEAR_POINT(point.x, point.y, point.z, 4.5) then
                    return point, road_heading
                end
            end
        end
    end
end

local function same_target(event, ped)
    return exists(event.target) and entities.handle_to_pointer(event.target) == event.pointer
        and PED.GET_VEHICLE_PED_IS_IN(ped, false) == event.target
end

local function deploy_pursuit(now)
    local entry, point = pursuit.entry, pursuit.point
    if now >= pursuit.deadline then
        clear_pursuit()
        return
    end
    if not STREAMING.HAS_MODEL_LOADED(entry.hash) or not STREAMING.HAS_MODEL_LOADED(driver_hash) then
        return
    end
    if VEHICLE.IS_ANY_VEHICLE_NEAR_POINT(point.x, point.y, point.z, 3.5) then
        return
    end
    pursuit.car = make_car(entry, point, pursuit.heading)
    if exists(pursuit.car) then
        pursuit.driver = PED.CREATE_PED_INSIDE_VEHICLE(pursuit.car, 26, driver_hash, -1, false, true)
        pursuit.gunner = PED.CREATE_PED_INSIDE_VEHICLE(pursuit.car, 26, driver_hash, 0, false, true)
    end
    STREAMING.SET_MODEL_AS_NO_LONGER_NEEDED(entry.hash)
    STREAMING.SET_MODEL_AS_NO_LONGER_NEEDED(driver_hash)
    pursuit.loading = false
    if not exists(pursuit.driver) or not exists(pursuit.gunner) then
        clear_pursuit()
        return
    end

    PED.SET_DRIVER_ABILITY(pursuit.driver, 0.88)
    PED.SET_DRIVER_AGGRESSIVENESS(pursuit.driver, 0.55)
    PED.SET_BLOCKING_OF_NON_TEMPORARY_EVENTS(pursuit.driver, true)
    PED.SET_BLOCKING_OF_NON_TEMPORARY_EVENTS(pursuit.gunner, true)
    PED.SET_PED_COMBAT_ATTRIBUTES(pursuit.gunner, 2, true)
    WEAPON.GIVE_WEAPON_TO_PED(pursuit.gunner, driveby_weapon, 100, false, true)
    WEAPON.SET_PED_DROPS_WEAPONS_WHEN_DEAD(pursuit.gunner, false)
    VEHICLE.ROLL_DOWN_WINDOW(pursuit.car, 1)
    VEHICLE.SET_VEHICLE_ENGINE_ON(pursuit.car, true, true, false)
    VEHICLE.SET_VEHICLE_FORWARD_SPEED(pursuit.car, 15)
    TASK.TASK_VEHICLE_CHASE(pursuit.driver, pursuit.target)
    TASK.SET_TASK_VEHICLE_CHASE_IDEAL_PURSUIT_DISTANCE(pursuit.driver, 15)
    pursuit.deadline, pursuit.fire_at = now + 36000, now
    util.toast("A rival recognized the car you raced. Watch your mirrors.")
end

local function update_payback(ped, position, now)
    if pursuit then
        if not same_target(pursuit, ped) or race or near(position, CENTER, 600) then
            clear_pursuit()
        elseif pursuit.loading then
            deploy_pursuit(now)
        elseif now >= pursuit.deadline or not exists(pursuit.car) or not exists(pursuit.gunner)
            or ENTITY.IS_ENTITY_DEAD(pursuit.gunner, false) or not exists(pursuit.driver)
            or ENTITY.IS_ENTITY_DEAD(pursuit.driver, false) or not VEHICLE.IS_VEHICLE_DRIVEABLE(pursuit.car, false) then
            clear_pursuit()
        else
            local other = ENTITY.GET_ENTITY_COORDS(pursuit.car, false)
            if not near(position, other, 185) then
                clear_pursuit()
            elseif now >= pursuit.fire_at and near(position, other, 51)
                and ENTITY.HAS_ENTITY_CLEAR_LOS_TO_ENTITY(pursuit.gunner, pursuit.target, 17) then
                TASK.TASK_DRIVE_BY(pursuit.gunner, 0, pursuit.target, 0, 0, 0, 55, 32, true, driveby_pattern)
                pursuit.fire_at = now + 3100
            end
        end
        return
    end

    if not pending_payback then return end
    local event = pending_payback
    if now >= event.expires or not exists(event.target) or entities.handle_to_pointer(event.target) ~= event.pointer then
        pending_payback = nil
    elseif now >= event.check_at and not race and not bracket and not near(position, CENTER, 600)
        and same_target(event, ped) and not ENTITY.IS_ENTITY_DEAD(ped, false) then
        event.check_at = now + 2800
        local point, heading = approach_road(event.target, position)
        if point then
            pursuit, pending_payback = event, nil
            pursuit.point, pursuit.heading = point, heading
            pursuit.loading, pursuit.deadline = true, now + 8500
            STREAMING.REQUEST_MODEL(event.entry.hash)
            STREAMING.REQUEST_MODEL(driver_hash)
        end
    end
end

local function cleanup()
    close_meet()
    clear_pursuit()
    defeated_rival, pending_payback = nil, nil
    remove_pin(map_blip)
    map_blip, bracket, result = nil, nil, nil
end

local function find_opponent()
    for index = 1, #bracket, 2 do
        if bracket[index] == player_entry then
            return bracket[index + 1]
        elseif bracket[index + 1] == player_entry then
            return bracket[index]
        end
    end
end

local function advance_bracket()
    local next_round = {}
    for index = 1, #bracket, 2 do
        local a, b = bracket[index], bracket[index + 1]
        local winner
        if a == player_entry or b == player_entry then
            winner = player_entry
        else
            local a_time = 15.0 - a.tier * 0.7 + math.random() * 1.45
            local b_time = 15.0 - b.tier * 0.7 + math.random() * 1.45
            winner = a_time < b_time and a or b
        end
        next_round[#next_round + 1] = winner
    end
    bracket = next_round
end

local function announce(message)
    result, result_until = message, util.current_time_millis() + 5000
    util.toast(message)
end

local function race_result(win, elapsed, reason)
    local round = round_names[#bracket]
    local now = util.current_time_millis()
    if win and race.entry.tier >= 3 then
        local pointer = entities.handle_to_pointer(race.player)
        if pointer and pointer ~= 0 then
            defeated_rival = {target = race.player, pointer = pointer, entry = race.entry}
        end
    end
    local winning_heat = win == true
    if winning_heat then crowd_reaction(now) end
    clear_race()
    if win then
        wins, streak = wins + 1, streak + 1
        if #bracket == 2 then
            titles = titles + 1
            bracket = nil
            queue_payback(now)
            announce(("TOURNAMENT WON  |  Final %.2f s"):format(elapsed))
        else
            advance_bracket()
            announce(("%s won  %.2f s  |  Next: %s"):format(round, elapsed, find_opponent().name))
        end
    else
        losses, streak = losses + 1, 0
        bracket = nil
        queue_payback(now)
        announce(reason or ("%s lost. Eliminated from this tournament."):format(round))
    end
end

local function move_car(car, position)
    ENTITY.SET_ENTITY_COORDS_NO_OFFSET(car, position.x, position.y, position.z + 0.15, false, false, false)
    ENTITY.SET_ENTITY_HEADING(car, HEADING)
    VEHICLE.SET_VEHICLE_ON_GROUND_PROPERLY(car, 5.0)
    ENTITY.SET_ENTITY_VELOCITY(car, 0, 0, 0)
end

local function enter_heat()
    if not story_mode() or race then return end
    local ped = PLAYER.PLAYER_PED_ID()
    local car = driver_car(ped)
    local position = ENTITY.GET_ENTITY_COORDS(ped, false)
    if not near(position, launch, 115) then
        util.toast("Go to the Night Drags marker at Sandy Shores Airfield.")
        return
    end
    if not bracket and not event_open() then
        util.toast("The Night Drags open at 20:00 and close at 04:00 in GTA time.")
        return
    end
    if car == 0 or ENTITY.GET_ENTITY_SPEED(car) > 1 then
        util.toast("Bring a car and stop in the driver seat near staging.")
        return
    end
    local now = util.current_time_millis()
    if not meet then open_meet(now) end
    if not bracket then
        defeated_rival = nil
        bracket = {player_entry}
        for _, entry in ipairs(meet.entrants) do bracket[#bracket + 1] = entry end
    end
    race = {player = car, entry = find_opponent(), deadline = now + 8500}
end

local function stage_heat(now)
    local entry = race.entry
    if not STREAMING.HAS_MODEL_LOADED(entry.hash) and now + 3000 >= race.deadline then
        entry.hash, entry.name = fallback_hash, "ELEGY2"
    end
    if now >= race.deadline then
        clear_race()
        announce("Opponent model didn't load. Select Stage next heat to retry.")
        return
    end
    if not STREAMING.HAS_MODEL_LOADED(entry.hash) or not STREAMING.HAS_MODEL_LOADED(driver_hash) then
        draw("STAGING", "Loading your opponent.")
        return
    end

    local lane = course_point(0, RIVAL_LANE)
    local player_lane = course_point(0, PLAYER_LANE)
    local position = ENTITY.GET_ENTITY_COORDS(race.player, false)
    if not near(position, launch, 115) or ENTITY.GET_ENTITY_SPEED(race.player) > 2 then
        clear_race()
        announce("Stop near the grid to stage this heat again.")
        return
    end
    if VEHICLE.IS_ANY_VEHICLE_NEAR_POINT(lane.x, lane.y, lane.z, 2.6)
        or (not near(position, player_lane, 3.0)
            and VEHICLE.IS_ANY_VEHICLE_NEAR_POINT(player_lane.x, player_lane.y, player_lane.z, 2.6)) then
        draw("GRID BLOCKED", "Wait for traffic to clear the starting line.")
        return
    end

    local car = take_car(entry)
    if not exists(car) then car = make_car(entry, lane, HEADING) end
    race.opponent = car
    if exists(car) then
        ENTITY.FREEZE_ENTITY_POSITION(car, false)
        VEHICLE.SET_VEHICLE_DOORS_LOCKED(car, 1)
        move_car(car, lane)
        race.driver = PED.CREATE_PED_INSIDE_VEHICLE(car, 26, driver_hash, -1, false, true)
    end
    if not exists(race.driver) then
        clear_race()
        announce("Couldn't stage the opponent. Select Stage next heat to retry.")
        return
    end

    move_car(race.player, player_lane)
    PED.SET_BLOCKING_OF_NON_TEMPORARY_EVENTS(race.driver, true)
    VEHICLE.SET_VEHICLE_ENGINE_ON(car, true, true, false)
    VEHICLE.SET_VEHICLE_HANDBRAKE(car, true)
    race.body = VEHICLE.GET_VEHICLE_BODY_HEALTH(car)
    race.go_at = now + 3300
    race.top_speed = clamp(VEHICLE.GET_VEHICLE_ESTIMATED_MAX_SPEED(car) * 1.06, 39, 50 + entry.tier * 4)
    race.acceleration = 7.7 + entry.tier * 0.75 + (entry.style % 5) * 0.12
    race.blip = map_pin(finish_line, "Night Drags finish", 17)
end

local function score(car)
    local position = ENTITY.GET_ENTITY_COORDS(car, false)
    local x, y = position.x - launch.x, position.y - launch.y
    return x * DX + y * DY, x * DY - y * DX, position
end

local function blocked_ahead(car, position, speed, now)
    if race.probe then
        local hit = buffer("hit", 4)
        local status = SHAPETEST.GET_SHAPE_TEST_RESULT(race.probe, hit,
            buffer("hit_pos", 24), buffer("normal", 24), buffer("hit_entity", 4))
        if status ~= 1 then
            race.probe = nil
            race.obstacle = status == 2 and memory.read_int(hit) ~= 0
        end
    end
    if not race.probe and now >= (race.next_probe or 0) then
        local reach = clamp(9 + speed * 0.65, 11, 43)
        local start = {x = position.x + DX * 3.6, y = position.y + DY * 3.6, z = position.z + 0.68}
        local head = {x = position.x + DX * reach, y = position.y + DY * reach, z = start.z}
        local handle = SHAPETEST.START_SHAPE_TEST_CAPSULE(start.x, start.y, start.z,
            head.x, head.y, head.z, 0.75, 2 | 4 | 16, car, 7)
        race.probe = handle ~= 0 and handle or nil
        race.next_probe = now + 115
    end
    return race.obstacle
end

local function steer_opponent(now, side, position)
    local car = race.opponent
    local dt = clamp((now - race.last_tick) / 1000, 0, 0.075)
    race.last_tick = now
    local speed = race.speed
    local blocked = blocked_ahead(car, position, speed, now)
    if blocked then
        race.blocked_since = race.blocked_since or now
        speed = math.max(0, speed - dt * 24)
    else
        race.blocked_since = nil
        speed = math.min(race.top_speed, speed + dt * race.acceleration * (1 - 0.54 * speed / race.top_speed))
    end

    if not ENTITY.IS_ENTITY_IN_AIR(car) then
        local lateral_limit = math.min(5, speed * 0.27)
        local sideways = clamp((RIVAL_LANE - side) * 1.45, -lateral_limit, lateral_limit)
        local travel = math.max(speed, 7)
        local aim = HEADING - math.deg(math.atan(sideways, travel))
        local rotation = ENTITY.GET_ENTITY_ROTATION(car, 2)
        local yaw_error = (aim - rotation.z + 180) % 360 - 180
        local yaw = rotation.z + clamp(yaw_error, -95 * dt, 95 * dt)
        local velocity = ENTITY.GET_ENTITY_SPEED_VECTOR(car, false)
        ENTITY.SET_ENTITY_ROTATION(car, rotation.x, rotation.y, yaw, 2, true)
        VEHICLE.SET_VEHICLE_STEER_BIAS(car, clamp(yaw_error * 0.018, -0.40, 0.40))
        ENTITY.SET_ENTITY_VELOCITY(car, DX * speed + DY * sideways, DY * speed - DX * sideways, velocity.z)
    end
    race.speed = speed
    return not race.blocked_since or now - race.blocked_since < 5500
end

local function crossed(before_along, before_side, along, side, half_width)
    if before_along >= DISTANCE or along < DISTANCE then return nil end
    local part = (DISTANCE - before_along) / (along - before_along)
    local cross_side = before_side + (side - before_side) * part
    if math.abs(cross_side) <= half_width then return part end
end

local function update_race(ped, now)
    if not exists(race.player) or ENTITY.IS_ENTITY_DEAD(ped, false)
        or driver_car(ped) ~= race.player then
        clear_race()
        announce("Heat cancelled. Get back in to try again.")
        return
    end
    if not race.go_at then
        stage_heat(now)
        return
    end
    if not exists(race.opponent) or not exists(race.driver)
        or ENTITY.IS_ENTITY_DEAD(race.driver, false) or not VEHICLE.IS_VEHICLE_DRIVEABLE(race.opponent, false)
        or VEHICLE.GET_VEHICLE_BODY_HEALTH(race.opponent) < race.body - 225 then
        clear_race()
        announce("Opponent wrecked. This heat can be run again.")
        return
    end

    local along, side = score(race.player)
    local rival_along, rival_side, rival_position = score(race.opponent)
    if not race.started then
        if along > 7 then
            race_result(false, 0, "False start. Wait for GO to launch.")
        elseif now < race.go_at then
            draw(tostring(math.ceil((race.go_at - now) / 1000)),
                round_names[#bracket] .. "  /  " .. race.entry.name .. "  /  Wait for GO")
        else
            race.started, race.last_tick, race.speed = now, now, 0
            race.player_along, race.player_side = along, side
            race.rival_along, race.rival_side = rival_along, rival_side
            VEHICLE.SET_VEHICLE_HANDBRAKE(race.opponent, false)
            crowd_reaction(now)
            draw("GO", "Race to the orange finish blip.")
        end
        return
    end

    local player_finish = crossed(race.player_along, race.player_side, along, side, FINISH_HALF_WIDTH)
    local rival_finish = crossed(race.rival_along, race.rival_side, rival_along, rival_side, FINISH_HALF_WIDTH)
    local elapsed = (now - race.started) / 1000
    if player_finish or rival_finish then
        local player_wins = player_finish and (not rival_finish or player_finish <= rival_finish)
        race_result(not not player_wins, elapsed)
    elseif elapsed >= 55 then
        race_result(false, elapsed)
    elseif not steer_opponent(now, rival_side, rival_position) then
        clear_race()
        announce("Traffic blocked the lane. This heat can be run again.")
    else
        race.player_along, race.player_side = along, side
        race.rival_along, race.rival_side = rival_along, rival_side
        local detail = ("%d / %d m    |    Rival %d m"):format(
            math.floor(clamp(along, 0, DISTANCE)), math.floor(DISTANCE), math.floor(math.max(0, rival_along)))
        if along > DISTANCE - 50 and math.abs(side) > FINISH_HALF_WIDTH then
            detail = "Aim for the orange finish blip."
        end
        draw(("%.2f s"):format(elapsed), detail)
    end
end

local function return_to_grid()
    if not story_mode() or not bracket or race then return end
    local car = driver_car(PLAYER.PLAYER_PED_ID())
    if car == 0 or ENTITY.GET_ENTITY_SPEED(car) > 1
        or not near(ENTITY.GET_ENTITY_COORDS(car, false), CENTER, 335) then
        util.toast("Stop at the airfield in the driver seat before returning to staging.")
        return
    end
    move_car(car, course_point(-12, PLAYER_LANE))
    util.toast("Back at staging. Press J for your next heat.")
end

local root = menu.list(menu.my_root(), "Rival Circuit", {}, "Sandy Shores Night Drags v" .. VERSION)
menu.action(root, "Stage next heat", {"rivalstage"}, "Join the bracket or line up for the next race. Default: J.", enter_heat)
menu.action(root, "Return to staging", {"rivalreturn"}, "From a stop at the airfield, return to the start between heats.", return_to_grid)
menu.action(root, "Cancel race", {"rivalcancel"}, "Cancel the current heat and keep your bracket.", function()
    if race then
        clear_race()
        announce("Heat cancelled. Press J to stage again.")
    end
end)
menu.action(root, "Leave tournament", {"rivalleave"}, "Withdraw from the current bracket.", function()
    if bracket then
        clear_race()
        bracket, defeated_rival = nil, nil
        announce("You left the tournament.")
    end
end)
menu.toggle(root, "Max-build lineup", {}, "Load the wildest cars at the next meet.", function(value)
    chaos = value
end, false)
menu.toggle(root, "Rival payback", {}, "Top rivals sometimes come after the exact car that beat them.", function(value)
    payback_enabled = value
    if not value then
        pending_payback = nil
        clear_pursuit()
    end
end, true)
menu.action(root, "Tournament standings", {"rivalstandings"}, "Show the event hours, your round and your record.", function()
    local status = bracket and (round_names[#bracket] .. " vs " .. find_opponent().name)
        or (event_open() and "Open now" or "Opens at 20:00")
    local lines = {("%s  |  %d titles  |  %d W / %d L  |  %d streak"):format(status, titles, wins, losses, streak)}
    if bracket then
        for index = 1, #bracket, 2 do
            lines[#lines + 1] = bracket[index].name .. " vs " .. bracket[index + 1].name
        end
    end
    util.toast(table.concat(lines, "\n"))
end)

util.on_stop(function()
    cleanup()
    for _, pointer in pairs(buffers) do memory.free(pointer) end
end)
util.toast("Rival Circuit v" .. VERSION .. " loaded")
util.create_tick_handler(function()
    local held = util.is_key_down(STAGE_KEY)
    local pressed = held and not stage_held
    stage_held = held
    if not story_mode() then
        cleanup()
        return
    end
    if not map_blip then
        map_blip = map_pin(meet_point, "Sandy Shores Night Drags", 17)
    end
    if HUD.IS_PAUSE_MENU_ACTIVE() then return end

    local now = util.current_time_millis()
    local ped = PLAYER.PLAYER_PED_ID()
    local position = ENTITY.GET_ENTITY_COORDS(ped, false)
    if pressed and not menu.is_open() then enter_heat() end
    update_payback(ped, position, now)

    if race then
        if meet then update_meet(now) end
        update_race(ped, now)
        return
    end
    if not near(position, CENTER, 650) then
        bracket, defeated_rival = nil, nil
        close_meet()
        return
    end
    if (event_open() or bracket) and near(position, meet_point, 155) then
        if not meet then open_meet(now) end
        update_meet(now)
    elseif meet and not bracket and (not event_open() or not near(position, meet_point, 460)) then
        close_meet()
    end

    if result and now < result_until then
        draw(result, bracket and "Return to staging for your next heat." or "Sandy Shores Night Drags")
    elseif near(position, meet_point, 150) then
        if bracket then
            draw(round_names[#bracket]:upper(), "Next: " .. find_opponent().name .. "  /  Press J near staging")
        else
            draw("SANDY SHORES NIGHT DRAGS", event_open() and "8-car bracket  /  Get in a car and press J"
                or "Closed  /  20:00–04:00 GTA time")
        end
    end
end)
