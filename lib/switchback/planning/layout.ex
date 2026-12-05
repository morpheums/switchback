defmodule Switchback.Planning.Layout do
  @moduledoc """
  Deterministic geometry for the graph map.

  Known skills sit in family boxes on the left, grouped by taxonomy parent or else by kind.
  The goal's stops form one straight column on the right, in route order. Output is abstract
  coordinates; colours and classes belong to the component. Pure: no Repo, HTTP or clock.

  Options (all integers, in SVG units): `:width`, `:left`, `:known_w`, `:stop_w`, `:stop_x`,
  `:top`, `:node_h`, `:row_h`, `:pad`, `:header_h`, `:family_gap`, `:bow`.
  """

  alias Switchback.Planning.Layout.{Box, Edge, Node}
  alias Switchback.Planning.Plan

  @enforce_keys [:nodes, :boxes, :edges, :width, :height, :view_box]
  defstruct [:nodes, :boxes, :edges, :width, :height, :view_box]

  @type t :: %__MODULE__{
          nodes: [Node.t()],
          boxes: [Box.t()],
          edges: [Edge.t()],
          width: pos_integer(),
          height: pos_integer(),
          view_box: String.t()
        }

  @defaults [
    width: 960,
    left: 24,
    known_w: 240,
    stop_w: 280,
    top: 24,
    node_h: 40,
    row_h: 56,
    pad: 12,
    header_h: 24,
    family_gap: 20,
    bow: 16
  ]

  @doc """
  Lay out `plan` against `graph`; `profile` is the learner's profile skills (the known ones).

      iex> plan = %Switchback.Planning.Plan{steps: [], gap_items: []}
      iex> graph = %Switchback.Skills.Graph{skills: %{}, hard: %{}, recommended: %{}, transfers: [], parents: %{}}
      iex> Switchback.Planning.Layout.build(plan, graph, []).view_box
      "0 0 960 48"
  """
  @spec build(Plan.t(), Switchback.Skills.Graph.t(), [struct()], keyword()) :: t()
  def build(%Plan{} = plan, graph, profile, opts \\ []) do
    o = Map.new(Keyword.merge(@defaults, opts))
    o = Map.put_new_lazy(o, :stop_x, fn -> o.width - o.left - o.stop_w - o.bow end)

    {boxes, known} = known_column(profile, graph, o)
    stops = stop_column(plan, graph, o)
    nodes = known ++ stops

    height = Enum.max([o.top | Enum.map(nodes ++ boxes, &(&1.y + &1.h))]) + o.top

    %__MODULE__{
      nodes: Enum.sort_by(nodes, &{&1.kind, &1.y, &1.id}),
      boxes: boxes,
      edges: edges(stops, known, graph, o),
      width: o.width,
      height: height,
      view_box: "0 0 #{o.width} #{height}"
    }
  end

  defp known_column(profile, graph, o) do
    held =
      profile
      |> Enum.filter(&(&1.level > 0))
      |> Enum.group_by(& &1.skill_id, & &1.level)
      |> Map.new(fn {id, levels} -> {id, Enum.max(levels)} end)

    held
    |> Enum.group_by(fn {id, _} -> family_key(id, graph) end)
    |> Enum.map(fn {{label, key}, members} -> {label, key, members} end)
    |> Enum.sort()
    |> Enum.map_reduce(o.top, fn {label, key, members}, y ->
      rows = Enum.sort_by(members, fn {id, _} -> {name(graph, id), id} end)
      box_id = "family-#{key}"
      box_h = o.header_h + o.pad + length(rows) * o.row_h - (o.row_h - o.node_h) + o.pad

      nodes =
        rows
        |> Enum.with_index()
        |> Enum.map(fn {{id, level}, i} ->
          %Node{
            id: "known-#{id}",
            skill_id: id,
            name: name(graph, id),
            x: o.left + o.pad,
            y: y + o.header_h + o.pad + i * o.row_h,
            w: o.known_w - 2 * o.pad,
            h: o.node_h,
            kind: :known,
            state: :held,
            family: box_id,
            level: level
          }
        end)

      box = %Box{id: box_id, label: label, x: o.left, y: y, w: o.known_w, h: box_h}
      {{box, nodes}, y + box_h + o.family_gap}
    end)
    |> then(fn {groups, _} ->
      {Enum.map(groups, &elem(&1, 0)), Enum.flat_map(groups, &elem(&1, 1))}
    end)
  end

  defp family_key(id, graph) do
    parent = Map.get(graph.parents, id)

    case parent && Map.get(graph.skills, parent) do
      %{name: parent_name} ->
        {parent_name, "parent-#{parent}"}

      _ ->
        kind = graph.skills |> Map.get(id) |> then(&((&1 && &1.kind) || :other))
        {kind |> to_string() |> String.capitalize(), "kind-#{kind}"}
    end
  end

  defp stop_column(plan, graph, o) do
    items = Map.new(plan.gap_items, &{&1.skill_id, &1})

    plan.steps
    |> Enum.sort_by(&{&1.position, &1.skill_id})
    |> Enum.with_index()
    |> Enum.map(fn {step, i} ->
      %Node{
        id: "stop-#{step.skill_id}",
        skill_id: step.skill_id,
        name: step.skill_name || name(graph, step.skill_id),
        x: o.stop_x,
        y: o.top + i * o.row_h,
        w: o.stop_w,
        h: o.node_h,
        kind: :stop,
        state: stop_state(step, items[step.skill_id])
      }
    end)
  end

  defp stop_state(%{auto_added: true}, _item), do: :auto_added
  defp stop_state(_step, %{status: status}) when status in [:missing, :partial], do: status
  defp stop_state(_step, _item), do: :missing

  defp name(graph, id) do
    case Map.get(graph.skills, id) do
      %{name: name} -> name
      _ -> "Skill #{id}"
    end
  end

  defp edges(stops, known, graph, o) do
    stop_by = Map.new(stops, &{&1.skill_id, &1})
    known_by = Map.new(known, &{&1.skill_id, &1})

    route =
      stops
      |> Enum.chunk_every(2, 1, :discard)
      |> Enum.map(fn [a, b] -> route_edge(a, b) end)

    hard =
      for stop <- stops,
          pre <- graph.hard |> Map.get(stop.skill_id, []) |> Enum.uniq() |> Enum.sort(),
          source = Map.get(stop_by, pre) || Map.get(known_by, pre),
          source != nil,
          do: hard_edge(source, stop, o)

    transfers =
      for t <- Enum.sort_by(graph.transfers, &{&1.from_id, &1.to_id, &1.percent}),
          from = Map.get(known_by, t.from_id),
          to = Map.get(stop_by, t.to_id),
          do: transfer_edge(from, to, t.percent)

    route ++ hard ++ transfers
  end

  defp route_edge(a, b) do
    x = a.x + div(a.w, 2)
    straight(a, b, :route, {x, a.y + a.h}, {x, b.y})
  end

  defp transfer_edge(from, to, percent) do
    p1 = {from.x + from.w, from.y + div(from.h, 2)}
    p2 = {to.x, to.y + div(to.h, 2)}
    {x1, y1} = p1
    {x2, y2} = p2

    from
    |> straight(to, :transfer, p1, p2)
    |> Map.merge(%{percent: percent, label_at: {div(x1 + x2, 2), div(y1 + y2, 2)}})
  end

  defp hard_edge(%{kind: :known} = from, to, _o) do
    straight(
      from,
      to,
      :hard,
      {from.x + from.w, from.y + div(from.h, 2)},
      {to.x, to.y + div(to.h, 2)}
    )
  end

  defp hard_edge(from, to, o) do
    x = from.x + from.w
    y1 = from.y + div(from.h, 2)
    y2 = to.y + div(to.h, 2)
    ctrl = {x + o.bow, div(y1 + y2, 2)}
    {cx, cy} = ctrl

    %Edge{
      from: from.id,
      to: to.id,
      type: :hard,
      points: [{x, y1}, ctrl, {x, y2}],
      path: "M #{x} #{y1} Q #{cx} #{cy} #{x} #{y2}"
    }
  end

  defp straight(from, to, type, {x1, y1} = p1, {x2, y2} = p2) do
    %Edge{
      from: from.id,
      to: to.id,
      type: type,
      points: [p1, p2],
      path: "M #{x1} #{y1} L #{x2} #{y2}"
    }
  end
end
