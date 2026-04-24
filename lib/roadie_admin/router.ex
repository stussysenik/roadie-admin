defmodule RoadieAdmin.Router do
  use Plug.Router

  plug Plug.Logger
  plug Plug.Parsers, parsers: [:urlencoded], pass: ["text/*"]
  plug :maybe_basic_auth
  plug :match
  plug :dispatch

  get "/" do
    config_result = RoadieAdmin.Config.load()

    html =
      RoadieAdmin.HTML.dashboard(%{
        config_path: RoadieAdmin.Config.path(),
        config_result: config_result,
        auth_mode: RoadieAdmin.Auth.mode_label(),
        run_store_path: RoadieAdmin.RunStore.path(),
        runs: RoadieAdmin.RunStore.list(),
        active_runs?: RoadieAdmin.RunStore.active_runs?()
      })

    conn
    |> put_resp_content_type("text/html")
    |> send_resp(200, html)
  end

  get "/runs/:id" do
    with {run_id, ""} <- Integer.parse(id),
         run when not is_nil(run) <- RoadieAdmin.RunStore.get(run_id) do
      html =
        RoadieAdmin.HTML.run_detail(%{
          run: run,
          auth_mode: RoadieAdmin.Auth.mode_label()
        })

      conn
      |> put_resp_content_type("text/html")
      |> send_resp(200, html)
    else
      _ ->
        conn
        |> put_resp_content_type("text/html")
        |> send_resp(404, RoadieAdmin.HTML.not_found())
    end
  end

  get "/healthz" do
    send_resp(conn, 200, "ok")
  end

  post "/actions/:workflow" do
    with {:ok, action} <- RoadieAdmin.Planner.parse_workflow(workflow),
         {:ok, config} <- RoadieAdmin.Config.load(),
         {:ok, plan} <- RoadieAdmin.Planner.plan(action, config, conn.params) do
      output = RoadieAdmin.Runner.render(plan)
      mode = if conn.params["mode"] == "execute", do: :execute, else: :preview
      status = if mode == :execute, do: :queued, else: :preview
      finished_at = if mode == :execute, do: nil, else: DateTime.utc_now()

      run =
        RoadieAdmin.RunStore.create(%{
          workflow: action,
          mode: mode,
          title: plan.title,
          summary: RoadieAdmin.Planner.workflow_summary(action),
          status: status,
          output: output,
          finished_at: finished_at
        })

      if mode == :execute do
        {:ok, _pid} = RoadieAdmin.Executor.start_async(run.id, plan)
      end

      conn
      |> put_resp_header("location", "/runs/#{run.id}")
      |> send_resp(302, "")
    else
      {:error, reason} ->
        send_resp(conn, 422, reason)
    end
  end

  match _ do
    conn
    |> put_resp_content_type("text/html")
    |> send_resp(404, RoadieAdmin.HTML.not_found())
  end

  defp maybe_basic_auth(conn, _opts) do
    credentials = RoadieAdmin.Auth.credentials()

    if credentials.username && credentials.password do
      Plug.BasicAuth.basic_auth(conn,
        username: credentials.username,
        password: credentials.password
      )
    else
      conn
    end
  end
end
