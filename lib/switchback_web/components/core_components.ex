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
      class="flex w-80 max-w-[calc(100vw-2rem)] items-start gap-3 rounded-lg border border-line-strong bg-page p-3 text-small shadow-pop sm:w-96"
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
          "-m-1 grid size-7 shrink-0 cursor-pointer place-items-center rounded-sm text-muted transition-colors duration-150 hover:bg-sunken hover:text-ink",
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

  Variants: `go` (signal red, a stage's one primary action), `solid` (anthracite, the three buttons on Start), `default`, `small`, `quiet`, `icon`, `danger`.
  While a `phx-click` is in flight the spinner shows and the width is kept (UX-36).
  """
  attr :rest, :global,
    include: ~w(href navigate patch method download name value disabled type form)

  attr :class, :any, default: nil

  attr :variant, :string,
    default: "default",
    values: ~w(solid go default small quiet icon danger)

  attr :busy, :boolean, default: false, doc: "marks the button as loading"
  slot :inner_block, required: true

  def button(%{rest: rest} = assigns) do
    assigns =
      assign(assigns, :classes, [
        button_class(assigns.variant),
        assigns.variant != "solid" && @focus,
        assigns.class
      ])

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

  # Sized and coloured by `.btn-go--solid` in app.css.
  defp button_class("solid"), do: "btn-go--solid"

  defp button_class("go") do
    "inline-flex h-10 cursor-pointer items-center justify-center gap-2 rounded-md border border-signal bg-signal px-4 text-base font-semibold whitespace-nowrap text-white shadow-signal transition-[background-color,border-color,translate] duration-(--dur-fast) ease-out hover:border-signal-press hover:bg-signal-press motion-safe:active:translate-y-px aria-busy:pointer-events-none"
  end

  defp button_class("small") do
    "#{button_class("default")} !h-[26px] !px-[9px] !text-caption"
  end

  defp button_class("quiet") do
    "inline-flex h-8 cursor-pointer items-center justify-center gap-2 rounded-md px-1.5 text-small font-label text-ink-2 underline decoration-line-strong underline-offset-3 transition-[background-color,translate] duration-150 hover:bg-sunken motion-safe:active:translate-y-px hover:decoration-muted disabled:cursor-not-allowed disabled:text-muted disabled:no-underline"
  end

  defp button_class("icon") do
    "inline-grid size-8 cursor-pointer place-items-center rounded-sm text-ink-2 transition-[background-color,translate] duration-150 hover:bg-ink/6 motion-safe:active:translate-y-px"
  end

  defp button_class("danger") do
    "#{button_class("default")} !text-danger"
  end

  defp button_class(_default) do
    "inline-flex h-10 cursor-pointer items-center justify-center gap-2 rounded-md border border-line-strong bg-page px-4 text-base font-label whitespace-nowrap text-ink shadow-[0_1px_2px_oklch(0.2_0.006_256/0.05)] transition-[border-color,background-color,box-shadow,translate] duration-(--dur-fast) ease-out motion-safe:active:translate-y-px hover:border-line-graph hover:shadow-[0_2px_6px_-2px_oklch(0.2_0.006_256/0.18)] aria-expanded:border-ink-2 aria-expanded:bg-sunken disabled:cursor-not-allowed disabled:bg-sunken disabled:text-muted disabled:shadow-none"
  end

  @doc "The continue-here marker, in a neutral grey (red means you are here). Decoration only; the words come from screen-reader text beside it."
  attr :class, :any, default: nil

  def ribbon(assigns) do
    ~H"""
    <span
      data-ribbon
      aria-hidden="true"
      class={[
        "block h-4.5 w-3 bg-ribbon [clip-path:polygon(0_0,100%_0,100%_100%,50%_74%,0_100%)]",
        @class
      ]}
    />
    """
  end

  @doc "The enter motion of a streamed row: put it on the row's `phx-mounted`, with `row_motion/1` on the page."
  def row_enter, do: JS.dispatch("sb:row-in")

  @doc "The exit motion of a streamed row, for its `phx-remove`: it fades and drops 4 px."
  def row_exit do
    JS.hide(
      transition:
        {"transition-[opacity,translate] duration-(--dur) ease-out motion-reduce:transition-none",
         "opacity-100 translate-y-0", "opacity-0 translate-y-1 motion-reduce:translate-y-0"},
      time: 200
    )
  end

  @doc """
  Lets rows with `row_enter/0` fade in. `phx-mounted` also fires for the rows of the first render,
  so the hook answers only once that render is over, and not at all under reduced motion.
  """
  def row_motion(assigns) do
    ~H"""
    <span id="row-motion" hidden phx-hook=".RowMotion"></span>
    <script :type={Phoenix.LiveView.ColocatedHook} name=".RowMotion">
      export default {
        mounted() {
          this.ready = false
          const root = this.el.closest("[data-phx-session]")
          this.onEnter = (e) => {
            if (!this.ready || !root.contains(e.target)) return
            if (matchMedia("(prefers-reduced-motion: reduce)").matches) return
            const css = getComputedStyle(document.documentElement)
            e.target.animate(
              [{opacity: 0, translate: "0 4px"}, {opacity: 1, translate: "0 0"}],
              {duration: parseFloat(css.getPropertyValue("--dur")), easing: css.getPropertyValue("--ease-out").trim()}
            )
          }
          document.addEventListener("sb:row-in", this.onEnter)
          setTimeout(() => { this.ready = true })
        },
        destroyed() {
          document.removeEventListener("sb:row-in", this.onEnter)
        }
      }
    </script>
    """
  end

  @doc """
  A number or date that the server changes, shown as a span with the server's text.
  When the text changes, a number counts from the old value to the new one in about 180 ms and a date crossfades.
  It never moves on first render or under reduced motion, and it always ends on the server's text.
  """
  attr :id, :string, required: true
  attr :unit, :string, default: "", doc: "text that follows the value and never changes"
  slot :inner_block, required: true

  def tween(assigns) do
    ~H"""
    <span id={@id} phx-hook=".Tween">{render_slot(@inner_block)}</span>{@unit}
    <script :type={Phoenix.LiveView.ColocatedHook} name=".Tween">
      export default {
        mounted() {
          this.last = this.el.textContent.trim()
        },
        updated() {
          const to = this.el.textContent.trim()
          const from = this.last
          this.last = to
          this.stop()
          if (from === to || matchMedia("(prefers-reduced-motion: reduce)").matches) return
          const ease = getComputedStyle(document.documentElement).getPropertyValue("--ease-out").trim()
          const plain = /^\d+(\.\d+)?$/
          if (!plain.test(from) || !plain.test(to)) {
            this.fade = this.el.animate([{opacity: 0.6}, {opacity: 1}], {duration: 180, easing: ease})
            return
          }
          const final = this.el.textContent
          const [a, b] = [parseFloat(from), parseFloat(to)]
          const places = (to.split(".")[1] || "").length
          const live = this.el.closest("[aria-live], [role=status], [role=alert]")
          live && live.setAttribute("aria-busy", "true")
          this.release = () => live && live.removeAttribute("aria-busy")
          this.el.setAttribute("data-tweening", "")
          const start = performance.now()
          const step = (now) => {
            const p = Math.min(1, (now - start) / 180)
            if (p < 1) {
              this.el.textContent = (a + (b - a) * (1 - Math.pow(1 - p, 4))).toFixed(places)
              this.frame = requestAnimationFrame(step)
            } else {
              this.stop()
              this.el.textContent = final
            }
          }
          step(start)
        },
        stop() {
          cancelAnimationFrame(this.frame)
          this.fade && this.fade.cancel()
          this.release && this.release()
          this.release = null
          this.el.removeAttribute("data-tweening")
        },
        destroyed() {
          this.stop()
        }
      }
    </script>
    """
  end

  @doc "Moves focus to the element a server event names, for example after a row is removed (`sb:focus`)."
  def focus_listener(assigns) do
    ~H"""
    <span id="focus-listener" hidden phx-hook=".FocusListener"></span>
    <script :type={Phoenix.LiveView.ColocatedHook} name=".FocusListener">
      export default {
        mounted() {
          this.pointer = false
          this.onPointer = () => { this.pointer = true }
          this.onKey = () => {
            this.pointer = false
            document.querySelectorAll("[data-pointer-focus]").forEach((el) => el.removeAttribute("data-pointer-focus"))
          }
          addEventListener("pointerdown", this.onPointer, true)
          addEventListener("keydown", this.onKey, true)
          this.handleEvent("sb:focus", ({to}) => {
            const el = document.querySelector(to)
            if (!el) return
            // Script focus after a mouse click must not draw the keyboard ring.
            el.focus(this.pointer ? {focusVisible: false} : undefined)
            if (this.pointer) {
              el.setAttribute("data-pointer-focus", "")
              el.addEventListener("blur", () => el.removeAttribute("data-pointer-focus"), {once: true})
            }
          })
        },
        destroyed() {
          removeEventListener("pointerdown", this.onPointer, true)
          removeEventListener("keydown", this.onKey, true)
        }
      }
    </script>
    """
  end

  @doc """
  The continue field: the chapter head's action group, with its title and meta as one quiet line above the actions.

  Put the primary action first in the slot: below 760 px the actions stack full width at 44 px, so source order is also the visual and focus order.
  """
  attr :id, :string, default: "continue-field"
  attr :title, :string, required: true
  attr :meta, :string, default: nil
  slot :inner_block

  def continue_field(assigns) do
    ~H"""
    <section
      id={@id}
      aria-labelledby={"#{@id}-title"}
      class="flex min-w-0 flex-col items-end gap-2.5 text-right max-[900px]:items-start max-[900px]:text-left max-[760px]:items-stretch"
    >
      <p class="text-small text-muted">
        <span id={"#{@id}-title"} class="font-semibold text-ink-2">{@title}</span><span :if={@meta}> · {@meta}</span>
      </p>
      <div
        :if={@inner_block != []}
        class="flex min-h-10 flex-wrap items-center justify-end gap-x-3.5 gap-y-2 max-[900px]:justify-start max-[760px]:flex-col max-[760px]:items-stretch max-[760px]:[&>*]:h-11 max-[760px]:[&>*]:w-full"
      >
        {render_slot(@inner_block)}
      </div>
    </section>
    """
  end

  @doc "The chapter head: the heading and lede on the left, the continue field's actions on the right, on the ground."
  slot :inner_block, required: true, doc: "heading, lede and small context"
  slot :field, required: true, doc: "the continue field"

  def chapter(assigns) do
    ~H"""
    <div
      id="chapter"
      phx-hook=".Chapter"
      class="flex items-end justify-between gap-x-10 gap-y-4 max-[900px]:flex-col max-[900px]:items-stretch"
    >
      <div class="min-w-0 flex-1 pt-1.5">{render_slot(@inner_block)}</div>
      <div class="max-w-[460px] min-w-0 max-[900px]:max-w-none">{render_slot(@field)}</div>
    </div>
    <script :type={Phoenix.LiveView.ColocatedHook} name=".Chapter">
      export default {
        mounted() {
          const html = document.documentElement
          const arrived = html.dataset.sbArrived === "1"
          html.dataset.sbArrived = "1"
          if (!arrived || matchMedia("(prefers-reduced-motion: reduce)").matches) return
          const css = getComputedStyle(html)
          const options = {duration: 180, easing: css.getPropertyValue("--ease-out").trim()}
          const fade = [{opacity: 0.6}, {opacity: 1}]
          let hero = this.el.nextElementSibling
          while (hero && hero.tagName === "SCRIPT") hero = hero.nextElementSibling
          this.el.animate(fade, options)
          hero && hero.animate(fade, options)
        }
      }
    </script>
    """
  end

  @doc "A white card on the grey ground, with a hairline and a soft offset elevation."
  attr :rest, :global
  slot :inner_block, required: true

  def card(assigns) do
    ~H"""
    <section class="rounded-lg border border-line-strong bg-page shadow-card" {@rest}>
      {render_slot(@inner_block)}
    </section>
    """
  end

  @doc "The head row of a card: heading, then tools pushed right."
  attr :id, :string, required: true
  attr :title, :string, required: true
  attr :count, :integer, default: nil
  slot :inner_block
  slot :tools

  def card_head(assigns) do
    ~H"""
    <div class="flex flex-wrap items-center gap-x-4 gap-y-2 px-5 pt-3.5 pb-3">
      <h2 id={@id} class="text-title font-semibold tracking-title">
        {@title}<span :if={@count} class="ml-1.5 font-normal text-muted">{@count}</span>
      </h2>
      {render_slot(@inner_block)}
      <div class="ml-auto flex flex-wrap items-center gap-2">{render_slot(@tools)}</div>
    </div>
    """
  end

  @doc "Classes of a column header in the app's tables."
  def th_class, do: "h-8.5 truncate border-b border-line-strong px-3"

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
  attr :wrapper_class, :any, default: "mb-2", doc: "classes of the element around label and input"

  attr :label_class, :any,
    default: "mb-1 block text-caption text-muted",
    doc: "classes of the label text"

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
    <div class={@wrapper_class}>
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
    <div class={@wrapper_class}>
      <label for={@id}>
        <span :if={@label} class={@label_class}>{@label}</span>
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
    <div class={@wrapper_class}>
      <label for={@id}>
        <span :if={@label} class={@label_class}>{@label}</span>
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
    <div class={@wrapper_class}>
      <label for={@id}>
        <span :if={@label} class={@label_class}>{@label}</span>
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
    "block h-9 w-full rounded-md border border-line-strong bg-page px-3 text-ink placeholder:text-muted hover:border-muted focus:border-ink-2 focus:shadow-input-focus focus:outline-none disabled:border-line disabled:bg-sunken"
  end

  defp error_border, do: "!border-2 !border-danger"

  defp focus_ring, do: @focus

  defp focus_ring_on_shell,
    do: "focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-white"

  attr :id, :string, required: true
  attr :errors, :list, required: true

  defp error(assigns) do
    ~H"""
    <.field_error id={@id} message={if @errors != [], do: Enum.join(@errors, ", ")} />
    """
  end

  @doc "The message under a field (UX-61): a 16 px exclamation and danger text. Renders nothing without a message."
  attr :id, :string, required: true
  attr :message, :string, default: nil

  def field_error(assigns) do
    ~H"""
    <p :if={@message} id={@id} class="mt-1.5 flex items-start gap-2 text-base font-medium text-danger">
      <.icon name="hero-exclamation-circle" class="mt-0.5 size-4 shrink-0" />
      <span>{@message}</span>
    </p>
    """
  end

  @doc "An action failure inside the card that started it (UX-61, 3.29). Renders nothing without a message."
  attr :id, :string, required: true
  attr :message, :string, default: nil

  def action_error(assigns) do
    ~H"""
    <div
      :if={@message}
      id={@id}
      role="alert"
      class="px-5 pb-3 motion-safe:animate-[toast-in_150ms_ease-out]"
    >
      <p class="flex items-start gap-2 text-base font-medium text-danger">
        <.icon name="hero-exclamation-circle" class="mt-0.5 size-4 shrink-0" />
        <span>{@message}</span>
      </p>
    </div>
    """
  end

  @doc """
  The "N things to fix" box that leads a form when one submit finds two or more problems (UX-61).
  Each problem is `{field_dom_id, message}`; it renders nothing for fewer than two.
  """
  attr :id, :string, required: true
  attr :problems, :list, required: true

  def error_summary(assigns) do
    ~H"""
    <div
      :if={length(@problems) >= 2}
      id={@id}
      role="alert"
      tabindex="-1"
      aria-labelledby={"#{@id}-title"}
      class="flex gap-2.5 rounded-md border-2 border-danger bg-page px-3.5 py-3 focus:outline-none"
    >
      <.icon name="hero-exclamation-circle" class="mt-0.5 size-4 shrink-0 text-danger" />
      <div>
        <h3 id={"#{@id}-title"} class="text-base font-semibold text-danger">
          {length(@problems)} things to fix
        </h3>
        <ul class="mt-1 list-none">
          <li :for={{field, message} <- @problems}>
            <a
              href={"##{field}"}
              class="text-small font-medium text-danger underline underline-offset-3 hover:text-ink"
            >
              {message}
            </a>
          </li>
        </ul>
      </div>
    </div>
    """
  end

  @doc """
  A full-width bar under the shell (UX-35): a bold first sentence, a plain second one, and an optional close.
  Stays until the problem is gone. `:status` is a wait, `:error` a failure.
  """
  attr :id, :string, required: true
  attr :kind, :atom, values: [:status, :error], default: :error
  attr :on_close, :any, default: nil, doc: "a `JS` command or event name for the close button"
  attr :rest, :global
  slot :title, required: true
  slot :inner_block

  def app_bar(assigns) do
    ~H"""
    <div
      id={@id}
      role={if @kind == :error, do: "alert", else: "status"}
      class="flex items-center gap-3 border-b border-line-strong bg-page px-(--pad) py-2.75 text-base text-ink-2"
      {@rest}
    >
      <.icon
        name={if @kind == :error, do: "hero-exclamation-circle", else: "hero-arrow-path"}
        class={["size-4 shrink-0", @kind == :error && "text-danger"]}
      />
      <p class="min-w-0 flex-1">
        <b class="font-semibold text-ink">{render_slot(@title)}</b> {render_slot(@inner_block)}
      </p>
      <button
        :if={@on_close}
        id={"#{@id}-close"}
        type="button"
        aria-label="Close"
        phx-click={@on_close}
        class={[
          "grid size-7 shrink-0 cursor-pointer place-items-center rounded-sm text-muted hover:bg-sunken hover:text-ink",
          focus_ring()
        ]}
      >
        <.icon name="hero-x-mark" class="size-4" />
      </button>
    </div>
    """
  end

  @doc """
  A success toast with an optional Undo (UX-61), an anthracite strip in the page flow under the page head. Never for an error.
  It is the one live region of a save: nothing else on the page should announce the same text.
  The `.Toast` hook sends `on_close` after 8 s, holds the clock while the toast is hovered or focused,
  and restarts it when a newer toast replaces this one (WCAG 2.2.1).
  A saved row's `wash` id and family colour make the hook flash that row when the toast appears.
  """
  attr :id, :string, required: true
  attr :on_close, :string, required: true
  attr :on_undo, :string, default: nil
  attr :wash, :string, default: nil, doc: "the DOM id of the saved row, which takes a brief wash"
  attr :wash_kind, :atom, default: nil, doc: "the skill family whose colour the wash takes"
  slot :inner_block, required: true

  def toast(assigns) do
    ~H"""
    <div
      id={@id}
      role="status"
      phx-hook=".Toast"
      phx-remove={
        JS.hide(
          transition:
            {"transition-[opacity,translate] duration-200 ease-out motion-reduce:transition-none",
             "opacity-100 translate-y-0", "opacity-0 translate-y-2.5 motion-reduce:translate-y-0"},
          time: 200
        )
      }
      data-close={@on_close}
      data-wash={@wash}
      data-wash-kind={@wash_kind}
      class="mt-1 mb-4 flex w-fit max-w-full items-center gap-3 rounded-[10px] bg-shell py-1.5 pr-2 pl-3.5 text-base text-on-shell shadow-[0_2px_6px_-2px_oklch(0.2_0.006_256/0.3)] motion-safe:animate-[toast-in_150ms_ease-out] max-[760px]:w-full max-[760px]:text-small"
    >
      <span
        aria-hidden="true"
        class="grid size-5.5 shrink-0 place-items-center rounded-full bg-white text-shell"
      >
        <svg
          viewBox="0 0 16 16"
          class="size-3.5"
          fill="none"
          stroke="currentColor"
          stroke-width="2.2"
          stroke-linecap="round"
          stroke-linejoin="round"
        >
          <path class="sb-tick" pathLength="1" d="M3.5 8.5l3 3 6-7" />
        </svg>
      </span>
      <p class="min-w-0 flex-1">{render_slot(@inner_block)}</p>
      <button
        :if={@on_undo}
        id={"#{@id}-undo"}
        type="button"
        phx-click={@on_undo}
        class={[
          "inline-flex h-8 shrink-0 cursor-pointer items-center gap-1.5 rounded-[7px] border border-white/30 px-3 text-small font-semibold text-white transition-[background-color,translate] duration-150 hover:bg-white/10 motion-safe:active:translate-y-px",
          focus_ring_on_shell()
        ]}
      >
        <.icon name="hero-arrow-uturn-left-micro" class="size-3.5" /> Undo
      </button>
      <button
        id={"#{@id}-close"}
        type="button"
        aria-label="Close"
        phx-click={@on_close}
        class={[
          "grid size-7 shrink-0 cursor-pointer place-items-center rounded-sm text-on-shell-muted hover:bg-white/10 hover:text-white",
          focus_ring_on_shell()
        ]}
      >
        <.icon name="hero-x-mark" class="size-4" />
      </button>
    </div>
    <script :type={Phoenix.LiveView.ColocatedHook} name=".Toast">
      export default {
        mounted() {
          this.held = false
          const hold = () => { this.held = true; this.stop() }
          const release = () => {
            this.held = this.el.matches(":hover, :focus-within")
            this.arm()
          }
          this.el.addEventListener("mouseenter", hold)
          this.el.addEventListener("focusin", hold)
          this.el.addEventListener("mouseleave", release)
          this.el.addEventListener("focusout", release)
          this.arm()
          this.wash()
        },
        updated() {
          this.arm()
          this.wash()
        },
        wash() {
          const {wash, washKind} = this.el.dataset
          const row = wash && document.getElementById(wash)
          if (!row || matchMedia("(prefers-reduced-motion: reduce)").matches) return
          const ease = getComputedStyle(document.documentElement).getPropertyValue("--ease-out").trim()
          const tint = `color-mix(in oklch, var(--color-family-${washKind}) 14%, transparent)`
          row.querySelectorAll(":scope > td, :scope > th").forEach((cell) =>
            cell.animate([{backgroundColor: tint}, {backgroundColor: "transparent"}], {duration: 600, easing: ease})
          )
        },
        destroyed() {
          this.stop()
        },
        arm() {
          this.stop()
          if (this.held) return
          this.timer = setTimeout(() => this.pushEvent(this.el.dataset.close, {}), 8000)
        },
        stop() {
          clearTimeout(this.timer)
        }
      }
    </script>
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
        <h1 class="text-(length:--text-page) leading-[1.1] font-heavy tracking-page">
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
            class={["px-3 py-2.5", @row_click && "cursor-pointer hover:bg-sunken"]}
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

  @glyphs %{
    language: "hero-code-bracket-mini",
    framework: "hero-cube-mini",
    tool: "hero-wrench-screwdriver-mini",
    platform: "hero-wrench-screwdriver-mini",
    practice: "hero-light-bulb-mini"
  }

  @doc """
  Draws a skill's Simple Icons mark from the layout's sprite, or its kind's Heroicon glyph in muted
  when the skill has no mark. A custom skill always takes the concept glyph. Always `aria-hidden`:
  the name beside it is the label.

      <.skill_icon icon="elixir" kind={:language} size={16} />
  """
  attr :icon, :string, default: nil, doc: "the Simple Icons slug, or nil"

  attr :kind, :atom,
    default: :practice,
    values: [:language, :framework, :tool, :practice, :platform]

  attr :custom, :boolean, default: false, doc: "true for a learner's own skill"
  attr :size, :integer, default: 16, values: [12, 16, 18, 20]

  def skill_icon(assigns) do
    assigns =
      assign(assigns,
        glyph: if(assigns.custom, do: @glyphs.practice, else: Map.fetch!(@glyphs, assigns.kind)),
        slot:
          Map.fetch!(
            %{12 => "size-3", 16 => "size-4", 18 => "size-4.5", 20 => "size-5"},
            assigns.size
          )
      )

    ~H"""
    <span class={["inline-flex shrink-0 items-center justify-center", @slot]} aria-hidden="true">
      <svg :if={@icon && !@custom} class={[@slot, "fill-current"]} focusable="false">
        <use href={"#si-#{@icon}"} />
      </svg>
      <.icon :if={!@icon || @custom} name={@glyph} class={[@slot, "text-muted"]} />
    </span>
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

  @doc "How far the goal is from the home stack: an outlined pill, signal bars then the word; the hours multiplier stays as screen-reader text."
  attr :distance, :atom, required: true, values: [:close, :medium, :far]
  attr :dark, :boolean, default: false
  attr :class, :any, default: nil

  def distance_pill(assigns) do
    assigns =
      assign(assigns,
        lit: %{close: 1, medium: 2, far: 3}[assigns.distance],
        factor: Switchback.Tiers.factor(assigns.distance)
      )

    ~H"""
    <span
      data-distance={@distance}
      class={[
        "inline-flex items-center gap-1.5 rounded-full border-[1.5px] py-0.5 pr-2.5 pl-2 align-middle text-caption leading-[1.2] font-bold tracking-[0.04em] whitespace-nowrap uppercase",
        if(@dark, do: "border-white/50 text-white", else: "border-ink bg-page text-ink"),
        @class
      ]}
    >
      <span aria-hidden="true" class="flex h-2.5 items-end gap-0.5">
        <span
          :for={n <- 1..3}
          class={[
            "block w-[3px] rounded-[1px]",
            n == 1 && "h-1",
            n == 2 && "h-[7px]",
            n == 3 && "h-2.5",
            if(n <= @lit,
              do: "bg-current",
              else: if(@dark, do: "bg-white/30", else: "bg-line-strong")
            )
          ]}
        />
      </span>
      {@distance |> to_string() |> String.capitalize()}
      <span data-effect class="sr-only">, x{@factor} hours</span>
    </span>
    """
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
