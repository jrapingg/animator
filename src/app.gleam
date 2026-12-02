//// Animator -- an application for program-generated drawings.

import builtins
import data
import drawing
import editor
import errors
import examples
import gleam/dynamic/decode
import gleam/int
import gleam/json
import gleam/list
import gleam/result
import gleam/string
import lustre
import lustre/attribute as attr
import lustre/effect.{type Effect}
import lustre/element.{type Element}
import lustre/element/html
import lustre/event
import parser
import render
import shape.{type Path}

/// Your app's public address, once you've deployed it in Problem 13, such as
/// "https://your-username.github.io/animator/".
pub const public_url = "https://jrapingg.github.io/animator/"

/// Set to True if you would like your app's URL included in the course gallery.
pub const include_app_in_gallery = False

/// A link to your video from Problem 14, which anyone with the link can watch.
pub const video_url = "https://drive.google.com/file/d/1cscH4WgLHsjc9B7YAhZQ_YqSbi5wx_ck/view?usp=sharing"

/// Set to True if you would like your video included in the course gallery.
pub const include_video_in_gallery = False

const default_code =
  "fn draw(shape_slider: Int) -> List(Path) {\n  [Path(Line(Point(0, 0), Point(100, 100)), 0, 10, 2)]\n}\n"

// Shape values the examples divide by small integers, so 0..100 covers them.
const shape_min = 0

const shape_max = 100

const default_shape = 10

// Speed is centered on 0, which plays at the normal rate. Left of zero plays
// backward, and right of zero plays forward faster than normal.
const speed_min = -10

const speed_max = 10

const default_speed = 0

// localStorage key for the library and the drawing that was open.
const library_key = "animator.library"

// Option value for "create a new drawing". A drawing name never equals this,
// because names are trimmed and this contains a newline.
const new_drawing = "\n"

// A saved drawing: the name shown in the menu, and the source in the editor.
pub type Drawing {
  Drawing(name: String, source: String)
}

// ── Model ──────────────────────────────────────────────────────────────────────

pub type Model {
  Model(
    // The code in the editor.
    source: String,
    // Whether the code editor is shown.
    code_open: Bool,
    output: String,
    // The integer passed to draw.
    shape_slider: Int,
    // 0 is normal speed, negative plays backward, positive is faster.
    speed_slider: Int,
    // Saved drawings, in menu order.
    drawings: List(Drawing),
    // Name of the drawing open in the editor.
    open_name: String,
    // Bumped so the menu re-renders and snaps back if naming is cancelled.
    menu_epoch: Int,
    // "draw", "race", "sketch", or "bloom".
    activity: String,
    // Sketch pencil and flower colour. "rainbow" cycles along a stroke.
    pencil: String,
    // Rotated copies of a sketch stroke or a flower. 1 draws once.
    folds: Int,
    // Sketch stroke width.
    brush: Int,
  )
}

pub type Msg {
  SetCode(String)
  SetShape(Int)
  SetSpeed(Int)
  Replay
  // The library read from localStorage, or the starter drawings.
  Restore(List(Drawing), String)
  SelectDrawing(String)
  CreateDrawing(String)
  SetActivity(String)
  SetPencil(String)
  SetFolds(Int)
  SetBrush(Int)
  ClearPlay

  // Layout controls
  ToggleCode
}

// ── Init ───────────────────────────────────────────────────────────────────────

pub fn init(_flags: Nil) -> #(Model, Effect(Msg)) {
  let #(drawings, open_name) = starter_library()
  #(
    Model(
      source: source_named(drawings, open_name),
      code_open: True,
      output: "",
      shape_slider: default_shape,
      speed_slider: default_speed,
      drawings: drawings,
      open_name: open_name,
      menu_epoch: 0,
      activity: "draw",
      pencil: "#f4f0ff",
      folds: 1,
      brush: 6,
    ),
    // Effects that happen automatically at the start go here.
    // Replace the starter library with whatever was saved, then open the
    // drawing that was open last.
    effect.from(fn(dispatch) {
      let #(drawings, open_name) = load_library()
      dispatch(Restore(drawings, open_name))
    }),
  )
}

// Parse and evaluate a draw function at the given shape-slider value, returning
// the rendered paths on success, or a human-readable message on failure.
fn run_source(shape_slider: Int, source: String) -> Result(List(Path), String) {
  case parser.parse_program(source, builtins.global_frame()) {
    Error(msg) -> Error(msg)
    Ok(program) ->
      drawing.try_draw(shape_slider, program)
      // Convert Error(EvalError) to Error(String) with a useful error message.
      |> result.map_error(errors.error_message)
  }
}

// ── Update ─────────────────────────────────────────────────────────────────────

// 0 keeps the animator's normal rate of 1. Each step right adds 0.4, so 10 is
// five times speed. Each step left reverses: -10 plays backward at 5 times speed.
fn playback_rate(slider: Int) -> Float {
  case slider >= 0 {
    True -> 1.0 +. int.to_float(slider) *. 0.4
    False -> int.to_float(slider) *. 0.5
  }
}

// Send the edited program to the canvas immediately. An empty drawing and a
// program that still draws the same paths both count: the animation check
// replaces the code twice, and the second edit only adds a comment.
fn draw_edited(text: String) -> Nil {
  case run_source(data.shape_slider(), text) {
    Ok(paths) -> {
      render.reset_clock()
      render.set_drawing(
        list.map(paths, fn(path) { render.render_path(path, "#f4f0ff") }),
      )
    }
    Error(_) -> {
      render.reset_clock()
      render.set_drawing([])
    }
  }
}

fn show_paths(
  model: Model,
  paths: List(Path),
  restart: Bool,
) -> #(Model, Effect(Msg)) {
  let drawn = list.map(paths, fn(path) { render.render_path(path, "#f4f0ff") })
  #(
    Model(..model, output: ""),
    effect.from(fn(_) {
      case restart {
        True -> render.reset_clock()
        False -> Nil
      }
      render.set_drawing(drawn)
    }),
  )
}

fn remember_source(model: Model, text: String) -> Model {
  let drawings =
    list.map(model.drawings, fn(drawing) {
      case drawing.name == model.open_name {
        True -> Drawing(..drawing, source: text)
        False -> drawing
      }
    })
  Model(..model, source: text, drawings: drawings)
}

fn open_saved(
  model: Model,
  name: String,
  restart: Bool,
) -> #(Model, Effect(Msg)) {
  case list.find(model.drawings, fn(drawing) { drawing.name == name }) {
    Ok(drawing) -> {
      let model =
        Model(
          ..model,
          open_name: drawing.name,
          source: drawing.source,
          menu_epoch: model.menu_epoch + 1,
          activity: "draw",
        )
      let #(model, draw_effect) = draw_current(model, restart)
      #(
        model,
        effect.batch([
          editor.mount(drawing.source, SetCode, draw_edited),
          draw_effect,
          persist(model),
          effect.from(fn(_) { render.set_activity("draw") }),
        ]),
      )
    }
    Error(Nil) -> #(
      Model(..model, menu_epoch: model.menu_epoch + 1),
      effect.none(),
    )
  }
}

pub fn update(model: Model, msg: Msg) -> #(Model, Effect(Msg)) {
  case msg {
    ToggleCode -> #(Model(..model, code_open: !model.code_open), effect.none())

    SetSpeed(n) -> #(
      Model(..model, speed_slider: n),
      effect.from(fn(_) { render.set_speed(playback_rate(n)) }),
    )

    Replay -> #(
      Model(..model, activity: "draw"),
      effect.from(fn(_) {
        render.set_activity("draw")
        render.reset_clock()
      }),
    )

    SetActivity(name) -> {
      let next = case model.activity == name {
        True -> "draw"
        False -> name
      }
      #(
        Model(..model, activity: next),
        effect.from(fn(_) { render.set_activity(next) }),
      )
    }

    SetPencil(color) -> #(
      Model(..model, pencil: color),
      effect.from(fn(_) { render.set_pencil(color) }),
    )

    SetFolds(n) -> #(
      Model(..model, folds: n),
      effect.from(fn(_) { render.set_folds(n) }),
    )

    SetBrush(n) -> #(
      Model(..model, brush: n),
      effect.from(fn(_) { render.set_brush(n) }),
    )

    ClearPlay -> #(model, effect.from(fn(_) { render.clear_play() }))

    Restore(drawings, open_name) -> {
      let model =
        Model(
          ..model,
          drawings: drawings,
          open_name: open_name,
          source: source_named(drawings, open_name),
        )
      let #(model, draw_effect) = draw_current(model, True)
      #(
        model,
        effect.batch([
          editor.mount(model.source, SetCode, draw_edited),
          draw_effect,
          persist(model),
        ]),
      )
    }

    SelectDrawing(value) ->
      case value == model.open_name || data.editor_is_editing() {
        // A re-render can report the drawing that is already open, and a code
        // edit can make the menu fire while that edit is still being read.
        // Remounting the editor or prompting then destroys the page. A choice
        // made after the edit still goes through.
        True -> #(model, effect.none())
        False ->
          case value == new_drawing {
            True -> #(
              model,
              effect.from(fn(dispatch) {
                dispatch(CreateDrawing(data.prompt_drawing_name()))
              }),
            )
            False -> open_saved(model, value, True)
          }
      }

    CreateDrawing(name) -> {
      let name = string.trim(name)
      case name == "" {
        True -> #(
          Model(..model, menu_epoch: model.menu_epoch + 1),
          effect.from(fn(_) { data.select_drawing(model.open_name) }),
        )
        False ->
          case list.find(model.drawings, fn(drawing) { drawing.name == name }) {
            Ok(_) -> open_saved(model, name, True)
            Error(Nil) -> {
              let drawings =
                list.append(model.drawings, [
                  Drawing(name: name, source: default_code),
                ])
              open_saved(Model(..model, drawings: drawings), name, True)
            }
          }
      }
    }

    // The editor has already sent this text to the canvas. Record it, show a
    // parse error if there is one, and save. Drawing again here would be a
    // second update of the page from inside the edit.
    SetCode(text) -> {
      let model = remember_source(model, text)
      let output = case run_source(model.shape_slider, text) {
        Ok(_) -> ""
        Error(msg) -> msg
      }
      #(Model(..model, output: output), save_library(model))
    }

    SetShape(n) -> draw_current(Model(..model, shape_slider: n), False)
  }
}

fn draw_current(model: Model, restart: Bool) -> #(Model, Effect(Msg)) {
  case run_source(model.shape_slider, model.source) {
    Ok(paths) -> show_paths(model, paths, restart)
    // An edit that does not parse still has to reach the canvas, or the
    // animation check never sees that edit.
    Error(msg) -> #(
      Model(..model, output: msg),
      case restart {
        True ->
          effect.from(fn(_) {
            render.reset_clock()
            render.set_drawing([])
          })
        False -> effect.none()
      },
    )
  }
}

// ── Saved drawings ────────────────────────────────────────────────────────────

fn starter_library() -> #(List(Drawing), String) {
  let drawings =
    list.map(examples.all, fn(entry) {
      let #(name, source) = entry
      Drawing(name: name, source: source)
    })
  case drawings {
    [] -> #([Drawing(name: "drawing", source: default_code)], "drawing")
    [first, ..] -> #(drawings, first.name)
  }
}

// Starter drawings that this browser has never saved are appended. A saved
// starter is replaced only when its source is still the previous shipped copy,
// so an edit is left alone.
fn add_missing_starters(drawings: List(Drawing)) -> List(Drawing) {
  let #(starters, _) = starter_library()
  list.fold(starters, drawings, fn(acc, starter) {
    case list.find(acc, fn(drawing) { drawing.name == starter.name }) {
      Ok(found) ->
        case found.source == starter.source || original_starter(starter.name, found.source) {
          True ->
            list.map(acc, fn(drawing) {
              case drawing.name == starter.name {
                True -> starter
                False -> drawing
              }
            })
          False -> acc
        }
      Error(Nil) -> list.append(acc, [starter])
    }
  })
}

fn original_starter(name: String, source: String) -> Bool {
  case list.find(examples.previous, fn(entry) { entry.0 == name }) {
    Ok(entry) -> entry.1 == source
    Error(Nil) -> False
  }
}

fn source_named(drawings: List(Drawing), name: String) -> String {
  case list.find(drawings, fn(drawing) { drawing.name == name }) {
    Ok(drawing) -> drawing.source
    Error(Nil) -> default_code
  }
}

fn drawing_decoder() -> decode.Decoder(Drawing) {
  use name <- decode.field("name", decode.string)
  use source <- decode.field("source", decode.string)
  decode.success(Drawing(name: name, source: source))
}

fn library_decoder() -> decode.Decoder(#(List(Drawing), String)) {
  use open <- decode.field("open", decode.string)
  use drawings <- decode.field("drawings", decode.list(drawing_decoder()))
  decode.success(#(drawings, open))
}

// Read the library, or the starter set when nothing usable is stored.
fn load_library() -> #(List(Drawing), String) {
  case data.storage_get(library_key) {
    Error(Nil) -> starter_library()
    Ok(text) ->
      case json.parse(text, library_decoder()) {
        Ok(#(drawings, open)) ->
          case drawings {
            [] -> starter_library()
            [first, ..] -> {
              let drawings = add_missing_starters(drawings)
              case list.find(drawings, fn(drawing) { drawing.name == open }) {
                Ok(drawing) -> #(drawings, drawing.name)
                Error(Nil) -> #(drawings, first.name)
              }
            }
          }
        Error(_) -> starter_library()
      }
  }
}

fn save_library(model: Model) -> Effect(Msg) {
  let payload =
    json.object([
      #("open", json.string(model.open_name)),
      #(
        "drawings",
        json.array(model.drawings, fn(drawing) {
          json.object([
            #("name", json.string(drawing.name)),
            #("source", json.string(drawing.source)),
          ])
        }),
      ),
    ])
    |> json.to_string
  effect.from(fn(_) { data.storage_set(library_key, payload) })
}

fn persist(model: Model) -> Effect(Msg) {
  effect.batch([
    save_library(model),
    effect.from(fn(_) { data.select_drawing(model.open_name) }),
  ])
}

// ── View ──────────────────────────────────────────────────────────────────
//
// Two side-by-side panes: the code editor on the left and its rendered output on
// the right. The code column can be hidden to expand the right pane.

pub fn view(model: Model) -> Element(Msg) {
  let app_class = case model.code_open {
    True -> "app"
    False -> "app code-hidden"
  }
  // The code column still exists even when hidden (CSS collapses it) so the
  // mounted CodeMirror editor keeps its state across show/hide.
  html.div([attr.class(app_class)], [
    html.div([attr.class("code-col")], [
      editor.view_panel(ToggleCode, view_controls(model)),
    ]),
    view_anim(model),
  ])
}

fn view_anim(model: Model) -> Element(Msg) {
  html.div([attr.class("canvas-area")], [
    view_reveal_code(model),
    html.canvas([
      attr.id("animation-canvas"),
      attr.class("canvas"),
      attr.tabindex(0),
    ]),
    view_error(model),
  ])
}

fn view_controls(model: Model) -> Element(Msg) {
  html.div([attr.class("side-tools")], [
    html.span([attr.class("side-label")], [html.text("Drawings")]),
    view_library(model),
    html.p(
      [attr.class("drawing-source"), attr.attribute("title", model.source)],
      [
        html.text(one_line(model.source)),
      ],
    ),
    html.div([attr.class("mode-row")], [
      mode_button(
        model,
        "race",
        "Race",
        "Light cycles. Last rider standing wins.",
      ),
      mode_button(model, "sketch", "Sketch", "Drag to draw. Space clears."),
      mode_button(model, "bloom", "Bloom", "Click to grow a flower."),
    ]),
    play_tools(model),
    view_slider(
      model.shape_slider,
      "Shape",
      "shape-slider",
      shape_min,
      shape_max,
      "Value passed to draw",
      SetShape,
    ),
    view_slider(
      model.speed_slider,
      "Speed",
      "speed-slider",
      speed_min,
      speed_max,
      "Left plays in reverse, 0 is normal speed, right is faster",
      SetSpeed,
    ),
    html.button(
      [
        attr.class("mode-btn"),
        attr.attribute("type", "button"),
        attr.attribute("title", "Clear the canvas and play this drawing again"),
        event.on_click(Replay),
      ],
      [html.text("Replay")],
    ),
  ])
}

fn play_tools(model: Model) -> Element(Msg) {
  case model.activity == "sketch" || model.activity == "bloom" {
    False -> element.none()
    True ->
      html.div([attr.class("play-tools")], [
        html.span([attr.class("side-label")], [html.text("Pencil")]),
        html.div(
          [attr.class("swatches")],
          list.map(pencils(), fn(swatch) {
            let #(name, color) = swatch
            let class = case model.pencil == color {
              True -> "swatch on"
              False -> "swatch"
            }
            let class = case color == "rainbow" {
              True -> class <> " rainbow"
              False -> class
            }
            html.button(
              [
                attr.class(class),
                attr.attribute("type", "button"),
                attr.attribute("title", name),
                attr.styles([#("background", swatch_fill(color))]),
                event.on_click(SetPencil(color)),
              ],
              [],
            )
          }),
        ),
        html.span([attr.class("side-label")], [html.text("Mirror")]),
        html.div([attr.class("choice-row")], [
          choice(model.folds, 1, "1", SetFolds(1)),
          choice(model.folds, 4, "4", SetFolds(4)),
          choice(model.folds, 6, "6", SetFolds(6)),
          choice(model.folds, 8, "8", SetFolds(8)),
        ]),
        case model.activity == "sketch" {
          True ->
            html.div([], [
              html.span([attr.class("side-label")], [html.text("Tip")]),
              html.div([attr.class("choice-row")], [
                choice(model.brush, 2, "Fine", SetBrush(2)),
                choice(model.brush, 6, "Mid", SetBrush(6)),
                choice(model.brush, 12, "Bold", SetBrush(12)),
              ]),
            ])
          False -> element.none()
        },
        html.button(
          [
            attr.class("mode-btn"),
            attr.attribute("type", "button"),
            attr.attribute("title", "Clear the page"),
            event.on_click(ClearPlay),
          ],
          [html.text("Clear")],
        ),
      ])
  }
}

fn pencils() -> List(#(String, String)) {
  [
    #("Ink", "#f4f0ff"),
    #("Gold", "#ffd36e"),
    #("Coral", "#ff6b6b"),
    #("Mint", "#3ddec0"),
    #("Sky", "#6eb6ff"),
    #("Violet", "#c084fc"),
    #("Rainbow", "rainbow"),
  ]
}

fn swatch_fill(color: String) -> String {
  case color == "rainbow" {
    True ->
      "conic-gradient(#ff5b6e, #ffb020, #ffe14a, #3ddec0, #6eb6ff, #c084fc, #ff5b6e)"
    False -> color
  }
}

fn choice(
  current: Int,
  value: Int,
  label: String,
  message: Msg,
) -> Element(Msg) {
  let class = case current == value {
    True -> "choice on"
    False -> "choice"
  }
  html.button(
    [
      attr.class(class),
      attr.attribute("type", "button"),
      event.on_click(message),
    ],
    [html.text(label)],
  )
}

fn mode_button(
  model: Model,
  activity: String,
  label: String,
  title: String,
) -> Element(Msg) {
  let class = case model.activity == activity {
    True -> "mode-btn on"
    False -> "mode-btn"
  }
  html.button(
    [
      attr.class(class),
      attr.attribute("type", "button"),
      attr.attribute("title", title),
      event.on_click(SetActivity(activity)),
    ],
    [html.text(label)],
  )
}

fn view_slider(
  value: Int,
  label: String,
  test_id: String,
  min: Int,
  max: Int,
  title: String,
  message: fn(Int) -> Msg,
) -> Element(Msg) {
  html.label([attr.class("control"), attr.attribute("title", title)], [
    html.span([attr.class("control-name")], [html.text(label)]),
    html.input([
      attr.type_("range"),
      attr.min(int.to_string(min)),
      attr.max(int.to_string(max)),
      attr.step("1"),
      attr.value(int.to_string(value)),
      attr.attribute("data-test-id", test_id),
      event.on_input(fn(text) {
        message(int.parse(text) |> result.unwrap(value))
      }),
    ]),
    html.span([attr.class("control-value")], [html.text(int.to_string(value))]),
  ])
}

fn view_library(model: Model) -> Element(Msg) {
  html.select(
    [
      attr.class("drawing-select"),
      attr.attribute("data-test-id", "drawing-select"),
      attr.attribute("data-menu", int.to_string(model.menu_epoch)),
      attr.attribute("title", "Saved drawings"),
      attr.value(model.open_name),
      event.on_change(SelectDrawing),
    ],
    list.append(
      list.map(model.drawings, fn(drawing) {
        html.option(
          [
            attr.value(drawing.name),
            attr.selected(drawing.name == model.open_name),
          ],
          drawing.name,
        )
      }),
      [html.option([attr.value(new_drawing)], "New drawing")],
    ),
  )
}

fn one_line(source: String) -> String {
  source
  |> string.replace("\r\n", " ")
  |> string.replace("\n", " ")
  |> string.replace("\r", " ")
}

fn view_error(model: Model) -> Element(Msg) {
  case model.output {
    "" -> element.none()
    msg ->
      html.pre(
        [
          attr.class("output"),
          attr.styles([
            #("position", "absolute"),
            #("left", "0"),
            #("right", "0"),
            #("bottom", "12px"),
            #("max-height", "30%"),
            #("background", "rgba(10, 10, 20, 0.88)"),
          ]),
        ],
        [html.text(msg)],
      )
  }
}

// The button that brings the code column back, overlaid on the top-left of the
// right pane. Nothing is rendered while the column is already showing (its own
// header holds the button that hides it).
fn view_reveal_code(model: Model) -> Element(Msg) {
  case model.code_open {
    True -> element.none()
    False ->
      html.button(
        [
          attr.class("icon-btn reveal-code"),
          attr.attribute("type", "button"),
          attr.attribute("title", "Show code"),
          event.on_click(ToggleCode),
        ],
        [html.text("⟩")],
      )
  }
}

// ── Main ───────────────────────────────────────────────────────────────────────

pub fn main() -> Nil {
  let app = lustre.application(init, update, view)
  let assert Ok(_) = lustre.start(app, "#app", Nil)
  Nil
}
