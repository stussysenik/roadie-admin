#!/bin/sh
set -eu

mix deps.get
mix test
sh -n scripts/start-roadie.sh
sh -n scripts/roadie-workflow.sh
sh -n scripts/sync-roadie.sh
sh -n scripts/smoke-headless.sh
./scripts/roadie-workflow.sh preview doctor templates/roadie.example.json >/dev/null
./scripts/smoke-headless.sh templates/roadie.example.json >/dev/null
ROADIE_CONFIG=templates/roadie.example.json mix run -e '
  {:ok, config} = RoadieAdmin.Config.load(System.get_env("ROADIE_CONFIG"))
  {:ok, plan} = RoadieAdmin.Planner.plan(:plan_all, config, %{})
  IO.puts(RoadieAdmin.Runner.render(plan))
' >/dev/null
openspec validate --all --strict --no-interactive
