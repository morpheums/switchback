defmodule SwitchbackWeb.Layouts do
  @moduledoc "App shell, root layout and flash group."
  use SwitchbackWeb, :html

  embed_templates "layouts/*"

  @stages [
    profile: {"Skill profile", "/profile"},
    gap: {"Gap analysis", "/gap"},
    path: {"Learning path", "/path"},
    progress: {"Progress check", "/progress"}
  ]

  # `~p` verifies a route at compile time, so a stage joins it once its page exists.
  defp stage_path(:profile, _path), do: ~p"/profile"
  defp stage_path(_key, path), do: path

  @doc """
  Renders the app shell: skip links, top bar with the four stage tabs (UX-2, UX-37),
  the reading column and the sticky coach column.

  ## Examples

      <Layouts.app flash={@flash} active={:path} done={[:profile, :gap]} socket={@socket}>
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
  attr :hero, :string, default: "main content", doc: "the name the first skip link announces"

  slot :inner_block, required: true

  def app(assigns) do
    assigns = assign(assigns, :stages, @stages |> Enum.with_index(1))

    ~H"""
    <div class="absolute top-2 left-2 z-(--z-pop) flex gap-2">
      <a id="skip-main" href="#main" class={[skip_class(), focus_ring()]}>Skip to {@hero}</a>
      <a id="skip-coach" href="#coach" class={[skip_class(), focus_ring()]}>Skip to AI coach</a>
    </div>

    <header class="flex h-14 items-center gap-8 border-b border-line px-(--pad)">
      <.link
        navigate={~p"/"}
        id="brand"
        aria-label="Switchback, home"
        class={[
          "flex items-center gap-2.5 rounded-tag text-title font-heavy tracking-section text-ink",
          focus_ring()
        ]}
      >
        <svg
          width="26"
          height="26"
          viewBox="0 0 26 26"
          fill="none"
          aria-hidden="true"
          class="text-primary"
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
        class="mx-auto flex h-full overflow-x-auto [scrollbar-width:none]"
      >
        <.link
          :for={{{key, {label, path}}, index} <- @stages}
          id={"stage-#{key}"}
          navigate={stage_path(key, path)}
          aria-current={@active == key && "page"}
          class={[
            "relative flex h-full items-center gap-2 px-4 whitespace-nowrap transition-colors duration-(--dur-base) hover:text-ink focus-visible:-outline-offset-4",
            focus_ring(),
            if(@active == key, do: "font-semibold text-ink", else: "text-muted")
          ]}
        >
          <span
            aria-hidden="true"
            class={[
              "grid size-5 place-items-center rounded-full border text-tick font-semibold",
              cond do
                @active == key -> "border-ink bg-ink text-white"
                key in @done -> "border-line-strong bg-surface text-ink-2"
                true -> "border-line-strong text-muted"
              end
            ]}
          >
            <.icon :if={key in @done and @active != key} name="hero-check-micro" class="size-3" />
            <span :if={key not in @done or @active == key}>{index}</span>
          </span>
          {label}<span :if={key in @done} class="sr-only">, done</span>
          <span
            :if={@active == key}
            aria-hidden="true"
            class="absolute inset-x-4 -bottom-px h-0.5 bg-ink"
          />
        </.link>
      </nav>
    </header>

    <div class="grid min-[1180px]:grid-cols-[minmax(0,1fr)_var(--coach-w)]">
      <main id="main" tabindex="-1" class="min-w-0 px-(--pad) pt-7 pb-16 focus:outline-none">
        {render_slot(@inner_block)}
      </main>

      <div
        id="coach"
        tabindex="-1"
        class="border-t border-line focus:outline-none min-[1180px]:sticky min-[1180px]:top-0 min-[1180px]:h-screen min-[1180px]:overflow-y-auto min-[1180px]:border-t-0 min-[1180px]:border-l"
      >
        {@socket && live_render(@socket, SwitchbackWeb.CoachLive, id: "coach-live", sticky: true)}
      </div>
    </div>

    <.flash_group flash={@flash} />
    """
  end

  defp focus_ring, do: "focus-visible:outline-2 focus-visible:outline-ink"

  defp skip_class do
    "sr-only rounded-btn-lg bg-ink px-3 py-2 font-semibold whitespace-nowrap text-white focus:not-sr-only"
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

      <.flash
        id="client-error"
        kind={:error}
        title="We can't find the internet"
        phx-disconnected={
          show(".phx-client-error #client-error")
          |> JS.remove_attribute("hidden", to: ".phx-client-error #client-error")
        }
        phx-connected={hide("#client-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        Attempting to reconnect
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>

      <.flash
        id="server-error"
        kind={:error}
        title="Something went wrong!"
        phx-disconnected={
          show(".phx-server-error #server-error")
          |> JS.remove_attribute("hidden", to: ".phx-server-error #server-error")
        }
        phx-connected={hide("#server-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        Attempting to reconnect
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>
    </div>
    """
  end
end
