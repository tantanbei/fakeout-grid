# Examples

Run the demo CLI from the repository root:

```bash
moon run cmd/main
```

It prints one grid per difficulty for seed 42, the daily-challenge grid
for 2026-12-31, its JSON form, and a rank example.

Library use:

```moonbit
let grid = @fakeout_grid.generate(42, Hard)
let daily = @fakeout_grid.generate_daily(2026, 12, 31, Medium)
let json = @fakeout_grid.grid_to_json(grid)
let result = @fakeout_grid.score(10, 2, 20000)
```
