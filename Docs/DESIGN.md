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
1. **Home ring**: A scalable Readex Pro percentage sits inside the day's ring, which sweeps in with a
   bright bead at its head.
2. **Card → workout**: the iOS 18 zoom transition from the card into the detail.
3. **Tick a set**: the check fills teal with a bounce and pluck; the rest dock grows from the bottom with a
   draining ring; a set that beats history gets a gold trophy, an island toast and an emerald burst.
4. **Finish**: confetti only when records were broken.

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

## App icon

The progress ring from the app, as an object: a thick glossy ring in a deep green gradient (#0F6B52 → #06372B),
three-quarters closed with a glowing bead at its tip, around a black-and-chrome weight plate, on a white-to-light-grey
ground. Generated with Codex (`Design/icon/ring-b.png`), with its dark-mode render made from the same image
(`ring-dark.png`) and a grayscale tinted variant (`AppIcon-ring-*.png`). Prompts: `Design/icon/prompts.tsv`.
