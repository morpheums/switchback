defmodule Mix.Tasks.Switchback.LiveTest do
  use ExUnit.Case, async: true

  alias Mix.Tasks.Switchback.Live

  @moduletag :tmp_dir

  # A child mix with the key unset, so the test never touches whatever key the shell holds.
  test "with no key it stops with a plain message, after reading the given env file", %{
    tmp_dir: dir
  } do
    env_file = Path.join(dir, "throwaway.env")
    File.write!(env_file, "E2E_GITHUB_USER=probe-user-from-file\n")

    {output, status} =
      System.cmd(System.find_executable("mix"), ["switchback.live", "--env-file", env_file],
        env: [{"ANTHROPIC_API_KEY", nil}, {"E2E_GITHUB_USER", nil}, {"MIX_ENV", nil}],
        stderr_to_stdout: true
      )

    assert status != 0
    assert output =~ "E2E_GITHUB_USER is set"
    refute output =~ "probe-user-from-file"
    assert output =~ "ANTHROPIC_API_KEY is not set"
    assert output =~ Path.relative_to_cwd(env_file)
    refute output =~ "Running ExUnit"
  end

  test "the artifact scan finds key-shaped text and nothing else", %{tmp_dir: dir} do
    File.mkdir_p!(Path.join(dir, "nested"))
    File.write!(Path.join(dir, "clean.json"), ~s({"text": "Hi, rejected key sk-other"}))
    assert Live.key_shaped_files(dir) == []

    planted = Path.join(dir, "nested/transcript.txt")
    File.write!(planted, "header: " <> "sk-" <> "ant-test-not-real")
    assert Live.key_shaped_files(dir) == [planted]
  end
end
