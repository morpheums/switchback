defmodule SwitchbackWeb.PlanComponents do
  @moduledoc "Pieces shared by the pages that show the plan: the path-changed banner and its wording."
  use SwitchbackWeb, :html

  alias Switchback.Planning.Diff

  @doc "True when a `Paths` result is a failure other than having no goal, which is a state, not an error."
  @spec load_failed?(term()) :: boolean()
  def load_failed?({:error, :no_goal}), do: false
  def load_failed?({:error, _reason}), do: true
  def load_failed?(_result), do: false

  @doc "The bar a page shows when its plan could not be loaded (3.29, app-wide problems)."
  def load_error(assigns) do
    ~H"""
    <.app_bar id="load-error" kind={:error}>
      <:title>Could not load your plan.</:title>
      Your saved work is safe. Reload the page to try again.
    </.app_bar>
    """
  end

  @doc "The banner for a stored version and its diff, or nil on the first version or an empty diff."
  @spec banner(map(), Diff.t(), %{pos_integer() => pos_integer()}, Switchback.Planning.Plan.t()) ::
          map() | nil
  def banner(%{number: number} = version, diff, numbers, plan) when number > 1 do
    if Diff.empty?(diff) do
      nil
    else
      %{
        number: version.number,
        line: "Version #{number}: #{change_text(diff, numbers)} #{finish_text(diff, plan)}",
        kept: length(diff.kept),
        moved: names(diff.moved),
        added: names(diff.added),
        removed: names(diff.removed)
      }
    end
  end

  def banner(_version, _diff, _numbers, _plan), do: nil

  @doc "What a diff did, as a sentence; moved steps use `numbers` (skill id to step number) when known."
  @spec change_text(Diff.t(), map()) :: String.t()
  def change_text(diff, numbers) do
    parts =
      Enum.map(diff.moved, &"#{&1.skill_name} moved to step #{numbers[&1.skill_id] || &1.to}") ++
        Enum.map(diff.added, &"#{&1.skill_name} added") ++
        Enum.map(diff.removed, &"#{&1.skill_name} removed")

    case parts do
      [] -> "the hours changed."
      parts -> Enum.join(parts, ", ") <> "."
    end
  end

  defp finish_text(%{finish_shift_days: shift}, plan) when shift in [nil, 0],
    do: "The finish stays #{date(plan.finish_date)}."

  defp finish_text(%{finish_shift_days: shift}, plan) do
    way = if shift > 0, do: "later", else: "sooner"
    "The finish moves #{count(abs(shift), "day")} #{way}, to #{date(plan.finish_date)}."
  end

  defp names([]), do: "none"
  defp names(entries), do: Enum.map_join(entries, ", ", & &1.skill_name)

  @doc "A date as `Fri 13 Aug 2027`, or nil."
  def date(nil), do: nil
  def date(date), do: Calendar.strftime(date, "%a %-d %b %Y")

  @doc "`1 day`, `2 days`."
  def count(n, word), do: "#{n} #{word}#{if n == 1, do: "", else: "s"}"

  @doc "The path-changed banner; the page handles `toggle_banner` and `dismiss_banner`."
  attr :banner, :map, required: true
  attr :open?, :boolean, required: true

  def path_banner(assigns) do
    ~H"""
    <section
      id="path-banner"
      role="status"
      aria-labelledby="banner-title"
      class="grid grid-cols-[auto_minmax(0,1fr)_auto] items-center gap-x-3 gap-y-1.5 rounded-lg border border-line-strong bg-page py-2.5 pr-3 pl-3.5 text-small"
    >
      <.icon name="hero-arrow-path-rounded-square" class="size-4.5 text-ink-2" />
      <div>
        <h2 id="banner-title" class="mr-1.5 inline text-base font-semibold">Your path changed.</h2>
        <span id="banner-line" class="text-ink-2">{@banner.line}</span>
      </div>
      <div class="flex gap-1.5">
        <.button
          id="banner-toggle"
          type="button"
          variant="small"
          phx-click="toggle_banner"
          aria-expanded={to_string(@open?)}
          aria-controls="banner-more"
        >
          What changed
          <.icon
            name="hero-chevron-down-micro"
            class={["size-3 transition-transform duration-200", @open? && "rotate-180"]}
          />
        </.button>
        <.button id="banner-dismiss" type="button" variant="quiet" phx-click="dismiss_banner">
          Dismiss
        </.button>
      </div>
      <p
        :if={@open?}
        id="banner-more"
        class="col-start-2 col-end-4 mt-1 flex flex-wrap gap-x-4 gap-y-1 border-t border-line pt-2 text-muted"
      >
        <span>Kept <b class="font-semibold text-ink">{@banner.kept}</b></span>
        <span>Moved <b class="font-semibold text-ink">{@banner.moved}</b></span>
        <span>Added <b class="font-semibold text-ink">{@banner.added}</b></span>
        <span>Removed <b class="font-semibold text-ink">{@banner.removed}</b></span>
      </p>
    </section>
    """
  end
end
