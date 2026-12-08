defmodule SwitchbackWeb.SkillSearch do
  @moduledoc """
  The "add a skill" search: a panel with a search box and one add button per match.

  The host LiveView calls `init/1` in mount, `search/3` from its `"search"` event and `clear/1` once
  a skill is added, and handles `"add_result"` itself.
  """
  use SwitchbackWeb, :html

  import Phoenix.LiveView, only: [stream: 3, stream: 4, stream_configure: 3]

  alias Switchback.Skills

  @doc "Sets up the results stream and the search state."
  def init(socket) do
    socket
    |> stream_configure(:results, dom_id: &"search-result-#{&1.id}")
    |> stream(:results, [])
    |> assign(add_form: add_form(""), results?: false, searched?: false)
  end

  @doc "Runs a search for `q`, leaving out the skill ids in `held`."
  def search(socket, q, held) do
    results =
      case String.trim(q) do
        "" -> []
        _ -> socket.assigns.current_scope |> Skills.search(q) |> Enum.reject(&(&1.id in held))
      end

    socket
    |> assign(add_form: add_form(q), results?: results != [], searched?: String.trim(q) != "")
    |> stream(:results, results, reset: true)
  end

  @doc "Empties the box and the results."
  def clear(socket),
    do:
      socket
      |> assign(add_form: add_form(""), results?: false, searched?: false)
      |> stream(:results, [], reset: true)

  defp add_form(q), do: to_form(%{"q" => q}, as: :add)

  attr :add_form, Phoenix.HTML.Form, required: true
  attr :results?, :boolean, required: true
  attr :searched?, :boolean, required: true
  attr :results, :any, required: true, doc: "the `:results` stream"

  attr :empty_message, :string,
    default: "No skill matches that name, or it is already in your goal."

  slot :after_results, doc: "extra options below the matches"

  def panel(assigns) do
    ~H"""
    <div id="add-goal-skill-panel" hidden class="mx-5 mb-3.5 rounded-md bg-sunken px-4 py-3.5">
      <.form
        id="add-goal-skill-form"
        for={@add_form}
        phx-change="search"
        phx-submit="search"
        autocomplete="off"
      >
        <.input
          id="add-goal-skill-q"
          field={@add_form[:q]}
          type="search"
          label="Add a skill to the goal"
          placeholder="e.g. Docker"
          phx-debounce="150"
          wrapper_class="mb-0"
          class="block h-10 w-full max-w-md rounded-md border border-line-control bg-page px-3 text-base text-ink placeholder:text-muted hover:border-muted focus:border-ink-2 focus:shadow-input-focus focus:outline-none"
        />
      </.form>
      <p :if={@searched? and not @results?} id="search-empty" class="mt-1.5 text-small text-muted">
        {@empty_message}
      </p>
      <ul
        id="search-results"
        phx-update="stream"
        aria-label="Matching skills"
        class={["mt-2 flex flex-wrap gap-2", !@results? && "hidden"]}
      >
        <li :for={{dom_id, skill} <- @results} id={dom_id}>
          <.button
            id={"result-button-#{skill.id}"}
            type="button"
            variant="small"
            phx-click="add_result"
            phx-value-id={skill.id}
          >
            <.icon name="hero-plus-micro" class="size-3" /> {skill.name}
          </.button>
        </li>
      </ul>
      {render_slot(@after_results)}
    </div>
    """
  end
end
