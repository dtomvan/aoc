import argv
import gleam/bool
import gleam/dict
import gleam/int
import gleam/io
import gleam/list
import gleam/option
import gleam/pair
import gleam/regexp
import gleam/result
import gleam/set
import gleam/string
import simplifile

fn print(a: a) {
  string.inspect(a) |> io.println
}

fn fuckensplit(s: String, sp: String) -> #(String, String) {
  let assert Ok(a) = string.split_once(s, sp) as "invalid input"
  a
}

fn sum(a: List(Int)) -> Int {
  list.fold(a, 0, int.add)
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

// fn parse_integers(input: String) -> List(Int) {
//   fold_map_lines(input, [], list.prepend, parse_assert_int)
//   |> list.reverse
// }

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
    Error(_) -> f(acc, input)
  }
}

fn foldwords(input: String, acc: a, f: fn(a, String) -> a) -> a {
  case string.split_once(input, " ") {
    Ok(#(line, rest)) -> foldwords(rest, f(acc, line), f)
    Error(_) -> f(acc, input)
  }
}

fn foldstring(split: String) -> fn(String, a, fn(a, String) -> a) -> a {
  fn(input, acc, f) {
    case string.split_once(input, split) {
      Ok(#(line, rest)) -> foldstring(split)(rest, f(acc, line), f)
      Error(_) -> f(acc, input)
    }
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
    |> dict.to_list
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
  |> list.reverse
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
  |> pair.first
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
  |> make_histogram
  |> day2_rec(0, 0)
}

fn parse_grid(input: String) -> #(List(List(String)), Int, Int) {
  let grid =
    foldlines(input, [], fn(acc, line) {
      let items = string.to_graphemes(line)
      [items, ..acc]
    })
    |> list.reverse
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
  |> list.flatten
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
  let indices = grid_find(grid, fn(x) { x == "#" }) |> list.reverse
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

// fn countchars(s: String, pred: fn(String) -> Bool) -> Int {
//   case string.pop_grapheme(s) {
//     Ok(#(head, rest)) -> bool2int(pred(head)) + countchars(rest, pred)
//     _ -> 0
//   }
// }

fn day4_len_possible(line: String, len: Int) -> Bool {
  let line_length = string.length(line)
  let steps = line_length / len + { bool2int(line_length % len != 0) }
  {
    use acc, i <- int.range(0, steps, #(True, dict.new()))
    let #(possible, config) = acc
    use <- bool.guard(!possible, acc)
    let slice = string.slice(line, i * len, len)

    int.range(0, len, #(True, config), fn(acc, i) {
      let #(possible, config) = acc
      use <- bool.guard(!possible, acc)
      let c = string.slice(slice, i, 1)
      use <- bool.guard(c == "" || c == "?", acc)
      use <- bool.guard(!dict.has_key(config, i), #(
        True,
        dict.insert(config, i, c),
      ))
      let assert Ok(entry) = dict.get(config, i) as "unreachable"
      #(entry == c, config)
    })
  }
  |> pair.first
}

fn day4_cost(line: String) -> Int {
  let len = string.length(line)
  int.range(1, len + 1, len, fn(acc, len) {
    use <- bool.guard(len > acc, acc)
    case day4_len_possible(line, len) {
      True -> len
      False -> acc
    }
  })
}

pub fn day4(input: String) -> #(Int, Int) {
  #(
    {
      use acc, line <- foldlines(input, 0)
      acc + day4_cost(line)
    },
    { string.replace(input, "\n", "") |> day4_cost },
  )
}

fn day5_if_regexp_matches(
  re: regexp.Regexp,
  btn: String,
  f: fn(String) -> Result(a, Nil),
) -> Result(a, Nil) {
  case regexp.scan(re, btn) {
    [m, ..] ->
      case m.submatches {
        [option.Some(a), ..] -> f(a)
        _ -> Error(Nil)
      }
    _ -> Error(Nil)
  }
}

fn day5_if_regexp_matches2(
  re: regexp.Regexp,
  btn: String,
  f: fn(String, String) -> Result(a, Nil),
) -> Result(a, Nil) {
  case regexp.scan(re, btn) {
    [m, ..] ->
      case m.submatches {
        [option.Some(a), option.Some(b), ..] -> f(a, b)
        _ -> Error(Nil)
      }
    _ -> Error(Nil)
  }
}

fn day5_append(btn: String) -> Result(fn(Int) -> Int, Nil) {
  let assert Ok(append_re) = regexp.from_string("^\\[(\\d+)\\]$")
  use a <- day5_if_regexp_matches(append_re, btn)
  let a = int.parse(a)
  use a <- result.map(a)
  fn(n) { n * 10 + a }
}

fn day5_replace(btn: String) -> Result(fn(Int) -> Int, Nil) {
  let assert Ok(replace_re) = regexp.from_string("^\\[(\\d+)->(\\d+)\\]$")
  use a, b <- day5_if_regexp_matches2(replace_re, btn)
  Ok(fn(n) {
    let assert Ok(res) =
      int.to_string(n)
      |> string.replace(a, b)
      |> int.parse
      as "invalid input"
    res
  })
}

fn day5_bksp(n: Int) -> Int {
  n / 10
}

fn day5_oct(n: Int) -> Int {
  let assert Ok(res) = int.to_base8(n) |> int.parse as "invalid input"
  res
}

fn day5_multiply(btn: String) -> Result(fn(Int) -> Int, Nil) {
  let assert Ok(append_re) = regexp.from_string("^\\[\\*(\\d+)\\]$")
  use a <- day5_if_regexp_matches(append_re, btn)
  let a = int.parse(a)
  use a <- result.map(a)
  fn(n) { n * a }
}

fn day5_divide(btn: String) -> Result(fn(Int) -> Int, Nil) {
  let assert Ok(append_re) = regexp.from_string("^\\[/(\\d+)\\]$")
  use a <- day5_if_regexp_matches(append_re, btn)
  let a = int.parse(a)
  use a <- result.map(a)
  fn(n) { n / a }
}

fn day5_process(input: String) -> List(fn(Int) -> Int) {
  foldwords(string.trim(input), [], fn(acc, btn) {
    use <- bool.guard(btn == "[bksp]", [day5_bksp, ..acc])
    use <- bool.guard(btn == "[oct]", [day5_oct, ..acc])
    let res =
      list.find_map(
        [day5_append, day5_divide, day5_multiply, day5_replace],
        fn(option) { option(btn) },
      )
    case res {
      Ok(f) -> [f, ..acc]
      _ -> {
        panic as { "button " <> btn <> " was stupid" }
      }
    }
  })
}

fn day5_rec(
  acc: set.Set(Int),
  cur: Int,
  depth: Int,
  buttons: List(fn(Int) -> Int),
) -> set.Set(Int) {
  use <- bool.guard({ depth < 0 && set.contains(acc, cur) } || depth == 0, acc)
  use acc, btn <- list.fold(buttons, acc)
  let new = btn(cur)
  use <- bool.guard(new > 9999 && depth < 0, acc)
  day5_rec(set.insert(acc, cur), new, depth - 1, buttons)
}

pub fn day5(input: String) -> List(Int) {
  let buttons = day5_process(input)
  use n <- list.map([4, -1])
  day5_rec(set.new(), 0, n, buttons)
  |> set.to_list
  |> sum
}

fn day6_bidirec(graph: dict.Dict(Int, List(Int))) -> dict.Dict(Int, List(Int)) {
  use acc, from, to <- dict.fold(graph, graph)
  use acc, to <- list.fold(to, acc)
  day6_merge(acc, to, [from])
}

fn day6_merge(
  graph: dict.Dict(Int, List(Int)),
  from: Int,
  edges: List(Int),
) -> dict.Dict(Int, List(Int)) {
  case dict.get(graph, from) {
    Ok(edges2) -> dict.insert(graph, from, list.append(edges, edges2))
    _ -> dict.insert(graph, from, edges)
  }
}

fn day6_process(input: String) -> dict.Dict(Int, List(Int)) {
  string.trim(input)
  |> foldlines(dict.new(), fn(acc, line) {
    let #(from, edges) = fuckensplit(line, "-")
    let assert Ok(from) = int.parse(from) as "invalid input"
    let edges =
      foldstring(",")(edges, [], fn(acc, x) {
        let assert Ok(x) = int.parse(x) as "invalid input"
        [x, ..acc]
      })
    day6_merge(acc, from, edges)
  })
  |> day6_bidirec
}

fn day6_middle(graph: dict.Dict(Int, List(Int))) -> Int {
  case dict.size(graph) {
    0 -> -1
    1 -> {
      let assert Ok(x) = dict.keys(graph) |> list.first()
      x
    }
    _ -> {
      dict.to_list(graph)
      |> list.filter(fn(x) {
        let n = pair.second(x) |> list.length
        n < 4
      })
      |> list.fold(graph, fn(acc, x) {
        let #(from, _) = x
        dict.delete(acc, from)
        |> dict.map_values(fn(_, v) { list.filter(v, fn(x) { x != from }) })
      })
      |> day6_middle
    }
  }
}

pub fn day6(input: String) -> Int {
  let graph = day6_process(input)
  day6_middle(graph)
}

fn parse_coords(coords: String, split: String) -> Result(#(Int, Int), Nil) {
  use #(x, y) <- result.try(string.split_once(coords, split))
  use x <- result.try(int.parse(x))
  use y <- result.try(int.parse(y))
  Ok(#(x, y))
}

type Day7Insn {
  Day7At(Int, Int)
  Day7Rel(String, Int, Int)
  Day7Between(String, String)
}

type Day7Dict =
  dict.Dict(String, Day7Insn)

fn day7_process(input: String) -> Day7Dict {
  string.trim(input)
  |> foldlines(dict.new(), fn(acc, x) {
    let at =
      string.split_once(x, " is at ")
      |> result.map(fn(split) {
        let #(name, coords) = split
        let assert Ok(#(x, y)) = parse_coords(coords, ",")
        dict.insert(acc, name, Day7At(x, y))
      })
    use <- result.lazy_unwrap(at)

    let between =
      string.split_once(x, " is between ")
      |> result.map(fn(split) {
        let #(name, coords) = split
        let #(a, b) = fuckensplit(coords, " and ")
        dict.insert(acc, name, Day7Between(a, b))
      })
    use <- result.lazy_unwrap(between)

    let #(name, rel) = fuckensplit(x, " is ")
    let #(coords, from) = fuckensplit(rel, " from ")
    let assert Ok(#(x, y)) = parse_coords(coords, ",")
    dict.insert(acc, name, Day7Rel(from, x, y))
  })
}

fn day7_rec(
  knowledge: Day7Dict,
  coords: dict.Dict(String, #(Int, Int)),
  want: String,
) -> Result(#(Int, Int), Nil) {
  use <- result.lazy_or(dict.get(coords, want))
  let coords_new =
    dict.fold(knowledge, coords, fn(coords, name, fact) {
      case fact {
        Day7At(x, y) -> dict.insert(coords, name, #(x, y))
        Day7Rel(from, dx, dy) ->
          case dict.get(coords, from), dict.get(coords, name) {
            Ok(#(x, y)), _ -> dict.insert(coords, name, #(x + dx, y + dy))
            _, Ok(#(x, y)) -> dict.insert(coords, from, #(x - dx, y - dy))
            _, _ -> coords
          }
        Day7Between(a, b) ->
          case
            dict.get(coords, a),
            dict.get(coords, b),
            dict.get(coords, name)
          {
            Ok(#(xa, ya)), Ok(#(xb, yb)), _ ->
              dict.insert(coords, name, #(
                xa + { xb - xa } / 2,
                ya + { yb - ya } / 2,
              ))
            Ok(#(xa, ya)), _, Ok(#(xc, yc)) ->
              dict.insert(coords, b, #(xa + { xc - xa }, ya + { yc - ya }))
            _, Ok(#(xb, yb)), Ok(#(xc, yc)) ->
              dict.insert(coords, a, #(xb + { xc - xb }, yb + { yc - yb }))
            _, _, _ -> coords
          }
      }
    })
  use <- bool.guard(coords == coords_new, dict.get(coords, want))
  day7_rec(dict.drop(knowledge, dict.keys(coords_new)), coords_new, want)
}

pub fn day7(input: String) -> #(#(Int, Int), #(Int, Int)) {
  let input = day7_process(input)
  let assert Ok(p1) = day7_rec(input, dict.new(), "SHOVEL")
  let p2 = day7_rec(input, dict.new(), "X") |> result.unwrap(#(-1, -1))
  #(p1, p2)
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
    ["4"] -> {
      print(day4(readfile("inputs/day-4.txt")))
    }
    ["5"] -> {
      print(day5(readfile("inputs/day-5.txt")))
    }
    ["6"] -> {
      print(day6(readfile("inputs/day-6.txt")))
    }
    ["7"] -> {
      print(day7(readfile("inputs/day-7.txt")))
    }
    _ -> io.println("Usage: aoc_2026 <DAY>")
  }
}
