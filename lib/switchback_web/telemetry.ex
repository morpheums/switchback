defmodule SwitchbackWeb.Telemetry do
  @moduledoc "Telemetry poller and the LiveDashboard metrics, including the coach's requests, retries, failures and token usage."
  use Supervisor
  import Telemetry.Metrics

  def start_link(arg) do
    Supervisor.start_link(__MODULE__, arg, name: __MODULE__)
  end

  @impl true
  def init(_arg) do
    children = [
      {:telemetry_poller, measurements: periodic_measurements(), period: 10_000}
    ]

    Supervisor.init(children, strategy: :one_for_one)
  end

  def metrics do
    [
      summary("phoenix.endpoint.start.system_time",
        unit: {:native, :millisecond}
      ),
      summary("phoenix.endpoint.stop.duration",
        unit: {:native, :millisecond}
      ),
      summary("phoenix.router_dispatch.start.system_time",
        tags: [:route],
        unit: {:native, :millisecond}
      ),
      summary("phoenix.router_dispatch.exception.duration",
        tags: [:route],
        unit: {:native, :millisecond}
      ),
      summary("phoenix.router_dispatch.stop.duration",
        tags: [:route],
        unit: {:native, :millisecond}
      ),
      summary("phoenix.socket_connected.duration",
        unit: {:native, :millisecond}
      ),
      sum("phoenix.socket_drain.count"),
      summary("phoenix.channel_joined.duration",
        unit: {:native, :millisecond}
      ),
      summary("phoenix.channel_handled_in.duration",
        tags: [:event],
        unit: {:native, :millisecond}
      ),
      summary("switchback.repo.query.total_time",
        unit: {:native, :millisecond},
        description: "The sum of the other measurements"
      ),
      summary("switchback.repo.query.decode_time",
        unit: {:native, :millisecond},
        description: "The time spent decoding the data received from the database"
      ),
      summary("switchback.repo.query.query_time",
        unit: {:native, :millisecond},
        description: "The time spent executing the query"
      ),
      summary("switchback.repo.query.queue_time",
        unit: {:native, :millisecond},
        description: "The time spent waiting for a database connection"
      ),
      summary("switchback.repo.query.idle_time",
        unit: {:native, :millisecond},
        description:
          "The time the connection spent waiting before being checked out for the query"
      ),
      summary("vm.memory.total", unit: {:byte, :kilobyte}),
      summary("vm.total_run_queue_lengths.total"),
      summary("vm.total_run_queue_lengths.cpu"),
      summary("vm.total_run_queue_lengths.io"),
      summary("switchback.coach.request.duration",
        event_name: "switchback.coach.request.stop",
        tags: [:outcome],
        unit: {:native, :millisecond}
      ),
      counter("switchback.coach.request.count",
        event_name: "switchback.coach.request.stop",
        tags: [:outcome]
      ),
      counter("switchback.coach.retry.count", tags: [:kind]),
      summary("switchback.coach.retry.delay_ms", tags: [:kind], unit: :millisecond),
      counter("switchback.coach.failure.count", tags: [:kind]),
      sum("switchback.coach.usage.input_tokens",
        tags: [:model],
        description: "Uncached input tokens sent to the coach model"
      ),
      sum("switchback.coach.usage.output_tokens",
        tags: [:model],
        description: "Output tokens the coach model produced"
      ),
      sum("switchback.coach.usage.cache_read_input_tokens",
        tags: [:model],
        description: "Input tokens served from the prompt cache"
      ),
      sum("switchback.coach.usage.cache_creation_input_tokens",
        tags: [:model],
        description: "Input tokens written to the prompt cache"
      )
    ]
  end

  defp periodic_measurements do
    [
      # Add :telemetry.execute/3 callers here and a metric in metrics/0.
    ]
  end
end
