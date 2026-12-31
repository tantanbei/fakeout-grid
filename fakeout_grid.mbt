///|
/// fakeout-grid: seeded Stroop-style 3x3 colour-word grid generator.
///
/// Every grid contains exactly one tile whose word meaning equals its ink
/// colour, plus eight decoy tiles whose word and ink differ. No word/ink
/// pair is ever repeated inside one grid. Difficulty controls how many
/// "trap" decoys share the answer word or the answer ink, and how strongly
/// similar hues (e.g. orange/yellow, blue/purple) are preferred.

///|
/// The eight colours a tile word or ink can take.
#derive(Eq, Debug)
pub(all) enum Color {
  Red
  Yellow
  Blue
  Green
  Purple
  Orange
  Black
  White
}

///|
/// Difficulty level of a generated grid.
#derive(Eq, Debug)
pub(all) enum Difficulty {
  Easy
  Medium
  Hard
}

///|
/// One cell of the grid: a colour word printed in an ink colour.
#derive(Eq, Debug)
pub(all) struct Tile {
  word : Color
  ink : Color
}

///|
/// A generated 3x3 grid. `tiles` has length 9 in row-major order and
/// `answer` is the index (0-8) of the single matching tile.
pub(all) struct Grid {
  tiles : Array[Tile]
  answer : Int32
  difficulty : Difficulty
  seed : Int32
}

///|
/// All colours, in index order.
pub fn all_colors() -> Array[Color] {
  [Red, Yellow, Blue, Green, Purple, Orange, Black, White]
}

///|
/// Index of a colour in `all_colors()` (0-7).
pub fn color_index(color : Color) -> Int32 {
  match color {
    Red => 0
    Yellow => 1
    Blue => 2
    Green => 3
    Purple => 4
    Orange => 5
    Black => 6
    White => 7
  }
}

///|
/// Colour for an index; out-of-range indices wrap modulo 8.
pub fn color_from_index(index : Int32) -> Color {
  let i = (index % 8 + 8) % 8
  all_colors()[i]
}

///|
/// Chinese label of a colour, as printed on a tile.
pub fn color_label(color : Color) -> String {
  match color {
    Red => "红"
    Yellow => "黄"
    Blue => "蓝"
    Green => "绿"
    Purple => "紫"
    Orange => "橙"
    Black => "黑"
    White => "白"
  }
}

///|
/// English name of a colour.
pub fn color_name(color : Color) -> String {
  match color {
    Red => "red"
    Yellow => "yellow"
    Blue => "blue"
    Green => "green"
    Purple => "purple"
    Orange => "orange"
    Black => "black"
    White => "white"
  }
}

///|
/// Whether two colours are visually similar hues. Similar decoys make a
/// grid harder to scan, so higher difficulties prefer them.
pub fn similar(a : Color, b : Color) -> Bool {
  let x = color_index(a)
  let y = color_index(b)
  // red-orange, red-purple, yellow-orange, yellow-green,
  // blue-green, blue-purple, black-purple, white-yellow
  (x == 0 && (y == 5 || y == 4)) ||
  (x == 5 && (y == 0 || y == 1)) ||
  (x == 4 && (y == 0 || y == 2 || y == 6)) ||
  (x == 1 && (y == 5 || y == 3 || y == 7)) ||
  (x == 3 && (y == 1 || y == 2)) ||
  (x == 2 && (y == 3 || y == 4)) ||
  (x == 6 && y == 4) ||
  (x == 7 && y == 1)
}

///|
/// A tile matches when its word meaning equals its ink colour.
pub fn is_match(tile : Tile) -> Bool {
  tile.word == tile.ink
}

///|
/// Number of trap decoys that share the answer word (wrong ink).
pub fn trap_word_target(difficulty : Difficulty) -> Int32 {
  match difficulty {
    Easy => 1
    Medium => 2
    Hard => 3
  }
}

///|
/// Number of trap decoys that share the answer ink (wrong word).
pub fn trap_ink_target(difficulty : Difficulty) -> Int32 {
  match difficulty {
    Easy => 1
    Medium => 2
    Hard => 3
  }
}

///|
/// Small deterministic RNG (LCG) so a seed always reproduces the same grid
/// on every platform. Not suitable for cryptography or gambling.
priv struct Rng {
  mut state : Int64
}

///|
fn rng_new(seed : Int32) -> Rng {
  let modulus = 2147483648L
  let mut s = seed.to_int64() % modulus
  if s < 0L {
    s = -s
  }
  if s == 0L {
    s = 12345L
  }
  { state: s, }
}

///|
fn rng_next(rng : Rng) -> Int64 {
  rng.state = (rng.state * 1103515245L + 12345L) % 2147483648L
  rng.state
}

///|
fn rng_below(rng : Rng, n : Int32) -> Int32 {
  if n <= 0 {
    0
  } else {
    (rng_next(rng) / 65536L % n.to_int64()).to_int()
  }
}

///|
/// Generate one grid for `seed` at `difficulty`.
///
/// Guarantees, by construction:
/// - exactly one matching tile (word == ink);
/// - eight decoys, each with word != ink;
/// - no repeated word/ink pair;
/// - exactly `trap_word_target` decoys share the answer word and exactly
///   `trap_ink_target` share the answer ink; the rest share neither;
/// - the same seed and difficulty always produce the same grid.
pub fn generate(seed : Int32, difficulty : Difficulty) -> Grid {
  let rng = rng_new(seed)
  let correct = rng_below(rng, 8)

  // Score every mismatching pair. Higher difficulty rewards similar hues,
  // easy grids avoid them. Scores are fixed before picking so that the
  // greedy pick below is deterministic for a given seed.
  let scores : Array[Int32] = Array::make(64, -1)
  for word = 0; word < 8; word = word + 1 {
    for ink = 0; ink < 8; ink = ink + 1 {
      if word != ink {
        let mut score = rng_below(rng, 1000)
        if similar(color_from_index(word), color_from_index(ink)) {
          score = score +
            (match difficulty {
              Easy => -600
              Medium => 350
              Hard => 800
            })
        }
        scores[word * 8 + ink] = score
      }
    }
  }

  let decoys : Array[Tile] = []
  let used : Array[Int32] = []

  // Greedily take the best-scoring remaining pair accepted by `pred`,
  // with a diversity penalty so one word or ink does not flood the grid.
  fn take(pred : (Int32, Int32) -> Bool) -> Bool {
    let mut best = -1
    let mut best_adjusted = -1000000
    for word = 0; word < 8; word = word + 1 {
      for ink = 0; ink < 8; ink = ink + 1 {
        let key = word * 8 + ink
        if word != ink && !used.contains(key) && pred(word, ink) {
          let mut word_uses = 0
          let mut ink_uses = 0
          for decoy in decoys {
            if color_index(decoy.word) == word {
              word_uses = word_uses + 1
            }
            if color_index(decoy.ink) == ink {
              ink_uses = ink_uses + 1
            }
          }
          let adjusted = scores[key] - 180 * word_uses - 140 * ink_uses
          if adjusted > best_adjusted {
            best_adjusted = adjusted
            best = key
          }
        }
      }
    }
    if best < 0 {
      false
    } else {
      used.push(best)
      decoys.push({
        word: color_from_index(best / 8),
        ink: color_from_index(best % 8),
      })
      true
    }
  }

  for _ in 0..<trap_word_target(difficulty) {
    ignore(take(fn(word, _ink) { word == correct }))
  }
  for _ in 0..<trap_ink_target(difficulty) {
    ignore(take(fn(word, ink) { ink == correct && word != correct }))
  }
  while decoys.length() < 8 {
    if !take(fn(word, ink) { word != correct && ink != correct }) {
      break
    }
  }

  // Shuffle decoys, then insert the single matching tile at a uniform spot.
  for i = decoys.length() - 1; i > 0; i = i - 1 {
    let j = rng_below(rng, i + 1)
    let tmp = decoys[i]
    decoys[i] = decoys[j]
    decoys[j] = tmp
  }
  let answer = rng_below(rng, 9)
  let answer_color = color_from_index(correct)
  let tiles : Array[Tile] = []
  let mut cursor = 0
  for index = 0; index < 9; index = index + 1 {
    if index == answer {
      tiles.push({ word: answer_color, ink: answer_color, })
    } else {
      tiles.push(decoys[cursor])
      cursor = cursor + 1
    }
  }
  { tiles, answer, difficulty, seed, }
}

///|
/// How many tiles in the grid match. Always 1 for generated grids.
pub fn count_matches(grid : Grid) -> Int32 {
  let mut count = 0
  for tile in grid.tiles {
    if is_match(tile) {
      count = count + 1
    }
  }
  count
}

///|
/// Decoys sharing the answer word but printed in a wrong ink.
pub fn trap_word_count(grid : Grid) -> Int32 {
  let answer_word = grid.tiles[grid.answer].word
  let mut count = 0
  for tile in grid.tiles {
    if tile.word == answer_word && !is_match(tile) {
      count = count + 1
    }
  }
  count
}

///|
/// Decoys printed in the answer ink but with a wrong word.
pub fn trap_ink_count(grid : Grid) -> Int32 {
  let answer_ink = grid.tiles[grid.answer].ink
  let mut count = 0
  for tile in grid.tiles {
    if tile.ink == answer_ink && !is_match(tile) {
      count = count + 1
    }
  }
  count
}

///|
/// Render the grid as three lines of `word/ink` labels, e.g. `红/蓝`.
/// When `show_answer` is true the matching tile is marked with `*`.
pub fn grid_to_string(grid : Grid, show_answer : Bool) -> String {
  let mut out = ""
  for row = 0; row < 3; row = row + 1 {
    for col = 0; col < 3; col = col + 1 {
      let index = row * 3 + col
      let tile = grid.tiles[index]
      if col > 0 {
        out = out + "  "
      }
      out = out + color_label(tile.word) + "/" + color_label(tile.ink)
      if show_answer && index == grid.answer {
        out = out + "*"
      }
    }
    if row < 2 {
      out = out + "\n"
    }
  }
  out
}

///|
/// Rank title for a finished game, from average seconds per round
/// (total time including penalties divided by rounds).
pub fn rank_for(total_ms : Int32, rounds : Int32) -> String {
  if rounds <= 0 {
    "被假动作骗惨了"
  } else {
    let per_round_ms = total_ms / rounds
    if per_round_ms <= 1400 {
      "假动作宗师"
    } else if per_round_ms <= 2000 {
      "眼疾手快"
    } else if per_round_ms <= 2800 {
      "火眼金睛"
    } else if per_round_ms <= 3800 {
      "稳住能赢"
    } else if per_round_ms <= 5500 {
      "假动作学徒"
    } else {
      "被假动作骗惨了"
    }
  }
}

///|
/// Seed for a daily challenge: everyone who passes the same date gets the
/// same grid. The date is packed and mixed so consecutive days differ a lot.
pub fn daily_seed(year : Int32, month : Int32, day : Int32) -> Int32 {
  let packed = year * 372 + month * 31 + day
  let mixed = (packed.to_int64() * 2654435761L) % 2147483647L
  mixed.to_int()
}

///|
/// Generate the daily-challenge grid for a date.
pub fn generate_daily(year : Int32, month : Int32, day : Int32, difficulty : Difficulty) -> Grid {
  generate(daily_seed(year, month, day), difficulty)
}

///|
/// Serialise a grid as compact JSON for frontends:
/// {"seed":42,"difficulty":"hard","answer":3,"tiles":[{"word":"red","ink":"blue"},...]}
pub fn grid_to_json(grid : Grid) -> String {
  let difficulty = match grid.difficulty {
    Easy => "easy"
    Medium => "medium"
    Hard => "hard"
  }
  let mut out = "{\"seed\":" + grid.seed.to_string() +
    ",\"difficulty\":\"" + difficulty + "\"" +
    ",\"answer\":" + grid.answer.to_string() + ",\"tiles\":["
  for i = 0; i < grid.tiles.length(); i = i + 1 {
    if i > 0 {
      out = out + ","
    }
    let tile = grid.tiles[i]
    out = out + "{\"word\":\"" + color_name(tile.word) +
      "\",\"ink\":\"" + color_name(tile.ink) + "\"}"
  }
  out + "]}"
}

///|
/// Summary of a finished game.
pub(all) struct Score {
  rounds : Int32
  mistakes : Int32
  total_ms : Int32
  average_ms : Int32
  accuracy_percent : Int32
  rank : String
}

///|
/// Build a score summary. Each mistake adds a 2s penalty to the total,
/// matching the reference game rules.
pub fn score(rounds : Int32, mistakes : Int32, elapsed_ms : Int32) -> Score {
  let total = elapsed_ms + mistakes * 2000
  let taps = rounds + mistakes
  {
    rounds,
    mistakes,
    total_ms: total,
    average_ms: if rounds > 0 { total / rounds } else { 0 },
    accuracy_percent: if taps > 0 { rounds * 100 / taps } else { 0 },
    rank: rank_for(total, rounds),
  }
}

///|
/// Display hex colour for rendering a tile's ink (dark background palette).
pub fn color_hex(color : Color) -> String {
  match color {
    Red => "#ff3355"
    Yellow => "#ffd60a"
    Blue => "#38b6ff"
    Green => "#2ee66b"
    Purple => "#b26bff"
    Orange => "#ff8a00"
    Black => "#0a0a0a"
    White => "#ffffff"
  }
}

///|
/// Colourblind-safer palette: blue/orange/teal/pink hues that stay distinct
/// under common colour-vision deficiencies. Same colour identities, only
/// the rendered hex values change.
pub fn color_hex_accessible(color : Color) -> String {
  match color {
    Red => "#e7298a"
    Yellow => "#f0e442"
    Blue => "#0072b2"
    Green => "#009e73"
    Purple => "#7b3294"
    Orange => "#e69f00"
    Black => "#000000"
    White => "#ffffff"
  }
}

///|
/// Parse a difficulty name ("easy" / "medium" / "hard", case-sensitive).
/// Returns None for anything else, so CLI and config parsing can report
/// a clean error instead of guessing.
pub fn difficulty_from_string(name : String) -> Difficulty? {
  match name {
    "easy" => Some(Easy)
    "medium" => Some(Medium)
    "hard" => Some(Hard)
    _ => None
  }
}

///|
/// Name of a difficulty, inverse of `difficulty_from_string`.
pub fn difficulty_name(difficulty : Difficulty) -> String {
  match difficulty {
    Easy => "easy"
    Medium => "medium"
    Hard => "hard"
  }
}
