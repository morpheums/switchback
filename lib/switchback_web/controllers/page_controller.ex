defmodule SwitchbackWeb.PageController do
  use SwitchbackWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
