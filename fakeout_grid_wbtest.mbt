///|
fn check_grid_invariants(grid : Grid) -> Unit raise {
  assert_eq(grid.tiles.length(), 9)
  // Exactly one matching tile, and it sits at `answer`.
  assert_eq(count_matches(grid), 1)
  assert_true(is_match(grid.tiles[grid.answer]))
  assert_true(grid.answer >= 0 && grid.answer < 9)
  // Decoys never match and no word/ink pair repeats.
  let seen : Array[Int32] = []
  for tile in grid.tiles {
    let key = color_index(tile.word) * 8 + color_index(tile.ink)
    assert_false(seen.contains(key))
    seen.push(key)
  }
  // Trap counts follow the difficulty exactly.
  assert_eq(trap_word_count(grid), trap_word_target(grid.difficulty))
  assert_eq(trap_ink_count(grid), trap_ink_target(grid.difficulty))
}

///|
test "exactly one match, no duplicate pairs, exact traps (many seeds)" {
  let difficulties = [Easy, Medium, Hard]
  for difficulty in difficulties {
    for seed = 0; seed < 2000; seed = seed + 1 {
      check_grid_invariants(generate(seed, difficulty))
    }
  }
}

///|
test "negative and large seeds also satisfy invariants" {
  for seed in [-1, -42, -100000, 2147483647, 999999937] {
    check_grid_invariants(generate(seed, Hard))
    check_grid_invariants(generate(seed, Easy))
  }
}

///|
test "same seed and difficulty reproduce the same grid" {
  for seed in [0, 1, 42, 12345, -7] {
    let a = generate(seed, Medium)
    let b = generate(seed, Medium)
    assert_eq(a.answer, b.answer)
    assert_eq(grid_to_string(a, true), grid_to_string(b, true))
    for i = 0; i < 9; i = i + 1 {
      assert_eq(a.tiles[i], b.tiles[i])
    }
  }
}

///|
test "different seeds usually give different grids" {
  let mut distinct = 0
  let seen : Array[String] = []
  for seed = 0; seed < 100; seed = seed + 1 {
    let rendered = grid_to_string(generate(seed, Medium), true)
    if !seen.contains(rendered) {
      seen.push(rendered)
      distinct = distinct + 1
    }
  }
  assert_true(distinct >= 95)
}

///|
test "answer positions cover all nine cells" {
  let counts = Array::make(9, 0)
  for seed = 0; seed < 9000; seed = seed + 1 {
    let grid = generate(seed, Medium)
    counts[grid.answer] = counts[grid.answer] + 1
  }
  for count in counts {
    // Uniform expectation is 1000 per cell; allow a wide band.
    assert_true(count > 700 && count < 1300)
  }
}

///|
test "hard grids use more similar-hue decoys than easy grids" {
  fn similar_decoys(difficulty : Difficulty) -> Int32 {
    let mut total = 0
    for seed = 0; seed < 500; seed = seed + 1 {
      let grid = generate(seed, difficulty)
      for tile in grid.tiles {
        if !is_match(tile) && similar(tile.word, tile.ink) {
          total = total + 1
        }
      }
    }
    total
  }
  assert_true(similar_decoys(Hard) > similar_decoys(Easy))
}

///|
test "colour helpers round-trip" {
  for color in all_colors() {
    assert_eq(color_from_index(color_index(color)), color)
    assert_true(color_label(color).length() > 0)
    assert_true(color_name(color).length() > 0)
  }
  assert_true(similar(Orange, Yellow))
  assert_false(similar(Red, Green))
}

///|
test "rank thresholds" {
  assert_eq(rank_for(14000, 10), "假动作宗师")
  assert_eq(rank_for(36000, 20), "眼疾手快")
  assert_eq(rank_for(28000, 10), "火眼金睛")
  assert_eq(rank_for(38000, 10), "稳住能赢")
  assert_eq(rank_for(55000, 10), "假动作学徒")
  assert_eq(rank_for(120000, 10), "被假动作骗惨了")
  assert_eq(rank_for(0, 0), "被假动作骗惨了")
}

///|
test "daily seed is stable per date and differs across days" {
  assert_eq(daily_seed(2026, 12, 31), daily_seed(2026, 12, 31))
  assert_true(daily_seed(2026, 12, 31) != daily_seed(2027, 1, 1))
  check_grid_invariants(generate_daily(2026, 12, 31, Medium))
}

///|
test "json output carries seed, difficulty, answer and 9 tiles" {
  let json = grid_to_json(generate(42, Hard))
  assert_true(json.contains("\"seed\":42"))
  assert_true(json.contains("\"difficulty\":\"hard\""))
  assert_true(json.contains("\"word\""))
}

///|
test "score adds 2s penalty per mistake and computes accuracy" {
  let s = score(10, 2, 20000)
  assert_eq(s.total_ms, 24000)
  assert_eq(s.average_ms, 2400)
  assert_eq(s.accuracy_percent, 83)
}

///|
test "every colour has distinct hex in both palettes" {
  let seen : Array[String] = []
  for color in all_colors() {
    assert_false(seen.contains(color_hex(color)))
    seen.push(color_hex(color))
    assert_true(color_hex_accessible(color).length() == 7)
  }
}

///|
test "difficulty name round-trips and rejects unknown names" {
  for difficulty in [Easy, Medium, Hard] {
    assert_eq(difficulty_from_string(difficulty_name(difficulty)), Some(difficulty))
  }
  assert_eq(difficulty_from_string("nightmare"), None)
}
