defmodule SwitchbackWeb.Layouts do
  @moduledoc "App shell, root layout and flash group."
  use SwitchbackWeb, :html

  embed_templates "layouts/*"

  @sprite_path Path.expand("../../../priv/static/images/skill-icons.svg", __DIR__)
  @external_resource @sprite_path
  @sprite File.read!(@sprite_path)

  @doc "The skill-icon sprite, rendered once in the root layout for `<.skill_icon>` to reference."
  def skill_sprite, do: Phoenix.HTML.raw(@sprite)

  @stages [
    profile: {"Skill profile", "Profile"},
    goal: {"Goal", "Goal"},
    gap: {"Gap analysis", "Gap"},
    path: {"Learning path", "Path"},
    progress: {"Progress check", "Progress"}
  ]

  defp stage_path(:profile), do: ~p"/profile"
  defp stage_path(:goal), do: ~p"/goal"
  defp stage_path(:gap), do: ~p"/gap"
  defp stage_path(:path), do: ~p"/path"
  defp stage_path(:progress), do: ~p"/progress"

  @doc "The Switchback mark for the dark bar: the road, its start station and the red you-are-here stop (the app icon)."
  def brand_mark(assigns) do
    ~H"""
    <svg width="24" height="24" viewBox="0 0 22 22" fill="none" aria-hidden="true" class="shrink-0">
      <path
        d="M4 18.5h9.5a3 3 0 0 0 0-6h-5a3 3 0 0 1 0-6H18"
        class="stroke-on-shell"
        stroke-width="2.1"
        stroke-linecap="round"
        stroke-linejoin="round"
      />
      <circle cx="4" cy="18.5" r="1.9" class="fill-shell stroke-on-shell" stroke-width="1.1" />
      <circle cx="18" cy="6.5" r="2.5" class="fill-signal stroke-on-shell" stroke-width="1.1" />
    </svg>
    """
  end

  @doc """
  Renders the app shell: skip links, the top bar with the five stage tabs and the goal chip,
  the work column and the coach column.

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

  attr :goal, :any, default: nil, doc: "the learner's `%Goal{}` for the goal chip, or nil"

  attr :home_stack, :string,
    default: nil,
    doc: "`Learners.home_stack/1`, for the chip's distance; else the stored one"

  attr :goal_link, :boolean, default: true, doc: "false on Goal, where the chip would lead"
  attr :head, :boolean, default: true, doc: "false leaves out the goal chip (Start)"

  attr :stage_links, :boolean,
    default: true,
    doc: "false shows the stage names as plain text (Start, before there are skills)"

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

    <header class="sticky top-0 z-(--z-shell) bg-shell text-on-shell max-[1179px]:static">
      <div
        id="shell-inner"
        class="mx-auto flex h-(--shell-h) max-w-(--frame-max) items-stretch gap-x-8 px-(--pad) max-[1179px]:h-auto max-[1179px]:flex-wrap max-[1023px]:gap-x-3 max-[1023px]:px-0"
      >
        <.link
          navigate={~p"/"}
          id="brand"
          aria-label="Switchback, home"
          class="flex h-(--shell-h) items-center gap-2.5 text-[18px] font-heavy tracking-title text-on-shell focus-visible:-outline-offset-4 focus-visible:outline-on-shell max-[1023px]:flex-1 max-[1023px]:px-(--pad) max-[760px]:h-13"
        >
          <.brand_mark /> Switchback
        </.link>
        <nav
          id="stages"
          aria-label="Stages"
          class="flex shrink-0 overflow-x-auto [scrollbar-width:none] max-[1023px]:order-3 max-[1023px]:w-full max-[1023px]:border-t max-[1023px]:border-shell-hover"
        >
          <ol class="flex max-[1023px]:grid max-[1023px]:w-full max-[1023px]:grid-cols-5">
            <li :for={{{key, {label, short}}, index} <- @stages} class="flex">
              <.link
                :if={@stage_links}
                id={"stage-#{key}"}
                navigate={stage_path(key)}
                aria-current={@active == key && "page"}
                class={[
                  "relative flex w-full items-center gap-2.5 px-3.5 whitespace-nowrap transition-colors duration-(--dur-fast) ease-out hover:bg-on-shell/6 hover:text-on-shell focus-visible:-outline-offset-4 focus-visible:outline-on-shell",
                  tab_layout(),
                  if(@active == key,
                    do: "font-semibold text-on-shell",
                    else: "font-medium text-on-shell-muted"
                  )
                ]}
              >
                <span
                  aria-hidden="true"
                  class={[
                    "grid size-5.5 shrink-0 place-items-center rounded-full text-tick leading-none font-heavy",
                    cond do
                      @active == key -> "bg-signal text-on-shell"
                      key in @done -> "bg-on-shell/14 text-on-shell"
                      true -> "shadow-[inset_0_0_0_1.5px_var(--color-line-graph)]"
                    end
                  ]}
                >
                  <.icon
                    :if={key in @done and @active != key}
                    name="hero-check-micro"
                    class="size-3.5"
                  />
                  <span :if={key not in @done or @active == key}>{index}</span>
                </span>
                <.tab_label label={label} short={short} /><span
                  :if={key in @done}
                  class="sr-only"
                >, done</span><span
                  :if={@ribbon == key}
                  class="sr-only"
                >, continue here</span>
                <span
                  :if={@ribbon == :progress and key == :progress}
                  id="today-marker"
                  class="rounded-[4px] bg-on-shell px-1.5 py-0.5 text-tick leading-none font-heavy text-shell max-[760px]:absolute max-[760px]:top-0.5 max-[760px]:right-1 max-[760px]:px-1"
                >
                  Today
                </span>
                <.ribbon
                  :if={@ribbon == key and key != :progress}
                  class="absolute top-0 right-1.5"
                />
                <span
                  :if={@active == key}
                  aria-hidden="true"
                  class="absolute inset-x-2.5 bottom-0 h-0.75 rounded-t-[2px] bg-signal"
                />
              </.link>
              <span
                :if={!@stage_links}
                id={"stage-#{key}"}
                class={[
                  "flex w-full items-center gap-2.5 px-3.5 font-medium whitespace-nowrap text-on-shell-muted",
                  tab_layout()
                ]}
              >
                <span
                  aria-hidden="true"
                  class="grid size-5.5 shrink-0 place-items-center rounded-full text-tick leading-none font-heavy shadow-[inset_0_0_0_1.5px_var(--color-line-graph)]"
                >
                  {index}
                </span>
                <.tab_label label={label} short={short} />
              </span>
            </li>
          </ol>
          <span :if={!@stage_links} class="sr-only">, available after you add your skills</span>
        </nav>
        <.running_head
          :if={@current_scope && @head}
          goal={@goal}
          link={@goal_link}
          home_stack={@home_stack || @current_scope.learner.home_stack}
        />
        <div class="flex items-center gap-2 max-[1179px]:ml-auto max-[1023px]:order-2 max-[1023px]:pr-(--pad)">
          <button
            :if={@coach}
            id="coach-toggle"
            type="button"
            aria-controls="coach"
            aria-expanded="false"
            data-coach-action="drawer-open"
            class="hidden h-9 items-center gap-2 rounded-md border border-on-shell/28 px-3 text-small font-semibold text-on-shell transition-colors duration-(--dur-fast) hover:bg-on-shell/8 focus-visible:outline-on-shell max-[1179px]:inline-flex"
          >
            <.icon name="hero-chat-bubble-oval-left" class="size-4" />
            <span class="max-[760px]:hidden">AI coach</span><span class="min-[761px]:hidden">Coach</span>
          </button>
          <.account :if={@current_scope} scope={@current_scope} />
        </div>
      </div>
    </header>

    <.connection_bar />
    <div id="app-bars">{render_slot(@bar)}</div>

    <div
      id="frame"
      phx-hook=".CoachDrawer"
      class={[
        "group/frame mx-auto grid max-w-(--frame-max) grid-cols-[minmax(0,1fr)] items-start transition-[grid-template-columns] duration-240 ease-out",
        @coach && "min-[1180px]:grid-cols-[minmax(0,1fr)_var(--coach-w)]"
      ]}
    >
      <main
        id="main"
        tabindex="-1"
        class="flex min-w-0 flex-col gap-5 px-(--pad) pt-4.5 pb-14 focus:outline-none [&>*]:min-w-0"
      >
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

    <script :type={Phoenix.LiveView.ColocatedHook} name=".CoachDrawer">
      export default {
        mounted() {
          const root = document.documentElement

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
            // A page's coach button turns the coach on from the server; below 1180 px it also opens the drawer.
            if (action === "unfold") {
              if (target.dataset.coachDrawer !== undefined && matchMedia("(max-width: 1179px)").matches) openDrawer()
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
    assigns = assign(assigns, start_over_form: to_form(%{}))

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
        <button id="copy-resume-link" type="button" class={menu_item()}>
          Copy resume link
          <small class="block text-caption font-normal text-muted">
            Opens this path in another browser. Valid 180 days.
          </small>
        </button>
        <div id="copy-failed" role="alert" hidden class="px-2.5 pb-2">
          <p class="flex items-start gap-2 text-small font-medium text-danger">
            <.icon name="hero-exclamation-circle" class="mt-0.5 size-4 shrink-0" />
            <span id="copy-failed-text"></span>
          </p>
          <input
            id="resume-url-field"
            type="text"
            readonly
            aria-label="Resume link"
            class="mt-1.5 h-9 w-full rounded-sm border border-line-control bg-page px-2 text-small text-ink focus-visible:outline-2 focus-visible:outline-ink"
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
            class="inline-flex h-10 cursor-pointer items-center rounded-md border-[1.5px] border-danger bg-page px-4 font-semibold text-danger transition-colors duration-150 hover:bg-sunken focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ink"
          >
            Start over
          </button>
        </.form>
      </dialog>

      <SwitchbackWeb.AgentConnect.dialog />

      <div
        id="toast"
        role="status"
        hidden
        class="fixed bottom-4 left-(--gutter) z-(--z-pop) flex max-w-[calc(100%-2rem)] items-center gap-2 rounded-[10px] border border-line-strong bg-page py-2 pr-2 pl-3 text-small text-ink shadow-pop"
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

            const copyReply = async (button, event, key) => {
              let fetched = null
              const text = new Promise((resolve, reject) => {
                const limit = setTimeout(reject, 10000)
                this.pushEvent(event, {}, (reply) => {
                  clearTimeout(limit)
                  reply[key] ? resolve(reply[key]) : reject()
                })
              })
              text.then((t) => { fetched = t }, () => {})
              // Not `disabled`: that drops a focused button's focus to the page while the reply is pending.
              button.setAttribute("aria-disabled", "true")
              button.setAttribute("aria-busy", "true")
              try {
                // Safari refuses a clipboard write once the click's gesture has passed, and the reply comes later.
                if (window.ClipboardItem) {
                  const blob = text.then((t) => new Blob([t], {type: "text/plain"}))
                  await navigator.clipboard.write([new ClipboardItem({"text/plain": blob})])
                } else {
                  await navigator.clipboard.writeText(await text)
                }
                return {copied: true}
              } catch {
                await text.catch(() => {})
                return {copied: false, fetched}
              } finally {
                button.removeAttribute("aria-disabled")
                button.removeAttribute("aria-busy")
              }
            }
            const onIdleClick = (button, run) =>
              button.addEventListener("click", () => button.hasAttribute("aria-busy") || run())

            const resume = q("copy-resume-link")
            const resumeField = q("resume-url-field")
            const hideFailed = () => { failed.hidden = true; resumeField.value = "" }
            onIdleClick(resume, async () => {
              hideFailed()
              const {copied, fetched} = await copyReply(resume, "resume_link", "url")
              if (copied) {
                showToast()
                menu.hidePopover()
                q("account").focus()
                return
              }
              q("copy-failed-text").textContent = fetched
                ? "Could not copy. Select the link below and copy it yourself."
                : "Could not copy the resume link. Try again."
              resumeField.hidden = !fetched
              resumeField.value = fetched || ""
              failed.hidden = false
              if (fetched) {
                resumeField.focus()
                resumeField.select()
              } else {
                resume.focus()
              }
            })
            menu.addEventListener("beforetoggle", (e) => { if (e.newState === "closed") hideFailed() })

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
            let opener = null
            const usable = (el) =>
              el && el !== document.body && el.isConnected && !menu.contains(el) && el.getClientRects().length > 0
            q("agent-connect-open").addEventListener("click", () => {
              // Progress's link opens the dialog by clicking this item, so the element with focus is the opener.
              opener = document.activeElement
              menu.hidePopover()
              say("", false)
              connect.showModal()
            })
            q("agent-connect-close").addEventListener("click", () => connect.close())
            connect.addEventListener("close", () => {
              const back = usable(opener) ? opener : q("account")
              opener = null
              back.focus()
            })
            const copy = q("agent-token-copy")
            const manual = q("agent-token-manual")
            const field = q("agent-token-field")
            const hideManual = () => { manual.hidden = true; field.value = "" }
            connect.addEventListener("close", hideManual)
            onIdleClick(copy, async () => {
              hideManual()
              const {copied, fetched} = await copyReply(copy, "agent_token", "command")
              if (copied) {
                say("Command copied. Paste it into a terminal and run it.", false)
              } else if (fetched) {
                field.value = fetched
                manual.hidden = false
                field.select()
                say("Could not copy. Select the command below and copy it yourself.", true)
              } else {
                say("Could not copy the command. Try again.", true)
              }
              if (manual.hidden) copy.focus()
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

  attr :label, :string, required: true
  attr :short, :string, required: true

  defp tab_label(assigns) do
    ~H"""
    <span class="max-[1023px]:sr-only">{@label}</span><span
      aria-hidden="true"
      class="min-[1024px]:hidden"
    >{@short}</span>
    """
  end

  defp tab_layout do
    "h-(--shell-h) max-[1023px]:h-12 max-[1023px]:justify-center max-[760px]:h-17 max-[760px]:flex-col max-[760px]:gap-1 max-[760px]:px-1 max-[760px]:pt-4.5 max-[760px]:text-small"
  end

  attr :goal, :any, default: nil
  attr :link, :boolean, required: true
  attr :home_stack, :string, default: nil

  defp running_head(assigns) do
    assigns = assign(assigns, distance: goal_distance(assigns.home_stack, assigns.goal))

    ~H"""
    <div :if={@goal} id="running-head" class={head_class()}>
      <.link :if={@link} id="change-goal" navigate={~p"/goal"} class={[chip(), chip_hover()]}>
        <.chip_goal goal={@goal} distance={@distance} />
        <span class="sr-only">, open Goal</span>
        <.icon name="hero-chevron-right-micro" class="size-4 shrink-0 text-on-shell-muted" />
      </.link>
      <p :if={!@link} class={chip()}>
        <.chip_goal goal={@goal} distance={@distance} />
      </p>
    </div>
    <div :if={!@goal} id="no-goal" class={head_class()}>
      <.link :if={@link} id="set-goal" navigate={~p"/goal"} class={[chip(), chip_hover()]}>
        <span class="text-on-shell-muted">No goal yet</span>
        <span aria-hidden="true" class="text-on-shell-muted">·</span>
        <span class="font-semibold text-on-shell">Set a goal</span>
        <.icon name="hero-chevron-right-micro" class="size-4 shrink-0 text-on-shell-muted" />
      </.link>
      <p :if={!@link} class={chip()}>
        <span class="text-on-shell-muted">No goal yet</span>
      </p>
    </div>
    """
  end

  attr :goal, :any, required: true
  attr :distance, :atom, default: nil

  defp chip_goal(assigns) do
    ~H"""
    <span class="shrink-0 text-on-shell-muted">Goal</span>
    <strong class="min-w-0 truncate font-semibold text-on-shell">
      {Switchback.Tiers.target_name(@goal.title)}
    </strong>
    <SwitchbackWeb.DistanceBadge.badge
      :if={@distance}
      distance={@distance}
      variant={:dark}
      class="shrink-0"
    />
    """
  end

  defp goal_distance(home, %{target_stack: stack}),
    do: Switchback.Tiers.distance_to_stack(home, stack)

  defp goal_distance(_home, _goal), do: nil

  defp head_class do
    "ml-auto flex min-w-0 items-center gap-x-3.5 text-small whitespace-nowrap max-[1179px]:order-4 max-[1179px]:w-full max-[1179px]:border-t max-[1179px]:border-shell-hover max-[1179px]:py-2.5 max-[1023px]:px-(--pad)"
  end

  defp chip do
    "flex h-8.5 max-w-full min-w-0 items-center gap-2.5 rounded-md border-[1.5px] border-on-shell/38 px-3 text-small"
  end

  defp chip_hover do
    "transition-colors duration-(--dur-fast) hover:bg-on-shell/8 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-on-shell"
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
