defmodule Switchback.Planning.Layout.Box do
  @moduledoc "A family box that holds a group of known skills."

  @enforce_keys [:id, :label, :x, :y, :w, :h]
  defstruct [:id, :label, :x, :y, :w, :h]

  @type t :: %__MODULE__{
          id: String.t(),
          label: String.t(),
          x: integer(),
          y: integer(),
          w: pos_integer(),
          h: pos_integer()
        }
end
