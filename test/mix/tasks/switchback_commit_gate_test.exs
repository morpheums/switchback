defmodule Mix.Tasks.Switchback.CommitGateTest do
  use ExUnit.Case, async: true

  alias Mix.Tasks.Switchback.CommitGate

  @fake_key "sk-ant-" <> String.duplicate("a", 24)
  @fake_home "/" <> "Users" <> "/alice/project"
  @fake_email "alice" <> "@" <> "gmail.com"
  @noreply "18014670+morpheums" <> "@" <> "users.noreply.github.com"
  @shims Path.expand("../../../.githooks", __DIR__)
  @tmp Path.expand("../../../tmp/commit_gate", __DIR__)

  defp diff(line), do: "+++ b/lib/a.ex\n@@ -0,0 +1 @@\n+" <> line <> "\n"

  describe "scan_diff/1" do
    test "refuses an added line holding a key" do
      assert [%{kind: :key, file: "lib/a.ex"}] =
               CommitGate.scan_diff(diff("token = " <> @fake_key))
    end

    test "refuses a generic api_key assignment with a long value" do
      line = "api_key" <> "=" <> String.duplicate("x", 24)
      assert [%{kind: :key}] = CommitGate.scan_diff(diff(line))
    end

    test "refuses GitHub tokens" do
      assert [%{kind: :key}] =
               CommitGate.scan_diff(diff("gh" <> "p_" <> String.duplicate("b", 30)))

      assert [%{kind: :key}] =
               CommitGate.scan_diff(diff("github" <> "_pat_" <> String.duplicate("b", 30)))
    end

    test "refuses a home-folder path but allows the doc placeholders" do
      assert [%{kind: :home_path}] = CommitGate.scan_diff(diff("cd " <> @fake_home))
      assert [] = CommitGate.scan_diff(diff("cd /Users/<name>/project and /home/user/x"))
    end

    test "refuses a personal email and allows noreply addresses" do
      assert [%{kind: :email}] = CommitGate.scan_diff(diff("mail " <> @fake_email))
      assert [] = CommitGate.scan_diff(diff(@noreply))
      assert [] = CommitGate.scan_diff(diff("noreply" <> "@" <> "anthropic.com"))
    end

    test "reads an address after a JSON-escaped newline without the escape's n" do
      assert [] = CommitGate.scan_diff(diff(~S(log\n) <> "noreply" <> "@" <> "anthropic.com"))
      assert [] = CommitGate.scan_diff(diff(~S(pattern\n) <> "@" <> "gmail.com"))
      assert [%{kind: :email}] = CommitGate.scan_diff(diff(~S(log\n) <> @fake_email))
    end

    test "ignores removed and context lines and the gate's own source" do
      removed = "+++ b/lib/a.ex\n-" <> @fake_key <> "\n " <> @fake_key <> "\n"
      assert [] = CommitGate.scan_diff(removed)
      own = "+++ b/lib/mix/tasks/switchback.commit_gate.ex\n+" <> @fake_key <> "\n"
      assert [] = CommitGate.scan_diff(own)
    end

    test "violations never carry the matched secret" do
      [violation] = CommitGate.scan_diff(diff(@fake_key))
      refute inspect(violation) =~ @fake_key
    end
  end

  describe "check_message/2" do
    @worklog "### D1. One\n\n### D2. Two\n"

    test "refuses a Decision trailer with no work-log entry" do
      assert [%{kind: :decision}] = CommitGate.check_message("msg\n\nDecision: D99\n", @worklog)
    end

    test "accepts several trailers that all exist" do
      assert [] = CommitGate.check_message("msg\n\nDecision: D1\nDecision: D2\n", @worklog)
    end

    test "allows a message with no trailer and the co-author line" do
      msg = "msg\n\nCo-Authored-By: Claude Opus 5.5 <noreply" <> "@" <> "anthropic.com>\n"
      assert [] = CommitGate.check_message(msg, @worklog)
    end

    test "refuses a personal email in the message" do
      assert [%{kind: :email}] = CommitGate.check_message("by " <> @fake_email, @worklog)
    end
  end

  describe "run/1" do
    test "a clean commit message prints one success line" do
      dir = Path.join(@tmp, "msg-#{System.unique_integer([:positive])}")
      File.mkdir_p!(dir)
      on_exit(fn -> File.rm_rf!(dir) end)
      file = Path.join(dir, "COMMIT_EDITMSG")
      File.write!(file, "a clean message\n")

      output = ExUnit.CaptureIO.capture_io(fn -> CommitGate.run(["commit-msg", file]) end)

      assert output == "commit gate: ok\n"
    end
  end

  describe "check_worklog_length/1" do
    test "refuses 200 or more lines and accepts fewer" do
      assert [%{kind: :worklog_length}] =
               CommitGate.check_worklog_length(String.duplicate("x\n", 200))

      assert [] = CommitGate.check_worklog_length(String.duplicate("x\n", 199))
    end
  end

  describe "install/1" do
    setup do
      dir = Path.join(@tmp, "repo-#{System.unique_integer([:positive])}")
      File.mkdir_p!(dir)
      git(dir, ~w(init -q))
      on_exit(fn -> File.rm_rf!(dir) end)
      %{dir: dir}
    end

    test "copies the shims into the common hooks dir and leaves core.hooksPath alone", %{dir: dir} do
      git(dir, ~w(config core.hooksPath nazgul/.githooks))
      assert {:ok, _} = CommitGate.install(cd: dir, source: @shims)
      assert File.exists?(Path.join(dir, ".git/hooks/pre-commit"))
      assert File.exists?(Path.join(dir, ".git/hooks/commit-msg"))
      assert {"nazgul/.githooks\n", 0} = System.cmd("git", ~w(config core.hooksPath), cd: dir)
    end

    test "installs into the main repo's hooks when run from a worktree", %{dir: dir} do
      git(dir, ~w(-c user.name=t -c user.email=t@example.com commit -q --allow-empty -m init))
      wt = dir <> "-wt"
      git(dir, ["worktree", "add", "-q", wt, "-b", "side"])
      on_exit(fn -> File.rm_rf!(wt) end)
      assert {:ok, _} = CommitGate.install(cd: wt, source: @shims)
      assert File.exists?(Path.join(dir, ".git/hooks/pre-commit"))
    end

    test "refuses to overwrite a hook that is not ours", %{dir: dir} do
      hook = Path.join(dir, ".git/hooks/pre-commit")
      File.write!(hook, "#!/bin/sh\necho theirs\n")
      assert {:error, message} = CommitGate.install(cd: dir, source: @shims)
      assert message =~ "pre-commit"
      assert File.read!(hook) =~ "theirs"
    end

    test "reinstalling over our own shim succeeds", %{dir: dir} do
      assert {:ok, _} = CommitGate.install(cd: dir, source: @shims)
      assert {:ok, _} = CommitGate.install(cd: dir, source: @shims)
    end
  end

  describe "staged_violations/1" do
    test "scans only what is staged" do
      dir = Path.join(@tmp, "staged-#{System.unique_integer([:positive])}")
      File.mkdir_p!(dir)
      on_exit(fn -> File.rm_rf!(dir) end)
      git(dir, ~w(init -q))
      File.write!(Path.join(dir, "a.txt"), @fake_key <> "\n")
      assert [] = CommitGate.staged_violations(dir)
      git(dir, ~w(add a.txt))
      assert [%{kind: :key, file: "a.txt"}] = CommitGate.staged_violations(dir)
    end
  end

  defp git(dir, args), do: {_, 0} = System.cmd("git", args, cd: dir, stderr_to_stdout: true)
end
