defmodule SwitchbackWeb.CoreComponents do
  @moduledoc "Core UI components in the Switchback look (DESIGN.md section 3)."
  use Phoenix.Component

  alias Phoenix.LiveView.JS

  @focus "focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ink"

  @doc "Renders a flash notice. Never auto-dismisses (UX-35)."
  attr :id, :string, doc: "the optional id of flash container"
  attr :flash, :map, default: %{}, doc: "the map of flash messages to display"
  attr :title, :string, default: nil
  attr :kind, :atom, values: [:info, :error], doc: "used for styling and flash lookup"
  attr :rest, :global, doc: "the arbitrary HTML attributes to add to the flash container"

  slot :inner_block, doc: "the optional inner block that renders the flash message"

  def flash(assigns) do
    assigns = assign_new(assigns, :id, fn -> "flash-#{assigns.kind}" end)

    ~H"""
    <div
      :if={msg = render_slot(@inner_block) || Phoenix.Flash.get(@flash, @kind)}
      id={@id}
      role={if @kind == :error, do: "alert", else: "status"}
      class="flex w-80 max-w-[calc(100vw-2rem)] items-start gap-3 rounded-panel border border-line-strong bg-white p-3 text-small shadow-pop sm:w-96"
      {@rest}
    >
      <.icon
        :if={@kind == :info}
        name="hero-information-circle"
        class="mt-px size-5 shrink-0 text-ink-2"
      />
      <.icon
        :if={@kind == :error}
        name="hero-exclamation-circle"
        class="mt-px size-5 shrink-0 text-danger"
      />
      <div class="min-w-0 flex-1">
        <p :if={@title} class={["font-semibold", @kind == :error && "text-danger"]}>{@title}</p>
        <p class="text-ink-2">{msg}</p>
      </div>
      <button
        type="button"
        id={"#{@id}-close"}
        aria-label="Close"
        phx-click={JS.push("lv:clear-flash", value: %{key: @kind}) |> hide("##{@id}")}
        class={[
          "-m-1 grid size-7 shrink-0 cursor-pointer place-items-center rounded-inner text-muted transition-colors duration-(--dur-fast) hover:bg-surface hover:text-ink",
          focus_ring()
        ]}
      >
        <.icon name="hero-x-mark" class="size-4" />
      </button>
    </div>
    """
  end

  @doc """
  Renders a button, or a link when `href`, `navigate` or `patch` is given.

  Variants: `primary` (one per view), `default`, `small`, `quiet`, `danger`.
  While a `phx-click` is in flight the spinner shows and the width is kept (UX-36).
  """
  attr :rest, :global, include: ~w(href navigate patch method download name value disabled type)
  attr :class, :any, default: nil
  attr :variant, :string, default: "default", values: ~w(primary default small quiet danger)
  attr :busy, :boolean, default: false, doc: "marks the button as loading"
  slot :inner_block, required: true

  def button(%{rest: rest} = assigns) do
    assigns = assign(assigns, :classes, [button_class(assigns.variant), @focus, assigns.class])

    if rest[:href] || rest[:navigate] || rest[:patch] do
      ~H"""
      <.link class={@classes} {@rest}>
        {render_slot(@inner_block)}
      </.link>
      """
    else
      ~H"""
      <button class={@classes} aria-busy={@busy && "true"} {@rest}>
        <.icon
          name="hero-arrow-path"
          class={[
            "size-3.5 motion-safe:animate-spin",
            if(@busy, do: "inline-block", else: "hidden phx-click-loading:inline-block")
          ]}
        />
        {render_slot(@inner_block)}
      </button>
      """
    end
  end

  defp button_class("primary") do
    "inline-flex h-11 cursor-pointer items-center justify-center gap-2 rounded-btn-lg bg-primary px-5 text-button-lg font-semibold text-white shadow-primary transition duration-(--dur-fast) ease-out hover:-translate-y-px hover:bg-primary-hover hover:shadow-primary-hover active:translate-y-0 disabled:cursor-not-allowed disabled:opacity-50 disabled:shadow-none focus-visible:outline-offset-3"
  end

  defp button_class("small") do
    "#{button_class("default")} !h-[26px] !px-[9px] !text-caption"
  end

  defp button_class("quiet") do
    "inline-flex h-8 cursor-pointer items-center justify-center gap-2 rounded-btn px-2 text-small font-label text-ink-2 underline decoration-line-strong underline-offset-3 transition-colors duration-(--dur-fast) hover:bg-surface hover:decoration-muted disabled:cursor-not-allowed disabled:opacity-50"
  end

  defp button_class("danger") do
    "#{button_class("default")} !text-danger"
  end

  defp button_class(_default) do
    "inline-flex h-8 cursor-pointer items-center justify-center gap-2 rounded-btn border border-line-strong bg-white px-3 text-small font-label text-ink transition-colors duration-(--dur-fast) hover:border-muted hover:bg-surface disabled:cursor-not-allowed disabled:bg-surface disabled:text-muted"
  end

  @doc """
  Renders an input with label and error messages.

  A `Phoenix.HTML.FormField` may be passed as argument, which is used to
  retrieve the input name, id, and values. Supports every HTML input type,
  `type="select"` (with `options`) and `type="textarea"`. An error shows under
  the field with an icon, links through `aria-describedby`, and thickens the
  border (UX-34).

  ## Examples

  ```heex
  <.input field={@form[:email]} type="email" />
  <.input name="my-input" errors={["oh no!"]} />
  ```
  """
  attr :id, :any, default: nil
  attr :name, :any
  attr :label, :string, default: nil
  attr :value, :any

  attr :type, :string,
    default: "text",
    values: ~w(checkbox color date datetime-local email file month number password
               search select tel text textarea time url week hidden)

  attr :field, Phoenix.HTML.FormField,
    doc: "a form field struct retrieved from the form, for example: @form[:email]"

  attr :errors, :list, default: []
  attr :checked, :boolean, doc: "the checked flag for checkbox inputs"
  attr :prompt, :string, default: nil, doc: "the prompt for select inputs"
  attr :options, :list, doc: "the options to pass to Phoenix.HTML.Form.options_for_select/2"
  attr :multiple, :boolean, default: false, doc: "the multiple flag for select inputs"
  attr :class, :any, default: nil, doc: "the input class to use over defaults"
  attr :error_class, :any, default: nil, doc: "the input error class to use over defaults"

  attr :rest, :global,
    include: ~w(accept autocomplete capture cols disabled form list max maxlength min minlength
                multiple pattern placeholder readonly required rows size step)

  def input(%{field: %Phoenix.HTML.FormField{} = field} = assigns) do
    errors = if Phoenix.Component.used_input?(field), do: field.errors, else: []

    assigns
    |> assign(field: nil, id: assigns.id || field.id)
    |> assign(:errors, Enum.map(errors, &translate_error(&1)))
    |> assign_new(:name, fn -> if assigns.multiple, do: field.name <> "[]", else: field.name end)
    |> assign_new(:value, fn -> field.value end)
    |> input()
  end

  def input(%{type: "hidden"} = assigns) do
    ~H"""
    <input type="hidden" id={@id} name={@name} value={@value} {@rest} />
    """
  end

  def input(%{type: "checkbox"} = assigns) do
    assigns =
      assign_new(assigns, :checked, fn ->
        Phoenix.HTML.Form.normalize_value("checkbox", assigns[:value])
      end)

    ~H"""
    <div class="mb-2">
      <label for={@id} class="inline-flex items-center gap-2 text-small text-ink">
        <input
          type="hidden"
          name={@name}
          value="false"
          disabled={@rest[:disabled]}
          form={@rest[:form]}
        />
        <input
          type="checkbox"
          id={@id}
          name={@name}
          value="true"
          checked={@checked}
          aria-invalid={@errors != [] && "true"}
          aria-describedby={@errors != [] && "#{@id}-error"}
          class={[@class || "size-4 cursor-pointer accent-primary", focus_ring()]}
          {@rest}
        />
        {@label}
      </label>
      <.error id={"#{@id}-error"} errors={@errors} />
    </div>
    """
  end

  def input(%{type: "select"} = assigns) do
    ~H"""
    <div class="mb-2">
      <label for={@id}>
        <span :if={@label} class="mb-1 block text-caption text-muted">{@label}</span>
        <select
          id={@id}
          name={@name}
          class={[@class || field_class(), @errors != [] && (@error_class || error_border())]}
          multiple={@multiple}
          aria-invalid={@errors != [] && "true"}
          aria-describedby={@errors != [] && "#{@id}-error"}
          {@rest}
        >
          <option :if={@prompt} value="">{@prompt}</option>
          {Phoenix.HTML.Form.options_for_select(@options, @value)}
        </select>
      </label>
      <.error id={"#{@id}-error"} errors={@errors} />
    </div>
    """
  end

  def input(%{type: "textarea"} = assigns) do
    ~H"""
    <div class="mb-2">
      <label for={@id}>
        <span :if={@label} class="mb-1 block text-caption text-muted">{@label}</span>
        <textarea
          id={@id}
          name={@name}
          class={[
            @class || [field_class(), "min-h-20 py-2 [field-sizing:content]"],
            @errors != [] && (@error_class || error_border())
          ]}
          aria-invalid={@errors != [] && "true"}
          aria-describedby={@errors != [] && "#{@id}-error"}
          {@rest}
        >{Phoenix.HTML.Form.normalize_value("textarea", @value)}</textarea>
      </label>
      <.error id={"#{@id}-error"} errors={@errors} />
    </div>
    """
  end

  def input(assigns) do
    ~H"""
    <div class="mb-2">
      <label for={@id}>
        <span :if={@label} class="mb-1 block text-caption text-muted">{@label}</span>
        <input
          type={@type}
          name={@name}
          id={@id}
          value={Phoenix.HTML.Form.normalize_value(@type, @value)}
          class={[@class || field_class(), @errors != [] && (@error_class || error_border())]}
          aria-invalid={@errors != [] && "true"}
          aria-describedby={@errors != [] && "#{@id}-error"}
          {@rest}
        />
      </label>
      <.error id={"#{@id}-error"} errors={@errors} />
    </div>
    """
  end

  defp field_class do
    "block h-9 w-full rounded-btn border border-line-strong bg-white px-3 text-ink placeholder:text-muted focus:border-ink-2 focus:shadow-input-focus focus:outline-none disabled:border-line disabled:bg-surface"
  end

  defp error_border, do: "!border-[1.5px] !border-ink-2"

  defp focus_ring, do: @focus

  attr :id, :string, required: true
  attr :errors, :list, required: true

  defp error(assigns) do
    ~H"""
    <p :if={@errors != []} id={@id} class="mt-1.5 flex items-center gap-2 text-small text-danger">
      <.icon name="hero-exclamation-circle" class="size-4 shrink-0" />
      <span>{Enum.join(@errors, ", ")}</span>
    </p>
    """
  end

  @doc "Renders a page heading: the rubric name is the `h1` (UX-1)."
  slot :inner_block, required: true
  slot :subtitle
  slot :actions

  def header(assigns) do
    ~H"""
    <header class={[@actions != [] && "flex items-center justify-between gap-6", "pb-4"]}>
      <div>
        <h1 class="text-page font-semibold tracking-section">
          {render_slot(@inner_block)}
        </h1>
        <p :if={@subtitle != []} class="text-small text-muted">
          {render_slot(@subtitle)}
        </p>
      </div>
      <div class="flex-none">{render_slot(@actions)}</div>
    </header>
    """
  end

  @doc """
  Renders a table.

  ## Examples

      <.table id="users" rows={@users}>
        <:col :let={user} label="id">{user.id}</:col>
        <:col :let={user} label="username">{user.username}</:col>
      </.table>
  """
  attr :id, :string, required: true
  attr :rows, :list, required: true
  attr :row_id, :any, default: nil, doc: "the function for generating the row id"
  attr :row_click, :any, default: nil, doc: "the function for handling phx-click on each row"

  attr :row_item, :any,
    default: &Function.identity/1,
    doc: "the function for mapping each row before calling the :col and :action slots"

  slot :col, required: true do
    attr :label, :string
  end

  slot :action, doc: "the slot for showing user actions in the last table column"

  def table(assigns) do
    assigns =
      with %{rows: %Phoenix.LiveView.LiveStream{}} <- assigns do
        assign(assigns, row_id: assigns.row_id || fn {id, _item} -> id end)
      end

    ~H"""
    <table class="w-full border-collapse text-left text-small">
      <thead>
        <tr class="border-b border-line-strong">
          <th :for={col <- @col} scope="col" class="px-3 py-2 text-caption font-semibold text-muted">
            {col[:label]}
          </th>
          <th :if={@action != []} scope="col" class="px-3 py-2">
            <span class="sr-only">Actions</span>
          </th>
        </tr>
      </thead>
      <tbody id={@id} phx-update={is_struct(@rows, Phoenix.LiveView.LiveStream) && "stream"}>
        <tr :for={row <- @rows} id={@row_id && @row_id.(row)} class="border-b border-line">
          <td
            :for={col <- @col}
            phx-click={@row_click && @row_click.(row)}
            class={["px-3 py-2.5", @row_click && "cursor-pointer hover:bg-surface"]}
          >
            {render_slot(col, @row_item.(row))}
          </td>
          <td :if={@action != []} class="w-0 px-3 py-2.5 font-semibold">
            <div class="flex gap-4">
              <%= for action <- @action do %>
                {render_slot(action, @row_item.(row))}
              <% end %>
            </div>
          </td>
        </tr>
      </tbody>
    </table>
    """
  end

  @doc """
  Renders a data list.

  ## Examples

      <.list>
        <:item title="Title">{@post.title}</:item>
        <:item title="Views">{@post.views}</:item>
      </.list>
  """
  slot :item, required: true do
    attr :title, :string, required: true
  end

  def list(assigns) do
    ~H"""
    <ul class="divide-y divide-line">
      <li :for={item <- @item} class="py-2.5">
        <div class="font-semibold">{item.title}</div>
        <div class="text-ink-2">{render_slot(item)}</div>
      </li>
    </ul>
    """
  end

  @doc """
  Renders a [Heroicon](https://heroicons.com) from the bundled plugin.

      <.icon name="hero-x-mark" />
  """
  attr :name, :string, required: true
  attr :class, :any, default: "size-4"

  def icon(%{name: "hero-" <> _} = assigns) do
    ~H"""
    <span class={[@name, @class]} />
    """
  end

  @doc false
  def show(js \\ %JS{}, selector) do
    JS.show(js,
      to: selector,
      time: 300,
      transition:
        {"transition-all ease-out duration-300",
         "opacity-0 translate-y-4 sm:translate-y-0 sm:scale-95",
         "opacity-100 translate-y-0 sm:scale-100"}
    )
  end

  @doc false
  def hide(js \\ %JS{}, selector) do
    JS.hide(js,
      to: selector,
      time: 200,
      transition:
        {"transition-all ease-in duration-200", "opacity-100 translate-y-0 sm:scale-100",
         "opacity-0 translate-y-4 sm:translate-y-0 sm:scale-95"}
    )
  end

  @doc "Interpolates the `%{key}` placeholders of a changeset error message."
  def translate_error({msg, opts}) do
    Enum.reduce(opts, msg, fn {key, value}, acc ->
      String.replace(acc, "%{#{key}}", fn _ -> to_string(value) end)
    end)
  end

  @doc "The translated messages for one field of a keyword list of errors."
  def translate_errors(errors, field) when is_list(errors) do
    for {^field, {msg, opts}} <- errors, do: translate_error({msg, opts})
  end
end
