defmodule Switchback.Intake.SignalsTest do
  use ExUnit.Case, async: true

  alias Switchback.Intake.Signals
  alias Switchback.Skills.Seed

  defp repo(attrs) do
    Map.merge(
      %{
        "name" => "demo-app",
        "language" => nil,
        "topics" => [],
        "fork" => false,
        "archived" => false,
        "created_at" => "2021-03-01T10:00:00Z",
        "pushed_at" => "2024-05-02T10:00:00Z",
        "files" => [],
        "manifests" => %{}
      },
      attrs
    )
  end

  defp skills(signals), do: signals |> Enum.map(& &1.skill) |> Enum.sort()

  test "every name in the signal table resolves to a skill in the kit or overlay" do
    assert Signals.table_skills() != []

    known =
      MapSet.new(
        Enum.map(Seed.kit_skills!(), & &1["name"]) ++
          Enum.map(Seed.overlay!()["added"], & &1["name"])
      )

    assert Enum.reject(Signals.table_skills(), &(&1 in known)) == []
  end

  test "primary language and topics give skills" do
    r = repo(%{"language" => "Elixir", "topics" => ["phoenix", "docker", "no-such-topic"]})
    assert skills(Signals.for_repo(r)) == ["Docker", "Elixir", "Phoenix"]
  end

  test "file extensions and names give skills" do
    r =
      repo(%{
        "files" => [
          "lib/app.ex",
          "Dockerfile",
          "docker-compose.yml",
          ".github/workflows/ci.yml",
          "infra/main.tf",
          "test/app_test.exs",
          "k8s/deployment.yaml"
        ]
      })

    got = skills(Signals.for_repo(r))
    assert "Elixir" in got
    assert "Docker" in got
    assert "GitHub Actions" in got
    assert "Terraform" in got
    assert "QA" in got
    assert "Kubernetes" in got
  end

  test "package.json dependencies give skills" do
    pkg =
      ~s({"dependencies": {"react": "^18", "express": "^4"}, "devDependencies": {"jest": "1"}})

    r = repo(%{"manifests" => %{"package.json" => pkg}})
    assert skills(Signals.for_repo(r)) == ["Express.js", "Jest", "Node.js", "React.js"]
  end

  test "mix.exs, requirements.txt, go.mod, pom.xml, composer.json and pyproject.toml" do
    r =
      repo(%{
        "manifests" => %{
          "mix.exs" => "defp deps do [{:phoenix, \"~> 1.8\"}, {:ecto_sql, \"~> 3.0\"}] end",
          "requirements.txt" => "django>=4\nnumpy==1.2 # c\n# comment\n",
          "go.mod" => "module x\n\nrequire github.com/gin-gonic/gin v1.9.0\n",
          "pom.xml" =>
            "<dependency><artifactId>spring-boot-starter-web</artifactId></dependency>",
          "composer.json" => ~s({"require": {"laravel/framework": "^10"}}),
          "pyproject.toml" => "dependencies = [\"fastapi>=0.1\", \"pandas\"]"
        }
      })

    got = skills(Signals.for_repo(r))

    for s <- ~w(Phoenix Ecto Django NumPy Laravel FastAPI Pandas), do: assert(s in got)
    assert "Spring Boot" in got
  end

  test "bad manifests and odd input never crash" do
    r = repo(%{"manifests" => %{"package.json" => "{not json", "composer.json" => "[]"}})
    assert skills(Signals.for_repo(r)) == ["Node.js", "PHP"]
    assert Signals.for_repo(%{}) == []
    assert Signals.for_repo(nil) == []
    assert Signals.for_repo(repo(%{"topics" => "x", "files" => 5, "manifests" => nil})) == []
  end

  test "untrusted input is bounded and never becomes an atom" do
    huge = String.duplicate("a", 5_000_000)

    r =
      repo(%{
        "topics" => [huge | List.duplicate("react", 500)],
        "manifests" => %{"package.json" => huge}
      })

    assert skills(Signals.for_repo(r)) == ["React.js"]

    weird = repo(%{"language" => "Zzzz#{System.unique_integer([:positive])}"})
    before = :erlang.system_info(:atom_count)
    assert Signals.for_repo(weird) == []
    assert :erlang.system_info(:atom_count) - before < 50
  end

  test "collect counts repos per skill with the first and last dates" do
    a =
      repo(%{
        "language" => "Elixir",
        "created_at" => "2019-01-10T00:00:00Z",
        "pushed_at" => "2020-01-10T00:00:00Z"
      })

    b =
      repo(%{
        "language" => "Elixir",
        "created_at" => "2022-02-01T00:00:00Z",
        "pushed_at" => "2024-06-01T00:00:00Z"
      })

    c = repo(%{"language" => "Rust"})

    got = Signals.collect([a, b, c])

    assert got["Elixir"] == %{
             repos: 2,
             since: ~D[2019-01-10],
             last_used: ~D[2024-06-01],
             private?: false
           }

    assert got["Rust"].repos == 1
  end

  test "forks are not counted" do
    fork = repo(%{"language" => "Elixir", "fork" => true})
    assert Signals.collect([fork]) == %{}
  end

  test "bad dates are skipped" do
    r = repo(%{"language" => "Go", "created_at" => "yesterday", "pushed_at" => nil})

    assert Signals.collect([r])["Golang"] == %{
             repos: 1,
             since: nil,
             last_used: nil,
             private?: false
           }
  end
end
