defmodule Switchback.Planning.Layout.Node do
  @moduledoc "A positioned skill on the graph map: a known skill on the left or a goal stop on the right."

  @enforce_keys [:id, :skill_id, :name, :x, :y, :w, :h, :kind, :state]
  defstruct [:id, :skill_id, :name, :x, :y, :w, :h, :kind, :state, :family, :level]

  @type t :: %__MODULE__{
          id: String.t(),
          skill_id: pos_integer(),
          name: String.t(),
          x: integer(),
          y: integer(),
          w: pos_integer(),
          h: pos_integer(),
          kind: :known | :stop,
          state: :held | :missing | :partial | :auto_added,
          family: String.t() | nil,
          level: non_neg_integer() | nil
        }
end
