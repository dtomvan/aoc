import argv
import gleam/dict
import gleam/int
import gleam/io
import gleam/list
import gleam/pair
import gleam/result
import gleam/string
import simplifile

fn fst3(tup: #(a, b, c)) -> a {
  let #(a, _, _) = tup
  a
}

fn snd3(tup: #(a, b, c)) -> b {
  let #(_, b, _) = tup
  b
}

fn trd3(tup: #(a, b, c)) -> c {
  let #(_, _, c) = tup
  c
}

fn readfile(from: String) {
  let assert Ok(contents) = simplifile.read(from)
  contents
}

fn parseints(input: String) -> List(Int) {
  string.trim(input)
  |> string.split("\n")
  |> list.map(fn(x) {
    let assert Ok(n) = int.parse(x) as { "input invalid: " <> x }
    n
  })
}

fn makehist(l: List(a)) -> dict.Dict(a, Int) {
  list.fold(l, dict.new(), fn(hist, new) {
    dict.insert(hist, new, result.unwrap(dict.get(hist, new), 0) + 1)
  })
}

fn day1_threefirst(l: List(Int)) -> Int {
  list.take(l, 3) |> list.reduce(int.multiply) |> result.unwrap(0)
}

pub fn day1(input: String) -> #(Int, Int) {
  parseints(input)
  |> makehist()
  |> dict.to_list()
  |> list.sort(by: fn(a, b) { int.compare(pair.second(a), pair.second(b)) })
  |> list.map(pair.first)
  |> fn(x) { #(day1_threefirst(list.reverse(x)), day1_threefirst(x)) }
}

const day2_ncolors = 6

fn day2_process(input: String) -> List(Int) {
  input
  |> string.trim()
  |> string.split("")
  |> list.map(fn(x) {
    case x {
      "r" -> 0
      "o" -> 1
      "y" -> 2
      "g" -> 3
      "b" -> 4
      "v" -> 5
      _ -> {
        panic as "invalid input"
      }
    }
  })
}

fn day2_dist(cur: Int, insn: Int) -> Int {
  case cur < insn {
    True -> insn - cur
    False -> { day2_ncolors - cur } + insn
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

fn day2_rec(hist: dict.Dict(Int, Int), cur: Int, total: Int) -> Int {
  case dict.to_list(dict.filter(hist, fn(_k, v) { v != 0 })) {
    [] -> total
    l -> {
      let #(cost, insn, amount) =
        list.fold(l, #(-1, 0, 0), fn(acc, el) {
          let #(insn, amount) = el
          let maxcost = fst3(acc)
          let cost = day2_dist(cur, insn)
          case cost > maxcost {
            True -> #(cost, insn, amount)
            False -> acc
          }
        })
      day2_rec(dict.insert(hist, insn, amount - 1), insn, total + cost)
    }
  }
}

pub fn day2_2(input: String) -> Int {
  day2_process(input)
  |> makehist()
  |> day2_rec(0, 0)
}

pub fn main() {
  case argv.load().arguments {
    ["1"] -> {
      echo day1(readfile("inputs/day-1.txt"))
      Nil
    }
    ["2"] -> {
      echo day2_1(readfile("inputs/day-2.txt"))
      echo day2_2(readfile("inputs/day-2.txt"))
      Nil
    }
    _ -> io.println("Usage: aoc_2026 <DAY>")
  }
}
