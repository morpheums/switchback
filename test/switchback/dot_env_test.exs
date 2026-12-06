defmodule Switchback.DotEnvTest do
  # Not async: load/1 writes to the OS environment, which every test shares.
  use ExUnit.Case, async: false

  alias Switchback.DotEnv

  @vars ["SB_DOTENV_A", "SB_DOTENV_B", "SB_DOTENV_C", "SB_DOTENV_EMPTY"]

  setup do
    Enum.each(@vars, &System.delete_env/1)
    on_exit(fn -> Enum.each(@vars, &System.delete_env/1) end)
    path = Path.join(System.tmp_dir!(), "sb-dotenv-#{System.unique_integer([:positive])}")
    on_exit(fn -> File.rm(path) end)
    %{path: path}
  end

  test "reads plain, exported and quoted values, and skips comments, blanks and junk" do
    text = """
    # a comment

    SB_DOTENV_A=plain=with=equals
    export SB_DOTENV_B="quoted value"
    SB_DOTENV_C='single'
    SB_DOTENV_EMPTY=
    not a variable line
    """

    assert DotEnv.parse(text) == %{
             "SB_DOTENV_A" => "plain=with=equals",
             "SB_DOTENV_B" => "quoted value",
             "SB_DOTENV_C" => "single"
           }
  end

  test "a value already set in the shell wins over the file", %{path: path} do
    System.put_env("SB_DOTENV_A", "from shell")
    File.write!(path, "SB_DOTENV_A=from file\nSB_DOTENV_B=from file\nSB_DOTENV_EMPTY=\n")

    assert DotEnv.load(path) == :ok
    assert System.get_env("SB_DOTENV_A") == "from shell"
    assert System.get_env("SB_DOTENV_B") == "from file"
    assert System.get_env("SB_DOTENV_EMPTY") == nil
  end

  test "a missing file changes nothing", %{path: path} do
    assert DotEnv.load(path) == :ok
    assert Enum.all?(@vars, &(System.get_env(&1) == nil))
  end

  test "a .env that exists but cannot be read is an error, not silence", %{path: path} do
    File.mkdir_p!(path)
    on_exit(fn -> File.rm_rf(path) end)

    assert DotEnv.load(path) == {:error, :eisdir}
  end
end
