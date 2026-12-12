-- Stand Lua script for GTA V Story Mode.
util.require_natives(1681379138)

local modes = {
    {name = "AUTO", fuel_rate = 1.00, accent = {r = 0.25, g = 0.86, b = 0.92, a = 1}},
    {name = "SPORT", fuel_rate = 1.20, torque = 1.28, assist = 0.65, tune = 8, accent = {r = 1, g = 0.65, b = 0.30, a = 1}},
    {name = "SPORT+", fuel_rate = 1.40, torque = 1.43, assist = 1.00, tune = 15, accent = {r = 1, g = 0.46, b = 0.25, a = 1}},
    {name = "TRACK", fuel_rate = 1.65, torque = 1.59, assist = 1.40, tune = 23, accent = {r = 0.96, g = 0.32, b = 0.44, a = 1}},
    {name = "MANUAL", fuel_rate = 1.90, torque = 1.72, assist = 1.75, tune = 32, accent = {r = 0.48, g = 0.94, b = 0.62, a = 1}},
}
local AUTO, MANUAL = 1, 5
local MOUSE_4, MOUSE_5 = 0x05, 0x06
local PAGE_UP, PAGE_DOWN = 0x21, 0x22
local ACCELERATE, BRAKE, EXIT_VEHICLE, HANDBRAKE = 71, 72, 75, 76
local REPAIR_KEY, HOOD = 0x45, 4
local EXIT_GRACE_MS, EXIT_FALLBACK_MS, EXIT_MAX_SPEED = 2500, 400, 2.0
local LIMIT_RPM = 0.92
local LIMITER_PATTERN = {
    {duration = 100, cut = 34, drop = 0.072},
    {duration = 118, cut = 43, drop = 0.095},
    {duration = 88, cut = 29, drop = 0.063},
}
local LIMITER_PERIOD = 0
for _, pulse in ipairs(LIMITER_PATTERN) do
    LIMITER_PERIOD = LIMITER_PERIOD + pulse.duration
end
local LIMIT_MIN_SPEED_RATIO = 0.8
local LAUNCH_HOLD_MS, LAUNCH_MAX_SPEED = 450, 2.5
local SHIFT_TIMEOUT_MS = 850
local HOT, SMOKING, SMOKE_CLEAR, SHUTDOWN = 0.45, 0.58, 0.48, 1.0
local NORMAL_TEMP_C, CRITICAL_TEMP_C = 90, 140
local MIN_SMOKING_SECONDS = 6
local FIRST_GEAR_OVERSPEED = 60 * 0.44704
local IMPACT_RECOVERY_MS = 1600
local ROADSIDE_REPAIR_MS, LIMP_HEALTH, REPAIR_RANGE = 3500, 550, 3.75
local MENU_REPAIR_HEALTH = 850
local FUEL_CAPACITY, FUEL_PRICE = 55, 4
local PUMP_RANGE, VEHICLE_PUMP_RANGE, REFUEL_INTERVAL_MS = 3.75, 7.5, 500
local FORECOURT_RANGE, REFUEL_CAR_RANGE = 24, 8
local PUMP_MODELS = {
    -2007231801, 1339433404, 1694452750, 1933174915, -462817101, -469694731, -164877493,
}
-- Stock station and pump coordinates from the ox_fuel map data.
local GAS_STATIONS = {
    {center = {-71.28, -1761.16, 29.48}, pumps = {
        {-63.61, -1767.94, 28.26},
        {-61.03, -1760.85, 28.30},
        {-69.45, -1758.02, 28.54},
        {-72.03, -1765.11, 28.53},
        {-80.17, -1762.14, 28.80},
        {-77.59, -1755.06, 28.81},
    }},
    {center = {264.74, -1260.98, 29.18}, pumps = {
        {256.43, -1253.46, 28.29},
        {256.43, -1261.30, 28.29},
        {256.43, -1268.64, 28.29},
        {265.06, -1268.64, 28.29},
        {265.06, -1261.30, 28.29},
        {265.06, -1253.46, 28.29},
        {273.84, -1253.46, 28.29},
        {273.84, -1261.30, 28.29},
        {273.84, -1268.64, 28.29},
    }},
    {center = {1208.66, -1402.64, 35.22}, pumps = {
        {1212.94, -1404.03, 34.38},
        {1210.06, -1406.90, 34.38},
        {1204.20, -1401.03, 34.38},
        {1207.07, -1398.16, 34.38},
    }},
    {center = {818.83, -1029.89, 26.17}, pumps = {
        {810.70, -1026.25, 25.44},
        {810.70, -1030.94, 25.44},
        {818.99, -1030.94, 25.44},
        {818.99, -1026.25, 25.44},
        {827.29, -1026.25, 25.64},
        {827.29, -1030.94, 25.64},
    }},
    {center = {1181.27, -329.57, 69.18}, pumps = {
        {1186.39, -338.23, 68.36},
        {1178.96, -339.54, 68.37},
        {1177.46, -331.01, 68.32},
        {1184.89, -329.70, 68.31},
        {1183.13, -321.00, 68.35},
        {1175.70, -322.31, 68.36},
    }},
    {center = {621.07, 269.52, 103.04}, pumps = {
        {612.42, 273.96, 102.27},
        {612.43, 263.84, 102.27},
        {620.99, 263.84, 102.27},
        {620.99, 273.97, 102.27},
        {629.63, 273.97, 102.27},
        {629.63, 263.84, 102.27},
    }},
    {center = {-1437.58, -276.38, 46.21}, pumps = {
        {-1429.08, -279.15, 45.40},
        {-1438.07, -268.70, 45.40},
        {-1444.50, -274.23, 45.40},
        {-1435.51, -284.69, 45.40},
    }},
    {center = {-2096.6, -318.15, 13.02}, pumps = {
        {-2088.76, -327.40, 12.16},
        {-2088.09, -321.04, 12.16},
        {-2087.22, -312.82, 12.16},
        {-2096.10, -311.91, 12.16},
        {-2096.81, -320.12, 12.16},
        {-2097.48, -326.48, 12.16},
        {-2106.07, -325.58, 12.16},
        {-2105.40, -319.22, 12.16},
        {-2104.54, -311.02, 12.16},
    }},
    {center = {-1799.03, 803.11, 138.4}, pumps = {
        {-1795.93, 811.96, 137.69},
        {-1790.84, 806.40, 137.70},
        {-1797.22, 800.55, 137.65},
        {-1802.32, 806.11, 137.65},
        {-1808.72, 799.95, 137.69},
        {-1803.62, 794.39, 137.69},
    }},
    {center = {-524.84, -1211.02, 18.18}, pumps = {
        {-522.23, -1217.42, 17.33},
        {-524.93, -1216.15, 17.33},
        {-529.52, -1213.96, 17.33},
        {-532.29, -1212.72, 17.33},
        {-528.58, -1204.80, 17.33},
        {-525.81, -1206.04, 17.33},
        {-521.22, -1208.23, 17.33},
        {-518.53, -1209.50, 17.33},
    }},
    {center = {2581.56, 361.65, 108.46}, pumps = {
        {2588.41, 358.56, 107.65},
        {2588.65, 364.06, 107.65},
        {2581.17, 364.38, 107.65},
        {2580.93, 358.89, 107.65},
        {2573.54, 359.21, 107.65},
        {2573.78, 364.71, 107.65},
    }},
    {center = {-319.84, -1471.77, 30.55}, pumps = {
        {-329.82, -1471.64, 29.73},
        {-324.75, -1480.41, 29.73},
        {-317.26, -1476.09, 29.73},
        {-322.33, -1467.32, 29.72},
        {-314.92, -1463.04, 29.73},
        {-309.85, -1471.80, 29.72},
    }},
    {center = {175.31, -1561.73, 29.26}, pumps = {
        {181.81, -1561.97, 28.33},
        {174.98, -1568.44, 28.33},
        {169.30, -1562.27, 28.33},
        {176.02, -1555.91, 28.33},
    }},
    {center = {-723.72, -935.51, 19.21}, pumps = {
        {-732.65, -932.52, 18.21},
        {-732.65, -939.32, 18.21},
        {-724.01, -939.32, 18.21},
        {-724.01, -932.52, 18.21},
        {-715.44, -932.52, 18.21},
        {-715.44, -939.32, 18.21},
    }},
    {center = {-2555.31, 2334.01, 33.06}, pumps = {
        {-2551.40, 2327.12, 32.25},
        {-2558.02, 2326.70, 32.26},
        {-2558.48, 2334.13, 32.26},
        {-2552.61, 2334.47, 32.25},
        {-2552.40, 2341.89, 32.22},
        {-2558.77, 2341.49, 32.23},
    }},
    {center = {49.69, 2778.33, 57.88}, pumps = {
        {50.31, 2778.53, 57.04},
        {48.91, 2779.59, 57.04},
    }},
    {center = {264.15, 2607.05, 44.95}, pumps = {
        {264.98, 2607.18, 43.98},
        {263.08, 2606.79, 43.98},
    }},
    {center = {1207.56, 2660.2, 37.81}, pumps = {
        {1208.51, 2659.43, 36.90},
        {1209.58, 2658.35, 36.90},
        {1205.90, 2662.05, 36.90},
    }},
    {center = {2538.0, 2593.83, 37.94}, pumps = {
        {2539.79, 2594.81, 36.96},
    }},
    {center = {2680.01, 3265.0, 55.24}, pumps = {
        {2680.90, 3266.41, 54.39},
        {2678.51, 3262.34, 54.39},
    }},
    {center = {2005.07, 3774.33, 32.18}, pumps = {
        {2009.25, 3776.77, 31.40},
        {2006.21, 3774.96, 31.40},
        {2003.91, 3773.48, 31.40},
        {2001.55, 3772.20, 31.40},
    }},
    {center = {1688.42, 4930.85, 42.08}, pumps = {
        {1684.59, 4931.66, 41.23},
        {1690.09, 4927.80, 41.23},
    }},
    {center = {1039.34, 2671.78, 39.55}, pumps = {
        {1043.22, 2674.45, 38.70},
        {1035.44, 2674.44, 38.70},
        {1035.44, 2667.90, 38.70},
        {1043.22, 2667.91, 38.70},
    }},
    {center = {1785.58, 3330.47, 41.38}, pumps = {
        {1785.03, 3331.48, 40.34},
        {1786.08, 3329.85, 40.41},
    }},
    {center = {1702.79, 6416.86, 33.64}, pumps = {
        {1697.76, 6418.34, 31.76},
        {1701.72, 6416.48, 31.76},
        {1705.74, 6414.60, 31.76},
    }},
    {center = {179.94, 6602.6, 31.85}, pumps = {
        {186.97, 6606.22, 31.06},
        {179.67, 6604.93, 31.06},
        {172.33, 6603.64, 31.06},
    }},
    {center = {-93.98, 6420.1, 31.48}, pumps = {
        {-97.06, 6416.77, 30.64},
        {-91.29, 6422.54, 30.64},
    }},
}
local GAS_BLIP_SPRITE = 361
local CASH_STAT = {
    [util.joaat("player_zero") & 0xFFFFFFFF] = util.joaat("SP0_TOTAL_CASH"),
    [util.joaat("player_one") & 0xFFFFFFFF] = util.joaat("SP1_TOTAL_CASH"),
    [util.joaat("player_two") & 0xFFFFFFFF] = util.joaat("SP2_TOTAL_CASH"),
}
local WORKSHOPS = {
    {x = -337, y = -136, z = 39}, {x = 731, y = -1088, z = 22},
    {x = -1155, y = -2007, z = 13}, {x = 1174, y = 2648, z = 38},
    {x = 110, y = 6626, z = 32},
}
local CAN_SHIFT = type(entities.set_next_gear) == "function"
local mode, show_hud, use_mph = AUTO, true, true
local active_vehicle, selected_gear, max_gear = 0, nil, nil
local damage_enabled = true
local shift_deadline
local exit_vehicle, exit_until, exit_task_at = 0, 0, nil
local limit_since, limit_peak, limit_speed, limit_gear, launch_since
local engines, tanks = {}, {}
local fuel_enabled, show_gas_stations = true, true
local gas_blips
local pump_scan_at, nearby_pump, next_fill_at = 0, 0, nil
local cash_buffer, fill_error
local drive_effect
local last_fuel_sample, last_driven_for_fuel = nil, 0
local drive_sample
local repair_vehicle, repair_started = 0, nil
local rpm_offset, checked_rpm_offset, warned_rpm_offset
local held = {}
for _, key in ipairs({MOUSE_5, MOUSE_4, PAGE_UP, PAGE_DOWN, REPAIR_KEY}) do
    held[key] = util.is_key_down(key)
end

local function pressed(key)
    local down = util.is_key_down(key)
    local edge = down and not held[key]
    held[key] = down
    return edge
end

local function control_held(control)
    return PAD.IS_CONTROL_PRESSED(0, control) or PAD.IS_DISABLED_CONTROL_PRESSED(0, control)
end

local function reset_limiter()
    limit_since, limit_peak, limit_speed, limit_gear, launch_since = nil, nil, nil, nil, nil
end

local function story_mode()
    return not util.is_session_started()
        and not util.is_session_transition_active()
        and not NETWORK.NETWORK_IS_SESSION_ACTIVE()
end

local function update_station_blips(show)
    if not show and gas_blips then
        for _, blip in ipairs(gas_blips) do
            util.remove_blip(blip)
        end
        gas_blips = nil
    elseif show and not gas_blips then
        gas_blips = {}
        for _, station in ipairs(GAS_STATIONS) do
            local coords = station.center
            local blip = HUD.ADD_BLIP_FOR_COORD(coords[1], coords[2], coords[3])
            if blip ~= 0 then
                HUD.SET_BLIP_SPRITE(blip, GAS_BLIP_SPRITE)
                HUD.SET_BLIP_DISPLAY(blip, 4)
                HUD.SET_BLIP_SCALE(blip, 0.8)
                HUD.SET_BLIP_COLOUR(blip, 2)
                HUD.SET_BLIP_AS_SHORT_RANGE(blip, false)
                HUD.BEGIN_TEXT_COMMAND_SET_BLIP_NAME("STRING")
                HUD.ADD_TEXT_COMPONENT_SUBSTRING_PLAYER_NAME("Gas Station")
                HUD.END_TEXT_COMMAND_SET_BLIP_NAME(blip)
                gas_blips[#gas_blips + 1] = blip
            end
        end
    end
end

local function driver_vehicle()
    if not story_mode() or HUD.IS_PAUSE_MENU_ACTIVE() then
        return 0
    end

    local ped = PLAYER.PLAYER_PED_ID()
    local vehicle = PED.GET_VEHICLE_PED_IS_IN(ped, false)
    if vehicle == 0 or VEHICLE.GET_PED_IN_VEHICLE_SEAT(vehicle, -1, false) ~= ped then
        exit_vehicle, exit_until, exit_task_at = 0, 0, nil
        return 0
    end

    local model = ENTITY.GET_ENTITY_MODEL(vehicle)
    if not (VEHICLE.IS_THIS_MODEL_A_CAR(model) or VEHICLE.IS_THIS_MODEL_A_BIKE(model)) then
        return 0
    end

    if vehicle ~= exit_vehicle then
        exit_vehicle, exit_until, exit_task_at = 0, 0, nil
    end
    local now = util.current_time_millis()
    if control_held(EXIT_VEHICLE) then
        if now >= exit_until then
            exit_task_at = now + EXIT_FALLBACK_MS
        end
        exit_vehicle, exit_until = vehicle, now + EXIT_GRACE_MS
    end
    if vehicle == exit_vehicle and now < exit_until then
        if exit_task_at and now >= exit_task_at and ENTITY.GET_ENTITY_SPEED(vehicle) <= EXIT_MAX_SPEED then
            -- Give GTA first refusal, then request the ordinary door exit once.
            exit_task_at = nil
            TASK.TASK_LEAVE_VEHICLE(ped, vehicle, 0)
        end
        return 0
    end

    return vehicle
end

local function drive_gear_count(vehicle)
    -- GET_VEHICLE_MAX_DRIVE_GEAR_COUNT is newer than the bundled native table.
    native_invoker.begin_call()
    native_invoker.push_arg_int(vehicle)
    native_invoker.end_call_2(0x24910C3D66BA770D)
    return native_invoker.get_return_value_int()
end

local function cycle_mode(direction)
    if not story_mode() then
        return
    end
    mode = (mode - 1 + direction) % #modes + 1
    if mode == MANUAL and not CAN_SHIFT then
        mode = (mode - 1 + direction) % #modes + 1
        util.toast("Manual requires a Stand version with entities.set_next_gear.")
    end
    selected_gear, shift_deadline = nil, nil
    reset_limiter()
    util.toast("Drive Dial  /  " .. modes[mode].name)
end

local function shift(delta)
    if mode ~= MANUAL then
        return
    end

    local vehicle = driver_vehicle()
    if vehicle == 0 or vehicle ~= active_vehicle or not max_gear or max_gear < 1
        or (engines[vehicle] and engines[vehicle].fault == "stalled") then
        return
    end

    local pointer = entities.handle_to_pointer(vehicle)
    if pointer == 0 then
        return
    end
    local current = entities.get_current_gear(pointer)
    if current >= 1 then
        local target = selected_gear or current
        selected_gear = math.max(1, math.min(max_gear, target + delta))
        if selected_gear ~= target then
            shift_deadline = util.current_time_millis() + SHIFT_TIMEOUT_MS
            reset_limiter()
        end
    end
end

local root = menu.list(menu.my_root(), "Drive Dial", {}, "Story Mode speedometer and drive modes")
menu.action(root, "Next drive mode", {"drivedialmode"}, "Cycle drive modes forward. Default: Page Up.", function() cycle_mode(1) end)
menu.action(root, "Previous drive mode", {"drivedialprev"}, "Cycle drive modes backward. Default: Page Down.", function() cycle_mode(-1) end)
menu.action(root, "Upshift", {"drivedialup"}, "Shift up one gear in Manual. Default: Mouse 5.", function() shift(1) end)
menu.action(root, "Downshift", {"drivedialdown"}, "Shift down one gear in Manual. Default: Mouse 4.", function() shift(-1) end)
menu.toggle(root, "Redline engine damage", {}, "Sustained redlining builds heat and can stall the engine.", function(value)
    damage_enabled = value
    reset_limiter()
end, true)
menu.toggle(root, "Fuel system", {}, "Turn fuel use, the fuel gauge, and fuel-related stalls on or off.", function(value)
    fuel_enabled = value
    next_fill_at, fill_error = nil, nil
end, true)
menu.toggle(root, "Gas station markers", {}, "Show fuel icons on the map.", function(value)
    show_gas_stations = value
end, true)
menu.toggle(root, "Show speedometer", {}, "Show the right-side gauge while driving.", function(value)
    show_hud = value
end, true)
menu.toggle(root, "Use MPH", {}, "Turn off to display km/h.", function(value)
    use_mph = value
end, true)

local white = {r = 0.96, g = 0.98, b = 1, a = 0.96}
local muted = {r = 0.85, g = 0.90, b = 0.94, a = 0.62}
local track = {r = 0.80, g = 0.87, b = 0.94, a = 0.38}
local amber = {r = 1, g = 0.72, b = 0.32, a = 0.95}
local redline = {r = 1, g = 0.29, b = 0.32, a = 0.85}
local shadow = {r = 0.02, g = 0.03, b = 0.04, a = 0.70}

local ARC_START, ARC_SWEEP = math.rad(138), math.rad(236)
local function polar(fraction, radius)
    local angle = ARC_START + fraction * ARC_SWEEP
    return math.cos(angle) * radius, math.sin(angle) * radius
end

local function draw_dial(speed, gear, rpm, limiter_active, cutting, warning, heat, tank)
    local width, height = directx.get_client_size()
    if width <= 0 or height <= 0 then
        return
    end

    local aspect = height / width
    local cx, cy = 0.974 - 0.112 * aspect, 0.824
    local profile = modes[mode]
    local function rectangle(x, y, w, h, color)
        directx.draw_rect(cx + x * aspect, cy + y, w * aspect, h, color)
    end
    local function line(x1, y1, x2, y2, color)
        directx.draw_line(cx + x1 * aspect, cy + y1, cx + x2 * aspect, cy + y2, color, color)
    end
    local function label(x, y, value, size, color)
        local px, py = cx + x * aspect, cy + y
        directx.draw_text(px + 0.001, py + 0.002, value, 0, size, shadow, false)
        directx.draw_text(px, py, value, 0, size, color, false)
    end

    local radius, steps = 0.106, 36
    for step = 1, steps do
        local from, to = (step - 1) / steps, step / steps
        local x1, y1 = polar(from, radius)
        local x2, y2 = polar(to, radius)
        local color = to > 0.84 and redline or track
        line(x1, y1, x2, y2, color)
        if to > 0.84 then
            x1, y1 = polar(from, radius - 0.002)
            x2, y2 = polar(to, radius - 0.002)
            line(x1, y1, x2, y2, color)
        end
    end
    for tick = 0, 24 do
        local fraction = tick / 24
        local major = tick % 3 == 0
        local x1, y1 = polar(fraction, radius)
        local x2, y2 = polar(fraction, major and 0.093 or 0.100)
        line(x1, y1, x2, y2, fraction >= 0.875 and redline or muted)
        if major then
            local tx, ty = polar(fraction, 0.079)
            label(tx - 0.005, ty - 0.008, tostring(tick // 3), 0.36, muted)
        end
    end

    local needle_color = cutting and redline or white
    local x1, y1 = polar(rpm, 0.027)
    local x2, y2 = polar(rpm, 0.103)
    line(x1, y1, x2, y2, needle_color)

    for step = 1, 28 do
        local a, b = step * 2 * math.pi / 28, (step - 1) * 2 * math.pi / 28
        line(math.cos(a) * 0.022, math.sin(a) * 0.022,
            math.cos(b) * 0.022, math.sin(b) * 0.022, profile.accent)
    end
    label(#gear == 1 and -0.009 or -0.015, -0.018, gear, 0.83, profile.accent)
    label(0.032, -0.011, use_mph and "MPH" or "KM/H", 0.43, muted)
    local conversion = use_mph and 2.236936 or 3.6
    label(-0.012, 0.024, ("%03d"):format(math.floor(speed * conversion + 0.5)), 1.70, white)
    label(-0.080, 0.082, warning or (limiter_active and "REV LIMIT") or profile.name, 0.49,
        (warning or limiter_active) and redline or profile.accent)
    local temperature = math.floor(NORMAL_TEMP_C + heat * (CRITICAL_TEMP_C - NORMAL_TEMP_C) + 0.5)
    local temperature_color = heat >= SMOKING and redline or (heat >= HOT and amber or muted)
    label(-0.080, 0.105, ("ENGINE  %d°C"):format(temperature), 0.49, temperature_color)
    if tank then
        local fraction = math.max(0, math.min(1, tank.liters / FUEL_CAPACITY))
        local percent = math.ceil(100 * fraction)
        local color = percent <= 5 and redline or (percent <= 15 and amber or profile.accent)
        label(-0.080, 0.128, ("FUEL  %d%%"):format(percent), 0.60,
            percent <= 15 and color or white)
        for segment = 0, 4 do
            local x = 0.028 + segment * 0.017
            rectangle(x, 0.134, 0.014, 0.010, track)
            local filled = math.max(0, math.min(1, fraction * 5 - segment))
            if filled > 0 then
                rectangle(x, 0.134, 0.014 * filled, 0.010, color)
            end
        end
    end
end

local function set_limiter_rpm(pointer, rpm, target)
    if not checked_rpm_offset then
        checked_rpm_offset = true
        -- CVehicle RPM field load documented by GTAVManualTransmission.
        local instruction = memory.scan("76 03 0F 28 F0 F3 44 0F 10 93")
        if instruction and instruction ~= 0 then
            local offset = memory.read_int(instruction + 10)
            if offset >= 0x100 and offset <= 0x3000 and offset % 4 == 0 then
                rpm_offset = offset
            end
        end
    end

    if rpm_offset then
        local address = pointer + rpm_offset
        local value = memory.read_float(address)
        -- Check against Stand's independent RPM getter before every write.
        if math.abs(value - rpm) < 0.005 then
            if math.abs(value - target) >= 0.005 then
                memory.write_float(address, target)
            end
            return true
        end
    end

    if not warned_rpm_offset then
        warned_rpm_offset = true
        util.toast("Drive Dial: RPM audio control unavailable on this GTA build. Using torque-only limiting.")
    end
    return false
end

local function apply_limiter(vehicle, pointer, rpm, speed, gear, now, handbrake_launch)
    local throttle = PAD.GET_CONTROL_NORMAL(0, ACCELERATE)
    if throttle < 0.65 or not VEHICLE.GET_IS_VEHICLE_ENGINE_RUNNING(vehicle)
        or (not handbrake_launch and control_held(BRAKE)) then
        reset_limiter()
        return false, false
    end

    if handbrake_launch and throttle >= 0.85 then
        launch_since = launch_since or now
    elseif launch_since then
        -- Leaving the handbrake run must not carry a stationary limit into first gear.
        reset_limiter()
    end

    local launch_ready = launch_since ~= nil and now - launch_since >= LAUNCH_HOLD_MS
    if limit_since and not launch_ready
        and (gear ~= limit_gear or speed < limit_speed * LIMIT_MIN_SPEED_RATIO) then
        reset_limiter()
        return false, false
    end

    if not limit_since and (rpm >= LIMIT_RPM or (launch_ready and rpm >= 0.62)) then
        limit_since, limit_peak = now, math.max(0.86, math.min(rpm, 0.98))
        limit_speed, limit_gear = speed, gear
    end
    if not limit_since then
        return false, false
    end

    -- A short torque interruption followed by a small RPM recovery imitates a spark-cut limiter.
    -- Keep the pedal input live so GTA continues to use the car's loaded engine sound.
    local phase = (now - limit_since) % LIMITER_PERIOD
    local pulse
    for _, step in ipairs(LIMITER_PATTERN) do
        if phase < step.duration then
            pulse = step
            break
        end
        phase = phase - step.duration
    end
    local cutting = phase < pulse.cut
    local recovery = math.max(0, (phase - pulse.cut) / (pulse.duration - pulse.cut))
    local target = limit_peak - pulse.drop * (1 - recovery)
    if not set_limiter_rpm(pointer, rpm, target) and not launch_ready and rpm < 0.78 then
        reset_limiter()
        return false, false
    end

    return true, cutting
end

local function distance_squared(a, b)
    return (a.x - b.x)^2 + (a.y - b.y)^2 + (a.z - b.z)^2
end

local function get_tank(vehicle, pointer)
    local tank = tanks[vehicle]
    if not tank or tank.pointer ~= pointer then
        local starting_percent = math.random(5, 95)
        tank = {pointer = pointer, liters = FUEL_CAPACITY * starting_percent / 100}
        tanks[vehicle] = tank
    end
    return tank
end

local function update_fuel(vehicle, pointer, rpm, now)
    if not fuel_enabled then
        last_fuel_sample = nil
        local tank = tanks[vehicle]
        if tank and tank.pointer == pointer and tank.starved then
            tank.starved = nil
            local engine = engines[vehicle]
            if not (engine and engine.pointer == pointer and engine.fault == "stalled")
                and VEHICLE.GET_VEHICLE_ENGINE_HEALTH(vehicle) > 0
                and not VEHICLE.GET_IS_VEHICLE_ENGINE_RUNNING(vehicle) then
                VEHICLE.SET_VEHICLE_ENGINE_ON(vehicle, true, true, false)
            end
        end
        return nil
    end
    local tank = get_tank(vehicle, pointer)
    last_driven_for_fuel = vehicle
    local elapsed = last_fuel_sample and math.min((now - last_fuel_sample) / 1000, 0.1) or 0
    last_fuel_sample = now
    local running = VEHICLE.GET_IS_VEHICLE_ENGINE_RUNNING(vehicle)
    if tank.restart_after_fill then
        tank.restart_after_fill = nil
        local engine = engines[vehicle]
        if not running and not (engine and engine.pointer == pointer and engine.fault == "stalled") then
            VEHICLE.SET_VEHICLE_ENGINE_ON(vehicle, true, true, false)
            running = VEHICLE.GET_IS_VEHICLE_ENGINE_RUNNING(vehicle)
        end
    end

    if running then
        local throttle = math.max(0, PAD.GET_CONTROL_NORMAL(0, ACCELERATE))
        local rpm_ratio = math.max(0, math.min(1, rpm))
        local leak = math.max(0, 650 - VEHICLE.GET_VEHICLE_PETROL_TANK_HEALTH(vehicle)) * 0.00012
        -- Consumption is scaled for Story Mode trips while keeping idle and load separate.
        local combustion = 0.009 + throttle * (0.024 + 0.055 * rpm_ratio^2)
        local flow = combustion * modes[mode].fuel_rate + leak
        tank.liters = math.max(0, tank.liters - flow * elapsed)
    end
    if tank.liters == 0 and (running or not tank.starved) then
        VEHICLE.SET_VEHICLE_ENGINE_ON(vehicle, false, true, false)
        if not tank.starved then
            tank.starved = true
            util.toast("Out of fuel. Use Refuel at pump beside a gas pump.")
        end
    end
    return tank
end

local function show_fuel_prompt(message)
    directx.draw_text(0.34, 0.80, message, 0, 0.72, white, false)
end

local function usable_pump(pump)
    return pump ~= 0 and ENTITY.DOES_ENTITY_EXIST(pump)
        and not ENTITY.IS_ENTITY_DEAD(pump, false) and not FIRE.IS_ENTITY_ON_FIRE(pump)
end

local function on_station_forecourt(position, car_position)
    if distance_squared(position, car_position) > REFUEL_CAR_RANGE^2 then
        return false
    end
    for _, station in ipairs(GAS_STATIONS) do
        local coords = station.center
        local center = {x = coords[1], y = coords[2], z = coords[3]}
        if math.abs(position.z - center.z) < 4 and math.abs(car_position.z - center.z) < 4
            and distance_squared(position, center) <= FORECOURT_RANGE^2
            and distance_squared(car_position, center) <= FORECOURT_RANGE^2 then
            return true
        end
    end
    return false
end

local function find_pump(position, car_position, now)
    if now >= pump_scan_at then
        pump_scan_at = now + 350
        nearby_pump = 0
        local closest = PUMP_RANGE^2
        for _, model in ipairs(PUMP_MODELS) do
            local pump = OBJECT.GET_CLOSEST_OBJECT_OF_TYPE(position.x, position.y, position.z,
                PUMP_RANGE, model, false, false, false)
            if usable_pump(pump) then
                local candidate = ENTITY.GET_ENTITY_COORDS(pump, false)
                local distance = distance_squared(position, candidate)
                if distance <= closest and distance_squared(car_position, candidate) <= VEHICLE_PUMP_RANGE^2 then
                    nearby_pump, closest = pump, distance
                end
            end
        end
    end
    if usable_pump(nearby_pump) then
        local candidate = ENTITY.GET_ENTITY_COORDS(nearby_pump, false)
        if distance_squared(position, candidate) <= PUMP_RANGE^2
            and distance_squared(car_position, candidate) <= VEHICLE_PUMP_RANGE^2 then
            return true
        end
    end

    -- Some map-prop searches don't return the built-in pump, even while it is visible.
    for _, station in ipairs(GAS_STATIONS) do
        local center = station.center
        if math.abs(center[1] - position.x) <= 35 and math.abs(center[2] - position.y) <= 35
            and math.abs(center[3] - position.z) <= 8 then
            for _, coords in ipairs(station.pumps) do
                local pump = {x = coords[1], y = coords[2], z = coords[3]}
                if distance_squared(position, pump) <= PUMP_RANGE^2
                    and distance_squared(car_position, pump) <= VEHICLE_PUMP_RANGE^2 then
                    return true
                end
            end
        end
    end
    return on_station_forecourt(position, car_position)
end

local function read_cash(stat)
    cash_buffer = cash_buffer or memory.alloc(4)
    -- Read the value actually written by the Story Mode native.
    memory.write_int(cash_buffer, -1)
    STATS.STAT_GET_INT(stat, cash_buffer, -1)
    local cash = memory.read_int(cash_buffer)
    return cash >= 0 and cash or nil
end

local function buy_fuel(stat, tank, limit)
    local money = read_cash(stat)
    if not money then
        return false, "Couldn't read this character's Story Mode cash."
    end
    if money == 0 then
        return false, "Not enough cash for fuel."
    end

    local liters = math.min(limit, FUEL_CAPACITY - tank.liters, money / FUEL_PRICE)
    local cost = math.min(money, math.ceil(liters * FUEL_PRICE))
    local balance = money - cost
    local accepted = STATS.STAT_SET_INT(stat, balance, true)
    local actual_balance = read_cash(stat)
    if actual_balance ~= balance and not (actual_balance == nil and accepted) then
        return false, "GTA didn't deduct the payment. No fuel added."
    end

    tank.liters = math.min(FUEL_CAPACITY, tank.liters + liters)
    if tank.starved then
        tank.starved = nil
        tank.restart_after_fill = true
    end
    return true, ("Added %.1f L for $%d. Tank: %.1f / %d L."):format(
        liters, cost, tank.liters, FUEL_CAPACITY)
end

local function refuel_target(now)
    if not fuel_enabled then
        return nil, "Enable Drive Dial > Fuel system first."
    end

    local ped = PLAYER.PLAYER_PED_ID()
    if PED.GET_VEHICLE_PED_IS_IN(ped, false) ~= 0 then
        return nil, "Get out of the car and stand beside the pump to refuel."
    end

    local vehicle = last_driven_for_fuel
    if vehicle == 0 or not ENTITY.DOES_ENTITY_EXIST(vehicle)
        or not tanks[vehicle] or entities.handle_to_pointer(vehicle) ~= tanks[vehicle].pointer then
        vehicle = PED.GET_VEHICLE_PED_IS_IN(ped, true)
    end
    if vehicle == 0 or not ENTITY.DOES_ENTITY_EXIST(vehicle) then
        return nil, "Drive the car first so Drive Dial can track its tank."
    end
    local pointer = entities.handle_to_pointer(vehicle)
    local tank = tanks[vehicle]
    if pointer == 0 or not tank or tank.pointer ~= pointer then
        return nil, "Drive the car first so Drive Dial can track its tank."
    end
    if ENTITY.GET_ENTITY_SPEED(vehicle) >= 0.75 then
        return nil, "Stop the car before refueling."
    end
    if FIRE.IS_ENTITY_ON_FIRE(vehicle) or VEHICLE.GET_VEHICLE_BODY_HEALTH(vehicle) <= 0 then
        return nil, "This car is too damaged to refuel."
    end
    local driver = VEHICLE.GET_PED_IN_VEHICLE_SEAT(vehicle, -1, false)
    if driver ~= 0 and driver ~= ped then
        return nil, "Get the other driver out before refueling this car."
    end

    local car_position = ENTITY.GET_ENTITY_COORDS(vehicle, false)
    local position = ENTITY.GET_ENTITY_COORDS(ped, false)
    if not find_pump(position, car_position, now) then
        return nil, "Park at a marked gas station and get out beside your car or a pump."
    end
    if tank.liters >= FUEL_CAPACITY then
        return nil, "The tank is already full."
    end
    return tank, nil, CASH_STAT[ENTITY.GET_ENTITY_MODEL(ped) & 0xFFFFFFFF]
end

local function refuel_near_pump(now)
    if menu.is_open() then
        next_fill_at, fill_error = nil, nil
        return false
    end
    local tank, _, stat = refuel_target(now)
    if not tank then
        next_fill_at, fill_error = nil, nil
        return false
    end
    if not stat then
        show_fuel_prompt("Switch to Michael, Franklin, or Trevor to pay for fuel.")
        return true
    end
    if not util.is_key_down(REPAIR_KEY) then
        next_fill_at, fill_error = nil, nil
    elseif not next_fill_at or now >= next_fill_at then
        next_fill_at = now + REFUEL_INTERVAL_MS
        local success, message = buy_fuel(stat, tank, 1)
        fill_error = not success and message or nil
        if tank.liters >= FUEL_CAPACITY then
            util.toast(message)
        end
    end
    show_fuel_prompt(fill_error or ("Hold E to refuel  |  $%d/L  |  %.1f / %d L"):format(
        FUEL_PRICE, tank.liters, FUEL_CAPACITY))
    return true
end

menu.action(root, "Refuel at pump", {"drivedialrefuel"}, "Buy fuel while standing by your car at a gas station.", function()
    if not story_mode() then
        return
    end
    pump_scan_at = 0
    local tank, reason, stat = refuel_target(util.current_time_millis())
    if not tank then
        util.toast(reason)
    elseif not stat then
        util.toast("Switch to Michael, Franklin, or Trevor to pay for fuel.")
    else
        local _, message = buy_fuel(stat, tank, FUEL_CAPACITY)
        util.toast(message)
    end
end)

local function stop_smoke(state)
    if state.smoke then
        GRAPHICS.STOP_PARTICLE_FX_LOOPED(state.smoke, false)
        state.smoke, state.smoke_scale = nil, nil
    end
end

local function update_smoke(vehicle, state)
    if state.heat < SMOKE_CLEAR then
        stop_smoke(state)
        return
    end

    local scale = state.heat >= 0.84 and 0.95 or 0.65
    if state.smoke then
        if state.smoke_scale ~= scale then
            GRAPHICS.SET_PARTICLE_FX_LOOPED_SCALE(state.smoke, scale)
            state.smoke_scale = scale
        end
    elseif state.heat >= SMOKING then
        if not STREAMING.HAS_NAMED_PTFX_ASSET_LOADED("core") then
            STREAMING.REQUEST_NAMED_PTFX_ASSET("core")
            return
        end

        local bone = ENTITY.GET_ENTITY_BONE_INDEX_BY_NAME(vehicle, "engine")
        if bone == -1 then
            bone = ENTITY.GET_ENTITY_BONE_INDEX_BY_NAME(vehicle, "bonnet")
        end
        GRAPHICS.USE_PARTICLE_FX_ASSET("core")
        local effect
        if bone == -1 then
            effect = GRAPHICS.START_PARTICLE_FX_LOOPED_ON_ENTITY(
                "ent_amb_smoke_general", vehicle, 0, 1.15, 0.55, 0, 0, 0, scale, false, false, false)
        else
            effect = GRAPHICS.START_PARTICLE_FX_LOOPED_ON_ENTITY_BONE(
                "ent_amb_smoke_general", vehicle, 0, 0, 0.30, 0, 0, 0, bone, scale, false, false, false)
        end
        if effect ~= 0 then
            state.smoke, state.smoke_scale = effect, scale
        end
    end
end

local function sample_road_load(vehicle, speed, velocity, now)
    local body = VEHICLE.GET_VEHICLE_BODY_HEALTH(vehicle)
    if not drive_sample then
        drive_sample = {speed = speed, body = body, impact_until = 0}
    end

    if ENTITY.HAS_ENTITY_COLLIDED_WITH_ANYTHING(vehicle)
        and (drive_sample.body - body >= 12 or drive_sample.speed - speed >= 3.5) then
        drive_sample.impact_until = now + IMPACT_RECOVERY_MS
        reset_limiter()
    end
    drive_sample.speed, drive_sample.body = speed, body

    local sliding = speed > LAUNCH_MAX_SPEED
        and (math.abs(velocity.x) > 0.38 * math.max(velocity.y, 1)
            or velocity.y <= 0 or control_held(HANDBRAKE))
    return sliding, now < drive_sample.impact_until
end

local function update_engine(vehicle, pointer, speed, load, now)
    local state = engines[vehicle]
    if state and state.pointer ~= pointer then
        stop_smoke(state)
        engines[vehicle], state = nil, nil
    end
    local heating = damage_enabled and load > 0
    if not state then
        if not heating then
            return nil
        end
        state = {pointer = pointer, heat = 0, updated = now}
        engines[vehicle] = state
    end

    local elapsed = math.min((now - state.updated) / 1000, 0.1)
    state.updated = now
    local running = VEHICLE.GET_IS_VEHICLE_ENGINE_RUNNING(vehicle)
    if heating and running then
        -- Airflow slows the temperature rise. A stationary burnout heats up faster.
        state.heat = math.min(1, state.heat + load * (0.135 - math.min(speed, 35) * 0.0014) * elapsed)
    else
        state.heat = math.max(0, state.heat - (0.043 + math.min(speed, 40) * 0.0015) * elapsed)
    end

    if state.heat < SMOKING then
        state.hot_seconds = nil
    elseif heating and running then
        state.hot_seconds = (state.hot_seconds or 0) + elapsed
        local health = VEHICLE.GET_VEHICLE_ENGINE_HEALTH(vehicle)
        if health > LIMP_HEALTH then
            VEHICLE.SET_VEHICLE_ENGINE_HEALTH(vehicle, math.max(LIMP_HEALTH, health - 120 * elapsed))
        end
    end
    if heating and running and state.heat >= SHUTDOWN
        and (state.hot_seconds or 0) >= MIN_SMOKING_SECONDS and state.fault ~= "stalled" then
        state.fault = "stalled"
        local health = VEHICLE.GET_VEHICLE_ENGINE_HEALTH(vehicle)
        if health > LIMP_HEALTH then
            VEHICLE.SET_VEHICLE_ENGINE_HEALTH(vehicle, LIMP_HEALTH)
        end
        VEHICLE.SET_VEHICLE_ENGINE_ON(vehicle, false, true, true)
        util.toast("Engine shut down from overheating. Stop safely and check under the hood.")
    elseif state.fault == "stalled" and running then
        VEHICLE.SET_VEHICLE_ENGINE_ON(vehicle, false, true, true)
    end

    if state.fault == "limp" and VEHICLE.GET_VEHICLE_ENGINE_HEALTH(vehicle) >= 950 then
        local position = ENTITY.GET_ENTITY_COORDS(vehicle, false)
        for _, shop in ipairs(WORKSHOPS) do
            if distance_squared(position, shop) < 45^2 then
                state.fault, state.heat, state.hot_seconds = nil, 0, nil
                util.toast("Workshop repair complete. Full power restored.")
                break
            end
        end
    end
    return state
end

local function maintain_engines(driven, now)
    for vehicle, state in pairs(engines) do
        if not ENTITY.DOES_ENTITY_EXIST(vehicle) or entities.handle_to_pointer(vehicle) ~= state.pointer
            or VEHICLE.GET_VEHICLE_BODY_HEALTH(vehicle) <= 0 then
            stop_smoke(state)
            engines[vehicle] = nil
        else
            if vehicle ~= driven then
                state.heat = math.max(0, state.heat - 0.055 * (now - state.updated) / 1000)
                state.updated = now
                if state.heat < SMOKING then
                    state.hot_seconds = nil
                end
            end
            update_smoke(vehicle, state)
            if vehicle ~= driven and state.heat == 0 and not state.fault then
                engines[vehicle] = nil
            end
        end
    end
end

local function clear_repair()
    repair_vehicle, repair_started = 0, nil
end

local function nearby_repair_vehicle(ped, use_menu)
    local seated = PED.GET_VEHICLE_PED_IS_IN(ped, false)
    if seated ~= 0 and not use_menu then
        return 0
    end

    local position = ENTITY.GET_ENTITY_COORDS(ped, false)
    local selected, closest = 0, REPAIR_RANGE^2
    local refusal

    local function consider(vehicle)
        if vehicle == 0 or not ENTITY.DOES_ENTITY_EXIST(vehicle) then
            return
        end
        local model = ENTITY.GET_ENTITY_MODEL(vehicle)
        if not (VEHICLE.IS_THIS_MODEL_A_CAR(model) or VEHICLE.IS_THIS_MODEL_A_BIKE(model)) then
            return
        end

        local bone = ENTITY.GET_ENTITY_BONE_INDEX_BY_NAME(vehicle, "bonnet")
        local hood = bone >= 0 and ENTITY.GET_WORLD_POSITION_OF_ENTITY_BONE(vehicle, bone)
            or ENTITY.GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS(vehicle, 0, 1.6, 0.4)
        local distance = seated == vehicle and 0 or distance_squared(position, hood)
        if use_menu and seated == 0 then
            distance = math.min(distance, distance_squared(position, ENTITY.GET_ENTITY_COORDS(vehicle, false)))
        end
        if distance >= closest then
            return
        end

        local driver = VEHICLE.GET_PED_IN_VEHICLE_SEAT(vehicle, -1, false)
        if ENTITY.GET_ENTITY_SPEED(vehicle) >= 0.75 or (seated == vehicle and driver ~= ped)
            or (driver ~= 0 and driver ~= ped) then
            refusal = "Stop fully before starting a roadside repair."
            return
        end

        local pointer = entities.handle_to_pointer(vehicle)
        local health = VEHICLE.GET_VEHICLE_ENGINE_HEALTH(vehicle)
        if pointer == 0 or health <= -4000 or VEHICLE.GET_VEHICLE_BODY_HEALTH(vehicle) <= 0
            or FIRE.IS_ENTITY_ON_FIRE(vehicle) then
            refusal = "This vehicle is too badly damaged for a roadside repair."
            return
        end
        local tank = tanks[vehicle]
        if fuel_enabled and tank and tank.pointer == pointer and tank.liters == 0 then
            refusal = "The tank is empty. Refuel before trying to restart."
            return
        end
        local state = engines[vehicle]
        local fault = state and state.pointer == pointer and state.fault
        local stopped_engine = use_menu and not VEHICLE.GET_IS_VEHICLE_ENGINE_RUNNING(vehicle)
        if fault ~= "stalled" and not stopped_engine
            and (fault == "limp" or health > (use_menu and MENU_REPAIR_HEALTH or LIMP_HEALTH)) then
            refusal = fault == "limp" and "The car is already in limp mode. Use a workshop for a full repair."
                or "The engine is running without significant damage."
            return
        end
        selected, closest = vehicle, distance
    end

    if seated ~= 0 then
        consider(seated)
    else
        for vehicle, state in pairs(engines) do
            if state.fault == "stalled" then
                consider(vehicle)
            end
        end
        consider(PED.GET_VEHICLE_PED_IS_IN(ped, true))
    end
    return selected, refusal
end

local function patch_engine(vehicle, ped, now)
    local pointer = entities.handle_to_pointer(vehicle)
    local state = engines[vehicle]
    if not state or state.pointer ~= pointer then
        state = {pointer = pointer, updated = now}
        engines[vehicle] = state
    end
    state.fault, state.heat, state.hot_seconds = "limp", HOT, nil
    state.restart_attempts, state.next_restart = 0, now
    VEHICLE.SET_VEHICLE_ENGINE_HEALTH(vehicle, LIMP_HEALTH)
    VEHICLE.SET_VEHICLE_UNDRIVEABLE(vehicle, false)
    if VEHICLE.GET_IS_DOOR_VALID(vehicle, HOOD) then
        VEHICLE.SET_VEHICLE_DOOR_SHUT(vehicle, HOOD, false)
    end
    clear_repair()
    if PED.GET_VEHICLE_PED_IS_IN(ped, false) == vehicle then
        util.toast("Engine patched. Checking restart.")
    else
        VEHICLE.SET_VEHICLE_ENGINE_ON(vehicle, false, true, false)
        util.toast("Engine patched. Get back in to test the restart.")
    end
end

local function check_repaired_engine(vehicle, state, now)
    if VEHICLE.GET_IS_VEHICLE_ENGINE_RUNNING(vehicle) and VEHICLE.IS_VEHICLE_DRIVEABLE(vehicle, false) then
        state.restart_attempts, state.next_restart = nil, nil
        util.toast("Engine running in limp mode. Visit a workshop for full power.")
        return
    end
    if now < state.next_restart then
        return
    end

    if state.restart_attempts >= 2 then
        state.restart_attempts, state.next_restart = nil, nil
        util.toast("GTA couldn't restart this engine. The roadside repair did not restore driveability.")
        return
    end

    if state.restart_attempts == 1 then
        -- Reset GTA's mechanical damage flags, then restore the roadside limits.
        local body_health = VEHICLE.GET_VEHICLE_BODY_HEALTH(vehicle)
        local tank_health = VEHICLE.GET_VEHICLE_PETROL_TANK_HEALTH(vehicle)
        VEHICLE.SET_VEHICLE_ENGINE_HEALTH(vehicle, LIMP_HEALTH)
        VEHICLE.SET_VEHICLE_FIXED(vehicle)
        VEHICLE.SET_VEHICLE_BODY_HEALTH(vehicle, body_health)
        VEHICLE.SET_VEHICLE_PETROL_TANK_HEALTH(vehicle, math.max(tank_health, 650))
    end
    VEHICLE.SET_VEHICLE_ENGINE_HEALTH(vehicle, LIMP_HEALTH)
    VEHICLE.SET_VEHICLE_UNDRIVEABLE(vehicle, false)
    VEHICLE.SET_VEHICLE_ENGINE_ON(vehicle, true, true, false)
    state.restart_attempts = state.restart_attempts + 1
    state.next_restart = now + 650
end

local function roadside_repair(now, repair_pressed)
    local ped = PLAYER.PLAYER_PED_ID()
    local selected = nearby_repair_vehicle(ped, false)
    if selected ~= repair_vehicle then
        clear_repair()
        repair_vehicle = selected
    end
    if selected == 0 or menu.is_open() then
        repair_started = nil
        return
    end

    local hood_closed = VEHICLE.GET_IS_DOOR_VALID(selected, HOOD)
        and VEHICLE.GET_VEHICLE_DOOR_ANGLE_RATIO(selected, HOOD) < 0.2
    local message
    if hood_closed then
        repair_started = nil
        message = "E  Open hood"
        if repair_pressed then
            VEHICLE.SET_VEHICLE_DOOR_OPEN(selected, HOOD, false, false)
        end
    elseif not util.is_key_down(REPAIR_KEY) then
        repair_started = nil
        message = "Hold E  Roadside repair"
    else
        repair_started = repair_started or now
        local progress = math.min(1, (now - repair_started) / ROADSIDE_REPAIR_MS)
        message = ("Roadside repair  %d%%"):format(math.floor(progress * 100))
        if progress == 1 then
            patch_engine(selected, ped, now)
        end
    end
    directx.draw_text(0.38, 0.80, message, 0, 0.74, white, false)
end

menu.action(root, "Roadside repair", {"drivedialrepair"}, "Patch a stopped car and check that the engine restarts.", function()
    if not story_mode() then
        return
    end
    local ped = PLAYER.PLAYER_PED_ID()
    local vehicle, refusal = nearby_repair_vehicle(ped, true)
    if vehicle == 0 then
        util.toast(refusal or "Stop the car, then try again from the driver seat or nearby.")
        return
    end
    patch_engine(vehicle, ped, util.current_time_millis())
end)

local function release_drive_effects()
    local effect = drive_effect
    drive_effect = nil
    if not effect or not ENTITY.DOES_ENTITY_EXIST(effect.vehicle)
        or entities.handle_to_pointer(effect.vehicle) ~= effect.pointer then
        return
    end
    if effect.tune ~= 0 then
        VEHICLE.MODIFY_VEHICLE_TOP_SPEED(effect.vehicle, 0)
    end
    if effect.pops then
        AUDIO.ENABLE_VEHICLE_EXHAUST_POPS(effect.vehicle, false)
    end
end

local function get_drive_effect(vehicle, pointer)
    if drive_effect and drive_effect.pointer ~= pointer then
        release_drive_effects()
    end
    if not drive_effect then
        drive_effect = {vehicle = vehicle, pointer = pointer, tune = 0, pops = false,
            stock_speed = VEHICLE.GET_VEHICLE_ESTIMATED_MAX_SPEED(vehicle)}
    end
    return drive_effect
end

local function apply_top_speed(effect, tune)
    if effect.tune ~= tune then
        VEHICLE.MODIFY_VEHICLE_TOP_SPEED(effect.vehicle, tune)
        effect.tune = tune
    end
end

local function set_exhaust_pops(effect, enabled)
    if effect.pops ~= enabled then
        AUDIO.ENABLE_VEHICLE_EXHAUST_POPS(effect.vehicle, enabled)
        effect.pops = enabled
    end
end

local function apply_drive_profile(vehicle, speed, forward_speed, gear, limiting, cutting, engine, effect)
    if limiting then
        local recovery_torque = engine and engine.fault == "limp" and 0.52 or 1.2
        if engine and engine.heat >= SMOKING then
            recovery_torque = recovery_torque * (1 - 0.45 * engine.heat)
        end
        VEHICLE.SET_VEHICLE_CHEAT_POWER_INCREASE(vehicle, cutting and recovery_torque * 0.45
            or recovery_torque)
        return
    end

    local profile = modes[mode]
    local torque = profile.torque or 1
    if engine and engine.fault == "limp" then
        VEHICLE.SET_VEHICLE_CHEAT_POWER_INCREASE(vehicle, speed < 20 and 0.52 or 0.24)
        return
    end
    if engine and engine.heat >= SMOKING then
        VEHICLE.SET_VEHICLE_CHEAT_POWER_INCREASE(vehicle, torque * (1 - 0.60 * engine.heat))
        return
    end
    if not profile.assist or gear < 1 or not VEHICLE.GET_IS_VEHICLE_ENGINE_RUNNING(vehicle) then
        return
    end

    local throttle = PAD.GET_CONTROL_NORMAL(0, ACCELERATE)
    if throttle > 0.05 and forward_speed >= 0 and not control_held(HANDBRAKE)
        and not control_held(BRAKE) then
        VEHICLE.SET_VEHICLE_CHEAT_POWER_INCREASE(vehicle, 1 + (torque - 1) * throttle)
        local assist_limit = math.max(20, effect.stock_speed) * (1 + profile.tune / 100)
        if speed > 0.5 and speed < assist_limit and VEHICLE.IS_VEHICLE_ON_ALL_WHEELS(vehicle)
            and not ENTITY.IS_ENTITY_IN_WATER(vehicle) then
            local force = profile.assist * throttle * (1 - (speed / assist_limit)^2)
            ENTITY.APPLY_FORCE_TO_ENTITY_CENTER_OF_MASS(vehicle, 0, 0, force, 0, false, true, true, false)
        end
    end
end

util.on_stop(function()
    update_station_blips(false)
    if story_mode() then
        release_drive_effects()
    end
    if cash_buffer then
        memory.free(cash_buffer)
    end
    for vehicle, state in pairs(engines) do
        stop_smoke(state)
        if story_mode() and state.fault == "stalled" and ENTITY.DOES_ENTITY_EXIST(vehicle)
            and entities.handle_to_pointer(vehicle) == state.pointer then
            VEHICLE.SET_VEHICLE_ENGINE_ON(vehicle, false, true, false)
        end
    end
end)

util.create_tick_handler(function()
    local press_up, press_down = pressed(MOUSE_5), pressed(MOUSE_4)
    local next_mode, previous_mode = pressed(PAGE_UP), pressed(PAGE_DOWN)
    local repair_pressed = pressed(REPAIR_KEY)
    local now = util.current_time_millis()
    if not story_mode() then
        update_station_blips(false)
        for _, state in pairs(engines) do
            stop_smoke(state)
        end
        active_vehicle, selected_gear, max_gear, shift_deadline = 0, nil, nil, nil
        exit_vehicle, exit_until, exit_task_at = 0, 0, nil
        drive_sample, drive_effect, last_fuel_sample = nil, nil, nil
        last_driven_for_fuel = 0
        nearby_pump, pump_scan_at, next_fill_at = 0, 0, nil
        clear_repair()
        reset_limiter()
        return
    end
    update_station_blips(fuel_enabled and show_gas_stations)
    local vehicle = driver_vehicle()
    local accept_binds = vehicle ~= 0 and not menu.is_open()
    if accept_binds and next_mode ~= previous_mode then
        cycle_mode(next_mode and 1 or -1)
    end
    if vehicle ~= active_vehicle then
        release_drive_effects()
        active_vehicle, selected_gear, max_gear, shift_deadline = vehicle, nil, nil, nil
        drive_sample, last_fuel_sample = nil, nil
        reset_limiter()
    end
    if vehicle == 0 then
        maintain_engines(0, now)
        if HUD.IS_PAUSE_MENU_ACTIVE() then
            next_fill_at = nil
            clear_repair()
        elseif repair_started or not refuel_near_pump(now) then
            roadside_repair(now, repair_pressed)
        else
            clear_repair()
        end
        return
    end
    clear_repair()
    next_fill_at = nil

    local pointer = entities.handle_to_pointer(vehicle)
    if pointer == 0 then
        return
    end

    local speed = ENTITY.GET_ENTITY_SPEED(vehicle)
    local velocity = ENTITY.GET_ENTITY_SPEED_VECTOR(vehicle, true)
    local forward_speed = velocity.y
    local current = entities.get_current_gear(pointer)
    local rpm = entities.get_rpm(pointer)
    local tank = update_fuel(vehicle, pointer, rpm, now)
    local empty = tank and tank.liters <= 0
    local engine = engines[vehicle]
    local fault = engine and engine.pointer == pointer and engine.fault
    if fault == "limp" and engine.restart_attempts and not empty then
        check_repaired_engine(vehicle, engine, now)
    end
    local effect = get_drive_effect(vehicle, pointer)
    apply_top_speed(effect, not empty and not fault and modes[mode].tune or 0)
    local limiter_active, cutting, overrev, heat_load = false, false, false, 0
    if mode == MANUAL and not empty and fault ~= "stalled" then
        local sliding, recovering_from_impact = sample_road_load(vehicle, speed, velocity, now)
        max_gear = max_gear or drive_gear_count(vehicle)
        local handbrake_launch = speed < LAUNCH_MAX_SPEED and forward_speed > -0.5
            and control_held(HANDBRAKE)
        local holding_gear = max_gear > 0 and current >= 1
            and (forward_speed >= 0.5 or (sliding and math.abs(velocity.x) >= LAUNCH_MAX_SPEED))
        if holding_gear then
            selected_gear = selected_gear or math.min(current, max_gear)
            if shift_deadline then
                if current == selected_gear then
                    shift_deadline = nil
                elseif now >= shift_deadline then
                    local refused_gear = selected_gear
                    selected_gear, shift_deadline = math.min(current, max_gear), nil
                    util.toast(("Gear %d did not engage. Holding gear %d."):format(refused_gear, current))
                end
            end

            if accept_binds and press_up ~= press_down then
                shift(press_up and 1 or -1)
            end
            entities.set_next_gear(pointer, selected_gear)

        else
            selected_gear, shift_deadline = nil, nil
        end

        -- The limiter also runs at a standstill, independently of gear control.
        if not shift_deadline and not recovering_from_impact and (holding_gear or handbrake_launch) then
            limiter_active, cutting = apply_limiter(vehicle, pointer, rpm, speed, current, now, handbrake_launch)
        else
            reset_limiter()
        end

        if not sliding and not recovering_from_impact and not ENTITY.IS_ENTITY_IN_AIR(vehicle) then
            -- Road speed can mechanically overrev a short first gear even with the pedal up.
            local too_fast_in_first = current == 1 and forward_speed >= FIRST_GEAR_OVERSPEED
            local driven_past_redline = forward_speed >= 10 and rpm >= 1 and not limiter_active
            overrev = holding_gear and not shift_deadline and (too_fast_in_first or driven_past_redline)
            if overrev then
                heat_load = 1.55
            elseif limiter_active then
                heat_load = 1
            end
        end
    else
        drive_sample = nil
    end

    engine = update_engine(vehicle, pointer, speed, heat_load, now)
    maintain_engines(vehicle, now)
    local warning
    if (engine and engine.fault == "stalled") or empty then
        reset_limiter()
        apply_top_speed(effect, 0)
        set_exhaust_pops(effect, false)
        warning = empty and "OUT OF FUEL" or "ENGINE STALLED"
    else
        set_exhaust_pops(effect, limiter_active)
        apply_drive_profile(vehicle, speed, forward_speed, current, limiter_active, cutting, engine, effect)
        if engine and engine.heat >= SMOKING then
            warning = "OVERHEATING"
        elseif engine and engine.fault == "limp" then
            warning = "LIMP MODE"
        elseif overrev then
            warning = "SHIFT UP"
        elseif engine and engine.heat >= HOT then
            warning = "ENGINE HOT"
        end
    end

    if show_hud then
        local gear = current > 0 and tostring(current) or (forward_speed < -0.35 and "R" or "N")
        local displayed_rpm = math.max(0, math.min(1, entities.get_rpm(pointer)))
        local heat = engine and engine.heat or 0
        draw_dial(speed, gear, displayed_rpm, limiter_active, cutting, warning, heat, tank)
    end
end)
