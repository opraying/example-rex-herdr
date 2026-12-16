///|
test "example-rex-herdr dispatches agent prompts, splits panes, toggles DevTools, and mounts natively" {
  let engine = @effect_ui.TestEngine::new()
  let rt = engine.mount(rex_herdr_comp())

  assert_true(engine.find_by_test_id("herdr-title") is Some(_))
  assert_true(engine.click("agent-w3J:pQ"))
  assert_eq(rt.current_model().selected_agent, "w3J:pQ")
  assert_true(engine.submit("herdr-prompt-input", "run benchmark"))
  assert_eq(rt.current_model().dispatches.length(), 1)
  assert_true(
    rt.current_model().pty.screen
    .visible_lines()
    .join("\n")
    .contains("herdr: w3J active"),
  )

  assert_true(engine.click("herdr-split-h"))
  assert_eq(@terminal.panes_of(rt.current_model().mux.tabs[0].root).length(), 2)
  assert_true(engine.click("herdr-toggle-dt"))
  assert_true(engine.find_by_test_id("devtools-drawer") is Some(_))
  rt.unmount()

  @theme.reset_app_theme()
  let mock = @testing.MockNativeHost::new(viewport_w=1024.0, viewport_h=680.0)
  let session = @testing.NativeSession::mount_view(mock.host_ops(), fn() {
    app()
  })
  ignore(session.step_frame(16.0))
  assert_true(mock.snapshot_json().stringify().contains("Rex Herdr"))
  session.close()
}
