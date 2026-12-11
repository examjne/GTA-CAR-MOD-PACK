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
- **Sport**, **Sport+**, and **Track** shift automatically and apply torque
  boosts of 15%, 25%, and 35%, respectively.
- **Manual** holds the chosen forward gear. At redline it pulses torque and
  drops the engine RPM while leaving the accelerator held. GTA uses the car's
  own loaded engine sound as the revs dip and recover. To try it at a
  standstill, hold the handbrake and floor the accelerator for about half a
  second. The gauge displays **REV LIMIT** while
  the limiter is active. If a requested gear fails
  to engage, Drive Dial returns to the gear GTA actually engaged. GTA handles
  the launch, braking, and reverse.
- **Redline engine damage** is enabled by default. After roughly four seconds
  of sustained limiting, the engine starts taking damage and can smoke or
  fail. Staying on the limiter for up to twelve seconds can blow the car up.
  Lift off or complete a shift to stop building redline time. Use the toggle
  to keep the limiter without engine damage.

Manual requires Stand's `entities.set_next_gear` API and GTA's maximum drive gear
count native. Cloud checks use mocked Stand and GTA APIs. Verify rendering,
mouse input, and gear behavior in Story Mode on your installation.

The audible RPM bounce uses a game-build-dependent RPM field. Drive Dial checks
it against Stand's RPM reading before writing. If it cannot verify the field,
it reports torque-only limiting in a Stand toast. The RPM field signature is
documented in [GTAVManualTransmission](https://github.com/ikt32/GTAVManualTransmission/blob/master/Gears/Memory/VehicleExtensions.cpp).
