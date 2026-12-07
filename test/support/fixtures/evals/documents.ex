defmodule Switchback.Fixtures.Evals do
  @moduledoc """
  Six invented documents for the extraction evaluation: three CVs and three job ads, each with
  the catalogue skills a careful reader would list. Every expected name is in the seeded
  catalogue, and each document implies at least one skill without naming it. No real person,
  company, contact or profile appears.
  """

  @documents [
    %{
      id: "cv-senior-backend",
      kind: :cv,
      expected: ["Elixir", "Phoenix", "PostgreSQL", "Kubernetes", "Terraform", "Redis"],
      text: """
      Mara Quillfeather. Senior backend engineer. A made-up CV for a test.

      Experience
      2018 to now, Lantern Freight (invented): senior backend engineer. Leads four people on the
      booking platform, written in Elixir on top of the Phoenix framework. Owns the main
      PostgreSQL cluster, including partitioning and slow-query work, and keeps hot lookups in
      Redis. Runs the services on Kubernetes, with the cluster and networks described as
      reviewed infrastructure code in HCL, applied from the pipeline.
      2014 to 2018, Brightwater Labs (invented): backend developer. Built a message-driven order
      system in Elixir and moved its reports from nightly batches to streamed updates.
      2012 to 2014, Tallow Street Software (invented): junior developer. Maintained internal
      tools and wrote the team's first automated checks.

      Education
      BSc Computer Science, 2012, University of Northvale (invented).

      Interests
      Reading postmortems, mentoring, rock climbing.

      Highlights
      Cut the booking service's median response time from 400 to 90 milliseconds, wrote the
      team's on-call guide, and ran a weekly reading group on distributed systems for two years.
      """
    },
    %{
      id: "cv-junior-frontend",
      kind: :cv,
      expected: ["JavaScript", "TypeScript", "React.js", "CSS", "HTML", "Git", "Figma"],
      text: """
      Dev Okonkwo-Reyes. Junior frontend developer. A made-up CV for a test.

      Experience
      2024 to now, Paperkite Studio (invented): frontend developer. Builds customer pages for
      small shops. Writes the interface as React components in TSX, with strict types on every
      prop. Turns the designers' Figma files into pages that work on phones, using plain CSS
      and semantic HTML. Reviews each other's work through pull requests and keeps commits small
      and well named.
      2023, Harbour Digital (invented): six month internship. Fixed layout bugs in an existing
      JavaScript codebase and wrote a small form validator.

      Projects
      A recipe-sharing site built for a bootcamp demo day (2023): filters, saved lists and a
      keyboard-friendly menu.

      Education
      Frontend bootcamp certificate, 2023 (invented school).
      Diploma in Graphic Design, 2021.

      Strengths
      Careful about accessibility, quick to ask for review, and happy to pair with designers
      and backend colleagues until a page feels right. Comfortable owning a small feature from first sketch to release.
      """
    },
    %{
      id: "cv-data-ml",
      kind: :cv,
      expected: ["Python", "Pandas", "SQL", "Machine Learning", "Tableau", "AWS"],
      text: """
      Ingrid Valmont-Sato. Data scientist. A made-up CV for a test.

      Experience
      2020 to now, Meridian Grocers (invented): data scientist. Cleans and joins sales tables
      as dataframes in Python and writes the warehouse queries behind them in SQL. Trained
      gradient-boosted models that forecast weekly demand per store, cutting waste by a
      measured eleven percent. Publishes the results as dashboards in Tableau for the buying
      team. Runs the nightly training jobs on rented cloud machines from Amazon and keeps the
      model files in its object storage.
      2018 to 2020, Corvid Analytics (invented): analyst. Built monthly reports by hand, then
      replaced them with scripts.

      Education
      MSc Statistics, 2018, University of Eastmere (invented).

      Talks
      "Forecasting what people will eat", a meetup talk, 2022.

      Other
      Mentors two analysts, writes the team's weekly notes, and sets up checks that flag a model
      when its forecasts drift from what the stores actually sold. Explains results to buyers in plain words and tracks every
      assumption in a short written note.
      """
    },
    %{
      id: "ad-platform-engineer",
      kind: :ad,
      expected: ["Kubernetes", "Terraform", "AWS", "Linux", "GitHub Actions", "Grafana"],
      text: """
      Platform Engineer, Ostrander Systems (a made-up ad for a test).

      We run a payments product for small businesses and need a platform engineer to keep it
      fast and boring. You will own our clusters, our cloud accounts and the road from commit
      to production.

      You will
      - Operate our container orchestration platform and plan its upgrades.
      - Describe every cloud resource as code, never by hand, in HCL.
      - Run workloads on Amazon's cloud and keep the bill predictable.
      - Keep our build and deploy workflows, kept as YAML in the repository, fast and reliable.
      - Build dashboards and alerts so the team sees trouble before customers do.

      You have
      - Five years of operations or platform work.
      - Comfort on the command line of a server running a free Unix-like system.
      - A habit of writing things down.

      We offer a four day week, a hardware budget, and a quiet on-call rota shared by six people.
      """
    },
    %{
      id: "ad-mobile-developer",
      kind: :ad,
      expected: ["Flutter", "Dart", "Firebase", "REST API", "Git"],
      text: """
      Mobile Developer, Fennimore Health (a made-up ad for a test).

      Our habit-tracking app is used by clinics and their patients. We are looking for a mobile
      developer to ship the next two releases on phones and tablets.

      What you will do
      - Build screens and offline behaviour in Flutter, for both phone platforms from one
        codebase.
      - Sign users in and send push messages through Google's mobile backend service.
      - Talk to our REST endpoints and handle slow or failing networks gracefully.
      - Work in short branches and reviewed pull requests.

      What we are looking for
      - Two years building and releasing a mobile app.
      - Care for accessibility: large text, screen readers, good contrast.
      - Clear writing in release notes and tickets.

      We offer flexible hours, a learning budget and four weeks of leave.

      You will join a team of nine with two designers and a clinician who reviews every release.
      """
    },
    %{
      id: "ad-fullstack-node",
      kind: :ad,
      expected: ["TypeScript", "Node.js", "PostgreSQL", "GraphQL", "Docker", "React.js"],
      text: """
      Full-stack Engineer, Gilded Fern Market (a made-up ad for a test).

      Gilded Fern is a small marketplace for handmade goods. You will work across the whole
      product with a team of six, from the storefront to the database.

      Day to day
      - Build the storefront with React and keep it fast on poor connections.
      - Extend our server, a Node.js service written in a typed superset of JavaScript.
      - Expose data to the storefront through a query language where clients ask for exactly the
        fields they need, rather than fixed endpoints.
      - Design relational tables and write careful migrations for our PostgreSQL database.
      - Package services as container images so they run the same on a laptop and in production.

      You are
      - Happy to own a feature from idea to release.
      - Kind in code review.
      - Curious about how things fail.

      Seniority: mid to senior. Remote within two time zones of ours.
      """
    }
  ]

  @doc "The six documents as `%{id, kind, text, expected}`."
  def all, do: @documents

  @doc "The documents of one kind, `:cv` or `:ad`."
  def of_kind(kind), do: Enum.filter(@documents, &(&1.kind == kind))
end
