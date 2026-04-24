defmodule RoadieAdmin.Executor do
  @moduledoc false

  def start_async(id, plan) do
    Task.Supervisor.start_child(RoadieAdmin.TaskSupervisor, fn ->
      RoadieAdmin.RunStore.mark_running(id)
      RoadieAdmin.RunStore.append_output(id, "\n\n== execution ==\n")

      case RoadieAdmin.Runner.run(plan, fn chunk ->
             RoadieAdmin.RunStore.append_output(id, chunk)
           end) do
        {:ok, _output} ->
          RoadieAdmin.RunStore.append_output(id, "\n\n== result ==\ncompleted successfully\n")
          RoadieAdmin.RunStore.mark_finished(id, :succeeded)

        {:error, _output} ->
          RoadieAdmin.RunStore.append_output(id, "\n\n== result ==\ncommand failed\n")
          RoadieAdmin.RunStore.mark_finished(id, :failed)
      end
    end)
  end
end
