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
while leaving the drive mode active. To exit, press GTA's normal vehicle exit
button. If GTA leaves you seated, Drive Dial requests a normal door exit once
the car is nearly stopped.

## Drive modes

- **Auto** uses GTA's stock shifting and torque.
- **Sport**, **Sport+**, and **Track** progressively raise acceleration and
  GTA's vehicle top-speed tuning. They shift automatically.
- **Manual** uses the strongest tune and holds the chosen forward gear. At
  redline it leaves the accelerator input live and uses uneven, short RPM and
  torque cuts with GTA's exhaust pops enabled. The sound comes from the car's
  engine and exhaust profile. At a standstill, hold the handbrake and floor the
  accelerator to try it. If a requested gear fails to engage, Drive Dial
  returns to the last engaged gear.

## Fuel

Each newly driven vehicle starts with a random amount of fuel between 5%
and 95% of its simulated 55 L tank. Drive Dial keeps the remaining fuel for
that vehicle when you get out, get back in, or switch cars, including fuel
you bought. The gauge shows the remaining fuel with a five-segment bar. Idling uses fuel, hard acceleration
and high RPM use more, and a damaged tank can leak. Under the same driving
conditions, Sport burns 20% more than Auto, Sport+ 40% more, Track 65% more,
and Manual 90% more. An empty tank shuts off the engine.

Look for **Gas Station** fuel icons on the main map. Park beside a pump,
get out, and stand beside it. Hold **E** to buy fuel gradually, or choose
**Drive Dial → Refuel at pump** to buy as much as you can afford up to a full
tank.

Fuel costs **$4 per liter** from Michael's, Franklin's, or Trevor's Story Mode
cash. If a pump is missed, stand beside your parked car within the marked gas
station forecourt. Switch off **Drive Dial → Fuel system** to hide fuel, remove
station icons, and disable fuel consumption and empty-tank stalls. Fuel levels
last for the current script session.

## Overheating and repair

The gauge shows a simulated engine temperature, starting at 90°C. Sustained
redlining heats the engine. The warning goes amber before smoke starts around
119°C. Smoke gets heavier as temperature rises. The engine can shut down only
after reaching 140°C and spending at least six seconds under load in the
smoking range. Smoke can linger for a while during cooldown. Drive Dial pauses heat buildup during
sideways slides, airborne moments, and briefly after a detected impact. GTA's
normal crash damage still applies. Driving near 60 mph in first gear puts extra
stress on the engine even with the accelerator released. Shift up or slow down
to end that load. The **Redline engine damage** toggle disables additional heat
buildup.

1. After a shutdown, pull over and get out. Walk to the front of the vehicle
   and press **E** to open the hood if it has one.
2. Hold **E** to patch the engine. You can also use **Drive Dial → Roadside
   repair** from the driver's seat or while beside the stopped car. The menu
   action applies the patch immediately. Get in if you are outside. Drive Dial
   checks the restart and reports whether GTA made the car driveable in **Limp
   Mode**. If the tank is empty, refuel first.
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
it reports torque-only limiting in a Stand toast. Exhaust pops depend on the
vehicle's sound profile. The RPM field signature is
documented in [GTAVManualTransmission](https://github.com/ikt32/GTAVManualTransmission/blob/master/Gears/Memory/VehicleExtensions.cpp).

The limiter's short drop and recovery are based on how the
[rusEFI hard limiter](https://github.com/rusefi/rusefi/blob/master/firmware/controllers/limp_manager.cpp)
cuts spark and resumes below its RPM threshold.

## Rival Circuit

Install and start [Rival Circuit.lua](Rival%20Circuit.lua) in Stand. The
current build displays **Rival Circuit v1.4 loaded** at startup.
**Sandy Shores Night Drags** meet runs from **20:00 to 04:00 in GTA time**.
Look for the airfield's race marker. The meet has a custom-car lineup and
NPCs sitting on cars, cheering, drinking, and smoking on the adjacent short
runway. The crowd reacts when a heat launches and when you win.

Bring your own car. Stop near staging and press **J**, or choose **Stage next
heat** in the Rival Circuit menu. The script lines up both cars for a 402 m
drag. Wait for **GO** and cross the finish at the orange map blip. You can change lanes
during a heat. Between wins, drive back to the start or stop and select
**Return to staging**.

The eight-driver knockout has a quarterfinal, semifinal, and final. You drive
your own heats, and the bracket resolves the other pairings in the background.
Winning the final earns a title. **Tournament standings** shows your round,
titles, and record. **Max-build lineup** brings the strongest cars to the next
meet. The course uses the long Sandy Shores runway centerline documented by
[FiveM-Localizer](https://github.com/Wetter42/FiveM-Localizer).

With **Rival payback** enabled, beating an elite rival can lead to a later
NPC drive-by out on the road. It only targets the same vehicle you used to
beat that rival, while you are in it. You can turn **Rival payback** off in the
Rival Circuit menu.

## Hitman

Install and start [Hitman.lua](Hitman.lua) in Stand. Choose **Hitman → Accept
contract**, follow the map route to the target, eliminate the target NPC, and
leave the area. Rank increases every two completions. Higher ranks add more
guards, armor, heavier weapons, reinforcements, and armored security vehicles.

Both scripts run in Story Mode and keep progression for the current script
session. Each script can be installed and run on its own.
