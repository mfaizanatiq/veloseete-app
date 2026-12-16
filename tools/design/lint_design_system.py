#!/usr/bin/env python3
"""Flags design-system misuse in the app's SwiftUI code.

  python3 tools/design/lint_design_system.py            # report every finding
  python3 tools/design/lint_design_system.py --check    # fail only on NEW findings vs baseline
  python3 tools/design/lint_design_system.py --update-baseline

Rules live in RULES below; the system they enforce is described in DESIGN_SYSTEM.md.
"""
import glob, json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BASELINE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "lint_baseline.json")
SKIP = ("Design/Theme.swift", "Shared/TextStyle.swift", "CarPlay", "VehicleMark.swift")

RULES = [
    ("radius-literal", r"RoundedRectangle\(cornerRadius: \d", "Use a VS.Radius token."),
    ("padding-literal", r"\.padding\((\.\w+, )?\d", "Use a VS.Spacing token."),
    ("spacing-literal", r"(?<![A-Za-z])spacing: \d", "Use a VS.Spacing token."),
    ("system-font", r"\.font\(\.system\(", "Text: VS.TextStyle.*. Symbols: VS.TextStyle.Symbol.*."),
    ("hex-color", r"Color\(hex:", "Add a token to VS.Color instead of a raw hex."),
    ("raw-white-black", r"(?<![\w.])Color\.(white|black)\b", "Use a VS.Color token (or vsInk) so light mode works."),
    ("warning-as-text", r"Text\([^\n]*\)[^\n]*foregroundStyle\(VS\.Color\.warning\)", "Amber text must use VS.Color.warningInk."),
    ("hand-rolled-segmented", r"ForEach\([\w.]+\.allCases\)", "Segmented choices should use VSSegmentedControl."),
]

def scan():
    out = {}
    for f in sorted(glob.glob(os.path.join(ROOT, "Veloseete/**/*.swift"), recursive=True)):
        rel = os.path.relpath(f, ROOT)
        if any(s in rel for s in SKIP):
            continue
        lines = open(f).read().split("\n")
        for i, line in enumerate(lines, 1):
            if "lint:ignore" in line:
                continue
            for rule, pat, hint in RULES:
                if rule == "hand-rolled-segmented":
                    # only flag when a capsule-styled button row follows
                    if re.search(pat, line) and "Capsule()" in "\n".join(lines[i:i + 25]) and "VSSegmentedControl" not in rel:
                        out.setdefault(rule, {}).setdefault(rel, []).append(i)
                elif re.search(pat, line):
                    out.setdefault(rule, {}).setdefault(rel, []).append(i)
    return out

def counts(found):
    return {r: {f: len(v) for f, v in fs.items()} for r, fs in found.items()}

def main():
    found = scan()
    c = counts(found)
    if "--update-baseline" in sys.argv:
        json.dump(c, open(BASELINE, "w"), indent=1, sort_keys=True)
        print("Baseline written:", sum(sum(v.values()) for v in c.values()), "findings")
        return 0
    hints = {r: h for r, _, h in RULES}
    base = json.load(open(BASELINE)) if os.path.exists(BASELINE) else {}
    new = 0
    for rule in sorted(found):
        total = sum(len(v) for v in found[rule].values())
        print(f"\n[{rule}] {total} — {hints[rule]}")
        for rel, ls in found[rule].items():
            extra = len(ls) - base.get(rule, {}).get(rel, 0)
            flag = f"  NEW +{extra}" if extra > 0 else ""
            new += max(extra, 0)
            if "--check" not in sys.argv or extra > 0:
                print(f"  {rel}: lines {', '.join(map(str, ls[:8]))}{'…' if len(ls) > 8 else ''}{flag}")
    print(f"\n{sum(len(v) for fs in found.values() for v in fs.values())} findings, {new} new vs baseline.")
    return 1 if ("--check" in sys.argv and new) else 0

sys.exit(main())
