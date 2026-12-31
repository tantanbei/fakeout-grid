///|
/// Demo CLI: print one grid per difficulty for a fixed seed, then reveal
/// the answer position of each grid. In a real game the answer line is
/// only shown after the player taps, hence "on request" here.
fn main {
  let seed = 42
  println("fakeout-grid demo (seed=\{seed})")
  println(
    "每个格子是「字/墨色」，只有一个字和颜色是对的。",
  )
  let levels : Array[(@lib.Difficulty, String)] = [
    (@lib.Difficulty::Easy, "easy"),
    (@lib.Difficulty::Medium, "medium"),
    (@lib.Difficulty::Hard, "hard"),
  ]
  for (difficulty, name) in levels {
    let grid = @lib.generate(seed, difficulty)
    println("")
    println("[\{name}] seed=\{seed}")
    println(@lib.grid_to_string(grid, false))
    let answer_tile = grid.tiles[grid.answer]
    println(
      "answer: index \{grid.answer} (row \{grid.answer / 3 + 1}, col \{grid.answer % 3 + 1}) " +
      "\{@lib.color_label(answer_tile.word)}/\{@lib.color_label(answer_tile.ink)}",
    )
  }
  println("")
  println("")
  let daily = @lib.generate_daily(2026, 12, 31, @lib.Difficulty::Medium)
  println("daily 2026-12-31 (medium):")
  println(@lib.grid_to_string(daily, true))
  println(@lib.grid_to_json(daily))
  println("")
  println("rank example: 20 rounds in 36.0s -> \{@lib.rank_for(36000, 20)}")
}
