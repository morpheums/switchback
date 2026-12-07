defmodule SwitchbackWeb.CoachPage do
  @moduledoc """
  Which page the sticky coach's tab is on: each page's name, its starter questions, and the
  signal that carries a page change to the coach.

  Pages announce themselves from a `:handle_params` hook on a PubSub topic named after the
  socket's transport pid. A tab's pages and its sticky coach share that transport; another tab,
  even of the same learner, has its own.
  """

  import Phoenix.LiveView, only: [attach_hook: 4, connected?: 1, transport_pid: 1]

  @pages %{
    profile: %{
      name: "Skill profile",
      empty: "Paste a CV or a job ad here and I will turn it into skills you can check.",
      starters: [
        "Which of my skills look weakest?",
        "Add a skill I use at work",
        "Is a level too low?"
      ]
    },
    goal: %{
      name: "Goal",
      empty:
        "I can set your goal from a job ad, show what it asks for, or drop a skill you do not need.",
      starters: [
        "Set my goal from a job ad",
        "What does my goal ask for?",
        "Drop a skill I do not need"
      ]
    },
    gap: %{
      name: "Gap analysis",
      empty: "I can explain a gap, check what you already know, or mark a skill as known.",
      starters: [
        "Which gap should I close first?",
        "Explain my biggest gap",
        "I already know one of these"
      ]
    },
    path: %{
      name: "Learning path",
      empty:
        "I can move a step, explain why it sits where it does, or change your daily minutes and study days.",
      starters: [
        "Why is the first step first?",
        "Move a step earlier",
        "Change my minutes or study days"
      ]
    },
    progress: %{
      name: "Progress check",
      empty: "I can log the time and exercises you did, and tell you what a missed day changes.",
      starters: ["How far along am I?", "Log time I spent today", "I missed a day. What changes?"]
    }
  }

  @views %{
    SwitchbackWeb.ProfileLive => :profile,
    SwitchbackWeb.GoalLive => :goal,
    SwitchbackWeb.GapLive => :gap,
    SwitchbackWeb.PathLive => :path,
    SwitchbackWeb.ProgressLive => :progress
  }

  @by_key Map.new(Map.keys(@pages), &{Atom.to_string(&1), &1})

  @type page :: :profile | :goal | :gap | :path | :progress

  @doc "on_mount hook for the pages: announces the page to its tab's coach after every handle_params."
  def on_mount(:default, _params, _session, socket) do
    case Map.fetch(@views, socket.view) do
      {:ok, page} ->
        {:cont,
         attach_hook(socket, :coach_page, :handle_params, fn _params, _uri, socket ->
           if connected?(socket), do: announce(transport_pid(socket), page)
           {:cont, socket}
         end)}

      :error ->
        {:cont, socket}
    end
  end

  @doc "Sends `{:coach_page, page}` to the coach on this transport (one browser tab)."
  @spec announce(pid(), page()) :: :ok | {:error, term()}
  def announce(transport, page),
    do: Phoenix.PubSub.broadcast(Switchback.PubSub, topic(transport), {:coach_page, page})

  @doc "Subscribes the calling process to page changes on this transport."
  @spec subscribe(pid()) :: :ok | {:error, term()}
  def subscribe(transport), do: Phoenix.PubSub.subscribe(Switchback.PubSub, topic(transport))

  @doc "The session entry that tells a newly mounted coach the page that renders it."
  @spec session(module()) :: map()
  def session(view) do
    case Map.fetch(@views, view) do
      {:ok, page} -> %{"coach_page" => Atom.to_string(page)}
      :error -> %{}
    end
  end

  @doc "The page named in a coach session, or nil."
  @spec from_session(map()) :: page() | nil
  def from_session(session), do: Map.get(@by_key, session["coach_page"])

  @doc "True for a page the coach knows."
  @spec known?(term()) :: boolean()
  def known?(page), do: Map.has_key?(@pages, page)

  @doc "The page's rubric name."
  @spec name(page()) :: String.t()
  def name(page), do: @pages |> Map.fetch!(page) |> Map.fetch!(:name)

  @doc "The page's starter questions."
  @spec starters(page()) :: [String.t()]
  def starters(page), do: @pages |> Map.fetch!(page) |> Map.fetch!(:starters)

  @doc "The line the empty panel shows on the page; the profile's CV line when the page is unknown."
  @spec empty(page() | nil) :: String.t()
  def empty(nil), do: empty(:profile)
  def empty(page), do: @pages |> Map.fetch!(page) |> Map.fetch!(:empty)

  @doc "The context line put before a message: the page, when known, and `today`."
  @spec line(page() | nil, Date.t()) :: String.t()
  def line(nil, today), do: "[Today: #{Date.to_iso8601(today)}]\n"
  def line(page, today), do: "[Page: #{name(page)} · Today: #{Date.to_iso8601(today)}]\n"

  defp topic(transport), do: "coach_page:" <> inspect(transport)
end
