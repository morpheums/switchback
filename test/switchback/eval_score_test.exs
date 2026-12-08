defmodule Switchback.EvalScoreTest do
  use ExUnit.Case, async: true

  alias Switchback.EvalScore

  test "the extraction score is exact, case-blind, and counts a miss and an extra" do
    assert %{precision: 1.0, recall: 1.0} =
             EvalScore.precision_recall(~w(Elixir sql), ~w(SQL elixir))

    assert %{precision: 1.0, recall: 0.5} = EvalScore.precision_recall(~w(Elixir), ~w(Elixir SQL))
    assert %{precision: 0.5, recall: 1.0} = EvalScore.precision_recall(~w(Elixir Git), ~w(Elixir))

    assert %{precision: 1.0, recall: 1.0} =
             EvalScore.precision_recall(~w(Elixir Elixir), ~w(Elixir))
  end

  test "the extraction score fixes the empty cases" do
    assert %{precision: 1.0, recall: 1.0} = EvalScore.precision_recall([], [])
    assert %{precision: +0.0, recall: +0.0} = EvalScore.precision_recall(~w(Git), [])
    assert %{recall: +0.0} = EvalScore.precision_recall([], ~w(Git))
  end

  test "pooling keeps each document's names apart" do
    pairs = [{~w(Elixir), ~w(Elixir)}, {~w(Elixir), ~w(SQL)}]

    assert %{precision: 0.5, recall: 0.5} = EvalScore.pooled(pairs)
  end

  test "agreement counts equal verdicts and never counts a missing check" do
    assert %{agree: 2, total: 4} =
             EvalScore.agreement([
               {:shown, :shown},
               {:partly, nil},
               {:not_shown, :not_shown},
               {:shown, :partly}
             ])

    assert %{agree: 0, total: 0} = EvalScore.agreement([])
  end
end
