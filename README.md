# fakeout-grid

Seeded Stroop-style 3×3 colour-word grid generator, written in MoonBit.
用 MoonBit 写的 Stroop 风格九宫格生成器：九个格子里只有一个「字义 = 墨色」，用最快速度找到它。

![license](https://img.shields.io/badge/license-MIT-blue)

## What it is / 这是什么

Each grid has nine tiles. A tile shows a colour word (红/黄/蓝/绿/紫/橙/黑/白)
printed in an ink colour. Exactly one tile has word meaning == ink colour;
the other eight are decoys whose word and ink differ. This is the classic
Stroop effect turned into a reaction game: your brain reads the word faster
than it sees the ink, so decoys that share the answer word or the answer ink
("traps") slow you down.

每个九宫格里只有一个格子的字义和墨色一致，其余八个都是干扰项。
难度越高，陷阱越多（同字异色 / 同色异字）、颜色越接近（橙/黄、蓝/紫），越难找。

Guarantees, by construction and covered by tests:

- exactly one matching tile per grid;
- no repeated word/ink pair inside a grid;
- trap counts are exact per difficulty (Easy 1+1, Medium 2+2, Hard 3+3);
- the same seed + difficulty always reproduces the same grid;
- answer positions are uniform over the nine cells.

## Run / 运行

Requires the [MoonBit toolchain](https://www.moonbitlang.com/download/).

```bash
moon check        # type-check
moon test         # run tests (8 tests, incl. 6000-grid invariant sweep)
moon run cmd/main # demo CLI: one grid per difficulty, answers revealed
```

Demo output (seed 42):

```text
fakeout-grid demo (seed=42)
每个格子是「字/墨色」，只有一个字和颜色是对的。

[easy] seed=42
白/黑  黄/紫  红/黑
黄/黄  绿/白  黑/蓝
橙/紫  紫/黄  蓝/橙
answer: index 3 (row 2, col 1) 黄/黄
...
rank example: 20 rounds in 36.0s -> 眼疾手快
```

## API sketch

```moonbit
let grid = @lib.generate(42, @lib.Difficulty::Hard)
grid.tiles          // Array[Tile], length 9, row-major
grid.answer         // Int, index 0-8 of the single matching tile
@lib.count_matches(grid)     // always 1
@lib.trap_word_count(grid)   // decoys sharing the answer word
@lib.trap_ink_count(grid)    // decoys sharing the answer ink
@lib.grid_to_string(grid, false) // render as 字/墨色 lines
@lib.rank_for(36000, 20)     // rank title from total ms + rounds
```

Core types: `Color` (8 colours), `Difficulty` (`Easy`/`Medium`/`Hard`),
`Tile { word, ink }`, `Grid { tiles, answer, difficulty, seed }`.

The generator uses a small seeded LCG, so grids are reproducible across
platforms for a given seed — handy for daily challenges, replays and tests.
It is not suitable for cryptography or gambling.

## Layout

```text
fakeout_grid.mbt          library: colours, generator, rendering, rank
fakeout_grid_wbtest.mbt   white-box tests
cmd/main/main.mbt         demo CLI
moon.mod / moon.pkg       module and package descriptors
```

## License

MIT. See [LICENSE](LICENSE).


## Roadmap

- [x] Seeded 3x3 generator with difficulty levels
- [x] Daily challenge seed, JSON output, score summary
- [x] Colourblind-safer palette
- [ ] Configurable grid sizes (2x2 to 5x5)
- [ ] More colour themes
- [ ] Publish to mooncakes.io
