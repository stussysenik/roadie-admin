defmodule RoadieAdmin.RouterTest do
  use ExUnit.Case, async: false

  import Plug.Conn
  import Plug.Test

  alias RoadieAdmin.Router

  setup do
    path =
      Path.join(System.tmp_dir!(), "roadie-config-#{System.unique_integer([:positive])}.json")

    source = File.read!("templates/roadie.example.json")
    File.write!(path, source)

    previous = Application.get_env(:roadie_admin, :roadie_config_path)
    Application.put_env(:roadie_admin, :roadie_config_path, path)

    on_exit(fn ->
      if previous do
        Application.put_env(:roadie_admin, :roadie_config_path, previous)
      end

      File.rm_rf(path)
    end)

    :ok
  end

  test "dashboard renders and preview action creates a run" do
    conn = conn(:get, "/") |> Router.call([])

    assert conn.status == 200
    assert conn.resp_body =~ "Roadie Admin"
    assert conn.resp_body =~ "Run Ledger"

    action_conn =
      conn(:post, "/actions/doctor", "mode=preview")
      |> put_req_header("content-type", "application/x-www-form-urlencoded")
      |> Router.call([])

    assert action_conn.status == 302
    assert get_resp_header(action_conn, "location") |> hd() =~ "/runs/"
  end
end
