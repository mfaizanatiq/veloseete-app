# Veloseete design system

One rule: **pages pick tokens and components; they never invent values.**
Tokens live in `Veloseete/Design/Theme.swift` (`VS.*`) and `Shared/TextStyle.swift` (also used by widgets).

## Tokens

| Area | API | Notes |
|---|---|---|
| Colour | `VS.Color.*` | Adaptive light/dark. Amber *text* uses `warningInk`; amber dots/fills use `warning`. Forced-dark surfaces use `VS.Color.accent(for:)`. |
| Text | `VS.TextStyle.hero … label` | Size is fixed by the token, weight is per use. |
| Symbols | `VS.TextStyle.Symbol.tick … hero` | Glyph sizes for SF Symbols only (8 to 84 pt). |
| Spacing | `VS.Spacing.xxs 4 · tight 6 · xs 8 · snug 10 · sm 12 · row 14 · md 16 · relaxed 18 · roomy 20 · card 22 · lg 24 · module 28 · xl 40` | Also `pageInset`, `sheetInset`, `gutter`. |
| Radius | `VS.Radius.tiny 10 · compact 14 · control 16 · row 18 · metric/chip 20 · field 22 · hero 28 · card 32 · panel 36 · sheet 40` | Plus `modal 34`, `device 38`. |
| Tap target | `.vsTapTarget(side)` | Last modifier on controls drawn under 44 pt. Layout is unchanged. |

## Components (use these, don't rebuild them)

- `VSSegmentedControl` — every two-or-more-way switch. Styles: `.surface` (pages), `.map` (over the map).
- `PrimaryCTAButton` — the lime full-width action.
- `GlassCard` / `.glassCard(elevated:)` — cards. Fill tokens: `cardFill`, `cardFillRaised`.
- `VSSelectableChip`, `VSInputField`, `MetricInset`, `VSToggleStyle`, `VSIcon`.
- `EfficiencyUnitToggle` stays separate: a compact inline two-way toggle that sits inside heroes.

## Flagging problems

```bash
python3 tools/design/lint_design_system.py            # list every finding
python3 tools/design/lint_design_system.py --check    # fail on anything new vs baseline
python3 tools/design/lint_design_system.py --update-baseline   # after a deliberate cleanup
```

Rules: literal radius, padding and spacing numbers; `.font(.system(`; raw hex colours; raw `Color.white/black`;
amber text on `warning`; hand-rolled segmented controls. Add `// lint:ignore` to a line that is deliberately off-system.
`lint_baseline.json` records today's leftovers, so `--check` only fails on new drift.

## Open work

See `DESIGN_SYSTEM_AUDIT.md` for the open findings the linter can't catch (surface semantics, icon sets, CTA duplicates).
