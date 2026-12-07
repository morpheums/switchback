defmodule Switchback.Coach.SkipCheckTest do
  use ExUnit.Case, async: true

  alias Switchback.Coach.SkipCheck

  test "parse_elixir accepts code that names atoms and identifiers the VM has never seen" do
    name = "zq" <> Integer.to_string(System.unique_integer([:positive]))
    code = "def #{name}(#{name}_arg), do: :#{name}_atom"

    assert_raise ArgumentError, fn -> String.to_existing_atom(name <> "_atom") end
    before = :erlang.system_info(:atom_count)
    assert SkipCheck.parse_elixir(code) == :ok
    assert :erlang.system_info(:atom_count) == before
    assert_raise ArgumentError, fn -> String.to_existing_atom(name <> "_atom") end
  end

  test "parse_elixir rejects code that does not parse" do
    assert {:error, message} = SkipCheck.parse_elixir("def (")
    assert message =~ "line 1"
  end

  test "quote_in_reply? ignores case and collapses whitespace" do
    assert SkipCheck.quote_in_reply?("maps  OVER the list", "It Maps\nover   the List, I think")
    refute SkipCheck.quote_in_reply?("filters the list", "It maps over the list")
    refute SkipCheck.quote_in_reply?("   ", "anything")
    refute SkipCheck.quote_in_reply?(nil, "anything")
  end

  test "dont_know? matches only the button's text" do
    assert SkipCheck.dont_know?(" i  don't KNOW ")
    refute SkipCheck.dont_know?("I don't know, maybe it maps")
  end

  test "last_shown is the latest show_code call that was not refused" do
    use_block = fn id, skill ->
      %{
        "role" => "assistant",
        "content" => [
          %{
            "type" => "tool_use",
            "id" => id,
            "name" => "show_code",
            "input" => %{"skill_id" => skill}
          }
        ]
      }
    end

    refused = %{
      "role" => "user",
      "content" => [%{"type" => "tool_result", "tool_use_id" => "b", "is_error" => true}]
    }

    history = [use_block.("a", 3), use_block.("b", 9), refused]
    assert SkipCheck.last_shown(history) == 3
    assert SkipCheck.last_shown([use_block.("c", "7")]) == 7
    assert SkipCheck.last_shown([%{"role" => "user", "content" => "hi"}]) == nil
  end
end
