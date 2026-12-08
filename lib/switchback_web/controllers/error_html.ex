defmodule SwitchbackWeb.ErrorHTML do
  @moduledoc "Error pages on the endpaper under the shell band alone (UX-61); other statuses render as plain text."
  use SwitchbackWeb, :html

  alias SwitchbackWeb.Layouts

  def render("404.html", assigns), do: page(Map.put(assigns, :status, 404))
  def render("500.html", assigns), do: page(Map.put(assigns, :status, 500))
  def render(template, _assigns), do: Phoenix.Controller.status_message_from_template(template)

  defp page(assigns) do
    ~H"""
    <Layouts.root inner_content={error_body(assigns)} />
    """
  end

  defp error_body(assigns) do
    ~H"""
    <header class="flex h-(--shell-h) items-center bg-shell px-(--pad) text-on-shell">
      <.link
        navigate={~p"/"}
        id="brand"
        aria-label="Switchback, home"
        class="flex items-center gap-2.5 text-title font-heavy tracking-title text-on-shell focus-visible:outline-on-shell"
      >
        <Layouts.brand_mark /> Switchback
      </.link>
    </header>
    <main id="main" class="px-(--pad) pt-16 pb-14 max-[760px]:pt-10">
      <div class="max-w-[520px]">
        <h1 class="text-(length:--text-page) leading-[1.1] font-heavy tracking-page text-ink">
          {if @status == 404, do: "Page not found", else: "Something went wrong"}
        </h1>
        <p id="error-detail" class="mt-3 text-lead text-ink-2">
          {if @status == 404,
            do: "There is nothing at this address. Your path and progress are safe.",
            else: "Switchback hit an error and could not show this page. Your saved work is safe."}
        </p>
        <div class="mt-6 flex flex-wrap gap-2">
          <.button :if={@status == 500} id="reload" href="" variant="solid">Reload the page</.button>
          <.button id="go-home" href={~p"/"} variant={if @status == 500, do: "default", else: "solid"}>
            Go to Switchback
          </.button>
        </div>
      </div>
    </main>
    """
  end
end
