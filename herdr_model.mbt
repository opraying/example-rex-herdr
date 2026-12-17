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
  ignore(
    store.register(
      @dials.panel("herdr.chrome", "Herdr Chrome", [
        @dials.folder("header", [
          @dials.slider(
            "ease",
            0.18,
            min=0.05,
            max=0.5,
            step=0.01,
            label="Chrome Ease",
          ),
        ]),
        @dials.folder("term", [
          @dials.slider(
            "scrollback",
            512.0,
            min=128.0,
            max=2048.0,
            step=64.0,
            label="Scrollback Lines",
          ),
        ]),
        @dials.folder("agent", [
          @dials.toggle("auto_wake", true, label="Reactive Wake"),
        ]),
      ]),
    ),
  )
  store
}
