defmodule Switchback.Coach.ToolSpecs do
  @moduledoc "The coach's tool specs for the Messages API: every object strict, every property required."

  alias Switchback.Skills
  alias Switchback.Skills.Skill
  alias Switchback.Tiers

  @limits %{query: 80, username: 39, code: 1_500, evidence: 300, note: 500, reason: 300}

  @doc "The one source of each text maximum; `Tools` checks the same numbers it serves here."
  @spec limit(atom()) :: pos_integer()
  def limit(key), do: Map.fetch!(@limits, key)

  @doc "Tool specs for the Messages API, all `strict: true`."
  @spec specs() :: [map()]
  def specs, do: Enum.map(tools(), &Map.delete(&1, :changes_plan))

  @doc "Tool names the coach may call."
  @spec names() :: [String.t()]
  def names, do: Enum.map(tools(), & &1.name)

  @doc "Whether a call to the tool can change the plan, so it stores a new plan version after its commit."
  @spec changes_plan?(String.t()) :: boolean()
  def changes_plan?(name), do: Enum.any?(tools(), &(&1.name == name and &1.changes_plan))

  defp tools do
    [
      spec(
        "read_overview",
        "Read the learner's profile, goal, minutes a day and study days (1 is Monday), and learning path " <>
          "with hours left and sessions per step, open_sessions_done and open_sessions_planned (open steps only, finished steps leave them), and the finish date.",
        %{}
      ),
      spec("search_skills", "Search the skill catalogue by name.", %{
        query: string("Part of a skill name.", limit(:query))
      }),
      spec(
        "update_profile",
        "Set or remove profile skills. Use action set with skill_id and level, " <>
          "or remove with skill_id.",
        %{
          action: enum(["set", "remove"]),
          skill_id: nullable("integer", "Skill id from search_skills."),
          level: nullable("integer", "Level 1 to 5."),
          years: nullable("number", "Years of experience."),
          evidence: nullable("string", "Why this level, in a short sentence."),
          basis:
            nullable(
              "string",
              "answer if the learner told you or confirmed this in their reply, which also confirms the row; coach if you inferred it."
            )
        },
        changes_plan: true
      ),
      spec(
        "set_goal",
        "Replace the learner's goal with a template slug, a role template plus one of its " <>
          "stacks, or kind, title and skills. A role template needs the stack the learner chose.",
        %{
          template:
            nullable(
              "string",
              "Role template (#{template_slugs(:role)}) or stack template (#{template_slugs(:stack)})."
            ),
          stack:
            nullable(
              "string",
              "For a role template, the stack the learner chose from that role's list, as in " <>
                "Backend engineer · Elixir, or any only after they chose No preference. Null for " <>
                "any other goal. Each role's stacks, recommended first: #{role_stacks()}."
            ),
          kind: nullable("string", "role, project or stack."),
          title: nullable("string", "Goal title."),
          target_stack: nullable("string", "Stack the goal targets."),
          skills: %{
            type: ["array", "null"],
            items: object(%{skill_id: %{type: "integer"}, target_level: %{type: "integer"}})
          }
        },
        changes_plan: true
      ),
      spec(
        "adjust_goal",
        "Add a skill to the goal or remove one from it.",
        %{
          action: enum(["add", "remove"]),
          skill_id: %{type: "integer"},
          target_level: nullable("integer", "Target level 1 to 5; needed to add.")
        },
        changes_plan: true
      ),
      spec(
        "add_custom_skill",
        "Add a skill that only this learner sees.",
        %{
          name: string("Skill name.", 120),
          kind: enum(Enum.map(Skill.kinds(), &to_string/1)),
          base_hours: %{type: "number", description: "Hours to learn it from scratch."},
          category: nullable("string", "Optional group name.")
        },
        changes_plan: true
      ),
      spec(
        "reorder",
        "Move a step of the learning path. A hard prerequisite refuses with the chain; " <>
          "a recommended order pushes back once unless insist is true.",
        %{
          skill_id: %{type: "integer"},
          position: %{type: "integer", description: "New 1-based position."},
          insist: %{
            type: "boolean",
            description: "True only when the learner repeats the request."
          }
        },
        # Paths.reorder stores no plan version itself.
        changes_plan: true
      ),
      spec(
        "set_time_budget",
        "Set minutes a day (10 to 240) and weekdays (1 is Monday).",
        %{
          minutes_per_day: %{type: "integer"},
          weekdays: %{type: "array", items: %{type: "integer"}}
        },
        changes_plan: true
      ),
      spec(
        "record_progress",
        "Record minutes spent on a skill; skill_id null logs today's skill.",
        %{
          skill_id: nullable("integer", "Skill id, or null for today's skill."),
          minutes: %{type: "integer"},
          evidence: %{
            type: ["string", "null"],
            description: "One short line on what was done, or null.",
            maxLength: limit(:evidence)
          }
        }
      ),
      spec(
        "offer_replies",
        "Show reply buttons. They render below your reply, so write the question in the reply you send after this call. " <>
          "Kind years shows one button per level rubric line, its years as in 4 to 7 years, and ignores replies.",
        %{
          kind: %{
            type: "string",
            enum: ["answers", "years"],
            description:
              "years for any question on years of use or depth of experience; answers otherwise."
          },
          replies: %{
            type: ["array", "null"],
            items: %{type: "string"},
            description:
              "Short answers, at most 5, each 1 to 60 characters. Null with kind years."
          }
        }
      ),
      spec(
        "import_from_github",
        "Read a public GitHub account into the learner's profile as unconfirmed skills.",
        %{username: string("GitHub username, without the at sign.", limit(:username))}
      ),
      spec(
        "show_code",
        "Show a short code sample for a skill the learner may skip, to ask what it does. Only for an open step " <>
          "with a skip credit. Elixir must parse or this errors. It records nothing.",
        %{
          skill_id: %{type: "integer"},
          language: string("Language of the code, such as Elixir.", 30),
          code: string("The code, at most #{limit(:code)} characters.", limit(:code)),
          caption: string("One line saying what to look at.", 160)
        }
      ),
      spec(
        "record_skip_check",
        "Record the verdict on a skip check after the learner's reply to shown code. Only for the skill " <>
          "whose code you last showed, and answer_quote must be words from their reply.",
        %{
          skill_id: %{type: "integer"},
          verdict: enum(["shown", "partly", "not_shown"]),
          question: string("What you asked about the code.", limit(:note)),
          answer_quote: string("Words copied from the learner's reply.", limit(:note)),
          reason: string("Why this verdict, in a short sentence.", limit(:reason))
        },
        changes_plan: true
      )
    ]
  end

  defp endpoint_specs do
    [
      %{
        name: "todays_session",
        description:
          "Today's study session for the learner: their skill, session number, minutes, what they may skip and the rules for coaching it. Call it first when the learner starts a study session.",
        input_schema: %{type: "object", additionalProperties: false}
      }
    ]
  end

  @editor_notes %{
    "record_skip_check" =>
      "Record what the learner showed you about a skill they may skip: a check of their own work, after you asked them a question about it.",
    "answer_quote" => "Words copied from the learner's own reply to your question."
  }

  @doc """
  Specs for an MCP client: `inputSchema`, no `strict`, and each nullable field served as an
  optional field of its base type. Unknown names are left out.
  """
  @spec protocol([String.t()]) :: [map()]
  def protocol(names) do
    for %{name: name} = spec <- specs() ++ endpoint_specs(), name in names do
      %{
        name: name,
        description: Map.get(@editor_notes, name, spec.description),
        inputSchema: protocol_schema(name, spec.input_schema)
      }
    end
  end

  defp protocol_schema(_tool, %{type: "object"} = schema)
       when not is_map_key(schema, :properties), do: schema

  defp protocol_schema(tool, schema) do
    nullable = for {key, %{type: [_, "null"]}} <- schema.properties, do: key

    properties =
      Map.new(schema.properties, fn {key, prop} ->
        {key, prop |> base_type() |> editor_note(Atom.to_string(key), tool)}
      end)

    %{schema | properties: properties, required: schema.required -- nullable}
  end

  defp base_type(%{type: [type, "null"]} = prop), do: %{prop | type: type}
  defp base_type(prop), do: prop

  defp editor_note(prop, "answer_quote", "record_skip_check"),
    do: %{prop | description: @editor_notes["answer_quote"]}

  defp editor_note(prop, _key, _tool), do: prop

  defp template_slugs(kind),
    do: for(%{kind: ^kind, slug: slug} <- Skills.list_templates(), do: slug) |> Enum.join(", ")

  defp role_stacks do
    roles = for %{kind: :role, slug: slug} <- Skills.list_templates(), do: slug

    Enum.map_join(roles, "; ", fn role ->
      named = for s <- Skills.role_stacks(role), do: "#{s.slug} (#{Tiers.target_name(s.name)})"
      "#{role}: #{Enum.join(named, ", ")}"
    end)
  end

  defp spec(name, description, properties, opts \\ []) do
    %{
      name: name,
      description: description,
      strict: true,
      input_schema: object(properties),
      changes_plan: Keyword.get(opts, :changes_plan, false)
    }
  end

  defp object(properties) do
    %{
      type: "object",
      properties: properties,
      required: properties |> Map.keys() |> Enum.sort(),
      additionalProperties: false
    }
  end

  defp string(description, max), do: %{type: "string", description: description, maxLength: max}
  defp enum(values), do: %{type: "string", enum: values}
  defp nullable(type, description), do: %{type: [type, "null"], description: description}
end
