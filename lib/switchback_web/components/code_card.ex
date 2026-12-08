defmodule SwitchbackWeb.CodeCard do
  @moduledoc "The card the coach shows a piece of code in: monospace, labelled, with its caption."
  use Phoenix.Component

  attr :id, :string, required: true
  attr :label, :string, required: true, doc: "for example \"Elixir · parsed\""
  attr :code, :string, required: true
  attr :caption, :string, default: nil

  @doc "One shown piece of code. The code is escaped, never rendered as HTML."
  def card(assigns) do
    ~H"""
    <figure id={@id} class="max-w-full overflow-hidden rounded-sm border border-coach-line bg-page">
      <figcaption
        id={"#{@id}-label"}
        class="border-b border-coach-line px-3 py-1.5 text-caption font-semibold text-ink-2"
      >
        {@label}
      </figcaption>
      <pre
        id={"#{@id}-code"}
        class="overflow-x-auto px-3 py-2.5 font-mono text-[12.5px] leading-normal whitespace-pre"
      >{@code}</pre>
      <p :if={@caption not in [nil, ""]} id={"#{@id}-caption"} class="px-3 pb-2 text-small text-ink-2">
        {@caption}
      </p>
    </figure>
    """
  end
end
