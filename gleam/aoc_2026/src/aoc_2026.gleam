import argv
import gleam/dict
import gleam/int
import gleam/io
import gleam/list
import gleam/order
import gleam/pair
import gleam/result
import gleam/string
import simplifile

fn readfile(from: String) {
  let assert Ok(contents) = simplifile.read(from)
  contents
}

fn threefirst(l: List(Int)) -> Int {
  list.take(l, 3) |> list.reduce(fn(a, b) { a * b }) |> result.unwrap(0)
}

fn makehist(l: List(a)) -> dict.Dict(a, Int) {
  list.fold(l, dict.new(), fn(hist, new) {
    dict.insert(hist, new, result.unwrap(dict.get(hist, new), 0) + 1)
  })
}

pub fn day1(input: String) -> #(Int, Int) {
  input
  |> string.trim()
  |> string.split("\n")
  |> list.map(fn(x) {
    let assert Ok(n) = int.parse(x) as { "input invalid: " <> x }
    n
  })
  |> makehist()
  |> dict.to_list()
  |> list.sort(
    by: order.reverse(fn(a, b) {
      let #(_k1, v1) = a
      let #(_k2, v2) = b
      int.compare(v1, v2)
    }),
  )
  |> list.map(pair.first)
  |> fn(x) { #(threefirst(x), threefirst(list.reverse(x))) }
}

const ncolors = 6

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
    False -> { ncolors - cur } + insn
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

fn day_2_rec(hist: dict.Dict(Int, Int), cur: Int, total: Int) -> Int {
  case dict.to_list(dict.filter(hist, fn(_k, v) { v != 0 })) {
    [] -> total
    l -> {
      let #(cost, insn, amount) =
        list.fold(l, #(-1, 0, 0), fn(acc, el) {
          let #(elinsn, amount) = el
          let cost = day2_dist(cur, elinsn)
          let #(maxcost, _, _) = acc
          case cost > maxcost {
            True -> #(cost, elinsn, amount)
            False -> acc
          }
        })
      day_2_rec(dict.insert(hist, insn, amount - 1), insn, total + cost)
    }
  }
}

pub fn day2_2(input: String) -> Int {
  day2_process(input)
  |> makehist()
  |> day_2_rec(0, 0)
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
