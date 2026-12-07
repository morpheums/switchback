defmodule SwitchbackWeb.FormatTest do
  use ExUnit.Case, async: true

  alias SwitchbackWeb.Format

  @today ~D[2026-12-07]

  test "a date shows its year only when it is not this year's" do
    assert Format.date(~D[2026-12-31], @today) == "31 Dec"
    assert Format.date(~D[2028-01-13], @today) == "13 Jan 2028"
    assert Format.date(~D[2025-03-02], @today) == "2 Mar 2025"
  end

  test "a dated weekday follows the same year rule" do
    assert Format.weekday_date(~D[2026-12-31], @today) == "Thu 31 Dec"
    assert Format.weekday_date(~D[2028-01-13], @today) == "Thu 13 Jan 2028"
  end

  test "plural picks the form by count" do
    assert Format.plural(1, "skill") == "1 skill"
    assert Format.plural(0, "skill") == "0 skills"
    assert Format.plural(2, "step") == "2 steps"
    assert Format.plural(2, "family", "families") == "2 families"
  end
end
