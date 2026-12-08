defmodule SwitchbackWeb.StartLive do
  @moduledoc """
  Start: three equal ways in (GitHub, a CV, skills by hand). The CV is read here, in this
  process: the file is consumed in memory, handed to the coach and never stored.
  """
  use SwitchbackWeb, :live_view

  alias Switchback.{Clock, Coach, Learners}
  alias Switchback.Coach.{Error, Retry}
  alias Switchback.Intake
  alias Switchback.Intake.CV
  alias Switchback.Learners.Scope
  alias SwitchbackWeb.LevelLine
  alias SwitchbackWeb.StartController

  require Logger

  @max_cv_bytes 5_000_000
  @kinds [
    {"Languages", "hero-code-bracket"},
    {"Frameworks", "hero-cube"},
    {"Tools", "hero-wrench-screwdriver"},
    {"Concepts", "hero-light-bulb"}
  ]

  @impl true
  def mount(_params, _session, socket) do
    if returning?(socket.assigns.current_scope) do
      {:ok, push_navigate(socket, to: ~p"/progress")}
    else
      {:ok, start(socket)}
    end
  end

  defp returning?(nil), do: false
  defp returning?(scope), do: Learners.get_goal(scope) != nil

  defp start(socket) do
    socket
    |> assign(
      page_title: "Start",
      blank_form: to_form(%{}),
      coach: Coach.status(),
      username: "",
      github_error: nil,
      github_invalid: false,
      github_run: nil,
      cv_error: nil,
      read: nil,
      handoff: nil
    )
    |> allow_upload(:cv,
      accept: ~w(.pdf .docx .txt),
      max_entries: 1,
      max_file_size: @max_cv_bytes
    )
  end

  @impl true
  def handle_event("github_change", %{"username" => username}, socket) do
    {:noreply, assign(socket, username: username, github_error: nil, github_invalid: false)}
  end

  def handle_event("github_submit", _params, %{assigns: %{github_run: %{}}} = socket),
    do: {:noreply, socket}

  def handle_event("github_submit", _params, %{assigns: %{read: %{}}} = socket),
    do: {:noreply, socket}

  def handle_event("github_submit", %{"username" => username}, socket) do
    case String.trim(username) do
      "" ->
        {:noreply,
         assign(socket, github_error: "Type a GitHub username first.", github_invalid: true)}

      name ->
        {:noreply, start_github(socket, name)}
    end
  end

  def handle_event("cv_validate", _params, socket), do: {:noreply, assign(socket, cv_error: nil)}

  def handle_event("cv_remove", %{"ref" => ref}, %{assigns: %{read: nil}} = socket) do
    {:noreply, socket |> cancel_upload(:cv, ref) |> assign(cv_error: nil)}
  end

  def handle_event("cv_remove", _params, socket), do: {:noreply, socket}

  def handle_event("cv_read", _params, %{assigns: %{github_run: %{}}} = socket),
    do: {:noreply, socket}

  def handle_event("cv_read", _params, %{assigns: %{coach: :ready, read: nil}} = socket) do
    case consume_cv(socket) do
      nil ->
        {:noreply, socket}

      {name, {:ok, bytes}} ->
        {:noreply, prepare_read(socket, name, bytes)}

      {name, {:error, _reason}} ->
        {:noreply, assign(socket, cv_error: cv_failure(:unreadable, name))}
    end
  end

  def handle_event("cv_read", _params, socket), do: {:noreply, socket}

  @impl true
  def handle_info(
        {:coach_progress, ref, {:tool, "update_profile", tick}},
        %{assigns: %{read: %{ref: ref} = read}} = socket
      ) do
    read =
      case tick do
        :ok -> %{read | found: read.found + 1, checking?: true, retry: nil}
        :error -> %{read | skipped: read.skipped + 1, checking?: true, retry: nil}
      end

    {:noreply, assign(socket, read: read)}
  end

  def handle_info(
        {:coach_progress, ref, {:retrying, %Error{} = error, n, _delay}},
        %{assigns: %{read: %{ref: ref} = read}} = socket
      ),
      do: {:noreply, assign(socket, read: %{read | retry: Retry.label(error, n)})}

  def handle_info({:coach_progress, _ref, _event}, socket), do: {:noreply, socket}

  def handle_info(
        {:github_repo, ref, report},
        %{assigns: %{github_run: %{ref: ref} = run}} = socket
      ) do
    read = if report.status == :ok, do: run.repos + 1, else: run.repos

    {:noreply,
     assign(socket, github_run: %{run | repos: read, seen: run.seen + 1, last: report.name})}
  end

  def handle_info(
        {:github_total, ref, total},
        %{assigns: %{github_run: %{ref: ref} = run}} = socket
      ),
      do: {:noreply, assign(socket, github_run: %{run | total: total})}

  def handle_info({:github_total, _ref, _total}, socket), do: {:noreply, socket}

  def handle_info({:github_repo, _ref, _report}, socket), do: {:noreply, socket}

  @impl true
  def handle_async(:cv_read, _result, %{assigns: %{read: nil}} = socket), do: {:noreply, socket}

  def handle_async(:cv_read, {:ok, {:ok, _result}}, socket) do
    read = socket.assigns.read
    scope = Scope.for_learner(read.learner)
    added = scope |> Learners.list_profile() |> Enum.count(&(&1.source == :cv))

    if added == 0 do
      {:noreply,
       fail_read(
         socket,
         "No skills found in #{read.file}. Try another file, or pick skills by hand."
       )}
    else
      token =
        StartController.cv_token(%{
          learner_id: read.learner.id,
          file: read.file,
          added: added,
          skipped: read.skipped
        })

      {:noreply, assign(socket, handoff: token, read: %{read | done?: true})}
    end
  end

  def handle_async(:cv_read, failed, socket) do
    file = socket.assigns.read.file
    Logger.warning("CV read did not finish: #{failure_kind(failed)}")

    {:noreply,
     fail_read(
       socket,
       "#{file} could not be read: the AI coach did not finish. Try again, or pick skills by hand."
     )}
  end

  def handle_async(:github_import, _result, %{assigns: %{github_run: nil}} = socket),
    do: {:noreply, socket}

  def handle_async(:github_import, {:ok, {:ok, %{added: added} = summary}}, socket)
      when added > 0 do
    run = socket.assigns.github_run

    token =
      StartController.cv_token(%{
        learner_id: run.learner.id,
        file: "#{summary.account} on GitHub",
        added: added,
        skipped: summary.outside,
        problem: Intake.problem_text(summary)
      })

    {:noreply, assign(socket, handoff: token, github_run: %{run | done?: true})}
  end

  def handle_async(:github_import, {:ok, {:ok, summary}}, socket) do
    name = socket.assigns.github_run.name

    message =
      case Intake.problem_text(summary) do
        nil ->
          "No skills found in #{name}'s repos. Try another account, or pick skills by hand."

        problem ->
          "#{problem} Try again, or pick skills by hand."
      end

    {:noreply, fail_github(socket, message, false)}
  end

  def handle_async(:github_import, {:ok, {:error, reason}}, socket) do
    name = socket.assigns.github_run.name

    {:noreply,
     fail_github(
       socket,
       Intake.failure_message(reason, name),
       Intake.username_error?(reason)
     )}
  end

  def handle_async(:github_import, {:exit, _reason}, socket) do
    Logger.warning("GitHub import stopped before it finished")

    {:noreply,
     fail_github(
       socket,
       "The GitHub read stopped before it finished. Try again, or pick skills by hand.",
       false
     )}
  end

  # Only the error kind is logged: the failed result can carry the model's reply.
  defp failure_kind({:ok, {:error, %{kind: kind}, _ran}}), do: kind
  defp failure_kind({:exit, _reason}), do: :exit
  defp failure_kind(_other), do: :unknown

  defp fail_github(socket, message, invalid?) do
    discard(socket.assigns.github_run.learner)
    assign(socket, github_run: nil, github_error: message, github_invalid: invalid?)
  end

  defp discard(learner) do
    case Learners.discard_unstarted(Scope.for_learner(learner)) do
      :ok ->
        :ok

      {:error, reason} ->
        Logger.warning("Could not discard an unstarted learner: #{inspect(reason)}")
    end
  end

  defp start_github(socket, name) do
    with true <- Intake.valid_username?(name) || {:invalid, name},
         {:ok, learner} <- Learners.create_learner() do
      run_github(socket, name, learner)
    else
      {:invalid, name} ->
        assign(socket,
          github_error: Intake.failure_message(:invalid_username, name),
          github_invalid: true
        )

      {:error, _changeset} ->
        assign(socket,
          github_error: "Could not start the import. Try again.",
          github_invalid: false
        )
    end
  end

  defp run_github(socket, name, learner) do
    ref = make_ref()
    scope = Scope.for_learner(learner)
    notify = github_notifier(self(), ref)

    socket
    |> assign(
      github_error: nil,
      github_invalid: false,
      github_run: %{
        ref: ref,
        name: name,
        learner: learner,
        repos: 0,
        seen: 0,
        total: nil,
        last: nil,
        done?: false
      }
    )
    |> start_async(:github_import, fn -> Intake.import(scope, name, notify) end,
      supervisor: Switchback.TaskSupervisor
    )
  end

  defp github_notifier(lv, ref),
    do: fn
      {:repo, report} -> send(lv, {:github_repo, ref, report})
      {:total, total} -> send(lv, {:github_total, ref, total})
    end

  defp github_line(%{done?: true, repos: repos}), do: {"Read #{repos} repos", true}
  defp github_line(%{seen: 0}), do: {"Reading repos…", false}

  defp github_line(%{seen: seen, total: total}),
    do: {"Reading repos… #{seen}#{if total, do: " of #{total}"} done", false}

  defp fail_read(socket, message) do
    discard(socket.assigns.read.learner)
    assign(socket, read: nil, cv_error: message)
  end

  defp consume_cv(socket) do
    case uploaded_entries(socket, :cv) do
      {[_entry], []} ->
        [result] =
          consume_uploaded_entries(socket, :cv, fn %{path: path}, entry ->
            {:ok, {entry.client_name, File.read(path)}}
          end)

        result

      _none_or_pending ->
        nil
    end
  end

  defp prepare_read(socket, name, bytes) do
    with {:ok, prepared} <- CV.prepare(name, bytes),
         {:ok, learner} <- Learners.create_learner() do
      start_read(socket, name, byte_size(bytes), prepared.document, learner)
    else
      {:error, reason} -> assign(socket, cv_error: cv_failure(reason, name))
    end
  end

  defp start_read(socket, name, size, document, learner) do
    ref = make_ref()
    scope = Scope.for_learner(learner)
    message = [document, %{"type" => "text", "text" => CV.instruction(Clock.today())}]
    opts = [ref: ref, caller: self(), source: :cv] ++ Coach.run_opts()

    socket
    |> assign(
      cv_error: nil,
      read: %{
        ref: ref,
        file: name,
        size: size,
        learner: learner,
        found: 0,
        skipped: 0,
        checking?: false,
        retry: nil,
        done?: false
      }
    )
    |> start_async(:cv_read, fn -> Coach.run(scope, [], message, opts) end,
      supervisor: Switchback.TaskSupervisor
    )
  end

  defp cv_failure(:unreadable, name),
    do: "#{name} could not be read. Export it as PDF and choose it again."

  defp cv_failure(:empty, name), do: "#{name} has no text to read. Choose another file."

  defp cv_failure(%Ecto.Changeset{}, name),
    do: "#{name} could not be started. Try again, or pick skills by hand."

  defp cv_failure(:unsupported, name),
    do: "#{name} is not a PDF, DOCX or TXT file. Export it as PDF and choose it again."

  # The entry that can be read, or the file now being read.
  defp chosen_file(%{read: %{} = read}, _uploads),
    do: %{name: read.file, size: read.size, ref: nil}

  defp chosen_file(_assigns, uploads) do
    case Enum.find(uploads.entries, &(upload_errors(uploads, &1) == [])) do
      nil -> nil
      entry -> %{name: entry.client_name, size: entry.client_size, ref: entry.ref}
    end
  end

  defp cv_error(%{cv_error: message}, _uploads) when is_binary(message), do: message

  defp cv_error(_assigns, uploads) do
    Enum.find_value(uploads.entries, fn entry ->
      case upload_errors(uploads, entry) do
        [reason | _] -> upload_message(reason, entry)
        [] -> nil
      end
    end) || config_message(upload_errors(uploads))
  end

  defp upload_message(:too_large, entry),
    do: "#{entry.client_name} is #{format_size(entry.client_size)}. Choose a file up to 5 MB."

  defp upload_message(:not_accepted, entry), do: cv_failure(:unsupported, entry.client_name)

  defp upload_message(_other, entry),
    do: "#{entry.client_name} could not be uploaded. Choose it again."

  defp config_message([]), do: nil
  defp config_message(_errors), do: "Choose one file at a time."

  defp format_size(bytes) when bytes >= 1_000_000,
    do: "#{:erlang.float_to_binary(bytes / 1_000_000, decimals: 1)} MB"

  defp format_size(bytes), do: "#{max(round(bytes / 1_000), 1)} KB"

  defp kind_label(name), do: name |> CV.kind() |> to_string() |> String.upcase()

  # Each stage of the read, finished except the last while the read runs.
  defp progress_lines(read) do
    later =
      if(read.found > 0, do: [{"Found #{StartController.skills(read.found)}", true}], else: []) ++
        if(read.checking?, do: [{"Checking them against the skill graph…", false}], else: [])

    first = if later == [] and !read.done?, do: "Reading #{read.file}…", else: "Read #{read.file}"
    lines = [{first, true} | later]
    last = length(lines) - 1

    lines
    |> Enum.with_index()
    |> Enum.map(fn {{text, _}, index} -> {text, read.done? or index != last} end)
    |> Enum.concat(if read.retry && !read.done?, do: [{read.retry, :retry}], else: [])
  end

  defp cv_describedby(_error, :off), do: "start-cv-help"
  defp cv_describedby(nil, :ready), do: "start-cv-types start-cv-help"
  defp cv_describedby(_error, :ready), do: "start-cv-error start-cv-types start-cv-help"

  @impl true
  def render(assigns) do
    assigns =
      assigns
      |> assign(:file, chosen_file(assigns, assigns.uploads.cv))
      |> assign(:error, cv_error(assigns, assigns.uploads.cv))
      |> assign(:reading?, assigns.read != nil)
      |> assign(:busy?, assigns.github_run != nil or assigns.read != nil)
      |> assign(:kinds, @kinds)

    ~H"""
    <Layouts.app
      flash={Map.delete(@flash, "error")}
      current_scope={@current_scope}
      head={false}
      stage_links={false}
      socket={@socket}
      coach={false}
      hero="the ways in"
    >
      <:bar :if={Phoenix.Flash.get(@flash, :error)}>
        <.app_bar
          id="resume-bar"
          kind={:error}
          on_close={JS.push("lv:clear-flash", value: %{key: "error"})}
        >
          <:title>That resume link is no longer valid.</:title>
          Resume links last 180 days. You can start a new path here.
        </.app_bar>
      </:bar>
      <div class="pt-10 max-[760px]:pt-3">
        <div class="max-w-[640px]">
          <h1
            id="start-heading"
            class="scroll-mt-20 text-(length:--text-page) leading-[1.1] font-heavy tracking-page text-ink"
          >
            Where are you starting from?
          </h1>
          <p class="mt-3 text-lead text-ink-2">
            Switchback turns what you already know and the role you want into a path with dates. Pick any way in; you correct what it gets wrong on the next screen.
          </p>
        </div>

        <div id="start-ways" class="ways">
          <section id="start-github" class="way" aria-labelledby="start-github-title">
            <div class="way__head">
              <span class="way__icon" aria-hidden="true">
                <.skill_icon icon="github" size={20} />
              </span>
              <h2 id="start-github-title">Start from your GitHub</h2>
            </div>
            <p class="way__line">
              Reads a GitHub account's repos for languages, frameworks and tools.
            </p>
            <.form
              id="start-github-form"
              for={@blank_form}
              class="way__do"
              aria-labelledby="start-github-title"
              phx-change="github_change"
              phx-submit="github_submit"
            >
              <div class="way__body">
                <.input
                  id="start-github-input"
                  name="username"
                  label="GitHub username"
                  label_class="lbl"
                  wrapper_class="grid gap-1.5"
                  class="in"
                  value={@username}
                  autocomplete="username"
                  spellcheck="false"
                  readonly={@github_run != nil}
                  aria-invalid={@github_invalid && "true"}
                  aria-describedby={
                    if(@github_error,
                      do: "start-github-error start-github-help",
                      else: "start-github-help"
                    )
                  }
                />
                <p :if={@github_error} id="start-github-error" role="alert" class="way__err">
                  <.icon name="hero-exclamation-circle-mini" class="size-4" />
                  <span>{@github_error}</span>
                </p>
              </div>
              <div class="way__act">
                <.button
                  id="start-github-submit"
                  type="submit"
                  variant="solid"
                  busy={@github_run != nil}
                  aria-disabled={@github_run && "true"}
                  disabled={@reading?}
                  aria-describedby="start-github-help"
                >
                  {if @github_run, do: "Reading…", else: "Read my GitHub"}
                </.button>
                <ul
                  id="start-github-progress"
                  role="status"
                  class={["way__progress basis-full", !@github_run && "sr-only"]}
                >
                  <li :for={{text, done?} <- List.wrap(@github_run && github_line(@github_run))}>
                    <.icon
                      :if={done?}
                      name="hero-check-micro"
                      class="size-3 shrink-0 text-target-ink"
                    />
                    <.icon
                      :if={!done?}
                      name="hero-ellipsis-horizontal-micro"
                      class="size-3 shrink-0 text-muted"
                    />
                    {text}
                  </li>
                </ul>
              </div>
              <p id="start-github-help" class="way__help">
                Reads public repos. An import uses about 12 GitHub requests (60 an hour without a token); public imports are cached for an hour. Only the skills are kept.
              </p>
            </.form>
          </section>

          <section id="start-cv" class="way" aria-labelledby="start-cv-title">
            <div class="way__head">
              <span class="way__icon" aria-hidden="true">
                <.icon name="hero-document-arrow-up" class="size-5" />
              </span>
              <h2 id="start-cv-title">Upload your CV</h2>
            </div>
            <p class="way__line">Lists the skills, levels and years your CV shows.</p>
            <.form
              id="start-cv-form"
              for={@blank_form}
              class="way__do"
              aria-labelledby="start-cv-title"
              phx-change="cv_validate"
              phx-submit="cv_read"
            >
              <.live_file_input
                upload={@uploads.cv}
                class="sr-only"
                tabindex="-1"
                disabled={@coach == :off or @github_run != nil}
              />
              <div class="way__body way__body--fill">
                <div :if={@file} id="start-cv-file-row" class="file">
                  <.icon name="hero-document-text" class="size-5" />
                  <span class="min-w-0">
                    <b>{@file.name}</b>
                    <small>{kind_label(@file.name)} · {format_size(@file.size)}</small>
                  </span>
                  <.button
                    id="start-cv-remove"
                    type="button"
                    variant="quiet"
                    aria-label={"Remove #{@file.name}"}
                    phx-click="cv_remove"
                    phx-value-ref={@file.ref}
                    disabled={@reading?}
                  >
                    <.icon name="hero-x-mark-micro" class="size-3" /> Remove
                  </.button>
                </div>
                <label
                  :if={!@file}
                  id="start-cv-zone"
                  for={@uploads.cv.ref}
                  tabindex={@error && "0"}
                  aria-disabled={(@coach == :off or @github_run != nil) && "true"}
                  phx-drop-target={@coach == :ready && !@github_run && @uploads.cv.ref}
                  class={[
                    "drop",
                    @error && "drop--err",
                    (@coach == :off or @github_run != nil) && "drop--off"
                  ]}
                >
                  <.icon name="hero-arrow-up-tray" class="size-5 shrink-0" />
                  <span>
                    <b>{if @coach == :off,
                      do: "Reading a CV needs the AI coach",
                      else: "Drop your CV here"}</b>
                    <small id="start-cv-types">PDF, DOCX or TXT, up to 5 MB</small>
                  </span>
                </label>
                <p
                  :if={@error}
                  id="start-cv-error"
                  role="alert"
                  class="way__err"
                  phx-mounted={JS.focus(to: "#start-cv-zone")}
                >
                  <.icon name="hero-exclamation-circle-mini" class="size-4" />
                  <span>{@error}</span>
                </p>
              </div>
              <div class="way__act">
                <.button
                  :if={@file}
                  id="start-cv-read"
                  type="submit"
                  variant="solid"
                  busy={@reading?}
                  aria-disabled={@reading? && "true"}
                  disabled={@github_run != nil}
                  aria-describedby="start-cv-help"
                >
                  {if @reading?, do: "Reading…", else: "Read my CV"}
                </.button>
                <.button
                  :if={!@file}
                  id="start-cv-choose"
                  type="button"
                  variant="solid"
                  disabled={@coach == :off or @github_run != nil}
                  aria-controls={@uploads.cv.ref}
                  aria-describedby={cv_describedby(@error, @coach)}
                  phx-click={JS.dispatch("click", to: "##{@uploads.cv.ref}")}
                >
                  Choose a file
                </.button>
                <ul
                  id="start-cv-progress"
                  role="status"
                  class={["way__progress basis-full", !@read && "sr-only"]}
                >
                  <li
                    :for={{text, state} <- if(@read, do: progress_lines(@read), else: [])}
                    id={state == :retry && "start-cv-retry"}
                  >
                    <.icon
                      :if={state == true}
                      name="hero-check-micro"
                      class="size-3 shrink-0 text-target-ink"
                    />
                    <.icon
                      :if={state == false}
                      name="hero-ellipsis-horizontal-micro"
                      class="size-3 shrink-0 text-muted"
                    />
                    <.icon :if={state == :retry} name="hero-arrow-path-micro" class="size-3 shrink-0" />
                    {text}
                  </li>
                </ul>
              </div>
              <p id="start-cv-help" class={["way__help", @coach == :off && "way__help--off"]}>
                {if @coach == :off,
                  do: "Needs the AI coach, which is off. Start from GitHub or pick skills by hand.",
                  else: "Read by the AI coach; only the skills are kept."}
              </p>
            </.form>
            <.form
              id="start-cv-handoff"
              for={@blank_form}
              action={~p"/start"}
              method="post"
              phx-trigger-action={@handoff != nil}
            >
              <input type="hidden" name="cv_token" value={@handoff} />
            </.form>
          </section>

          <section id="start-manual" class="way" aria-labelledby="start-manual-title">
            <div class="way__head">
              <span class="way__icon" aria-hidden="true">
                <.icon name="hero-list-bullet" class="size-5" />
              </span>
              <h2 id="start-manual-title">Pick skills by hand</h2>
            </div>
            <p class="way__line">Search the skill graph and set a level for each skill.</p>
            <div class="way__do">
              <div class="way__body way__body--fill">
                <ul class="kinds" aria-label="What the skill graph holds">
                  <li :for={{label, icon} <- @kinds}>
                    <.icon name={icon} class="size-4 shrink-0 text-muted" />
                    {label}
                  </li>
                </ul>
              </div>
              <div class="way__act">
                <.button
                  :if={@busy?}
                  id="start-manual-link"
                  type="button"
                  variant="solid"
                  disabled
                  aria-describedby="start-manual-help"
                >
                  Choose skills
                </.button>
                <.button
                  :if={!@busy?}
                  id="start-manual-link"
                  variant="solid"
                  href={~p"/start?add=1"}
                  method="post"
                  aria-describedby="start-manual-help"
                >
                  Choose skills
                </.button>
              </div>
              <p id="start-manual-help" class="way__help">Works without GitHub or the AI coach.</p>
            </div>
          </section>
        </div>

        <section class="mt-5" aria-labelledby="flow-title">
          <div class="flex flex-wrap items-baseline gap-x-4 gap-y-1 pb-3">
            <h2 id="flow-title" class="text-title font-semibold tracking-title">How it goes</h2>
            <p class="text-small text-muted">
              The AI coach can do any step with you. Every step works without it.
            </p>
          </div>
          <ol id="flow" class="flow">
            <li :for={{n, name, line} <- flow_stages()}>
              <LevelLine.station number={n} kind={:neutral} />
              <h3><span class="sr-only">Stage {n}: </span>{name}</h3>
              <p>{line}</p>
              <span
                :if={n == 4}
                id="flow-replan"
                class="chip inline-flex items-center gap-1.5 rounded-full bg-sunken px-2.5 py-0.5 text-caption text-ink-2"
              >
                <.icon name="hero-arrow-path-micro" class="size-3" />
                Replans after a change or a missed day
              </span>
            </li>
          </ol>
        </section>

        <p id="start-limits" class="mt-5 text-small text-muted">
          No account. Your progress stays in this browser, and a private link opens it elsewhere.
        </p>
      </div>
    </Layouts.app>
    """
  end

  defp flow_stages do
    [
      {1, "Skill profile", "From your repos, your CV or by hand"},
      {2, "Goal", "The stack and role you want"},
      {3, "Gap analysis", "What you can skip"},
      {4, "Learning path", "Steps, hours and dates"},
      {5, "Progress check", "20 minutes a day"}
    ]
  end
end
