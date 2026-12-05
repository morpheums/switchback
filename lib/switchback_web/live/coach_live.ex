defmodule SwitchbackWeb.CoachLive do
  @moduledoc """
  The coach panel. Rendered sticky from `Layouts.app`, so it keeps its process
  and any running task while the person moves between pages.
  """
  use SwitchbackWeb, :live_view

  @impl true
  def mount(_params, _session, socket) do
    # A sticky LiveView must not render the layout that renders it.
    {:ok, socket, layout: false}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <aside id="coach-panel" aria-label="Coach"></aside>
    """
  end
end
