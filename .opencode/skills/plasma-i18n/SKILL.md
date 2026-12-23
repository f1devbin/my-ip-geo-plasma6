---
name: Plasma i18n parity
description: Add or update every visible UI string in i18n.js for all 7 translated languages (de, fr, es, it, pt, zh, ru) with placeholders and plural forms.
---

# Plasma i18n parity

All visible strings go through `package/contents/ui/i18n.js` via `root.t(key, args)` or
`root.tn(noun, n, args)`. English is both the source language and fallback; the dictionary in
`TRANSLATIONS` contains only the 7 translated languages: `de`, `fr`, `es`, `it`, `pt`, `zh`, `ru`.

## Adding a string

1. In QML use a literal English key: `root.t("Download failed")` or
   `root.t("Connected to %1", [name])`. Avoid building keys dynamically (tests only scan literals).
2. Add the exact same key to **each** of the 7 language objects under `var TRANSLATIONS`. Keep keys
   alphabetically ordered within each language block to reduce merge noise.
3. Keep every placeholder (`%1`, `%2`, ...) and preserve meaning; word order may differ per language.
4. Never add an `en` dictionary block; `I18n.text()` falls back to the key itself when a language is
   missing.

## Counted nouns (plurals)

For `root.tn("hop", n, args)` add/update the noun in `PLURALS` with all languages including `en`:

- `en`, `de`, `es`, `it`, `pt`: `one` / `other`
- `fr`: `one` / `other` (test checks 0 uses `one`)
- `zh`: `one` / `other` (same form)
- `ru`: `one` / `few` / `many` (1, 2-4, 5+ with the 11-14 exceptions)
- Every form must contain exactly the `%1` placeholder; `I18n.plural()` inserts the count.

## Verification

```bash
node tests/test_i18n.js package/contents/ui/main.qml
tests/run.sh
./build.sh
```

`test_i18n.js` extracts every literal `root.t("...")` and `root.tn("...")` from all UI `.qml` files
(plus the month abbreviations) and requires exact key parity, placeholder parity and plural forms.
`tools/efficiency-audit.sh` also runs this parity check. Do not commit or publish unless asked.
