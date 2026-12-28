# PROJECT VICE

An original open-world game set in the fictional city of Vice Coast. Built with Godot 4.8. No content from any other game.

![Menu](Documentation/screenshots/menu.jpg)

| | |
|---|---|
| ![Pier at sunset](Documentation/screenshots/pier.jpg) | ![Ocean Parade](Documentation/screenshots/cafe.jpg) |
| ![Driving](Documentation/screenshots/drive_ultrawide.jpg) | ![Phone](Documentation/screenshots/phone.jpg) |
| ![Port Halcyon](Documentation/screenshots/port.jpg) | ![Blue Heron](Documentation/screenshots/ship.jpg) |
| ![Boat in Halcyon Bay](Documentation/screenshots/boat.jpg) | ![Lantern Bridge](Documentation/screenshots/bridge.jpg) |
| ![Lantern Key at night](Documentation/screenshots/lantern_key.jpg) | ![Boat dock](Documentation/screenshots/boat_dock.jpg) |
| ![In a taxi](Documentation/screenshots/taxi.jpg) | ![Lucian Vale](Documentation/screenshots/vale.jpg) |
| ![Inside a shop](Documentation/screenshots/shop_inside.jpg) | ![Fishing from the pier](Documentation/screenshots/fishing.jpg) |
| ![Getting into the car](Documentation/screenshots/car_door.jpg) | ![Dashboard](Documentation/screenshots/dashboard.jpg) |
| ![A wet night on Flamingo Avenue](Documentation/screenshots/wet_night.jpg) | ![A car with a history](Documentation/screenshots/old_car.jpg) |
| ![Umbrellas in the rain](Documentation/screenshots/umbrellas.jpg) | ![The gate after the deal](Documentation/screenshots/gate.jpg) |
| ![Arcade](Documentation/screenshots/arcade.jpg) | ![Water taxi](Documentation/screenshots/water_taxi.jpg) |
| ![Halcyon Clinic](Documentation/screenshots/clinic.jpg) | ![Coastline Motors](Documentation/screenshots/showroom.jpg) |
| ![Harbour office](Documentation/screenshots/harbour_office.jpg) | ![Crouching](Documentation/screenshots/crouch.jpg) |
| ![Indicators](Documentation/screenshots/indicators.jpg) | |

These are unedited frames from the game.

**Status: playable slice (0.8.0).** It has a small city of five districts, a bridge to the island Lantern Key, eighteen missions and jobs in three chapters, taxis, five vehicle types, two boats, eleven buildings to walk into, fishing and living streets. It is not a finished AAA game; see [known issues](Documentation/KNOWN_ISSUES.md).

## Play
Install Godot 4.8, then:

```
godot --headless --path game --import
godot --path game
```

To make a standalone build, see [BUILDING](Documentation/BUILDING.md).

## Controls
| Action | Keyboard | Gamepad |
|---|---|---|
| Move / drive | WASD or arrows | left stick, triggers |
| Look | mouse | right stick |
| Run | Shift | left stick click |
| Sprint (uses stamina) | Q | left shoulder |
| Jump, climb / handbrake | Space | A |
| Crouch | Ctrl or X | B |
| Interact | E | X |
| Enter / leave a vehicle | F | Y |
| Phone | Tab or P | D-pad up |
| Map | M | D-pad right |
| Photo camera | C | right shoulder |
| Change view | V | Back |
| Horn, lights, flip car or refloat boat | H, L, R | right stick click, D-pad down, D-pad left |
| Indicators | , and . | shoulder buttons |
| Pause | Esc | Start |

Keys and gamepad buttons can be changed in **Settings > Controls**, and prompts on screen follow the change.

**Taxi:** call one with the Taxi app on the phone or walk up to a yellow cab that is standing still, press the vehicle key and pick a place. During the ride the interact key skips to the end and the vehicle key asks the driver to stop.

**Climbing:** walk up to a ledge or fence up to 2 m high and jump.

**Fishing:** press the interact key at the end of the pier, on a dock or on the harbour quay. Press it again when the float goes under, then hold it to reel and let go when the line is tight. The Fish Market in Port Halcyon buys the catch.

**Indoors:** Threadline, Papaya Juice, a hotel, the Moonlight Cinema with an arcade, the Lantern Bakery, Solaria Tower with its viewing deck, a warehouse, Halcyon Clinic, the car showroom Coastline Motors, the harbour office and Kai's home have real rooms. Shops close at night.

Boats lie at the docks on the beach and on Lantern Key. They use the driving controls: brake is reverse, handbrake tightens a turn. Leave a boat anywhere, it stays there. Let go of the throttle next to a free berth and it comes alongside.

**Test Drive and Parcel Run:** ask at the back wall of Coastline Motors for a timed lap in a Vireo GT, or at the counter of the harbour office for five parcels. The map marks every address; you choose the order. Both open after the first mission.

**Water taxi:** after Across the Bay, Iris on Lantern Key has a job for anyone with a boat.

Touch screens get an on-screen joystick and buttons that can be moved, one layout for walking and one for driving, in **Settings > Controls**.

## На български
Играта има български интерфейс: **Settings > Display > Language**. Започни с Надя в кафенето Sol & Salt. Лодките са на кея на плажа, близо до кафенето: качваш се с **F**. Такси се вика от телефона, спринтът е на **Q**, а клавишите се сменят от **Настройки > Управление**. Ново в 0.8.0: клиника, автосалон с тест драйв, пристанищен офис с прогноза за времето и куриерски обход с пет адреса.

## Documentation
[Architecture](Documentation/ARCHITECTURE.md) ·
[Building](Documentation/BUILDING.md) ·
[Testing](Documentation/TESTING.md) ·
[Test results](Documentation/TEST_RESULTS.md) ·
[Testing on Android](Documentation/ANDROID_TESTING.md) ·
[Performance](Documentation/PERFORMANCE_REPORT.md) ·
[Audit](Documentation/FULL_AUDIT.md) ·
[Bugs](Documentation/BUG_TRACKER.md) ·
[Technical debt](Documentation/TECHNICAL_DEBT.md) ·
[Plan](Documentation/DEVELOPMENT_PLAN.md) ·
[Known issues](Documentation/KNOWN_ISSUES.md) ·
[Roadmap](Documentation/ROADMAP.md) ·
[Changelog](Documentation/CHANGELOG.md) ·
[Assets and licences](Documentation/ASSETS.md) ·
[Development log](Documentation/DEVLOG.md)
