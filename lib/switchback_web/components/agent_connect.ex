defmodule SwitchbackWeb.AgentConnect do
  @moduledoc "The account menu's Connect your coding agent dialog and the `claude mcp add` command it copies."
  use Phoenix.Component
  use SwitchbackWeb, :verified_routes

  import SwitchbackWeb.CoreComponents, only: [button: 1]

  alias SwitchbackWeb.McpController

  @doc "The ready-to-run `claude mcp add` command for this server's `/mcp`, sending `token` as its bearer."
  def command(token) do
    {head, tail} = template()
    head <> token <> tail
  end

  @doc """
  The dialog. It shows the command with the token masked and holds no token: Copy command asks the
  server for the whole command on click (`SwitchbackWeb.AgentToken`), through the account menu's `.Account` hook.
  """
  def dialog(assigns) do
    {head, tail} = template()
    assigns = assign(assigns, head: head, tail: tail, prompt: McpController.today_command())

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
        <li>Copy the command.</li>
        <li>Run it in a terminal, from the folder you will practise in.</li>
      </ol>
      <pre
        id="agent-connect-command"
        class="mt-2 rounded-sm border border-line-strong bg-sunken px-3 py-2.5 font-mono text-[12.5px] leading-normal whitespace-pre-wrap wrap-break-word"
      >{@head}<span aria-hidden="true">••••••••</span><span class="sr-only">your token</span>{@tail}</pre>
      <p id="agent-connect-prompt" class="mt-3 text-small text-ink-2">
        Then start today's session in Claude Code by typing <code class="font-mono">{@prompt}</code>.
      </p>
      <p id="agent-token-status" role="status" class="mt-3 min-h-5 text-small font-medium"></p>
      <div id="agent-token-manual" hidden class="mt-2">
        <input
          id="agent-token-field"
          type="text"
          readonly
          aria-label="The command, with your token"
          class="h-9 w-full rounded-sm border border-line-control bg-page px-2 font-mono text-small text-ink focus-visible:outline-2 focus-visible:outline-ink"
        />
      </div>
      <div class="mt-4 flex flex-wrap items-center justify-end gap-2">
        <.button id="agent-connect-close" type="button" variant="quiet">Close</.button>
        <.button id="agent-token-copy" type="button" variant="solid" autofocus>Copy command</.button>
      </div>
    </dialog>
    """
  end

  defp template do
    {~s(claude mcp add --transport http #{McpController.server_name()} #{url(~p"/mcp")} --header "Authorization: Bearer ),
     ~s(")}
  end
end
