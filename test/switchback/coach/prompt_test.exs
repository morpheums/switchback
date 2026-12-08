defmodule Switchback.Coach.PromptTest do
  use ExUnit.Case, async: true

  alias Switchback.Coach.Prompt
  alias Switchback.Skills.Rubric

  test "the system prompt carries every rubric line and the rules for setting a level" do
    system = Prompt.system()

    for level <- Rubric.levels(), do: assert(system =~ Rubric.line(level))
    assert system =~ Rubric.note()

    assert system =~ "which rubric line"
    assert system =~ "ask how many years and what they built"
    assert system =~ "never from repo data alone"
    assert system =~ "offer_replies with kind years"
  end

  test "time reported without a skill goes to today's skill, without asking which" do
    system = Prompt.system()

    assert system =~ "record_progress with skill_id null"
    assert system =~ "do not ask which skill"
  end
end
