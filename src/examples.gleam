//// The drawings that a browser with no saved library starts with: each one's
//// name and source.

pub const all = [
  #(
    "fan",
    "fn draw(shape_slider: Int) -> List(Path) {
  fan(30, Point(-200, -200))
}

fn fan(n: Int, start: Point) -> List(Path) {
  case n > 0 {
    True -> [Path(Line(start, Point(n * 10, 200)), 0, 30, 3), ..fan(n - 1, start)]
    False -> []
  }
}
",
  ),
  #(
    "square_spiral",
    "fn draw(shape_slider: Int) -> List(Path) {
  let turns = 20 + shape_slider / 4
  spiral(Point(0, 0), Point(1, 0), 0, turns)
}

fn spiral(p: Point, d: Point, i: Int, n: Int) -> List(Path) {
  case i == n {
    True -> []
    False -> {
      let len = { i / 2 + 1 } * 24
      let q = Point(p.x + d.x * len, p.y + d.y * len)
      [
        Path(Line(p, q), i * 3, i * 3 + 3, 3),
        ..spiral(q, Point(0 - d.y, d.x), i + 1, n)
      ]
    }
  }
}
",
  ),
  #(
    "string_art",
    "fn draw(shape_slider: Int) -> List(Path) {
  let n = 8 + shape_slider / 10
  list.flatten([
    quadrant(1, 1, n, 0),
    quadrant(-1, 1, n, n + 1),
    quadrant(-1, -1, n, { n + 1 } * 2),
    quadrant(1, -1, n, { n + 1 } * 3),
  ])
}

fn quadrant(sx: Int, sy: Int, n: Int, base: Int) -> List(Path) {
  strings(0, sx, sy, n, base)
}

fn strings(i: Int, sx: Int, sy: Int, n: Int, base: Int) -> List(Path) {
  case i > n {
    True -> []
    False -> {
      let a = Point(sx * 420 * i / n, 0)
      let b = Point(0, sy * 420 * { n - i } / n)
      let t = { base + i } * 2
      [Path(Line(a, b), t, t + 8, 2), ..strings(i + 1, sx, sy, n, base)]
    }
  }
}
",
  ),
  #(
    "tree",
    "fn draw(shape_slider: Int) -> List(Path) {
  let depth = 4 + shape_slider / 20
  branch(Point(0, 420), Point(0, -220), 0, depth)
}

fn branch(p: Point, d: Point, level: Int, depth: Int) -> List(Path) {
  case level == depth {
    True -> []
    False -> {
      let q = Point(p.x + d.x, p.y + d.y)
      let left = Point({ d.x - d.y } / 2, { d.y + d.x } / 2)
      let right = Point({ d.x + d.y } / 2, { d.y - d.x } / 2)
      [
        Path(Line(p, q), level * 4, level * 4 + 4, depth - level),
        ..list.append(
          branch(q, left, level + 1, depth),
          branch(q, right, level + 1, depth),
        )
      ]
    }
  }
}
",
  ),
]

// Early copies of fan and star were a single short line. A saved drawing is
// replaced only when its source is still that exact stub.
pub const replacements = [
  #(
    "fan",
    "fn draw(shape_slider: Int) -> List(Path) {
  [Path(Line(Point(0, 0), Point(15, shape_slider)), 0, 20, 3)]
}",
    "fn draw(shape_slider: Int) -> List(Path) {
  let n = 24 + shape_slider / 4
  list.flatten([
    rays(0, n, 360, 0, 3),
    rays(0, n / 2, 210, 6, 2),
    [
      Path(Circle(Point(0, 0), 48), 0, 10, 4),
      Path(Circle(Point(0, 0), 150), 8, 22, 2),
      Path(Circle(Point(0, 0), 300), 16, 34, 2),
      Path(Polygon([
        Point(0, 0 - 36),
        Point(36, 0),
        Point(0, 36),
        Point(0 - 36, 0),
      ]), 4, 16, 3),
    ],
  ])
}

fn rays(i: Int, n: Int, reach: Int, spin: Int, thick: Int) -> List(Path) {
  case i >= n {
    True -> []
    False -> {
      let a = spin + i * 360 / n
      let x = reach * cos(a) / 1000
      let y = reach * sin(a) / 1000
      let t = i
      [
        Path(Line(Point(0, 0), Point(x, y)), t, t + 2, thick),
        Path(Circle(Point(x, y), reach / 22), t, t + 3, 2),
        ..rays(i + 1, n, reach, spin, thick)
      ]
    }
  }
}",
  ),
  #(
    "star",
    "fn draw(shape_slider: Int) -> List(Path) {
  [Path(Line(Point(0, 0), Point(80, shape_slider)), 0, 20, 3)]
}",
    "fn draw(shape_slider: Int) -> List(Path) {
  let r = 180 + shape_slider
  list.flatten([
    [
      Path(Circle(Point(0, 0), r), 0, 18, 2),
      Path(Circle(Point(0, 0), r * 6 / 10), 10, 24, 2),
      Path(Curve([
        star_pt(0, r, 0, 0),
        star_pt(2, r, 0, 0),
        star_pt(4, r, 0, 0),
        star_pt(1, r, 0, 0),
        star_pt(3, r, 0, 0),
        star_pt(0, r, 0, 0),
      ]), 12, 48, 4),
      Path(Polygon([
        star_pt(0, r * 4 / 10, 0, 0),
        star_pt(1, r * 4 / 10, 0, 0),
        star_pt(2, r * 4 / 10, 0, 0),
        star_pt(3, r * 4 / 10, 0, 0),
        star_pt(4, r * 4 / 10, 0, 0),
      ]), 36, 56, 3),
    ],
    tips(0, r),
  ])
}

fn tips(i: Int, r: Int) -> List(Path) {
  case i >= 5 {
    True -> []
    False -> {
      let a = 0 - 90 + i * 72
      let cx = r * cos(a) / 1000
      let cy = r * sin(a) / 1000
      let s = r / 5
      let t = 48 + i * 8
      [
        Path(Curve([
          star_pt(0, s, cx, cy),
          star_pt(2, s, cx, cy),
          star_pt(4, s, cx, cy),
          star_pt(1, s, cx, cy),
          star_pt(3, s, cx, cy),
          star_pt(0, s, cx, cy),
        ]), t, t + 10, 2),
        Path(Circle(Point(cx, cy), s / 4), t, t + 6, 2),
        ..tips(i + 1, r)
      ]
    }
  }
}

fn star_pt(k: Int, r: Int, cx: Int, cy: Int) -> Point {
  let a = 0 - 90 + k * 72
  Point(cx + r * cos(a) / 1000, cy + r * sin(a) / 1000)
}",
  ),
]
