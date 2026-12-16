///|
/// Herdr workspace agent roster & DevTools store integration (`example-rex-herdr`).

///|
pub(all) struct HerdrAgent {
  pane_id : String
  label : String
  status : String
  model : String
}

///|
pub fn initial_herdr_roster() -> Array[HerdrAgent] {
  [
    {
      pane_id: "w3J:pT",
      label: "Host",
      status: "working",
      model: "coordinator",
    },
    {
      pane_id: "w3J:p1S",
      label: "Effect",
      status: "working",
      model: "toolchain",
    },
    {
      pane_id: "w3J:pQ",
      label: "Platforms",
      status: "idle",
      model: "executor",
    },
    { pane_id: "w3J:p11", label: "FFI", status: "idle", model: "ffi-sdk", },
  ]
}

///|
pub fn init_herdr_dials() -> @dials.DialStore {
  let store = @dials.DialStore::new()
  store.register_panel(
    id="herdr.chrome",
    name="Herdr Chrome",
    [
      {
        path: "header.ease",
        label: "Chrome Ease",
        kind: Slider(0.05, 0.5, 0.01),
      },
      {
        path: "term.scrollback",
        label: "Scrollback Lines",
        kind: Slider(128.0, 2048.0, 64.0),
      },
      { path: "agent.auto_wake", label: "Reactive Wake", kind: Toggle, },
    ],
    defaults=[
      ("header.ease", Num(0.18)),
      ("term.scrollback", Num(512.0)),
      ("agent.auto_wake", BoolVal(true)),
    ],
  )
  store
}
