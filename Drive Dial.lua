-- Stand Lua script for GTA V Story Mode.
util.require_natives(1681379138)

local modes = {
    {name = "AUTO", accent = {r = 0.25, g = 0.86, b = 0.92, a = 1}},
    {name = "SPORT", accent = {r = 1, g = 0.49, b = 0.25, a = 1}},
    {name = "MANUAL", accent = {r = 0.48, g = 0.94, b = 0.62, a = 1}},
}
local AUTO, SPORT, MANUAL = 1, 2, 3
local CAN_SHIFT = type(entities.set_next_gear) == "function"
local mode, show_hud, use_mph = AUTO, true, true
local active_vehicle, selected_gear, max_gear = 0, nil, nil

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

local function cycle_mode()
    if not story_mode() then
        return
    end
    mode = mode % #modes + 1
    if mode == MANUAL and not CAN_SHIFT then
        mode = AUTO
        util.toast("Manual requires a Stand version with entities.set_next_gear.")
    end
    selected_gear = nil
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
        selected_gear = math.max(1, math.min(max_gear, (selected_gear or current) + delta))
    end
end

local root = menu.list(menu.my_root(), "Drive Dial", {}, "Story Mode speedometer and drive modes")
menu.action(root, "Cycle drive mode", {"drivedialmode"}, "Automatic, Sport, and Manual.", cycle_mode)
menu.action(root, "Upshift", {"drivedialup"}, "Shift up one gear in Manual.", function() shift(1) end)
menu.action(root, "Downshift", {"drivedialdown"}, "Shift down one gear in Manual.", function() shift(-1) end)
menu.toggle(root, "Show speedometer", {}, "Show the right-side gauge while driving.", function(value)
    show_hud = value
end, true)
menu.toggle(root, "Use MPH", {}, "Turn off to display km/h.", function(value)
    use_mph = value
end, true)

local panel = {r = 0.034, g = 0.052, b = 0.076, a = 0.94}
local inset = {r = 0.09, g = 0.126, b = 0.17, a = 1}
local border = {r = 0.19, g = 0.24, b = 0.30, a = 0.88}
local text = {r = 0.94, g = 0.97, b = 1, a = 1}
local muted = {r = 0.62, g = 0.71, b = 0.80, a = 1}
local redline = {r = 1, g = 0.31, b = 0.27, a = 1}

local function draw_dial(speed, gear, rpm)
    local accent = modes[mode].accent
    local width, height = directx.get_client_size()
    if width <= 0 or height <= 0 then
        return
    end

    local scale = (16 / 9) * height / width
    local x, y = 0.976 - 0.18 * scale, 0.60
    local function rect(left, top, w, h, color)
        directx.draw_rect(x + left * scale, y + top, w * scale, h, color)
    end
    local function label(left, top, value, size, color)
        directx.draw_text(x + left * scale, y + top, value, 0, size, color, false)
    end

    rect(0, 0, 0.18, 0.175, border)
    rect(0.001, 0.002, 0.178, 0.171, panel)
    rect(0.001, 0.002, 0.178, 0.003, accent)
    label(0.011, 0.012, modes[mode].name, 0.55, accent)

    local units = use_mph and "MPH" or "KM/H"
    local conversion = use_mph and 2.236936 or 3.6
    label(0.010, 0.035, ("%03d"):format(math.floor(speed * conversion + 0.5)), 1.48, text)
    label(0.012, 0.094, units, 0.48, muted)

    rect(0.124, 0.036, 0.045, 0.072, inset)
    label(0.132, 0.041, "GEAR", 0.40, muted)
    label(0.137, 0.059, gear, 0.95, text)

    rect(0.011, 0.119, 0.158, 0.001, border)
    label(0.011, 0.127, "RPM", 0.43, muted)
    for index = 1, 12 do
        local fill = math.max(0, math.min(1, rpm * 12 - index + 1))
        local left = 0.011 + (index - 1) * 0.0132
        rect(left, 0.151, 0.0115, 0.009, inset)
        if fill > 0 then
            rect(left, 0.151, 0.0115 * fill, 0.009, index >= 11 and redline or accent)
        end
    end
end

util.create_tick_handler(function()
    local vehicle = driver_vehicle()
    if vehicle ~= active_vehicle then
        active_vehicle, selected_gear, max_gear = vehicle, nil, nil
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
    if mode == SPORT then
        -- GTA applies this torque multiplier for the current frame.
        VEHICLE.SET_VEHICLE_CHEAT_POWER_INCREASE(vehicle, 1.15)
    elseif mode == MANUAL then
        max_gear = max_gear or drive_gear_count(vehicle)
        if max_gear < 1 or current <= 0 or forward_speed < 0.5 then
            -- Let GTA handle stopping, reverse, and the launch into first.
            selected_gear = nil
        else
            selected_gear = selected_gear or math.min(current, max_gear)
            entities.set_next_gear(pointer, selected_gear)
        end
    end

    if show_hud then
        local gear = current > 0 and tostring(current) or (forward_speed < -0.35 and "R" or "N")
        draw_dial(speed, gear, entities.get_rpm(pointer))
    end
end)
