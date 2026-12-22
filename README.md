# عزم — Azm

A native SwiftUI iPhone strength-training app, Arabic first with full English, built on the
open-source **openGym** project and on Ufuq's components, in the soft "studio morning" look of the
reference design (mint → cream → peach, frosted cream cards, teal for action, coral for food).

## Interface review

- Home shows a rolling seven-day strip. Selecting a day loads the bar with that day's lift. **Start workout** opens the first set directly; tap the words above it for the routine's details. Today's activity and the week's chart are in Progress, podcasts in Workouts.
- Tap the history icon on Home or Progress to find a session by movement or routine. Records opens a filtered history. Choose an active day in the weekly volume chart to inspect its sessions.
- The session starts in Focus. Use the list icon to open all sets and the scope icon to return. The preference is local. Undo reverses the last set completed in Focus.
- The editor can copy weight, reps or duration to later unfinished work sets for that exercise. Completed sets and warm-ups retain their own values.
- In Nutrition, tap + for one serving or a food name to adjust the portion. Tap a logged meal to edit its slot and quantity. Older meals count as one serving.
- Sample history is opt-in during setup. Manual weight entries are independent of imported measurements.

## Run

```bash
cd عزم-Azm
xcodegen generate
open Azm.xcodeproj
```

- `Design/tools/build.sh` builds for the simulator and installs.
- `Design/tools/shot.sh out.png -page home [-lang en] [-scheme dark|light|proStyle]` captures one screen.
- Pages: `stage onboarding setup home workouts library routine plans exercise session finish progress history records recap nutrition logfood weigh settings`.
- Flags: `-seed` (sample history), `-fresh` (erase), `-nosave` (don't write), `-routine <id>`, `-exercise <id>`, `-tick`, `-rest` (session with rest), `-day <n>` (Home, days from today), `-list` (list mode with `-nosave`), `-empty` (skip automatic seeding). Use a dedicated simulator for QA.

### Tests

Generate the project with XcodeGen, select the Azm scheme and run Product → Test on an iPhone simulator.
The scheme includes both AzmTests and AzmUITests. Unit tests use an in-memory store.
UI tests use a fresh preview of the log with writes disabled (`-nosave`) and sample steps.

## What it does

| Screen | What happens |
|---|---|
| Onboarding | Welcome, then pick one of openGym's plans, your name, and whether to start with a sample history |
| Home | The day's lift as a 3D bar with your real plates (or its own tool), its weight, the change since last time, start or resume |
| Workouts | Workout sessions from your plan first, plus a searchable exercise library with equipment filters |
| Workout detail | Photo, minutes/kcal/level, every move with today's weight from the progression rule |
| Session | Weights pre-filled, warm-ups built automatically, plates slide on as the weight changes, tick a set → a plate that winds down with the rest, records caught live (gold plate), live volume |
| Finish | Your best set on the bar, with a gold plate for a record; time, volume, sets, energy, new records |
| Progress | Volume trend (week/month/3 months), today's rings and steps, estimated 1RM per lift, sets per muscle, body weight vs goal, records |
| Nutrition | Calorie goal, macros, today's meals (tick when eaten), log food (local foods included) |
| Coach | Chat with Apple's on-device model through read-only tools over your log; drafts a weekly plan you approve. Clear states on devices that can't run it |
| Plan builder | Switch on your days, give each a ready workout or build your own; edit any day's moves, sets, reps/seconds and rest |
| Settings | Ufuq's appearance/language reveal, name, plan, progression rule, morning reminder, Apple Health, goals, sound/haptics, sample/erase, About (openGym credit) |
| Widgets | Home Screen small/medium/large, Lock Screen circular/rectangular/inline, and a session Live Activity with Dynamic Island: rest countdown with −15 / +15 / skip |
| Notifications | Morning reminder on training days naming the workout; "rest is over" when the timer ends in the background |
| Apple Health | Saves workouts (strength training + energy) and weigh-ins; reads steps, active energy and weight |

## What comes from openGym

openGym (github.com/DuarteSantos8/openGym) is a self-hosted gym tracker (React + Node). Azm is a native
rewrite of its training core, not a wrapper:

- **Exercise catalogue**: 47 exercises from `catalogue/exercises/*.json` with Arabic names, descriptions and
  steps from `catalogue/i18n/ar.json` (`Resources/Data/exercises.json`). 15 exercises had no Arabic steps
  upstream; Azm translated them (`arSource: "azm"` in the JSON).
- **Plans**: the starter plans from `api/coach/core/starter-plans.js` (CC-BY-4.0), moved to a Sunday-first week.
- **Logic** ported to Swift: progression (linear with deload, double), Epley 1RM, plate math, warm-up ramp,
  live records (weight / reps / e1RM / volume), honest session reading. See `Azm/Core/Logic`.
- **Exercise media**: every exercise has its own short 3D film (`Resources/Films`), made in-house from
  `Design/exercise-films`: equipment from gym3d (MIT), a body from MakeHuman (CC0). The older GIF loops in
  `Resources/Images` remain as a fallback. To replace a film, add `exercise-<id>.mp4` and `.jpg` there
  and regenerate the Xcode project with `xcodegen`.
  Use the exercise ID in `Resources/Data/exercises.json`. openGym's media terms are in its
  [third-party notices](https://github.com/DuarteSantos8/openGym/blob/main/NOTICE.md#exercise-media-stills-and-animations).

### Licence

openGym's code is **AGPL-3.0**. Azm's logic files are ports of it and the catalogue text is its data, so Azm
is a derivative work and is released under **AGPL-3.0** as a whole (see `LICENSE`). The complete source is at
https://github.com/TurkiHassan/azm, linked from the App Store page (About names the licence and links openGym). The plans are
CC-BY-4.0 (attribution is in Settings). Bundled fonts and sounds keep their own licences (Kenney sounds: see
`Kit/Sounds/KENNEY-LICENSE.txt`). The equipment in the exercise films is from gym3d, MIT: see
`Design/exercise-films/GYM3D-LICENSE.txt`.

## Honesty rules kept

- No account, no server for the training log, no fake social proof ("2M+ users" from the reference became "Built on openGym").
- What does use the network, and says so in Settings: podcasts (Apple's directory and each show's host; a
  search sends the typed words to Apple) and match scores (a public Supabase table and club crests). Nothing
  from the log goes with them. Weights imported from Apple Health stay out of iCloud Backup.
- Steps come from the phone's motion sensor; where there is none (simulator) the screen says "sample".
- Sample history is labelled and removable in one tap.
- The progression's reason is shown next to every target.

## Capabilities

App Group `group.com.turki.azm` (app ↔ widgets), HealthKit, Live Activities. Entitlements are declared in
`project.yml` (XcodeGen rewrites the `.entitlements` files from there). Build for a device with
`-allowProvisioningUpdates` so Xcode registers them.

The coach runs on Apple's on-device model (Foundation Models, iOS 26+, Apple Intelligence devices): see `Docs/AI-COACH.md`.

## Layout

```
Azm/App            entry, root, router
Azm/Core           models, catalogue, logic (openGym ports), store (JSON on device), step counter
Azm/DesignSystem   theme, background, soft cards, buttons, rings, charts, tab bar
Azm/Features       Onboarding, Home, Workouts, Builder, Session, Activity, Nutrition, Settings
AzmWidgets         widget extension: Today widget (6 families), session Live Activity
Shared             compiled into app and widgets: widget snapshot (App Group), Live Activity attributes and intents
Kit                copy of Studio's Kit (Ufuq components, sound, haptics, motion) — see Kit/README.md
Resources          fonts (Thmanyah Sans, Readex Pro), images, exercise films, exercises.json
Design             art prompts + generator, art processing, build/shot tools
```
