# Drive Dial

Drive Dial is a Stand Lua script for GTA V Story Mode. A transparent
tachometer sits in the lower right and shows speed, engaged gear, and drive mode
while you drive a car or motorcycle.

## Install and bind

1. Copy `Drive Dial.lua` into Stand's `Lua Scripts` folder. The usual Windows
   location is `%APPDATA%\Stand\Lua Scripts`. Replace the older copy if you
   already have Drive Dial installed.
2. In Stand, open **Lua Scripts** and start **Drive Dial**. If it was already
   running, stop it and start it again.
3. Assign a Stand hotkey to **Cycle drive mode**. Mouse 4 and Mouse 5 are
   already enabled for Manual shifts while driving with the Stand menu closed.

| Action | Stand command | Bind |
| --- | --- | --- |
| Cycle drive mode | `drivedialmode` | Assign in Stand, for example F7 |
| Upshift | `drivedialup` | Mouse 4 |
| Downshift | `drivedialdown` | Mouse 5 |

**Use MPH** switches between mph and km/h. **Show speedometer** hides the gauge
while leaving the drive mode active.

## Drive modes

- **Auto** uses GTA's stock shifting and torque.
- **Sport**, **Sport+**, and **Track** shift automatically and apply torque
  boosts of 15%, 25%, and 35%, respectively.
- **Manual** requests and holds your selected forward gear. At redline, the
  limiter briefly cuts the accelerator until revs fall or you upshift. GTA
  handles the launch, braking, and reverse.

Manual requires Stand's `entities.set_next_gear` API and GTA's maximum drive gear
count native. Cloud checks use mocked Stand and GTA APIs. Verify rendering,
mouse input, and gear behavior in Story Mode on your installation.
