defmodule RoadieAdmin.RunStore do
  use GenServer

  @moduledoc false
  @max_runs 60

  def start_link(opts) do
    name = Keyword.get(opts, :name, __MODULE__)
    GenServer.start_link(__MODULE__, opts, name: name)
  end

  def create(attrs, server \\ __MODULE__) when is_map(attrs) do
    GenServer.call(server, {:create, attrs})
  end

  def list(server \\ __MODULE__) do
    GenServer.call(server, :list)
  end

  def get(id, server \\ __MODULE__) do
    GenServer.call(server, {:get, id})
  end

  def mark_running(id, server \\ __MODULE__) do
    GenServer.call(server, {:update, id, %{status: :running}})
  end

  def append_output(id, chunk, server \\ __MODULE__) do
    GenServer.call(server, {:append_output, id, chunk})
  end

  def mark_finished(id, status, server \\ __MODULE__) do
    GenServer.call(server, {:update, id, %{status: status, finished_at: DateTime.utc_now()}})
  end

  def active_runs?(server \\ __MODULE__) do
    server
    |> list()
    |> Enum.any?(&(&1.status in [:queued, :running]))
  end

  def path do
    Application.fetch_env!(:roadie_admin, :run_store_path)
  end

  @impl true
  def init(opts) do
    path = Keyword.get(opts, :path, path())
    {:ok, load_state(path)}
  end

  @impl true
  def handle_call({:create, attrs}, _from, state) do
    id = state.next_id
    now = DateTime.utc_now()

    run =
      %{
        id: id,
        workflow: attrs.workflow,
        mode: attrs.mode,
        title: attrs.title,
        summary: Map.get(attrs, :summary),
        status: attrs.status,
        output: attrs.output || "",
        inserted_at: now,
        finished_at: Map.get(attrs, :finished_at)
      }

    new_state =
      state
      |> Map.put(:next_id, id + 1)
      |> Map.put(:runs, [run | state.runs] |> Enum.take(@max_runs))
      |> persist!()

    {:reply, run, new_state}
  end

  def handle_call(:list, _from, state) do
    {:reply, state.runs, state}
  end

  def handle_call({:get, id}, _from, state) do
    run = Enum.find(state.runs, &(&1.id == id))
    {:reply, run, state}
  end

  def handle_call({:update, id, attrs}, _from, state) do
    {run, new_state} = update_run(state, id, fn run -> Map.merge(run, attrs) end)
    {:reply, run, persist!(new_state)}
  end

  def handle_call({:append_output, id, chunk}, _from, state) do
    {run, new_state} =
      update_run(state, id, fn run ->
        Map.update!(run, :output, fn current -> current <> chunk end)
      end)

    {:reply, run, persist!(new_state)}
  end

  defp update_run(state, id, updater) do
    {runs, matched?} =
      Enum.map_reduce(state.runs, false, fn run, acc ->
        if run.id == id do
          {updater.(run), true}
        else
          {run, acc}
        end
      end)

    run = if matched?, do: Enum.find(runs, &(&1.id == id)), else: nil
    {run, %{state | runs: runs}}
  end

  defp load_state(path) do
    case File.read(path) do
      {:ok, body} ->
        decode_state(body, path)

      {:error, :enoent} ->
        %{path: path, next_id: 1, runs: []}

      {:error, _reason} ->
        %{path: path, next_id: 1, runs: []}
    end
  end

  defp decode_state(body, path) do
    with {:ok, %{"next_id" => next_id, "runs" => runs}} <- Jason.decode(body) do
      %{
        path: path,
        next_id: next_id,
        runs: Enum.map(runs, &deserialize_run/1)
      }
    else
      _ -> %{path: path, next_id: 1, runs: []}
    end
  end

  defp deserialize_run(run) do
    %{
      id: run["id"],
      workflow:
        decode_atom(
          run["workflow"],
          ~w(doctor plan_all android_connect android_logs android_run ios_build ios_install)
        ),
      mode: decode_atom(run["mode"], ~w(preview execute)),
      title: run["title"],
      summary: run["summary"],
      status: decode_atom(run["status"], ~w(preview queued running succeeded failed)),
      output: run["output"] || "",
      inserted_at: decode_datetime!(run["inserted_at"]),
      finished_at: decode_datetime(run["finished_at"])
    }
  end

  defp decode_datetime(nil), do: nil
  defp decode_datetime(value), do: decode_datetime!(value)

  defp decode_datetime!(value) do
    {:ok, datetime, _offset} = DateTime.from_iso8601(value)
    datetime
  end

  defp decode_atom(value, allowed) do
    if value in allowed do
      String.to_atom(value)
    else
      String.to_atom(List.first(allowed))
    end
  end

  defp persist!(state) do
    File.mkdir_p!(Path.dirname(state.path))

    payload = %{
      "next_id" => state.next_id,
      "runs" => Enum.map(state.runs, &serialize_run/1)
    }

    File.write!(state.path, Jason.encode_to_iodata!(payload, pretty: true))
    state
  end

  defp serialize_run(run) do
    %{
      "id" => run.id,
      "workflow" => Atom.to_string(run.workflow),
      "mode" => Atom.to_string(run.mode),
      "title" => run.title,
      "summary" => run.summary,
      "status" => Atom.to_string(run.status),
      "output" => run.output,
      "inserted_at" => DateTime.to_iso8601(run.inserted_at),
      "finished_at" => encode_datetime(run.finished_at)
    }
  end

  defp encode_datetime(nil), do: nil
  defp encode_datetime(value), do: DateTime.to_iso8601(value)
end
