-- Stand Lua script for GTA V Story Mode.
util.require_natives(1681379138)

local modes = {
    {name = "AUTO", accent = {r = 0.25, g = 0.86, b = 0.92, a = 1}},
    {name = "SPORT", torque = 1.15, accent = {r = 1, g = 0.65, b = 0.30, a = 1}},
    {name = "SPORT+", torque = 1.25, accent = {r = 1, g = 0.46, b = 0.25, a = 1}},
    {name = "TRACK", torque = 1.35, accent = {r = 0.96, g = 0.32, b = 0.44, a = 1}},
    {name = "MANUAL", accent = {r = 0.48, g = 0.94, b = 0.62, a = 1}},
}
local AUTO, MANUAL = 1, 5
local MOUSE_4, MOUSE_5 = 0x05, 0x06
local PAGE_UP, PAGE_DOWN = 0x21, 0x22
local ACCELERATE, EXIT_VEHICLE, HANDBRAKE = 71, 75, 76
local EXIT_GRACE_MS = 2500
local LIMIT_RPM, REARM_RPM = 0.92, 0.78
local CUT_MS, PULSE_MS = 75, 180
local LAUNCH_HOLD_MS, LAUNCH_MAX_SPEED = 450, 2.5
local SHIFT_TIMEOUT_MS = 850
local DAMAGE_AFTER_MS, FAILURE_AFTER_MS = 4000, 12000
local DAMAGE_PER_SECOND = 160
local CAN_SHIFT = type(entities.set_next_gear) == "function"
local mode, show_hud, use_mph = AUTO, true, true
local active_vehicle, selected_gear, max_gear = 0, nil, nil
local damage_enabled = true
local shift_deadline
local exit_vehicle, exit_until = 0, 0
local limit_since, limit_peak, launch_since, damage_tick
local rpm_offset, checked_rpm_offset, warned_rpm_offset
local held = {}
for _, key in ipairs({MOUSE_5, MOUSE_4, PAGE_UP, PAGE_DOWN}) do
    held[key] = util.is_key_down(key)
end

local function pressed(key)
    local down = util.is_key_down(key)
    local edge = down and not held[key]
    held[key] = down
    return edge
end

local function reset_limiter()
    limit_since, limit_peak, launch_since, damage_tick = nil, nil, nil, nil
end

local function story_mode()
    return not util.is_session_started()
        and not util.is_session_transition_active()
        and not NETWORK.NETWORK_IS_SESSION_ACTIVE()
end

local function driver_vehicle()
    if not story_mode() or HUD.IS_PAUSE_MENU_ACTIVE() then
        return 0
    end

    local ped = PLAYER.PLAYER_PED_ID()
    local vehicle = PED.GET_VEHICLE_PED_IS_IN(ped, false)
    if vehicle == 0 or VEHICLE.GET_PED_IN_VEHICLE_SEAT(vehicle, -1, false) ~= ped then
        exit_vehicle, exit_until = 0, 0
        return 0
    end

    if vehicle ~= exit_vehicle then
        exit_vehicle, exit_until = 0, 0
    end
    local now = util.current_time_millis()
    if PAD.IS_CONTROL_PRESSED(0, EXIT_VEHICLE) or PAD.IS_DISABLED_CONTROL_PRESSED(0, EXIT_VEHICLE) then
        exit_vehicle, exit_until = vehicle, now + EXIT_GRACE_MS
        return 0
    end
    if vehicle == exit_vehicle and now < exit_until then
        return 0
    end

    local model = ENTITY.GET_ENTITY_MODEL(vehicle)
    if VEHICLE.IS_THIS_MODEL_A_CAR(model) or VEHICLE.IS_THIS_MODEL_A_BIKE(model) then
        return vehicle
    end
    return 0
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
    if vehicle == 0 or vehicle ~= active_vehicle or not max_gear or max_gear < 1 then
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
menu.toggle(root, "Redline engine damage", {}, "Sustained redlining damages the engine in Manual.", function(value)
    damage_enabled = value
    reset_limiter()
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
local redline = {r = 1, g = 0.29, b = 0.32, a = 0.85}
local shadow = {r = 0.02, g = 0.03, b = 0.04, a = 0.70}

local ARC_START, ARC_SWEEP = math.rad(138), math.rad(236)
local function polar(fraction, radius)
    local angle = ARC_START + fraction * ARC_SWEEP
    return math.cos(angle) * radius, math.sin(angle) * radius
end

local function draw_dial(speed, gear, rpm, limiter_active, cutting)
    local width, height = directx.get_client_size()
    if width <= 0 or height <= 0 then
        return
    end

    local aspect = height / width
    local cx, cy = 0.974 - 0.112 * aspect, 0.824
    local profile = modes[mode]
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
    label(-0.012, 0.096, limiter_active and "REV LIMIT" or profile.name, 0.49,
        limiter_active and redline or profile.accent)
end

local function cap_engine_rpm(pointer, rpm, ceiling)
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
            if value > ceiling then
                memory.write_float(address, ceiling)
            end
            return
        end
    end

    if not warned_rpm_offset then
        warned_rpm_offset = true
        util.toast("Drive Dial: RPM audio control unavailable on this GTA build. Using torque-only limiting.")
    end
end

local function apply_limiter(vehicle, pointer, rpm, now, handbrake_launch)
    local throttle = PAD.GET_CONTROL_NORMAL(0, ACCELERATE)
    if throttle <= 0.05 or not VEHICLE.GET_IS_VEHICLE_ENGINE_RUNNING(vehicle) then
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
    if not limit_since and (rpm >= LIMIT_RPM or (launch_ready and rpm >= 0.62)) then
        limit_since, limit_peak = now, math.min(rpm, 0.97)
    end

    local cutting = false
    if limit_since then
        local phase = (now - limit_since) % PULSE_MS
        if not launch_ready and phase >= CUT_MS and rpm < REARM_RPM then
            reset_limiter()
        else
            cutting = phase < CUT_MS
            if cutting then
                VEHICLE.SET_VEHICLE_CHEAT_POWER_INCREASE(vehicle, 0.2)
            end
            -- The accelerator stays down so GTA keeps playing the car's loaded engine sound.
            -- Lower the RPM on each cut, then let the pitch climb during recovery.
            local recovery = math.max(0, (phase - CUT_MS) / (PULSE_MS - CUT_MS))
            local ceiling = limit_peak - 0.10 * (1 - recovery)
            cap_engine_rpm(pointer, rpm, ceiling)
        end
    end

    if damage_enabled and limit_since and now - limit_since >= DAMAGE_AFTER_MS then
        local elapsed = math.min(now - (damage_tick or now), 100)
        local health = VEHICLE.GET_VEHICLE_ENGINE_HEALTH(vehicle)
        if health > 0 then
            if now - limit_since >= FAILURE_AFTER_MS or health <= 100 then
                -- Reset first so a failed engine can't trigger another explosion next frame.
                reset_limiter()
                VEHICLE.SET_VEHICLE_ENGINE_HEALTH(vehicle, 0)
                VEHICLE.EXPLODE_VEHICLE(vehicle, true, false)
            else
                VEHICLE.SET_VEHICLE_ENGINE_HEALTH(vehicle, math.max(100,
                    health - DAMAGE_PER_SECOND * elapsed / 1000))
            end
        end
    end
    damage_tick = now
    return limit_since ~= nil, cutting
end

util.create_tick_handler(function()
    local press_up, press_down = pressed(MOUSE_5), pressed(MOUSE_4)
    local next_mode, previous_mode = pressed(PAGE_UP), pressed(PAGE_DOWN)
    local vehicle = driver_vehicle()
    local accept_binds = vehicle ~= 0 and not menu.is_open()
    if accept_binds and next_mode ~= previous_mode then
        cycle_mode(next_mode and 1 or -1)
    end
    if vehicle ~= active_vehicle then
        active_vehicle, selected_gear, max_gear, shift_deadline = vehicle, nil, nil, nil
        reset_limiter()
    end
    if vehicle == 0 then
        return
    end

    local pointer = entities.handle_to_pointer(vehicle)
    if pointer == 0 then
        return
    end

    local speed = ENTITY.GET_ENTITY_SPEED(vehicle)
    local forward_speed = ENTITY.GET_ENTITY_SPEED_VECTOR(vehicle, true).y
    local current = entities.get_current_gear(pointer)
    local rpm = entities.get_rpm(pointer)
    local torque = modes[mode].torque
    local limiter_active, cutting = false, false
    if torque then
        VEHICLE.SET_VEHICLE_CHEAT_POWER_INCREASE(vehicle, torque)
    elseif mode == MANUAL then
        max_gear = max_gear or drive_gear_count(vehicle)
        local handbrake_launch = speed < LAUNCH_MAX_SPEED and forward_speed > -0.5
            and (PAD.IS_CONTROL_PRESSED(0, HANDBRAKE) or PAD.IS_DISABLED_CONTROL_PRESSED(0, HANDBRAKE))
        local holding_gear = max_gear > 0 and current >= 1 and forward_speed >= 0.5
        if holding_gear then
            local now = util.current_time_millis()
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
        if not shift_deadline and (holding_gear or handbrake_launch) then
            limiter_active, cutting = apply_limiter(vehicle, pointer, rpm, util.current_time_millis(), handbrake_launch)
        else
            reset_limiter()
        end
    end

    if show_hud then
        local gear = current > 0 and tostring(current) or (forward_speed < -0.35 and "R" or "N")
        draw_dial(speed, gear, math.max(0, math.min(1, entities.get_rpm(pointer))), limiter_active, cutting)
    end
end)
