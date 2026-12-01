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

pub fn day1(input: String) -> #(Int, Int) {
  input
  |> string.trim()
  |> string.split("\n")
  |> list.map(fn(x) {
    let assert Ok(n) = int.parse(x) as { "input invalid: " <> x }
    n
  })
  |> list.fold(dict.new(), fn(hist, new) {
    dict.insert(hist, new, result.unwrap(dict.get(hist, new), 0) + 1)
  })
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

pub fn main() {
  case argv.load().arguments {
    ["1"] -> {
      echo day1(readfile("inputs/day-1.txt"))
      Nil
    }
    _ -> io.println("Usage: aoc_2026 <DAY>")
  }
}
