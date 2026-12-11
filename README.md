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
3. Drive with the Stand menu closed to use the built-in binds. The same
   actions are also available from the Drive Dial menu.

| Action | Stand command | Default bind |
| --- | --- | --- |
| Next drive mode | `drivedialmode` | Page Up |
| Previous drive mode | `drivedialprev` | Page Down |
| Upshift | `drivedialup` | Mouse 5 |
| Downshift | `drivedialdown` | Mouse 4 |

**Use MPH** switches between mph and km/h. **Show speedometer** hides the gauge
while leaving the drive mode active.

## Drive modes

- **Auto** uses GTA's stock shifting and torque.
- **Sport**, **Sport+**, and **Track** progressively increase throttle torque
  and add forward acceleration under load. They shift automatically.
- **Manual** uses the strongest acceleration profile and holds the chosen
  forward gear. At redline it pulses torque and drops engine RPM while leaving
  the accelerator held so GTA plays the car's own engine sound. At a
  standstill, hold the handbrake and floor the accelerator to try it. If a
  requested gear fails to engage, Drive Dial returns to the last engaged gear.

## Overheating and repair

Sustained redlining builds heat. The gauge warns you before the engine smokes,
loses power, and eventually shuts down. A shift or lifting off helps it cool.
The **Redline engine damage** toggle disables additional heat buildup.

1. After a shutdown, pull over and get out. Walk to the front of the vehicle
   and press **E** to open the hood if it has one.
2. Hold **E** until the roadside repair completes. This lets the car start
   again with reduced power in **Limp Mode**.
3. Take it to a stock **Los Santos Customs** or **Beeker's Garage** and purchase
   the in-game repair. Drive Dial restores full power when it detects the
   repaired engine near the shop.

Heat and limp-mode state are tracked per vehicle in the current script session.
Check engine behavior, particle placement, and the in-game shop handoff in
Story Mode on your installation. The cloud checks mock Stand and GTA APIs.

Manual requires Stand's `entities.set_next_gear` API and GTA's maximum drive
gear count native.

The audible RPM bounce uses a game-build-dependent RPM field. Drive Dial checks
it against Stand's RPM reading before writing. If it cannot verify the field,
it reports torque-only limiting in a Stand toast. The RPM field signature is
documented in [GTAVManualTransmission](https://github.com/ikt32/GTAVManualTransmission/blob/master/Gears/Memory/VehicleExtensions.cpp).
