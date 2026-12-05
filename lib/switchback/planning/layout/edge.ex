defmodule Switchback.Planning.Layout.Edge do
  @moduledoc "A connection between two nodes, with its points and SVG path data."

  @enforce_keys [:from, :to, :type, :points, :path]
  defstruct [:from, :to, :type, :points, :path, :percent, :label_at]

  @type point :: {integer(), integer()}
  @type t :: %__MODULE__{
          from: String.t(),
          to: String.t(),
          type: :route | :hard | :transfer,
          points: [point()],
          path: String.t(),
          percent: pos_integer() | nil,
          label_at: point() | nil
        }
end
