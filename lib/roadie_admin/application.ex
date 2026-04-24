defmodule RoadieAdmin.Application do
  use Application

  @impl true
  def start(_type, _args) do
    children =
      [
        {RoadieAdmin.RunStore, []},
        {Task.Supervisor, name: RoadieAdmin.TaskSupervisor}
      ] ++ maybe_server()

    Supervisor.start_link(children, strategy: :one_for_one, name: RoadieAdmin.Supervisor)
  end

  defp maybe_server do
    if Application.get_env(:roadie_admin, :start_server, true) do
      [{Bandit, plug: RoadieAdmin.Router, port: endpoint_port()}]
    else
      []
    end
  end

  defp endpoint_port do
    Application.fetch_env!(:roadie_admin, RoadieAdmin.Endpoint)[:port]
  end
end
