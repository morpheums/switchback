defmodule SwitchbackWeb.AgentConnect do
  @moduledoc "The account menu's Connect your coding agent dialog: the setup command and a Copy token button."
  use Phoenix.Component

  import SwitchbackWeb.CoreComponents, only: [button: 1]

  attr :mcp_url, :string, required: true, doc: "this server's `/mcp` URL"

  @doc """
  The dialog. It holds no token: Copy token asks the server for it on click (`SwitchbackWeb.AgentToken`),
  through the account menu's `.Account` hook.
  """
  def dialog(assigns) do
    assigns = assign(assigns, :commands, commands(assigns.mcp_url))

    ~H"""
    <dialog
      id="agent-connect-dialog"
      aria-labelledby="agent-connect-title"
      aria-describedby="agent-connect-body"
      class="m-auto w-[min(580px,calc(100vw-2rem))] rounded-lg border-0 bg-page px-5.5 py-5 text-ink shadow-pop backdrop:bg-shell/42"
    >
      <h2 id="agent-connect-title" class="text-lead font-semibold tracking-tight">
        Connect your coding agent
      </h2>
      <p id="agent-connect-body" class="mt-2 text-ink-2">
        Your coding agent can read today's session and log your work. No source code is sent.
      </p>
      <ol class="mt-4 list-decimal space-y-1 pl-5 text-small text-ink-2">
        <li>Copy your token and paste it into the first line, in a terminal.</li>
        <li>Run the second line from the folder you will practise in.</li>
      </ol>
      <pre
        id="agent-connect-command"
        class="mt-2 overflow-x-auto rounded-sm border border-line-strong bg-sunken px-3 py-2.5 font-mono text-[12.5px] leading-normal whitespace-pre"
      >{@commands}</pre>
      <p id="agent-connect-prompt" class="mt-3 text-small text-ink-2">
        In Claude Code the session prompt shows as <code class="font-mono">/switchback:today</code>.
      </p>
      <p id="agent-token-status" role="status" class="mt-3 min-h-5 text-small font-medium"></p>
      <div id="agent-token-manual" hidden class="mt-2">
        <input
          id="agent-token-field"
          type="text"
          readonly
          aria-label="Your token"
          class="h-9 w-full rounded-sm border border-line-control bg-page px-2 font-mono text-small text-ink focus-visible:outline-2 focus-visible:outline-ink"
        />
      </div>
      <div class="mt-4 flex flex-wrap justify-end gap-2">
        <.button id="agent-connect-close" type="button" variant="quiet">Close</.button>
        <.button id="agent-token-copy" type="button" variant="solid" autofocus>Copy token</.button>
      </div>
    </dialog>
    """
  end

  defp commands(url) do
    """
    export SWITCHBACK_TOKEN="<paste the token>"
    claude mcp add --transport http switchback #{url} --header "Authorization: Bearer $SWITCHBACK_TOKEN"\
    """
  end
end
