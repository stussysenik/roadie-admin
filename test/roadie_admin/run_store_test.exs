defmodule RoadieAdmin.RunStoreTest do
  use ExUnit.Case, async: true

  alias RoadieAdmin.RunStore

  test "persists runs and restores them from disk" do
    path =
      Path.join(System.tmp_dir!(), "roadie-run-store-#{System.unique_integer([:positive])}.json")

    name = :"run_store_#{System.unique_integer([:positive])}"
    {:ok, pid} = RunStore.start_link(name: name, path: path)
    on_exit(fn -> Process.exit(pid, :shutdown) end)

    run =
      RunStore.create(
        %{
          workflow: :doctor,
          mode: :preview,
          title: "Doctor",
          summary: "Check host reachability",
          status: :preview,
          output: "# Doctor"
        },
        name
      )

    RunStore.append_output(run.id, "\npreview complete\n", name)
    RunStore.mark_finished(run.id, :succeeded, name)

    reloaded_name = :"run_store_#{System.unique_integer([:positive])}"
    {:ok, reloaded_pid} = RunStore.start_link(name: reloaded_name, path: path)
    on_exit(fn -> Process.exit(reloaded_pid, :shutdown) end)

    restored = RunStore.get(run.id, reloaded_name)

    assert restored.workflow == :doctor
    assert restored.status == :succeeded
    assert restored.output =~ "preview complete"
    assert restored.finished_at
  end
end
