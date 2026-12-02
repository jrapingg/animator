//// The drawing Path types produced by the evaluator and rendered by the
//// animator.
////
//// The canvas maps a 1000-wide box centred on the origin onto its full size, and
//// x, y, and thickness are all in those units.

/// A point in world coordinates.
pub type Point {
  Point(x: Float, y: Float)
}

pub type Shape {
  Line(start: Point, end: Point)
  // A full circle. radius is in the same units as x and y.
  Circle(center: Point, radius: Float)
  // An arc from start degrees to end degrees. 0 points to the right and
  // degrees increase clockwise, matching the canvas (y grows downward).
  Arc(center: Point, radius: Float, start: Float, end: Float)
  // A closed outline through these vertices, in order.
  Polygon(points: List(Point))
  // An open stroke through these vertices, in order. Sinusoidal drawings are
  // curves, so a whole figure is one stroke.
  Curve(points: List(Point))
}

pub type Path {
  // start and end are the times (in tenths of a second) between which the path is
  // drawn: the reveal runs linearly from nothing at start to the complete shape at
  // end. A path with end <= start appears complete the moment it starts.
  Path(shape: Shape, start: Float, end: Float, thickness: Float)
}
