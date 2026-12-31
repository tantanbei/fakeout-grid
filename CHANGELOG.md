# Changelog

## Unreleased
- Daily challenge seed from date (`daily_seed`, `generate_daily`)
- JSON serialisation (`grid_to_json`) for frontends
- Score summary with 2s mistake penalty and accuracy
- Display palettes, including a colourblind-safer set
- Difficulty name parsing (`difficulty_from_string`)
- CLI demo shows the daily grid and JSON output

## 0.1.0
- Seeded Stroop 3x3 grid generator: exactly one match, no duplicate
  word/ink pairs, exact trap counts per difficulty
- Demo CLI and invariant tests over thousands of seeds
