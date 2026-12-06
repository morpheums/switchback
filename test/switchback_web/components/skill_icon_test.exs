defmodule SwitchbackWeb.SkillIconTest do
  use SwitchbackWeb.ConnCase, async: false

  import Phoenix.Component
  import Phoenix.LiveViewTest

  alias Switchback.Learners
  alias Switchback.Learners.Scope
  alias Switchback.Repo
  alias Switchback.Skills.{Seed, Skill}
  alias SwitchbackWeb.CoreComponents

  @sprite_path Path.expand("../../../priv/static/images/skill-icons.svg", __DIR__)

  defp icon(attrs) do
    assigns = %{attrs: attrs}

    rendered_to_string(~H"<CoreComponents.skill_icon {@attrs} />")
    |> LazyHTML.from_fragment()
  end

  describe "skill_icon" do
    test "a skill with a slug draws its mark from the sprite, hidden from screen readers" do
      doc = icon(icon: "elixir", kind: :language, size: 18)

      assert LazyHTML.attribute(LazyHTML.query(doc, "svg use"), "href") == ["#si-elixir"]
      assert LazyHTML.attribute(LazyHTML.query(doc, "span"), "aria-hidden") == ["true"]
      assert LazyHTML.query(doc, "span[class*=hero-]") |> Enum.empty?()
    end

    test "a custom skill takes the concept glyph whatever its kind" do
      doc = icon(icon: nil, kind: :framework, custom: true)
      assert LazyHTML.query(doc, "span.hero-light-bulb-mini") |> Enum.count() == 1
    end
  end

  describe "the sprite" do
    test "its marks carry no colour of their own, so they take the text colour" do
      refute File.read!(@sprite_path) =~ ~r/fill=|stroke=|style="[^"]*(fill|color)/
    end

    test "every slug the overlay hands out is in the sprite" do
      sprite = File.read!(@sprite_path)

      for {name, slug} <- Seed.overlay!()["icons"] do
        assert sprite =~ ~s(id="si-#{slug}"), "#{name} points at a mark the sprite lacks"
      end
    end

    test "the layout renders it once", %{conn: conn} do
      html = conn |> get(~p"/") |> html_response(200)

      assert length(Regex.scan(~r/<symbol id="si-elixir"/, html)) == 1
    end
  end

  describe "pages" do
    setup %{conn: conn} do
      {:ok, learner} = Learners.create_learner()
      scope = Scope.for_learner(learner)

      elixir =
        Repo.insert!(%Skill{
          name: "Elixir",
          slug: "elixir",
          kind: :language,
          base_hours: 10.0,
          icon: "elixir"
        })

      otp = Repo.insert!(%Skill{name: "OTP", slug: "otp", kind: :framework, base_hours: 10.0})

      %{
        conn: init_test_session(conn, %{"learner_id" => learner.id}),
        scope: scope,
        elixir: elixir,
        otp: otp
      }
    end

    test "Profile rows keep the icon slot, brand or glyph, before the name", ctx do
      for skill <- [ctx.elixir, ctx.otp] do
        {:ok, _} = Learners.put_profile_skill(ctx.scope, %{skill_id: skill.id, level: 2})
      end

      {:ok, view, _html} = live(ctx.conn, ~p"/profile")

      assert has_element?(
               view,
               "#skill-#{ctx.elixir.id} th span[aria-hidden] use[href='#si-elixir']"
             )

      assert has_element?(view, "#skill-#{ctx.otp.id} th span[aria-hidden] .hero-cube-mini")
    end
  end
end
