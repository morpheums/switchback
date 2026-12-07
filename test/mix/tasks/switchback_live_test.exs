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
    assert Live.key_shaped_files(dir, []) == []

    planted = Path.join(dir, "nested/transcript.txt")
    File.write!(planted, "header: " <> "sk-" <> "ant-test-not-real")
    assert Live.key_shaped_files(dir, []) == [planted]
  end

  test "the artifact scan finds the literal text of a secret, and only names the file", %{
    tmp_dir: dir
  } do
    secret = "plain-fake-secret-value-123"
    File.write!(Path.join(dir, "clean.json"), ~s({"text": "nothing here"}))
    leaked = Path.join(dir, "reply.txt")
    File.write!(leaked, "the model echoed #{secret} back")

    assert Live.key_shaped_files(dir, [secret]) == [leaked]
    assert Live.key_shaped_files(dir, ["another-secret"]) == []
  end

  test "an unknown switch stops with a plain message instead of being ignored" do
    error = assert_raise Mix.Error, fn -> Live.parse!(["--env-fil", "x"]) end
    assert error.message =~ "Unknown or incomplete option: --env-fil"
  end

  test "test paths need a line number, and with one the run is narrowed to those cases" do
    error = assert_raise Mix.Error, fn -> Live.parse!(["test/live/coach_test.exs"]) end
    assert error.message =~ "line number"

    assert Live.parse!([]) == {".env", ["--only", "live"]}

    assert Live.parse!(["--env-file", "x.env", "test/live/coach_test.exs:105"]) ==
             {"x.env", ["--include", "live:selected", "test/live/coach_test.exs:105"]}
  end

  test "check_summary! raises on a FAIL and on an UNAVAILABLE, and not on a clean summary", %{
    tmp_dir: dir
  } do
    summary = fn text -> File.write!(Path.join(dir, "summary.txt"), text) end

    summary.("Live run: 8 PASS, 0 FAIL, 0 UNAVAILABLE, 0 SKIPPED\n")
    assert Live.check_summary!(dir) == :ok

    summary.("Live run: 7 PASS, 1 FAIL, 0 UNAVAILABLE, 0 SKIPPED\n")
    assert_raise Mix.Error, ~r/1 FAIL/, fn -> Live.check_summary!(dir) end

    summary.("Live run: 7 PASS, 0 FAIL, 1 UNAVAILABLE, 0 SKIPPED\n")
    assert_raise Mix.Error, ~r/1 UNAVAILABLE/, fn -> Live.check_summary!(dir) end

    for garbled <- [
          "",
          "Live run: 8 PASS\n",
          "Live run: PASS, FAIL, UNAVAILABLE\n",
          "7 PASS, 1 FAIL\n"
        ] do
      summary.(garbled)
      assert_raise Mix.Error, ~r/no "N PASS/, fn -> Live.check_summary!(dir) end
    end

    summary.("Live run: 0 PASS, 0 FAIL, 0 UNAVAILABLE, 0 SKIPPED\n")
    assert_raise Mix.Error, ~r/0 PASS/, fn -> Live.check_summary!(dir) end

    File.rm!(Path.join(dir, "summary.txt"))
    assert_raise Mix.Error, ~r/no summary/, fn -> Live.check_summary!(dir) end
  end
end
