//// The drawings that a browser with no saved library starts with: each one's
//// name and source. `previous` is the last shipped source of each starter, so a
//// browser that still has that exact copy can be given the newer drawing
//// without touching a starter the user has edited.

pub const previous = [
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
  #(
    "medallion",
    "fn draw(shape_slider: Int) -> List(Path) {
  let r = 80 + shape_slider * 2
  [
    Path(Circle(Point(0, 0), r), 0, 25, 4),
    Path(Polygon([
      Point(0, 0 - r),
      Point(r, 0),
      Point(0, r),
      Point(0 - r, 0),
    ]), 25, 50, 3),
    Path(Circle(Point(0, 0), r / 2), 50, 70, 3),
  ]
}
",
  ),
  #(
    "star",
    "fn draw(shape_slider: Int) -> List(Path) {
  let r = 160 + shape_slider
  [Path(Curve([
    star_pt(0, r),
    star_pt(2, r),
    star_pt(4, r),
    star_pt(1, r),
    star_pt(3, r),
    star_pt(0, r),
  ]), 0, 40, 4)]
}

fn star_pt(k: Int, r: Int) -> Point {
  let a = 0 - 90 + k * 72
  Point(r * cos(a) / 1000, r * sin(a) / 1000)
}
",
  ),
  #(
    "harmonograph",
    "fn draw(shape_slider: Int) -> List(Path) {
  let n = 90 + shape_slider
  [Path(Curve(lissajous(0, n)), 0, 80, 3)]
}

fn lissajous(i: Int, n: Int) -> List(Point) {
  case i > n {
    True -> []
    False -> {
      let t = i * 360 / n
      [
        Point(300 * sin(3 * t) / 1000, 220 * sin(2 * t + 40) / 1000),
        ..lissajous(i + 1, n)
      ]
    }
  }
}
",
  ),
  #(
    "rose",
    "fn draw(shape_slider: Int) -> List(Path) {
  let k = 3 + shape_slider / 25
  let n = 140 + shape_slider
  [Path(Curve(rose(0, n, k)), 0, 90, 3)]
}

fn rose(i: Int, n: Int, k: Int) -> List(Point) {
  case i > n {
    True -> []
    False -> {
      let theta = i * 360 / n
      let radial = 280 * cos(k * theta) / 1000
      [
        Point(radial * cos(theta) / 1000, radial * sin(theta) / 1000),
        ..rose(i + 1, n, k)
      ]
    }
  }
}
",
  ),
  #(
    "great_wave",
    "fn draw(shape_slider: Int) -> List(Path) {
  let amp = 50 + shape_slider
  let n = 70
  [
    Path(Curve(swell(0, n, amp, 120)), 0, 35, 5),
    Path(Curve(swell(0, n, amp / 2, 180)), 20, 50, 3),
    Path(Curve(crest(0, 40, amp)), 35, 70, 6),
    Path(Arc(Point(0 - 30, 0 - 10), 80 + shape_slider / 5, 210, 430), 70, 100, 5),
    Path(Curve(foam(0, 36)), 90, 120, 2),
  ]
}

fn swell(i: Int, n: Int, amp: Int, y0: Int) -> List(Point) {
  case i > n {
    True -> []
    False -> {
      let x = 0 - 420 + 840 * i / n
      let y = y0 + amp * sin(i * 20) / 1000 + amp * sin(i * 47) / 2000
      [Point(x, y), ..swell(i + 1, n, amp, y0)]
    }
  }
}

fn crest(i: Int, n: Int, amp: Int) -> List(Point) {
  case i > n {
    True -> []
    False -> {
      let x = 0 - 260 + 320 * i / n
      let y = 70 + amp * 2 * sin(180 + i * 180 / n) / 1000
      [Point(x, y), ..crest(i + 1, n, amp)]
    }
  }
}

fn foam(i: Int, n: Int) -> List(Point) {
  case i > n {
    True -> []
    False -> {
      let x = 0 - 150 + 220 * i / n
      let y = 0 - 70 + 22 * sin(i * 50) / 1000
      [Point(x, y), ..foam(i + 1, n)]
    }
  }
}
",
  ),
  #(
    "starry_night",
    "fn draw(shape_slider: Int) -> List(Path) {
  let wobble = 12 + shape_slider / 2
  [
    Path(Curve(swirl(0, 160, wobble)), 0, 90, 4),
    Path(Curve(swirl(0, 80, wobble / 2)), 40, 80, 2),
    Path(Circle(Point(230, 0 - 180), 36), 90, 110, 3),
    Path(Circle(Point(230, 0 - 180), 18), 100, 115, 2),
  ]
}

fn swirl(i: Int, n: Int, wobble: Int) -> List(Point) {
  case i > n {
    True -> []
    False -> {
      let theta = i * 3 * 360 / n
      let rad = 24 + 260 * i / n
      let r = rad + wobble * sin(theta * 5) / 1000
      [
        Point(r * cos(theta) / 1000 - 40, r * sin(theta) / 1000 + 20),
        ..swirl(i + 1, n, wobble)
      ]
    }
  }
}
",
  ),
]

pub const all = [
  #(
    "fan",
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
}
",
  ),
  #(
    "square_spiral",
    "fn draw(shape_slider: Int) -> List(Path) {
  let turns = 10 + shape_slider / 8
  let step = 1600 / turns
  list.flatten([
    spiral(Point(0, 0), Point(1, 0), 0, turns, step, 0, 3),
    spiral(Point(0, 0), Point(0, 1), 0, turns, step / 2, 16, 2),
    box(420),
    corners(0, 420),
  ])
}

fn spiral(p: Point, d: Point, i: Int, n: Int, step: Int, delay: Int, thick: Int) -> List(Path) {
  case i == n {
    True -> []
    False -> {
      let len = { i / 2 + 1 } * step
      let q = Point(p.x + d.x * len, p.y + d.y * len)
      let t = delay + i * 2
      [
        Path(Line(p, q), t, t + 3, thick),
        ..spiral(q, Point(0 - d.y, d.x), i + 1, n, step, delay, thick)
      ]
    }
  }
}

fn box(s: Int) -> List(Path) {
  [
    Path(Line(Point(0 - s, 0 - s), Point(s, 0 - s)), 0, 8, 2),
    Path(Line(Point(s, 0 - s), Point(s, s)), 4, 12, 2),
    Path(Line(Point(s, s), Point(0 - s, s)), 8, 16, 2),
    Path(Line(Point(0 - s, s), Point(0 - s, 0 - s)), 12, 20, 2),
  ]
}

fn corners(i: Int, s: Int) -> List(Path) {
  case i >= 4 {
    True -> []
    False -> {
      let sx2 = case i < 2 {
        True -> 1
        False -> 0 - 1
      }
      let sy2 = case i == 0 || i == 3 {
        True -> 0 - 1
        False -> 1
      }
      let c = Point(sx2 * s, sy2 * s)
      [
        Path(Arc(c, 70, i * 90, i * 90 + 90), 24 + i * 4, 36 + i * 4, 2),
        ..corners(i + 1, s)
      ]
    }
  }
}
",
  ),
  #(
    "string_art",
    "fn draw(shape_slider: Int) -> List(Path) {
  let n = 10 + shape_slider / 8
  let chords = 36 + shape_slider / 5
  list.flatten([
    quadrant(1, 1, n, 0),
    quadrant(0 - 1, 1, n, n + 1),
    quadrant(0 - 1, 0 - 1, n, { n + 1 } * 2),
    quadrant(1, 0 - 1, n, { n + 1 } * 3),
    [Path(Circle(Point(0, 0), 400), 0, 16, 3)],
    web(0, chords, 2, 400, 0),
    web(0, chords / 2, 3, 240, 30),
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
      [Path(Line(a, b), t, t + 6, 2), ..strings(i + 1, sx, sy, n, base)]
    }
  }
}

fn web(i: Int, n: Int, jump: Int, radius: Int, delay: Int) -> List(Path) {
  case i >= n {
    True -> []
    False -> {
      let a = i * 360 / n
      let b = { i * jump } * 360 / n
      let t = delay + i
      [
        Path(Line(ring(a, radius), ring(b, radius)), t, t + 3, 1),
        ..web(i + 1, n, jump, radius, delay)
      ]
    }
  }
}

fn ring(a: Int, r: Int) -> Point {
  Point(r * cos(a) / 1000, r * sin(a) / 1000)
}
",
  ),
  #(
    "tree",
    "fn draw(shape_slider: Int) -> List(Path) {
  let depth = 5 + shape_slider / 25
  list.flatten([
    [
      Path(Line(Point(0 - 460, 440), Point(460, 440)), 0, 8, 3),
      Path(Circle(Point(300, 0 - 300), 46), 4, 16, 3),
      Path(Circle(Point(300, 0 - 300), 28), 8, 18, 2),
    ],
    branch(Point(40, 440), Point(0, 0 - 200), 0, depth),
    branch(Point(0 - 280, 440), Point(10, 0 - 120), 0, depth - 2),
  ])
}

fn branch(p: Point, d: Point, level: Int, depth: Int) -> List(Path) {
  case level >= depth {
    True -> []
    False -> {
      let q = Point(p.x + d.x, p.y + d.y)
      let left = Point({ d.x - d.y } / 2, { d.y + d.x } / 2)
      let right = Point({ d.x + d.y } / 2, { d.y - d.x } / 2)
      let twig = Point(d.x / 3, d.y / 3)
      let t = level * 5
      let leaf = case level + 1 == depth {
        True -> [Path(Circle(q, 8 + level), t + 4, t + 9, 2)]
        False -> []
      }
      list.flatten([
        [Path(Line(p, q), t, t + 5, depth - level + 1)],
        leaf,
        branch(q, left, level + 1, depth),
        branch(q, right, level + 1, depth),
        case level < 2 {
          True -> branch(q, twig, level + 2, depth)
          False -> []
        },
      ])
    }
  }
}
",
  ),
  #(
    "medallion",
    "fn draw(shape_slider: Int) -> List(Path) {
  let r = 160 + shape_slider * 2
  list.flatten([
    [
      Path(Circle(Point(0, 0), r), 0, 16, 4),
      Path(Circle(Point(0, 0), r * 3 / 4), 8, 22, 2),
      Path(Circle(Point(0, 0), r / 2), 16, 30, 3),
      Path(Circle(Point(0, 0), r / 6), 40, 52, 4),
      Path(Polygon([
        Point(0, 0 - r),
        Point(r, 0),
        Point(0, r),
        Point(0 - r, 0),
      ]), 18, 36, 3),
      Path(Polygon([
        Point(0 - r * 7 / 10, 0 - r * 7 / 10),
        Point(r * 7 / 10, 0 - r * 7 / 10),
        Point(r * 7 / 10, r * 7 / 10),
        Point(0 - r * 7 / 10, r * 7 / 10),
      ]), 24, 40, 2),
      Path(Curve([
        star_pt(0, r * 2 / 5),
        star_pt(2, r * 2 / 5),
        star_pt(4, r * 2 / 5),
        star_pt(1, r * 2 / 5),
        star_pt(3, r * 2 / 5),
        star_pt(0, r * 2 / 5),
      ]), 42, 64, 3),
    ],
    beads(0, 16, r),
    spokes(0, 12, r * 3 / 4),
  ])
}

fn beads(i: Int, n: Int, r: Int) -> List(Path) {
  case i >= n {
    True -> []
    False -> {
      let a = i * 360 / n
      let c = Point(r * cos(a) / 1000, r * sin(a) / 1000)
      let t = 20 + i
      [Path(Circle(c, r / 12), t, t + 4, 2), ..beads(i + 1, n, r)]
    }
  }
}

fn spokes(i: Int, n: Int, r: Int) -> List(Path) {
  case i >= n {
    True -> []
    False -> {
      let a = i * 360 / n
      let t = 28 + i
      [
        Path(Line(Point(0, 0), Point(r * cos(a) / 1000, r * sin(a) / 1000)), t, t + 3, 2),
        ..spokes(i + 1, n, r)
      ]
    }
  }
}

fn star_pt(k: Int, r: Int) -> Point {
  let a = 0 - 90 + k * 72
  Point(r * cos(a) / 1000, r * sin(a) / 1000)
}
",
  ),
  #(
    "star",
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
}
",
  ),
  #(
    "harmonograph",
    "fn draw(shape_slider: Int) -> List(Path) {
  let n = 220 + shape_slider
  [
    Path(Circle(Point(0, 0), 360), 0, 12, 2),
    Path(Circle(Point(0, 0), 240), 6, 16, 1),
    Path(Curve(lissajous(0, n, 3, 2, 40, 300, 240)), 8, 50, 3),
    Path(Curve(lissajous(0, n, 5, 4, 70, 260, 260)), 28, 78, 2),
    Path(Curve(lissajous(0, n, 2, 5, 15, 160, 200)), 48, 100, 2),
  ]
}

fn lissajous(i: Int, n: Int, a: Int, b: Int, phase: Int, sx: Int, sy: Int) -> List(Point) {
  case i > n {
    True -> []
    False -> {
      let t = i * 360 / n
      [
        Point(sx * sin(a * t) / 1000, sy * sin(b * t + phase) / 1000),
        ..lissajous(i + 1, n, a, b, phase, sx, sy)
      ]
    }
  }
}
",
  ),
  #(
    "rose",
    "fn draw(shape_slider: Int) -> List(Path) {
  let k = 3 + shape_slider / 20
  let n = 160 + shape_slider
  list.flatten([
    [
      Path(Circle(Point(0, 0), 300), 0, 14, 2),
      Path(Circle(Point(0, 0), 150), 6, 18, 1),
      Path(Curve(rose(0, n, k, 280)), 10, 70, 3),
      Path(Curve(rose(0, n, k + 1, 170)), 30, 90, 2),
    ],
    dots(0, 24, k, 280),
  ])
}

fn rose(i: Int, n: Int, k: Int, scale: Int) -> List(Point) {
  case i > n {
    True -> []
    False -> {
      let theta = i * 360 / n
      let radial = scale * cos(k * theta) / 1000
      [
        Point(radial * cos(theta) / 1000, radial * sin(theta) / 1000),
        ..rose(i + 1, n, k, scale)
      ]
    }
  }
}

fn dots(i: Int, n: Int, k: Int, scale: Int) -> List(Path) {
  case i >= n {
    True -> []
    False -> {
      let theta = i * 360 / n
      let radial = scale * cos(k * theta) / 1000
      let p = Point(radial * cos(theta) / 1000, radial * sin(theta) / 1000)
      let t = 60 + i
      [Path(Circle(p, 7), t, t + 3, 2), ..dots(i + 1, n, k, scale)]
    }
  }
}
",
  ),
  #(
    "great_wave",
    "fn draw(shape_slider: Int) -> List(Path) {
  let amp = 40 + shape_slider
  list.flatten([
    [
      Path(Circle(Point(300, 0 - 260), 48), 0, 12, 3),
      Path(Circle(Point(300, 0 - 260), 30), 4, 14, 2),
      Path(Curve([
        Point(0 - 480, 0 - 40),
        Point(0 - 300, 0 - 120),
        Point(0 - 80, 0 - 30),
        Point(140, 0 - 130),
        Point(320, 0 - 20),
        Point(480, 0 - 90),
      ]), 0, 20, 2),
      Path(Curve(swell(0, 80, amp, 120)), 6, 36, 5),
      Path(Curve(swell(0, 80, amp * 2 / 3, 200)), 12, 42, 3),
      Path(Curve(swell(0, 70, amp / 2, 270)), 18, 46, 2),
      Path(Curve(crest(0, 48, amp)), 28, 62, 6),
      Path(Arc(Point(0 - 150, 80), 70 + shape_slider / 5, 200, 430), 50, 84, 5),
      Path(Arc(Point(0 - 90, 100), 36, 230, 400), 60, 90, 3),
      Path(Curve(foam(0, 40)), 70, 100, 2),
      Path(Polygon([
        Point(0 - 60, 250),
        Point(90, 250),
        Point(70, 286),
        Point(0 - 40, 286),
      ]), 80, 96, 3),
      Path(Line(Point(10, 250), Point(10, 180)), 88, 100, 2),
      Path(Polygon([
        Point(10, 184),
        Point(70, 214),
        Point(10, 230),
      ]), 94, 108, 2),
    ],
    spray(0, 14, amp),
  ])
}

fn swell(i: Int, n: Int, amp: Int, y0: Int) -> List(Point) {
  case i > n {
    True -> []
    False -> {
      let x = 0 - 440 + 880 * i / n
      let y = y0 + amp * sin(i * 18) / 1000 + amp * sin(i * 43) / 2000
      [Point(x, y), ..swell(i + 1, n, amp, y0)]
    }
  }
}

fn crest(i: Int, n: Int, amp: Int) -> List(Point) {
  case i > n {
    True -> []
    False -> {
      let x = 0 - 340 + 280 * i / n
      let y = 70 + amp * sin(180 + i * 180 / n) / 1000
      [Point(x, y), ..crest(i + 1, n, amp)]
    }
  }
}

fn foam(i: Int, n: Int) -> List(Point) {
  case i > n {
    True -> []
    False -> {
      let x = 0 - 250 + 220 * i / n
      let y = 40 + 16 * sin(i * 40) / 1000
      [Point(x, y), ..foam(i + 1, n)]
    }
  }
}

fn spray(i: Int, n: Int, amp: Int) -> List(Path) {
  case i >= n {
    True -> []
    False -> {
      let x = 0 - 220 + 18 * i
      let y = 20 + 14 * sin(i * 50) / 1000
      let t = 90 + i
      [Path(Circle(Point(x, y), 4 + i % 4), t, t + 3, 2), ..spray(i + 1, n, amp)]
    }
  }
}
",
  ),
  #(
    "starry_night",
    "fn draw(shape_slider: Int) -> List(Path) {
  let wobble = 16 + shape_slider / 2
  list.flatten([
    [
      Path(Curve(swirl(0, 140, wobble, 0 - 30, 10)), 0, 70, 4),
      Path(Curve(swirl(0, 90, wobble / 2, 80, 0 - 40)), 16, 64, 2),
      Path(Curve(swirl(0, 70, wobble / 3, 0 - 180, 120)), 24, 72, 2),
      Path(Curve(cypress(0, 50, 0 - 340)), 8, 48, 5),
      Path(Curve(cypress(0, 50, 0 - 300)), 12, 52, 3),
      Path(Circle(Point(250, 0 - 220), 58), 60, 78, 3),
      Path(Circle(Point(250, 0 - 220), 40), 66, 82, 2),
      Path(Circle(Point(250, 0 - 220), 22), 72, 88, 2),
      Path(Line(Point(0 - 480, 300), Point(480, 260)), 40, 52, 2),
    ],
    stars(0, 8),
    houses(0),
  ])
}

fn swirl(i: Int, n: Int, wobble: Int, ox: Int, oy: Int) -> List(Point) {
  case i > n {
    True -> []
    False -> {
      let theta = i * 3 * 360 / n
      let rad = 18 + 230 * i / n
      let r = rad + wobble * sin(theta * 5) / 1000
      [
        Point(ox + r * cos(theta) / 1000, oy + r * sin(theta) / 1000),
        ..swirl(i + 1, n, wobble, ox, oy)
      ]
    }
  }
}

fn cypress(i: Int, n: Int, x0: Int) -> List(Point) {
  case i > n {
    True -> []
    False -> {
      let y = 420 - 760 * i / n
      let x = x0 + 50 * sin(i * 22) / 1000 + 24 * sin(i * 55) / 1000
      [Point(x, y), ..cypress(i + 1, n, x0)]
    }
  }
}

fn stars(i: Int, n: Int) -> List(Path) {
  case i >= n {
    True -> []
    False -> {
      let x = 0 - 360 + i * 95
      let y = 0 - 340 + 70 * sin(i * 80) / 1000
      let s = 8 + i % 5
      let t = 50 + i * 3
      [
        Path(Polygon([
          Point(x, y - s),
          Point(x + s, y),
          Point(x, y + s),
          Point(x - s, y),
        ]), t, t + 6, 2),
        ..stars(i + 1, n)
      ]
    }
  }
}

fn houses(i: Int) -> List(Path) {
  case i >= 6 {
    True -> []
    False -> {
      let x = 0 - 120 + i * 78
      let h = 50 + 18 * { i % 3 }
      let t = 74 + i * 4
      [
        Path(Polygon([
          Point(x, 340),
          Point(x + 56, 340),
          Point(x + 56, 340 - h),
          Point(x, 340 - h),
        ]), t, t + 6, 2),
        Path(Polygon([
          Point(x + 18, 318),
          Point(x + 34, 318),
          Point(x + 34, 336),
          Point(x + 18, 336),
        ]), t + 2, t + 8, 2),
        ..houses(i + 1)
      ]
    }
  }
}
",
  ),
]
