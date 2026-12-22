# عزم — design notes

## World
A soft studio morning, taken from the owner's reference: mint light from the upper left, warm cream
through the middle, peach in the lower right. Frosted cream cards rest on it with a light top edge and
one warm shadow. Teal is the only action colour; coral belongs to food and energy; lilac to the body;
amber to warm-ups and records.

| Role | Light | Dark |
|---|---|---|
| Wash | `#D2EDE3 → #F6F0E7 → #F8D9C4` | `#10241F → #111614 → #2A1B15` |
| Card | `#FFFCF7` at 74 % + material | `#18221F` at 86 % |
| Ink / muted | `#16302A` / `#5F6F69` | `#EDF5F1` / `#94A59F` |
| Action (button fill) | `#25A385 → #117A62` | same |
| Rings, bars | `#2BAE8E` | `#3CCBA6` |
| Coral | `#F08566` (text `#B94F35`) | `#F4957A` |

## Type
- Arabic titles: **Thmanyah Serif Display**; every other Arabic weight: **El Messiri** (owner's NeverMind system).
- Latin and every number in both languages: **Readex Pro**, Western digits.
- The Kit copy's `UFFont` reads these faces from `UF.world.fonts` (`Kit/README.md`). Widgets use the same faces.

## Signature moments
1. **The bar** (`Azm/DesignSystem/Stage`): Home is one object, one number and one button. The object is the day's
   lift in steel: a bar with the real plates per side, or a dumbbell, kettlebell or weight stack; bodyweight days
   show a counter. A finger turns it, and a heavier load is slower to start, coasts longer and taps harder.
   Plates are lettered AZM and use competition colours. A rest day is an empty bar.
2. **Loading**: every weight change slides plates on or off, with a steel knock.
3. **Rest**: the view swings to face the plate, which turns, slows with the time left and stops upright at zero.
4. **Record**: a gold plate lands on the end of the bar, in the session and on the finish screen. Confetti only
   when records were broken.
5. **Card → workout**: the iOS 18 zoom transition from the routine into the detail.

With Reduce Motion the object is still and plates change in place. VoiceOver reads the load ("60 kilograms, each
side: 20"). The object is physical, so it is never mirrored in Arabic. `-page stage` shows every object.

## Rules kept
- Charts and timelines run left to right in both languages; everything else mirrors.
- Gradients don't mirror on their own: card washes pick their start side from the layout direction.
- Sheets and covers re-apply direction and locale (`.presented()`).
- Card photos have the athlete on the right; in Arabic they are mirrored so text gets the open side.
- 44 pt targets, labels on icon-only buttons, Reduce Motion respected by every entrance.
- No fake numbers: steps say "sample" without a sensor, sample history is labelled and removable.

## Imagery
27 images generated with Codex (`Design/art-prompts.tsv`, `Design/gen-art.sh`), men only, one model
look (Middle Eastern, short beard, teal kit) for continuity. `Design/process-art.py` sizes them.

## Exercise films

Every exercise is shown by a film, not a photo: one grey, faceless athlete, working muscles in red, on paper.
The red deepens as the effort peaks. Nothing else in the frame has a colour. Reduce Motion shows the poster only.
How they are made: `Design/exercise-films/README.md`.

## App icon

The owner's mark: `Design/icon/azm-mark-source.png`, traced to `azm-mark.svg`. `Design/icon/make-icon.py` writes the
app icon (light, dark, tinted) and the template image the widgets, Live Activity and notifications use
(`Shared/Mark.xcassets`), so there is one mark everywhere. The earlier ring icon stays in `Design/icon` as history.
