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
          message: String.t(),
          detail: String.t() | nil
        }

  @enforce_keys [:kind]
  defstruct kind: nil, status: nil, retry_after: nil, message: "", detail: nil

  @doc """
  Builds an error; `retry_after` is in seconds, as the header sends it. `detail` is the API's own
  reason from a response body, sliced, for display only: nothing branches on it.
  """
  @spec new(kind(), keyword()) :: t()
  def new(kind, opts \\ []) when kind in @kinds do
    %__MODULE__{
      kind: kind,
      status: opts[:status],
      retry_after: opts[:retry_after],
      message: opts[:message] || "",
      detail: opts[:detail]
    }
  end
end
