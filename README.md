# عزم — Azm

A native SwiftUI iPhone strength-training app, Arabic first with full English, built on the
open-source **openGym** project and on Ufuq's components, in the soft "studio morning" look of the
reference design (mint → cream → peach, frosted cream cards, teal for action, coral for food).

## Run

```bash
cd عزم-Azm
xcodegen generate
open Azm.xcodeproj
```

- `Design/tools/build.sh` builds for the simulator and installs.
- `Design/tools/shot.sh out.png -page home [-lang en] [-scheme dark]` captures one screen.
- Pages: `onboarding home workouts library routine plans exercise session finish progress nutrition logfood weigh settings`.
- Flags: `-seed` (sample history), `-fresh` (erase), `-nosave` (don't write), `-routine <id>`, `-exercise <id>`, `-tick`.

## What it does

| Screen | What happens |
|---|---|
| Onboarding | Welcome, then pick one of openGym's plans, your name, and whether to start with a sample history |
| Home | Workout to start or resume, today's activity ring and metrics, this week's bars and streak, quick actions |
| Workouts | Workout sessions from your plan first, plus a searchable exercise library with equipment filters |
| Workout detail | Photo, minutes/kcal/level, every move with today's weight from the progression rule |
| Session | Weights pre-filled, warm-ups built automatically, tick a set → rest dock, records caught live (trophy + confetti), plate math, live volume |
| Finish | Time, volume, sets, energy, new records |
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
- **Not used**: openGym's exercise media. Those stills and animations are © Gym visual and licensed for
  openGym only, so every picture in Azm is generated (Codex), men only, per the brief.

### Licence

openGym's code is **AGPL-3.0**. Azm's logic files are ports of it and the catalogue text is its data, so Azm
is a derivative work and is released under **AGPL-3.0** as a whole (see `LICENSE`). The complete source is at
https://github.com/TurkiHassan/azm and is linked from Settings → About, as the licence requires. The plans are
CC-BY-4.0 (attribution is in Settings). Bundled fonts and sounds keep their own licences (Kenney sounds: see
`Kit/Sounds/KENNEY-LICENSE.txt`).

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
Resources          fonts (Thmanyah Sans, Readex Pro), images, exercises.json
Design             art prompts + generator, art processing, build/shot tools
```
