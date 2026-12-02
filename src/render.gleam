//// Convert each shape into a list of points called a RenderPath.

import gleam/float
import gleam/int
import gleam/list
import shape.{type Path, type Point, Arc, Circle, Curve, Line, Point, Polygon}

/// One path as canvas.mjs setDrawing consumes it (field by field): the
/// polyline, stroke colour/width, and the start and end times (in tenths of a second)
/// between which the reveal runs — so the renderer's clock needs no shape
/// knowledge.
pub type RenderPath {
  RenderPath(
    points: List(Point),
    thickness: Float,
    color: String,
    start: Float,
    end: Float,
  )
}

// ── The canvas (canvas.mjs) ───────────────────────────────────────────────────

/// Replace the drawing being animated in the page's
/// `<canvas id="animation-canvas">` element. If that element doesn't appear within
/// about 10 seconds, this logs an error to the browser console. This keeps the
/// current time, so a drawing that replaces a finished one appears complete. To
/// animate it from the start, also call reset_clock.
@external(javascript, "./canvas.mjs", "setDrawing")
pub fn set_drawing(paths: List(RenderPath)) -> Nil

/// Set the animation's speed, as a multiple of its normal speed: 1.0 is normal and
/// is where it starts, 0.0 pauses, and a negative rate plays it backward.
/// Time stops at the start of the drawing and when its last path finishes, so
/// playing a finished drawing again takes a call to reset_clock.
@external(javascript, "./canvas.mjs", "setSpeed")
pub fn set_speed(rate: Float) -> Nil

/// Jump the animation back to its start, where the canvas is empty.
@external(javascript, "./canvas.mjs", "resetClock")
pub fn reset_clock() -> Nil

/// "draw" shows the program. "race" is the light-cycle game.
/// "sketch" draws under the pointer. "bloom" grows a flower on each click.
@external(javascript, "./canvas.mjs", "setActivity")
pub fn set_activity(activity: String) -> Nil

/// Colour of the sketch pencil and of flowers. "rainbow" cycles hue.
@external(javascript, "./canvas.mjs", "setPencil")
pub fn set_pencil(color: String) -> Nil

/// How many rotated copies a sketch stroke or a flower gets. 1 is a single mark.
@external(javascript, "./canvas.mjs", "setFolds")
pub fn set_folds(folds: Int) -> Nil

/// Sketch stroke width, in the same units as a path's thickness.
@external(javascript, "./canvas.mjs", "setBrush")
pub fn set_brush(width: Int) -> Nil

/// Erase the sketch page and any flowers.
@external(javascript, "./canvas.mjs", "clearPlay")
pub fn clear_play() -> Nil

/// The sketch page as a draw program, or "" when nothing has been drawn.
@external(javascript, "./canvas.mjs", "sketchProgram")
pub fn sketch_program() -> String

pub fn render_path(path: Path, color: String) -> RenderPath {
  RenderPath(
    outline(path.shape),
    path.thickness,
    color,
    path.start,
    path.end,
  )
}

fn outline(shape: shape.Shape) -> List(Point) {
  case shape {
    Line(a, b) -> [a, b]
    Circle(center, radius) -> arc_points(center, radius, 0.0, 360.0)
    Arc(center, radius, start, end) -> arc_points(center, radius, start, end)
    Polygon(points) -> close(points)
    Curve(points) -> points
  }
}

// Repeat the first vertex so a polygon's stroke returns to where it started.
fn close(points: List(Point)) -> List(Point) {
  case points {
    [first, ..] -> list.append(points, [first])
    _ -> points
  }
}

// One point about every 4 degrees, and at least 8, so the cat travels a smooth
// curve instead of a handful of corners.
fn arc_points(
  center: Point,
  radius: Float,
  start: Float,
  end: Float,
) -> List(Point) {
  let sweep = end -. start
  let rough = float.round(float.absolute_value(sweep) /. 4.0)
  let steps = case rough < 8 {
    True -> 8
    False -> rough
  }
  samples(center, radius, start, sweep, steps, 0)
}

fn samples(
  center: Point,
  radius: Float,
  start: Float,
  sweep: Float,
  steps: Int,
  i: Int,
) -> List(Point) {
  case i > steps {
    True -> []
    False -> {
      let deg = start +. sweep *. int.to_float(i) /. int.to_float(steps)
      let rad = deg *. 0.017453292519943295
      [
        Point(
          center.x +. radius *. cos(rad),
          center.y +. radius *. sin(rad),
        ),
        ..samples(center, radius, start, sweep, steps, i + 1)
      ]
    }
  }
}

@external(javascript, "./trig_ffi.mjs", "sin")
fn sin(radians: Float) -> Float

@external(javascript, "./trig_ffi.mjs", "cos")
fn cos(radians: Float) -> Float
