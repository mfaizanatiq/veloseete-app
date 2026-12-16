# Veloseete design system audit

Date: 15 Dec 2026. Scope: `Veloseete/Design` and `Veloseete/Features` (34 files, previews excluded).
Method: code scans for token misuse, contrast maths for every text token, and the screens seen in the simulator.

## Fixed in this pass

| Issue | Change |
|---|---|
| Light `textTertiary` was 4.0:1 on the page background (fails 4.5:1 for small text). Used 180 times. | `6A7383` -> `5C6472` (4.9:1). |
| Light `success` was 4.2:1 and `error` 4.0:1 on the page background. | `success` -> `14703A` (5.1:1), `error` -> `C21F1F` (4.95:1). |
| Amber `warning` is 3.2:1 on white (2.6:1 on the page), but was used as text in 11 places. | New `warningInk` token (`A94E08`, 4.6:1) for words; `warning` stays for fills, dots and icons. Swapped in 14 text uses. |
| `GlassCard` hard-coded its own colours, a second copy of the card fills (and slightly different from `surface`). | Named `cardFill` / `cardFillRaised` tokens in `Theme.swift`. Same values, one source. |
| Theme comments out of place (route comment sat on the wrong token). | Comments moved to the right tokens. |
| Garage: Active/Archived control forced dark; add-car button used `chip` while siblings use `surface`; card badge/ring used a different lime. | Fixed earlier this session. |

## Findings still open (need a decision)

### 1. Three different segmented controls
- `modePicker` (Trips): frosted map chrome. Fine over a map.
- `GarageFleetSegmentPicker`: surface + hairline.
- `EfficiencyUnitToggle`: `chip` track, no border, `onAccent` variant.
- Roadmap filter bar: underline tabs.

Same job, four looks. Recommend one `VSSegmentedControl(items:selection:style:)` with `.surface`, `.mapChrome`, `.onAccent` styles.

### 2. Two meanings of "elevated"
`VS.Color.surfaceElevated` is *darker* than `surface` in light mode (`F7F7F4` vs `FFFFFF`), but `glassCard(elevated: true)` is the *lightest* fill. Cards built with `fill(VS.Color.surface)` (7 places) and with `.glassCard()` (54 places) differ slightly (`161916` vs `161618` dark, `FFFFFF` vs `F8F8F5` light). Recommend: `surface` = base card, `surfaceRaised` = lifted card, remove `surfaceElevated`, and move the 7 manual fills to `.glassCard()`.

### 3. Radius scale is bypassed
40 uses of `VS.Radius`, but 42 literal radii. Off-scale values: `22` (7), `16` (6), `38` (4), `18` (4), `34` (2), `14`, `13`, `10`. Suggested snaps: 38/34 -> `card` 32 or `panel` 36; 22/18/16 -> `metric` 20; 14/13/10 stay as a new `control` 14 token if icon tiles survive.

### 4. Type scale is bypassed
506 uses of `VS.TextStyle`, but 41 `.font(.system(size:))` calls. Heaviest: Trips (9), MainTabShell (7), onboarding (6). Most are SF Symbol sizing, which is fine; the rest should use the scale.

### 5. Spacing is mostly literal
393 literal paddings vs 90 `VS.Spacing` uses. The tokens (8/12/16/24/28) match what the code uses anyway; the literals are mostly off-scale (14, 18, 10, 13). Not worth a sweep; enforce on new code.

### 6. Icons mix two systems
53 `VSIcon` (custom set) vs 49 `Image(systemName:)` (SF Symbols). Biggest SF Symbol users: Trips (10), MainTabShell (8), onboarding (6), What's new (4). Stroke weight and shape differ between the sets next to each other. Recommend mapping each to a `VSIconName`, or accept SF Symbols for status glyphs only.

### 7. Hand-rolled primary buttons
13 places build "accent capsule + navPill text" by hand instead of `PrimaryCTAButton` (RootView x2, Trips x3, Station picker x2, Roadmap, What's new, onboarding, Garage x4 inside the dark cards). Several are legitimately compact (badges), but RootView and the Station picker should use the shared button so press state, haptics and height match.

### 8. Tap targets under 44 pt
Buttons at 28 to 42 pt: Trips (28, 32 x2, 36), Fill detail (30), Profile widgets (32 x2), Station picker (34), vehicle swatches (34, 42), Tracky mood chips (42), header circles (40), onboarding skip (30). Pad the hit area with `contentShape` or a 44 pt frame without changing the drawn size.

### 9. Hard-coded colours
27 `Color(hex:)` outside `Theme`. Legitimate: vehicle paint swatches, Tracky face art, What's new preview art, splash plate. Worth moving to tokens: `0x3A3D3A` disabled-confirm fill (Trips:3383), `0xF97316` orange (TripConfirmSheet:556), `routeEnd` is a fixed colour that is not light/dark aware.

### 10. Always-dark components in a light app
Intentional: side nav rail, share-image card, Garage showroom cards (dark artwork), Splash. Unintentional: none found after the Garage fix. The bottom floating nav and `navPill` are near-black in both modes by design.

### 11. Unused / misleading API
- `GlassCard.bordered` is never used, and the name says glass while the comment says flat. Rename `Card` or drop the parameter.
- Header comments still say "mirrored from Velocity-app tailwind" and "web input #020206".

## Not covered
Dark mode screens were not re-checked after the token changes. Dynamic Type at the largest sizes, VoiceOver order and the widgets/Live Activity were not audited.
