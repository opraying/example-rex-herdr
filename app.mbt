///|
/// Pure `native+js` MoonBit Herdr terminal & agent workspace (`example-rex-herdr`).

///|
pub(all) enum HerdrMsg {
  SelectAgent(String)
  SendAgentPrompt(String)
  SetPromptDraft(String)
  NewTab
  SplitPaneH
  SplitPaneV
  ToggleDevTools
  SetDevToolsTab(@devtools.DevToolsTab)
  RunShellCmd(String)
}

///|
pub(all) struct HerdrModel {
  roster : Array[HerdrAgent]
  selected_agent : String
  prompt_draft : String
  dispatches : Array[String]
  mux : @terminal.MuxState
  pty : @terminal.PtySession
  dials : @dials.DialStore
  devtools : @devtools.DevToolsState
  rev : Int32
}

///|
pub fn initial_herdr_model() -> HerdrModel {
  let dt = @devtools.DevToolsState::new().push_console(
    "info", "herdr workspace w3J online",
  )
  {
    roster: initial_herdr_roster(),
    selected_agent: "w3J:p1S",
    prompt_draft: "",
    dispatches: [],
    mux: @terminal.MuxState::new(),
    pty: @terminal.PtySession::in_memory_shell(
      hostname="Herdr-Mac",
      cols=60,
      rows=12,
    ),
    dials: init_herdr_dials(),
    devtools: dt,
    rev: 0,
  }
}

///|
pub fn update_herdr(
  ctx : @effect_ui.UpdateCtx[Unit, HerdrModel, HerdrMsg, @effect_ui.NoEnv],
  msg : HerdrMsg,
) -> @effect_ui.UpdateStep[HerdrModel, HerdrMsg, @effect_ui.NoEnv] {
  let m = ctx.model()
  match msg {
    SelectAgent(pid) => ctx.set({ ..m, selected_agent: pid, rev: m.rev + 1, })
    SetPromptDraft(txt) => ctx.set({ ..m, prompt_draft: txt, rev: m.rev + 1, })
    SendAgentPrompt(raw) => {
      let body = if raw.trim().length() > 0 { raw } else { m.prompt_draft }
      if body.trim().length() == 0 {
        return ctx.set(m)
      }
      let log_line = "-> \{m.selected_agent}: \{body}"
      let next_dispatches = m.dispatches.copy()
      next_dispatches.push(log_line)
      m.pty.exec("herdr status")
      let next_dt = m.devtools.push_console("info", log_line)
      ctx.set({
        ..m,
        prompt_draft: "",
        dispatches: next_dispatches,
        devtools: next_dt,
        rev: m.rev + 1,
      })
    }
    NewTab => {
      ignore(m.mux.new_tab())
      ctx.set({ ..m, rev: m.rev + 1, })
    }
    SplitPaneH => {
      ignore(m.mux.split_active(Horizontal))
      ctx.set({ ..m, rev: m.rev + 1, })
    }
    SplitPaneV => {
      ignore(m.mux.split_active(Vertical))
      ctx.set({ ..m, rev: m.rev + 1, })
    }
    ToggleDevTools =>
      ctx.set({ ..m, devtools: m.devtools.toggle_open(), rev: m.rev + 1, })
    SetDevToolsTab(tab) =>
      ctx.set({ ..m, devtools: m.devtools.set_tab(tab), rev: m.rev + 1, })
    RunShellCmd(cmd) => {
      m.pty.exec(cmd)
      let next_dt = m.devtools.push_console("cmd", cmd)
      ctx.set({ ..m, devtools: next_dt, rev: m.rev + 1, })
    }
  }
}

///|

///|
let herdr_msg_key : @view.SlotKey[HerdrMsg] = @view.SlotKey::new()

///|
pub fn view_herdr(
  model : HerdrModel,
  dispatch : (HerdrMsg) -> Unit,
) -> @view.ViewNode[HerdrMsg, @view.NoEnv] {
  @components.with_kit_ctx(content_key=herdr_msg_key, fn(ctx) {
    let pal = @theme.resolve_palette(Terminal, Dark)
    let agent_rows : Array[@view.ViewNode[HerdrMsg, @view.NoEnv]] = []
    for ag in model.roster {
      let sel = ag.pane_id == model.selected_agent
      let row_bg = "bg-[\{@components.hex6(if sel { pal.accent } else { pal.panel })}]"
      agent_rows.push(
        @view.row_button(
          testid="agent-" + ag.pane_id,
          class="px-3 py-2 rounded-md flex-row items-center justify-between \{row_bg}",
          on_press=SelectAgent(ag.pane_id),
          [
            @view.label(
              "\{ag.label} (\{ag.pane_id})",
              class="text-xs font-bold text-white",
            ),
            @components.badge(
              ctx,
              label=ag.status,
              tone=if ag.status == "working" { "info" } else { "success" },
            ),
          ],
        ),
      )
    }

    let vt_lines : Array[@view.ViewNode[HerdrMsg, @view.NoEnv]] = []
    for line in model.pty.screen.visible_lines() {
      if line != "" {
        vt_lines.push(@view.label(line, class="text-xs text-emerald-300"))
      }
    }

    let leaves = model.mux.layout_active(760.0, 520.0)
    let drawer : @view.ViewNode[HerdrMsg, @view.NoEnv] = if model.devtools.open {
      @components.reactive_dyn(
        fn() {
          @devtools.devtools_drawer_view(
            model.devtools,
            model.dials,
            on_toggle=fn() { dispatch(ToggleDevTools) },
            on_tab=fn(t) { dispatch(SetDevToolsTab(t)) },
          )
        },
        key="herdr-devtools-drawer",
      )
    } else {
      @devtools.devtools_drawer_view(
        model.devtools,
        model.dials,
        on_toggle=fn() { dispatch(ToggleDevTools) },
        on_tab=fn(t) { dispatch(SetDevToolsTab(t)) },
      )
    }

    let panel_bg = "bg-[\{@components.hex6(pal.panel)}]"
    let surface_bg = "bg-[\{@components.hex6(pal.surface)}]"
    @view.vstack(
      testid="rex-herdr-root",
      class="w-full h-full flex-col bg-[\{@components.hex6(pal.canvas)}]",
      [
        @view.hstack(
          class="h-11 w-full px-3 items-center justify-between \{panel_bg}",
          [
            @view.label(
              "Rex Herdr · w3J · \{leaves.length()} panes · \{model.mux.tabs.length()} tabs",
              class="text-xs font-bold text-white",
              testid="herdr-title",
            ),
            @view.hstack(class="gap-2", [
              @components.button(
                ctx,
                "Split H",
                size="sm",
                variant="secondary",
                on_press_msg=SplitPaneH,
                msg_key=herdr_msg_key,
                testid="herdr-split-h",
              ),
              @components.button(
                ctx,
                "+ Tab",
                size="sm",
                variant="secondary",
                on_press_msg=NewTab,
                msg_key=herdr_msg_key,
                testid="herdr-new-tab",
              ),
              @components.button(
                ctx,
                "DevTools",
                size="sm",
                variant="primary",
                on_press_msg=ToggleDevTools,
                msg_key=herdr_msg_key,
                testid="herdr-toggle-dt",
              ),
            ]),
          ],
        ),
        @view.hstack(class="flex-1 w-full p-2 gap-3", [
          @view.vstack(
            class="w-56 p-2 gap-1 rounded-lg \{surface_bg}",
            agent_rows,
          ),
          @view.vstack(class="flex-1 p-3 gap-2 rounded-lg \{surface_bg}", [
            @view.label(
              "PTY Output",
              class="text-xs font-semibold text-slate-400",
            ),
            @view.vstack(class="flex-1 gap-1", vt_lines),
            drawer,
          ]),
        ]),
        @view.hstack(class="h-10 w-full px-3 items-center gap-2 \{panel_bg}", [
          @view.text_field(
            value=model.prompt_draft,
            placeholder="Dispatch prompt to selected Herdr agent",
            class="flex-1 h-7 px-2 rounded bg-slate-800 text-white text-xs",
            on_edit=fn(s) { SetPromptDraft(s) },
            on_submit=fn(s) { SendAgentPrompt(s) },
            testid="herdr-prompt-input",
          ),
          @components.button(
            ctx,
            "Send",
            size="sm",
            variant="primary",
            on_press_msg=SendAgentPrompt(""),
            msg_key=herdr_msg_key,
            testid="herdr-send-btn",
          ),
        ]),
      ],
    )
  })
}

///|
pub fn rex_herdr_comp() -> @effect_ui.UiComp[
  Unit,
  HerdrModel,
  HerdrMsg,
  @effect_ui.NoEnv,
] {
  let dispatch_ref : Ref[((HerdrMsg) -> Unit)?] = { val: None, }
  @effect_ui.unit_component(
    "RexHerdr",
    shares=[@components.app_kit_env_share()],
    init=fn(ctx) { ctx.set(initial_herdr_model()) },
    update=update_herdr,
    view=fn(_ctx, model) {
      view_herdr(model, fn(msg) {
        match dispatch_ref.val {
          Some(d) => d(msg)
          None => ()
        }
      })
    },
    subscriptions=fn(_) {
      [
        @effect_ui.sub_sync("herdr-dispatch", fn(d) {
          dispatch_ref.val = Some(d)
          fn() { dispatch_ref.val = None }
        }),
      ]
    },
  )
}

///|
pub fn app() -> @view.ViewNode[Unit, @view.NoEnv] {
  @effect_ui.ViewCtx::make(()).child(rex_herdr_comp(), ())
}
