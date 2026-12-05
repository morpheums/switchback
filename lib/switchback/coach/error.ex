defmodule Switchback.Coach.Error do
  @moduledoc "One tagged type for every coach outcome. Holds no request, headers or key."

  @kinds [
    :no_key,
    :auth,
    :bad_request,
    :not_found,
    :too_large,
    :rate_limited,
    :spend_limit,
    :server,
    :timeout,
    :connection,
    :malformed,
    :refusal,
    :truncated,
    :loop_cap,
    :deadline,
    :crashed,
    :cancelled
  ]

  @type kind ::
          :no_key
          | :auth
          | :bad_request
          | :not_found
          | :too_large
          | :rate_limited
          | :spend_limit
          | :server
          | :timeout
          | :connection
          | :malformed
          | :refusal
          | :truncated
          | :loop_cap
          | :deadline
          | :crashed
          | :cancelled

  @type t :: %__MODULE__{
          kind: kind(),
          status: pos_integer() | nil,
          retry_after: non_neg_integer() | nil,
          message: String.t()
        }

  @enforce_keys [:kind]
  defstruct kind: nil, status: nil, retry_after: nil, message: ""

  @doc "Builds an error; `retry_after` is in seconds, as the header sends it."
  @spec new(kind(), keyword()) :: t()
  def new(kind, opts \\ []) when kind in @kinds do
    %__MODULE__{
      kind: kind,
      status: opts[:status],
      retry_after: opts[:retry_after],
      message: opts[:message] || ""
    }
  end

  @doc "Every kind an error can take."
  @spec kinds() :: [kind()]
  def kinds, do: @kinds
end
