///|
/// Strict 30-cycle agent-switching & DevTools drawer soak gate for `example-rex-herdr`,
/// verifying zero linear leak in `topology.slots`, `live_nodes`, and unowned reactive signals.

///|
fn count_rex_herdr_unowned_live_signals() -> Int32 {
  let mut count = 0
  for info in @view.Graph::default_graph().topology().snapshot() {
    if !info.disposed && info.kind == Signal && info.owner < 0 {
      count += 1
    }
  }
  count
}

///|
test "example-rex-herdr 30-cycle agent and DevTools soak has zero slot or node leaks" {
  @theme.reset_app_theme()
  let mock = @testing.MockNativeHost::new(viewport_w=1024.0, viewport_h=680.0)
  let session = @testing.NativeSession::mount_view(mock.host_ops(), fn() {
    app()
  })
  let mut t = 0.0
  fn step() -> Unit {
    t = t + 16.0
    ignore(session.step_frame(t))
  }
  fn click(tid : String) -> Unit {
    t = t + 16.0
    match mock.node_by_testid(tid) {
      Some(id) => mock.click(id)
      None => ()
    }
    ignore(session.step_frame(t))
  }
  fn run_cycle() -> Unit {
    click("agent-w3J:pQ")
    click("agent-w3J:p11")
    click("herdr-toggle-dt")
    step()
    click("herdr-toggle-dt")
    click("agent-w3J:pT")
    click("agent-w3J:p1S")
    step()
    step()
  }

  // Initial settle + 2 warmup cycles matching macOS `--headless --soak 30`.
  step()
  step()
  run_cycle()
  run_cycle()

  let base_topo_slots = @view.Graph::default_graph().topology().slots().0
  let base_unowned = count_rex_herdr_unowned_live_signals()
  let base_live_nodes = mock.live_node_count()

  for _ in 0..<30 {
    run_cycle()
  }

  let final_topo_slots = @view.Graph::default_graph().topology().slots().0
  let final_live_nodes = mock.live_node_count()
  assert_eq(final_topo_slots, base_topo_slots)
  assert_eq(final_live_nodes, base_live_nodes)
  assert_eq(count_rex_herdr_unowned_live_signals(), base_unowned)

  session.close()
  @theme.reset_app_theme()
}
