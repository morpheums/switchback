defmodule SwitchbackWeb.Layouts do
  @moduledoc "App shell, root layout and flash group."
  use SwitchbackWeb, :html

  alias Switchback.Tiers
  alias SwitchbackWeb.DistanceBadge

  embed_templates "layouts/*"

  @sprite_path Path.expand("../../../priv/static/images/skill-icons.svg", __DIR__)
  @external_resource @sprite_path
  @sprite File.read!(@sprite_path)

  @doc "The skill-icon sprite, rendered once in the root layout for `<.skill_icon>` to reference."
  def skill_sprite, do: Phoenix.HTML.raw(@sprite)

  @stages [
    profile: "Skill profile",
    gap: "Gap analysis",
    path: "Learning path",
    progress: "Progress check"
  ]

  defp stage_path(:profile), do: ~p"/profile"
  defp stage_path(:gap), do: ~p"/gap"
  defp stage_path(:path), do: ~p"/path"
  defp stage_path(:progress), do: ~p"/progress"

  @doc "Whether the learner has a profile and a stored path. Queries, so call it from a LiveView, never a component."
  @spec stage_facts(Switchback.Learners.Scope.t()) :: %{profile?: boolean(), path?: boolean()}
  def stage_facts(scope) do
    %{
      profile?: Switchback.Learners.has_profile?(scope),
      path?: Switchback.Paths.has_path?(scope)
    }
  end

  @doc """
  The done ticks and the ribbon tab for the `active` page, from the learner's facts (DESIGN 3.2).

  Once a path exists, Gap analysis and Learning path are done and the ribbon is on Progress
  check. Before one it is on the next stage to open: Learning path from Gap analysis, else Gap analysis.
  """
  @spec stage_marks(%{profile?: boolean(), path?: boolean()}, atom() | nil) ::
          %{done: [atom()], ribbon: atom()}
  def stage_marks(facts, active \\ nil) do
    done =
      for {stage, done?} <- [profile: facts.profile?, gap: facts.path?, path: facts.path?],
          done?,
          do: stage

    ribbon =
      cond do
        facts.path? -> :progress
        active == :gap -> :path
        true -> :gap
      end

    %{done: done, ribbon: ribbon}
  end

  @doc """
  Renders the app shell: skip links, the plum band with the four stage tabs (UX-2, UX-37),
  the running head (UX-38), the reading column and the coach column (UX-46).

  ## Examples

      <Layouts.app flash={@flash} active={:path} done={[:profile, :gap]} ribbon={:progress} socket={@socket}>
        <h1>Learning path</h1>
      </Layouts.app>
  """
  attr :flash, :map, required: true, doc: "the map of flash messages"

  attr :current_scope, :map,
    default: nil,
    doc: "the current [scope](https://phoenix.hexdocs.pm/scopes.html)"

  attr :socket, :any, default: nil, doc: "the LiveView socket, needed to render the sticky coach"

  attr :active, :atom,
    values: [nil | Keyword.keys(@stages)],
    default: nil,
    doc: "the current stage"

  attr :done, :list, default: [], doc: "the stages already done, shown with a tick"

  attr :ribbon, :atom,
    values: [nil | Keyword.keys(@stages)],
    default: nil,
    doc: "the one stage tab that holds the place to continue (UX-47); nil on Start"

  attr :goal, :any, default: nil, doc: "the learner's `%Goal{}` for the running head, or nil"
  attr :on_goal, :boolean, default: false, doc: "true on the Goal page, whose head links back"
  attr :head, :boolean, default: true, doc: "false leaves out the running head (Start)"
  slot :bar, doc: "an app-wide bar under the shell"
  attr :coach, :boolean, default: true, doc: "false renders the page without the coach column"
  attr :hero, :string, default: "main content", doc: "the name the first skip link announces"

  slot :inner_block, required: true

  def app(assigns) do
    assigns = assign(assigns, :stages, @stages |> Enum.with_index(1))

    ~H"""
    <div class="absolute top-2 left-2 z-(--z-pop) flex gap-2">
      <a id="skip-main" href="#main" class={skip_class()}>Skip to {@hero}</a>
      <a :if={@coach} id="skip-coach" href="#coach" class={skip_class()}>Skip to AI coach</a>
    </div>

    <header class="sticky top-0 z-(--z-shell) bg-shell text-on-shell max-[760px]:static">
      <div
        id="shell-inner"
        class="mx-auto flex h-(--shell-h) max-w-(--frame-max) items-center gap-7 px-(--pad) max-[760px]:h-auto max-[760px]:flex-wrap max-[760px]:gap-x-3 max-[760px]:pt-2"
      >
        <.link
          navigate={~p"/"}
          id="brand"
          aria-label="Switchback, home"
          class="flex items-center gap-2.5 text-title font-heavy tracking-title text-on-shell focus-visible:outline-on-shell"
        >
          <svg
            width="24"
            height="24"
            viewBox="0 0 26 26"
            fill="none"
            aria-hidden="true"
            class="text-ribbon"
          >
            <path
              d="M3 21h14a4 4 0 0 0 0-8H9a4 4 0 0 1 0-8h14"
              stroke="currentColor"
              stroke-width="2.4"
              stroke-linecap="round"
              stroke-linejoin="round"
            />
            <path
              d="M19.5 1.8 23.2 5l-3.7 3.2"
              stroke="currentColor"
              stroke-width="2.4"
              stroke-linecap="round"
              stroke-linejoin="round"
            />
          </svg>
          Switchback
        </.link>
        <nav
          id="stages"
          aria-label="Stages"
          class="flex h-full overflow-x-auto [scrollbar-width:none] max-[760px]:order-3 max-[760px]:-mx-(--pad) max-[760px]:h-11.5 max-[760px]:w-[calc(100%+var(--pad)*2)]"
        >
          <.link
            :for={{{key, label}, index} <- @stages}
            id={"stage-#{key}"}
            navigate={stage_path(key)}
            aria-current={@active == key && "page"}
            data-trail={(@on_goal and key == :profile) && ""}
            class={[
              "relative flex h-full items-center gap-2 px-3.5 font-medium whitespace-nowrap transition-colors duration-150 ease-out hover:bg-shell-hover hover:text-on-shell focus-visible:-outline-offset-4 focus-visible:outline-on-shell",
              if(@active == key, do: "font-semibold text-on-shell", else: "text-on-shell-muted")
            ]}
          >
            <span
              aria-hidden="true"
              class={[
                "grid size-5 place-items-center rounded-full text-tick font-heavy",
                cond do
                  @active == key -> "bg-on-shell text-shell"
                  key in @done -> "bg-on-shell/14 text-on-shell"
                  true -> "shadow-[inset_0_0_0_1px_var(--color-on-shell-muted)]"
                end
              ]}
            >
              <.icon :if={key in @done and @active != key} name="hero-check-micro" class="size-3" />
              <span :if={key not in @done or @active == key}>{index}</span>
            </span>
            <span class={@active != key && "max-[760px]:sr-only"}>{label}</span><span
              :if={key in @done}
              class="sr-only"
            >, done</span><span
              :if={@ribbon == key}
              class="sr-only"
            >, continue here</span><span
              :if={@on_goal and key == :profile}
              class="sr-only"
            >, you are on Goal</span>
            <.ribbon :if={@ribbon == key} class="absolute top-0 left-4.5" />
            <span
              :if={@active == key}
              aria-hidden="true"
              class="absolute inset-x-3.5 bottom-0 h-0.75 rounded-t-[3px] bg-on-shell"
            />
            <span
              :if={@on_goal and key == :profile}
              aria-hidden="true"
              class="absolute inset-x-3.5 bottom-0 h-0.5 rounded-t-[2px] bg-on-shell/55"
            />
          </.link>
        </nav>
        <div class="ml-auto flex items-center gap-2">
          <button
            :if={@coach}
            id="coach-toggle"
            type="button"
            aria-controls="coach"
            aria-expanded="false"
            data-coach-action="drawer-open"
            class="hidden h-8.5 items-center gap-2 rounded-md border border-on-shell/28 px-3 text-small font-label text-on-shell hover:bg-shell-hover focus-visible:outline-on-shell max-[1179px]:inline-flex"
          >
            AI coach
          </button>
          <.account :if={@current_scope} scope={@current_scope} />
        </div>
      </div>
    </header>

    <.connection_bar />
    <div id="app-bars">{render_slot(@bar)}</div>

    <div
      id="frame"
      phx-hook=".CoachFold"
      data-coach-default={if Switchback.Coach.status() == :ready, do: "open", else: "folded"}
      class={[
        "group/frame mx-auto grid max-w-(--frame-max) grid-cols-[minmax(0,1fr)] items-start transition-[grid-template-columns] duration-240 ease-out",
        @coach &&
          "min-[1180px]:grid-cols-[minmax(0,1fr)_var(--coach-w)] in-data-[coach=folded]:min-[1180px]:grid-cols-[minmax(0,1fr)_var(--rail-w)]"
      ]}
    >
      <main
        id="main"
        tabindex="-1"
        class="flex min-w-0 flex-col gap-5 px-(--pad) pt-4.5 pb-14 focus:outline-none [&>*]:min-w-0"
      >
        <.running_head
          :if={@current_scope && @head}
          scope={@current_scope}
          goal={@goal}
          on_goal={@on_goal}
        />
        {render_slot(@inner_block)}
      </main>

      <div
        :if={@coach}
        id="coach"
        tabindex="-1"
        class="border-l border-coach-line bg-coach focus:outline-none min-[1180px]:self-stretch max-[1179px]:invisible max-[1179px]:fixed max-[1179px]:inset-y-0 max-[1179px]:right-0 max-[1179px]:z-(--z-drawer) max-[1179px]:w-[min(380px,100vw)] max-[1179px]:translate-x-full max-[1179px]:shadow-pop max-[1179px]:transition-transform max-[1179px]:duration-240 max-[1179px]:ease-out in-data-[drawer=open]:max-[1179px]:visible in-data-[drawer=open]:max-[1179px]:translate-x-0"
      >
        {@socket &&
          live_render(@socket, SwitchbackWeb.CoachLive,
            id: "coach-live",
            sticky: true,
            session: coach_session(@current_scope, @socket)
          )}
      </div>
    </div>

    <.flash_group flash={@flash} />

    <script :type={Phoenix.LiveView.ColocatedHook} name=".CoachFold">
      export default {
        mounted() {
          const root = document.documentElement
          const key = "switchback:coach"
          const saved = localStorage.getItem(key)
          // The learner's own choice wins; with the AI off the panel starts as the rail.
          if ((saved ?? this.el.dataset.coachDefault) === "folded") root.dataset.coach = "folded"

          const closeDrawer = () => {
            if (root.dataset.drawer !== "open") return
            delete root.dataset.drawer
            document.getElementById("main")?.removeAttribute("inert")
            const toggle = document.getElementById("coach-toggle")
            toggle?.setAttribute("aria-expanded", "false")
            toggle?.focus()
          }

          const openDrawer = () => {
            root.dataset.drawer = "open"
            document.getElementById("main")?.setAttribute("inert", "")
            document.getElementById("coach-toggle")?.setAttribute("aria-expanded", "true")
            document.querySelector("#coach [data-coach-action=drawer-close]")?.focus()
          }

          this.onClick = (e) => {
            const target = e.target.closest("[data-coach-action]")
            if (!target) return
            const action = target.dataset.coachAction
            if (action === "fold" || action === "unfold") {
              root.dataset.coach = action === "fold" ? "folded" : "open"
              localStorage.setItem(key, root.dataset.coach)
              // Below 1180 px the panel is a drawer, so showing it means opening the drawer.
              if (action === "unfold" && target.dataset.coachDrawer !== undefined && matchMedia("(max-width: 1179px)").matches) openDrawer()
            } else if (action === "drawer-open") {
              openDrawer()
            } else if (action === "drawer-close") {
              closeDrawer()
            }
          }
          this.onKey = (e) => { if (e.key === "Escape") closeDrawer() }
          document.addEventListener("click", this.onClick)
          document.addEventListener("keydown", this.onKey)
        },
        destroyed() {
          document.removeEventListener("click", this.onClick)
          document.removeEventListener("keydown", this.onKey)
        }
      }
    </script>
    """
  end

  attr :scope, :map, required: true

  defp account(assigns) do
    assigns =
      assign(
        assigns,
        resume_url:
          url(
            ~p"/resume?token=#{Switchback.Learners.sign_resume_token(assigns.scope, SwitchbackWeb.Endpoint)}"
          ),
        start_over_form: to_form(%{})
      )

    ~H"""
    <div id="account-wrap" phx-hook=".Account" phx-update="ignore">
      <button
        id="account"
        type="button"
        popovertarget="account-menu"
        aria-label={"#{@scope.learner.display_name || "You"}, account menu"}
        class="inline-flex h-9 cursor-pointer items-center gap-2 rounded-md pr-2.5 pl-1 font-medium text-on-shell transition-colors duration-150 hover:bg-shell-hover focus-visible:outline-2 focus-visible:outline-on-shell max-[760px]:[&>span:last-child]:hidden"
      >
        <span
          aria-hidden="true"
          class="grid size-7 place-items-center rounded-full bg-on-shell/14 text-caption font-heavy"
        >
          {account_initial(@scope)}
        </span>
        <span>{@scope.learner.display_name || "You"}</span>
      </button>

      <div
        id="account-menu"
        popover
        class="fixed inset-auto top-14 right-(--gutter) m-0 w-70 rounded-[10px] border border-line-strong bg-page p-1.5 text-ink shadow-pop"
      >
        <button id="copy-resume-link" type="button" data-url={@resume_url} class={menu_item()}>
          Copy resume link
          <small class="block text-caption font-normal text-muted">
            Opens this path in another browser. Valid 180 days.
          </small>
        </button>
        <div id="copy-failed" role="alert" hidden class="px-2.5 pb-2">
          <p class="flex items-start gap-2 text-small font-medium text-danger">
            <.icon name="hero-exclamation-circle" class="mt-0.5 size-4 shrink-0" />
            <span>Could not copy. Select the link below and copy it yourself.</span>
          </p>
          <input
            id="resume-url-field"
            type="text"
            readonly
            value={@resume_url}
            aria-label="Resume link"
            class="mt-1.5 h-9 w-full rounded-sm border border-line-strong bg-page px-2 text-small text-ink focus-visible:outline-2 focus-visible:outline-ink"
          />
        </div>
        <button id="agent-connect-open" type="button" class={menu_item()}>
          Connect your coding agent
          <small class="block text-caption font-normal text-muted">
            Lets Claude Code read today's session and log your work.
          </small>
        </button>
        <button id="start-over-open" type="button" class={menu_item()}>
          Start over
          <small class="block text-caption font-normal text-muted">
            Removes this browser's tie to the path.
          </small>
        </button>
      </div>

      <dialog
        id="start-over-dialog"
        aria-labelledby="start-over-title"
        aria-describedby="start-over-body"
        class="m-auto w-[min(440px,calc(100vw-2rem))] rounded-lg border-0 bg-page px-5.5 py-5 text-ink shadow-pop backdrop:bg-shell/42"
      >
        <h2 id="start-over-title" class="text-lead font-semibold tracking-tight">Start over?</h2>
        <p id="start-over-body" class="mt-2 text-ink-2">
          This browser forgets your profile, goal, path and progress. Only your resume link can bring them back.
        </p>
        <.form
          id="start-over-form"
          for={@start_over_form}
          action={~p"/start-over"}
          method="delete"
          class="mt-5 flex flex-wrap justify-end gap-2"
        >
          <.button id="start-over-cancel" type="button" autofocus>Cancel</.button>
          <button
            id="start-over-confirm"
            type="submit"
            class="inline-flex h-9 cursor-pointer items-center rounded-md border border-danger bg-page px-3.5 font-label text-danger transition-colors duration-150 hover:bg-sunken focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ink"
          >
            Start over
          </button>
        </.form>
      </dialog>

      <SwitchbackWeb.AgentConnect.dialog mcp_url={url(~p"/mcp")} />

      <div
        id="toast"
        role="status"
        hidden
        class="fixed bottom-4 left-(--gutter) z-(--z-pop) flex max-w-[calc(100%-2rem)] items-center gap-2 rounded-[10px] border border-line-strong bg-page py-2 pr-2 pl-3 text-small shadow-pop"
      >
        <.icon name="hero-check-circle" class="size-4 shrink-0 text-target" />
        <p>Resume link copied. Open it in another browser to pick up here.</p>
        <button
          id="toast-close"
          type="button"
          aria-label="Close"
          class="grid size-7 cursor-pointer place-items-center rounded-sm text-muted hover:bg-sunken hover:text-ink focus-visible:outline-2 focus-visible:outline-ink"
        >
          <.icon name="hero-x-mark" class="size-4" />
        </button>
      </div>

      <script :type={Phoenix.LiveView.ColocatedHook} name=".Account">
        export default {
          mounted() {
            const q = (id) => this.el.querySelector(`#${id}`)
            const menu = q("account-menu")
            const dialog = q("start-over-dialog")
            const toast = q("toast")
            const failed = q("copy-failed")
            let timer = null

            const hideToast = () => { toast.hidden = true; clearTimeout(timer) }
            const armToast = () => { clearTimeout(timer); timer = setTimeout(hideToast, 8000) }
            const showToast = () => { toast.hidden = false; armToast() }

            toast.addEventListener("mouseenter", () => clearTimeout(timer))
            toast.addEventListener("mouseleave", armToast)
            toast.addEventListener("focusin", () => clearTimeout(timer))
            toast.addEventListener("focusout", armToast)
            q("toast-close").addEventListener("click", hideToast)

            q("copy-resume-link").addEventListener("click", async (e) => {
              try {
                await navigator.clipboard.writeText(e.currentTarget.dataset.url)
                showToast()
                menu.hidePopover()
              } catch {
                failed.hidden = false
                q("resume-url-field").select()
              }
            })
            menu.addEventListener("toggle", (e) => { if (e.newState === "closed") failed.hidden = true })

            q("start-over-open").addEventListener("click", () => {
              menu.hidePopover()
              dialog.showModal()
            })

            q("start-over-cancel").addEventListener("click", () => dialog.close())
            dialog.addEventListener("close", () => q("account").focus())

            const connect = q("agent-connect-dialog")
            const tokenStatus = q("agent-token-status")
            const say = (text, failed) => {
              tokenStatus.textContent = text
              tokenStatus.classList.toggle("text-danger", failed)
            }
            q("agent-connect-open").addEventListener("click", () => {
              menu.hidePopover()
              say("", false)
              connect.showModal()
            })
            q("agent-connect-close").addEventListener("click", () => connect.close())
            connect.addEventListener("close", () => q("account").focus())
            const copy = q("agent-token-copy")
            const manual = q("agent-token-manual")
            const field = q("agent-token-field")
            const hideManual = () => { manual.hidden = true; field.value = "" }
            connect.addEventListener("close", hideManual)
            copy.addEventListener("click", async () => {
              let fetched = null
              const token = new Promise((resolve, reject) => {
                const timer = setTimeout(reject, 10000)
                this.pushEvent("agent_token", {}, (reply) => {
                  clearTimeout(timer)
                  reply.token ? resolve(reply.token) : reject()
                })
              })
              token.then((t) => { fetched = t }, () => {})
              copy.disabled = true
              copy.setAttribute("aria-busy", "true")
              hideManual()
              try {
                if (window.ClipboardItem) {
                  const blob = token.then((t) => new Blob([t], {type: "text/plain"}))
                  await navigator.clipboard.write([new ClipboardItem({"text/plain": blob})])
                } else {
                  await navigator.clipboard.writeText(await token)
                }
                say("Token copied. Paste it into the first line.", false)
              } catch {
                await token.catch(() => {})
                if (fetched) {
                  field.value = fetched
                  manual.hidden = false
                  field.select()
                  say("Could not copy. Select the token below and copy it yourself.", true)
                } else {
                  say("Could not copy the token. Try again.", true)
                }
              } finally {
                copy.disabled = false
                copy.removeAttribute("aria-busy")
                if (manual.hidden) copy.focus()
              }
            })
          }
        }
      </script>
    </div>
    """
  end

  defp menu_item do
    "block w-full cursor-pointer rounded-sm px-2.5 py-2 text-left font-medium text-ink hover:bg-sunken focus-visible:outline-2 focus-visible:outline-ink"
  end

  defp account_initial(%{learner: %{display_name: name}}) when is_binary(name) and name != "",
    do: name |> String.first() |> String.upcase()

  defp account_initial(_scope), do: "Y"

  attr :scope, :map, required: true
  attr :goal, :any, default: nil
  attr :on_goal, :boolean, default: false

  defp running_head(assigns) do
    learner = assigns.scope.learner

    distance =
      assigns.goal && Tiers.distance_to_stack(learner.home_stack, assigns.goal.target_stack)

    assigns =
      assign(assigns,
        learner: learner,
        distance: distance,
        who: learner.display_name || "You"
      )

    ~H"""
    <p
      :if={@on_goal}
      id="running-head"
      class="flex flex-wrap items-center gap-x-4.5 gap-y-1 pr-6 text-small text-muted"
    >
      <span>
        <strong class="font-semibold text-ink">{@who}</strong><span :if={@learner.home_stack}>, from
        <strong class="font-semibold text-ink">{@learner.home_stack}</strong></span>
      </span>
      <.link id="back-to-profile" navigate={~p"/profile"} class={quiet_link()}>
        Back to Skill profile
      </.link>
      <span id="goal-here" aria-current="page" class="font-semibold text-ink">You are on Goal</span>
    </p>
    <p
      :if={!@on_goal and @goal}
      id="running-head"
      class="flex flex-wrap items-center gap-x-4.5 gap-y-1 pr-6 text-small text-muted"
    >
      <span>
        <strong class="font-semibold text-ink">{@who}</strong><span :if={@learner.home_stack}>, from <strong class="font-semibold text-ink">{@learner.home_stack}</strong></span>, to
        <strong class="font-semibold text-ink">{Switchback.Tiers.target_name(@goal.title)}</strong>
      </span>
      <DistanceBadge.badge :if={@distance} distance={@distance} />
      <.link id="change-goal" navigate={~p"/goal"} class={quiet_link()}>Change goal</.link>
    </p>
    <p
      :if={!@on_goal and !@goal}
      id="no-goal"
      class="flex flex-wrap items-center gap-x-4.5 gap-y-1 pr-6 text-small text-muted"
    >
      <span>
        <strong class="font-semibold text-ink">{@who}</strong><span :if={@learner.home_stack}>, from
        <strong class="font-semibold text-ink">{@learner.home_stack}</strong></span>
      </span>
      <span>No goal yet</span>
      <.link id="set-goal" navigate={~p"/goal"} class={quiet_link()}>Set a goal</.link>
    </p>
    """
  end

  defp quiet_link do
    "rounded-xs text-ink-2 underline decoration-line-strong underline-offset-3 hover:text-ink hover:decoration-muted"
  end

  defp skip_class do
    "sr-only rounded-md bg-ink px-3 py-2 font-semibold whitespace-nowrap text-white focus:not-sr-only"
  end

  @doc "Reconnecting and server-error bars under the shell (3.24); app.css shows them from LiveView's own state classes."
  def connection_bar(assigns) do
    ~H"""
    <div id="connection-bar">
      <div class="conn-wait">
        <.app_bar id="conn-reconnecting" kind={:status}>
          <:title>Reconnecting to Switchback.</:title>
          Everything saved so far is safe; what you do now saves once the connection is back.
        </.app_bar>
      </div>
      <div class="conn-fail">
        <.app_bar id="conn-server-error" kind={:error}>
          <:title>Switchback hit a problem on its side.</:title>
          Reconnecting now. Everything saved so far is safe.
        </.app_bar>
      </div>
    </div>
    """
  end

  @doc """
  Shows the flash group with standard titles and content.

  ## Examples

      <.flash_group flash={@flash} />
  """
  attr :flash, :map, required: true, doc: "the map of flash messages"
  attr :id, :string, default: "flash-group", doc: "the optional id of flash container"

  def flash_group(assigns) do
    ~H"""
    <div id={@id} class="fixed top-16 right-4 z-(--z-pop) flex flex-col gap-2">
      <.flash kind={:info} flash={@flash} />
      <.flash kind={:error} flash={@flash} />
    </div>
    """
  end

  defp coach_session(scope, socket),
    do: Map.merge(learner_session(scope), SwitchbackWeb.CoachPage.session(socket.view))

  defp learner_session(%{learner: %{id: id}}), do: %{"learner_id" => id}
  defp learner_session(_none), do: %{}
end
