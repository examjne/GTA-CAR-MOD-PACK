# Drive Dial

Drive Dial is a Stand Lua script for GTA V Story Mode. It puts speed, gear,
drive mode, and an RPM bar on the right side of the screen while you drive a
car or motorcycle.

## Install and bind

1. Copy `Drive Dial.lua` into Stand's `Lua Scripts` folder. The usual Windows
   location is `%APPDATA%\Stand\Lua Scripts`.
2. In Stand, open **Lua Scripts**, start **Drive Dial**, then open its menu.
3. Use Stand's hotkey assignment on the three actions below. Choose keys that
   are free in your GTA and Stand controls. You can also run each action
   directly from the menu.

| Action | Stand command | Suggested bind |
| --- | --- | --- |
| Cycle drive mode | `drivedialmode` | F7 |
| Upshift | `drivedialup` | Page Up |
| Downshift | `drivedialdown` | Page Down |

The suggested keys are optional. **Use MPH** switches between mph and km/h.
**Show speedometer** hides the gauge while leaving the drive mode active.

## Drive modes

- **Auto** uses GTA's stock shifting and torque.
- **Sport** keeps automatic shifting and applies a 15% torque boost.
- **Manual** requests and holds a forward gear through Stand's transmission
  API. Use the shift binds while moving forward. GTA handles the launch,
  braking, and reverse. The gauge shows the gear the car actually engaged.

Manual needs a Stand build that exposes `entities.set_next_gear` and a GTA V
build with the maximum drive gear count native. Check both HUD and shifting in
Story Mode on your installation. This repository's cloud checks use mocked
Stand and GTA APIs.
