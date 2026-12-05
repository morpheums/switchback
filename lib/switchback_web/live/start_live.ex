defmodule SwitchbackWeb.StartLive do
  @moduledoc "Start page: where the person begins. One primary door and two quiet ones (UX-10)."
  use SwitchbackWeb, :live_view

  @impl true
  def mount(_params, _session, socket) do
    {:ok, assign(socket, :page_title, "Start"), layout: false}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} socket={@socket} coach={false} hero="the doors">
      <div class="mx-auto max-w-[620px] pt-6">
        <h1
          id="start-heading"
          class="scroll-mt-20 text-(length:--text-page) leading-[1.1] font-heavy tracking-page text-ink"
        >
          Where are you starting from?
        </h1>
        <p class="mt-3 text-lead text-ink-2">
          Switchback turns what you know and the role you want into a path with dates. Pick one way in. You can change your mind on the next screen.
        </p>

        <.form
          id="door-github-form"
          for={%{}}
          action={~p"/start"}
          method="post"
          class="mt-8 rounded-lg border border-line-strong p-5"
        >
          <h2 class="text-title font-semibold text-ink">Start from your GitHub</h2>
          <p id="door-github-hint" class="mt-1 mb-4 text-small text-muted">
            We read your public repos only. Until the import is ready you add skills by hand on the next screen.
          </p>
          <.input
            id="door-github-input"
            name="username"
            label="GitHub username"
            value=""
            autocomplete="username"
            aria-describedby="door-github-hint"
            class="scroll-mt-20 block h-11 w-full rounded-md border border-line-strong bg-page px-3 text-ink placeholder:text-muted focus:border-ink-2 focus:shadow-input-focus focus:outline-none"
          />
          <.button id="door-github-submit" type="submit" name="door" value="github" variant="primary">
            Read my GitHub
          </.button>
        </.form>

        <div class="mt-6 flex flex-wrap items-center gap-x-6 gap-y-2" id="doors-secondary">
          <.button
            id="door-cv"
            type="button"
            variant="quiet"
            class="scroll-mt-20"
            phx-click={JS.focus(to: "#coach")}
          >
            Paste a CV to the coach
          </.button>
          <.form id="door-hand-form" for={%{}} action={~p"/start"} method="post">
            <.button
              id="door-hand-submit"
              type="submit"
              name="door"
              value="hand"
              variant="quiet"
              class="scroll-mt-20"
            >
              Pick skills by hand
            </.button>
          </.form>
        </div>

        <p id="start-limits" class="mt-10 text-small text-muted">
          No account. Your progress stays in this browser, and a private link lets you open it elsewhere. We never read private repos.
        </p>
      </div>
    </Layouts.app>
    """
  end
end
