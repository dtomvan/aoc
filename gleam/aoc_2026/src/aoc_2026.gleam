import argv
import gleam/bool
import gleam/dict
import gleam/int
import gleam/io
import gleam/list
import gleam/pair
import gleam/result
import gleam/string
import simplifile

fn print(a: a) {
  string.inspect(a) |> io.println
}

fn fst3(tup: #(a, b, c)) -> a {
  let #(a, _, _) = tup
  a
}

// fn snd3(tup: #(a, b, c)) -> b {
//   let #(_, b, _) = tup
//   b
// }
//
// fn trd3(tup: #(a, b, c)) -> c {
//   let #(_, _, c) = tup
//   c
// }

fn equal(a: a) -> fn(a) -> Bool {
  fn(b) { a == b }
}

fn linear_search(list: List(a), f: fn(a) -> Bool) -> Result(Int, Nil) {
  linear_search_rec(list, 0, f)
}

fn linear_search_rec(
  list: List(a),
  idx: Int,
  f: fn(a) -> Bool,
) -> Result(Int, Nil) {
  case list {
    [] -> Error(Nil)
    [x, ..rest] ->
      case f(x) {
        True -> Ok(idx)
        False -> linear_search_rec(rest, idx + 1, f)
      }
  }
}

fn readfile(from: String) {
  let assert Ok(contents) = simplifile.read(from)
  contents
}

fn parse_assert_int(x: String) -> Int {
  let assert Ok(n) = int.parse(x) as { "input invalid: " <> x }
  n
}

fn parse_integers(input: String) -> List(Int) {
  fold_map_lines(input, [], list.prepend, parse_assert_int)
  |> list.reverse()
}

fn make_histogram(input: List(a)) -> dict.Dict(a, Int) {
  list.fold(input, dict.new(), fn(hist, new) {
    dict.insert(hist, new, result.unwrap(dict.get(hist, new), 0) + 1)
  })
}

fn make_histogram_lines(
  input: String,
  mapper: fn(String) -> a,
) -> dict.Dict(a, Int) {
  fold_map_lines(
    input,
    dict.new(),
    fn(hist, new) {
      dict.insert(hist, new, result.unwrap(dict.get(hist, new), 0) + 1)
    },
    mapper,
  )
}

fn foldlines(input: String, acc: a, f: fn(a, String) -> a) -> a {
  case string.split_once(input, "\n") {
    Ok(#(line, rest)) -> foldlines(rest, f(acc, line), f)
    Error(_) -> acc
  }
}

fn day1_threefirst(histogram: List(Int)) -> Int {
  list.take(histogram, 3) |> list.reduce(int.multiply) |> result.unwrap(0)
}

fn fold_map_lines(
  input: String,
  acc: a,
  folder: fn(a, b) -> a,
  mapper: fn(String) -> b,
) -> a {
  case string.split_once(input, "\n") {
    Ok(#(line, rest)) ->
      fold_map_lines(rest, folder(acc, mapper(line)), folder, mapper)
    Error(_) -> acc
  }
}

pub fn day1(input: String) -> #(Int, Int) {
  let sorted_histogram =
    make_histogram_lines(input, parse_assert_int)
    |> dict.to_list()
    |> list.sort(by: fn(a, b) { int.compare(pair.second(a), pair.second(b)) })
    |> list.map(pair.first)
  #(
    day1_threefirst(list.reverse(sorted_histogram)),
    day1_threefirst(sorted_histogram),
  )
}

const day2_colors = ["r", "o", "y", "g", "b", "v"]

fn day2_process(input: String) -> List(Int) {
  foldchars(string.trim(input), [], fn(acc, el) {
    let assert Ok(x) = linear_search(day2_colors, equal(el)) as "invalid input"
    [x, ..acc]
  })
  |> list.reverse()
}

fn day2_dist(cur: Int, insn: Int) -> Int {
  case cur < insn {
    True -> insn - cur
    False -> { list.length(day2_colors) - cur } + insn
  }
}

pub fn day2_1(input: String) -> Int {
  day2_process(input)
  |> list.fold(#(0, 0), fn(acc, insn) {
    let #(total, cur) = acc
    let dist = day2_dist(cur, insn)
    #(total + dist, insn)
  })
  |> pair.first()
}

fn day2_rec(histogram: dict.Dict(Int, Int), cur: Int, total: Int) -> Int {
  case dict.to_list(dict.filter(histogram, fn(_k, v) { v != 0 })) {
    [] -> total
    l -> {
      let #(cost, insn, amount) =
        list.fold(l, #(-1, 0, 0), fn(acc, el) {
          let #(insn, amount) = el
          let max_cost = fst3(acc)
          let cost = day2_dist(cur, insn)
          case cost > max_cost {
            True -> #(cost, insn, amount)
            False -> acc
          }
        })
      day2_rec(dict.insert(histogram, insn, amount - 1), insn, total + cost)
    }
  }
}

pub fn day2_2(input: String) -> Int {
  day2_process(input)
  |> make_histogram()
  |> day2_rec(0, 0)
}

fn parse_grid(input: String) -> #(List(List(String)), Int, Int) {
  let grid =
    foldlines(input, [], fn(acc, line) {
      let items = string.to_graphemes(line)
      [items, ..acc]
    })
    |> list.reverse()
  let assert [fst, ..] = grid as "invalid input"
  #(grid, list.length(grid), list.length(fst))
}

fn grid_find(grid: List(List(a)), f: fn(a) -> Bool) -> List(#(Int, Int)) {
  list.index_fold(grid, [], fn(acc, row, row_number) {
    [
      list.index_fold(row, [], fn(acc, element, column_number) {
        case f(element) {
          True -> [#(row_number, column_number), ..acc]
          False -> acc
        }
      }),
      ..acc
    ]
  })
  |> list.flatten()
}

@external(erlang, "lists", "nth")
fn nth(i: Int, l: List(a)) -> a {
  case l, i {
    [], _ -> panic as "index out of bounds"
    [x, ..], 1 -> x
    [_, ..rest], n -> nth(n - 1, rest)
  }
}

fn at(i: Int, l: List(a)) -> Result(a, Nil) {
  use <- bool.guard(i < 0 || list.length(l) <= i, Error(Nil))
  Ok(nth(i + 1, l))
}

fn at2(l: List(List(a)), i: Int, j: Int) -> Result(a, Nil) {
  use row <- result.try(at(i, l))
  at(j, row)
}

pub fn day3(input: String) -> #(Int, Int) {
  let #(grid, _r, _c) = parse_grid(input)
  // reverse the list so we can guarantee that the combination pairs are ordered
  let indices = grid_find(grid, fn(x) { x == "#" }) |> list.reverse()
  let #(p1, p2) =
    list.combination_pairs(indices)
    |> list.fold(#(0, 0), fn(acc, pair) {
      let #(p1, p2) = acc
      let #(#(x1, y1), #(x2, y2)) = pair
      let dx = x2 - x1
      let dy = y2 - y1
      case
        dy == 0,
        at2(grid, x2 - dy, y2 + dx) == Ok("#")
        && at2(grid, x1 - dy, y1 + dx) == Ok("#")
      {
        True, True -> #(p1 + 1, p2 + 1)
        False, True -> #(p1, p2 + 1)
        _, _ -> acc
      }
    })

  #(p1, p2 / 2)
}

// fn allchars(s: String, pred: fn(String) -> Bool) -> Bool {
//   case string.pop_grapheme(s) {
//     Ok(#(head, rest)) -> pred(head) && allchars(rest, pred)
//     _ -> True
//   }
// }

fn bool2int(b: Bool) -> Int {
  case b {
    True -> 1
    False -> 0
  }
}

fn foldchars(s: String, acc: a, folder: fn(a, String) -> a) -> a {
  case string.pop_grapheme(s) {
    Ok(#(head, rest)) -> foldchars(rest, folder(acc, head), folder)
    _ -> acc
  }
}

fn countchars(s: String, pred: fn(String) -> Bool) -> Int {
  case string.pop_grapheme(s) {
    Ok(#(head, rest)) -> bool2int(pred(head)) + countchars(rest, pred)
    _ -> 0
  }
}
pub fn main() {
  case argv.load().arguments {
    ["1"] -> {
      print(day1(readfile("inputs/day-1.txt")))
    }
    ["2"] -> {
      let input = readfile("inputs/day-2.txt")
      print(day2_1(input))
      print(day2_2(input))
    }
    ["3"] -> {
      print(day3(readfile("inputs/day-3.txt")))
    }
    _ -> io.println("Usage: aoc_2026 <DAY>")
  }
}
