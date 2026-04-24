defmodule RoadieAdmin.Runner do
  @moduledoc false

  def run(plan, on_chunk \\ fn _chunk -> :ok end) when is_function(on_chunk, 1) do
    Enum.reduce_while(plan.steps, {:ok, []}, fn step, {:ok, chunks} ->
      command = concrete_command(step)
      header = format_step_header(step, command)
      on_chunk.(header)

      case execute(command, on_chunk) do
        {:ok, output} ->
          {:cont, {:ok, [output, header | chunks]}}

        {:error, output} ->
          {:halt, {:error, IO.iodata_to_binary(Enum.reverse([output, header | chunks]))}}
      end
    end)
    |> case do
      {:ok, chunks} -> {:ok, IO.iodata_to_binary(Enum.reverse(chunks))}
      {:error, output} -> {:error, output}
    end
  end

  def render(plan) do
    header =
      if plan.mutating or plan.title == "Doctor" or plan.title == "Full Preview" do
        ["# #{plan.title}", "Preview mode. Submit execute to run this plan."]
      else
        ["# #{plan.title}"]
      end

    lines =
      Enum.with_index(plan.steps, 1)
      |> Enum.flat_map(fn {step, index} ->
        ["", "#{index}. #{step.title}", concrete_command(step) |> Enum.join(" ")]
      end)

    Enum.join(header ++ lines, "\n")
  end

  defp execute([program | args], on_chunk) do
    case System.find_executable(program) do
      nil ->
        {:error, "missing executable: #{program}\n"}

      executable ->
        port =
          Port.open({:spawn_executable, executable}, [
            :binary,
            :exit_status,
            :hide,
            :use_stdio,
            :stderr_to_stdout,
            args: args
          ])

        collect_output(port, on_chunk, [])
    end
  end

  def concrete_command(%{type: :local, command: command}), do: command

  def concrete_command(%{
        type: :remote,
        ssh_target: ssh_target,
        ssh_options: ssh_options,
        command: command
      }) do
    ["ssh" | ssh_options] ++ [ssh_target, "bash -lc #{RoadieAdmin.Planner.shell_quote(command)}"]
  end

  defp collect_output(port, on_chunk, chunks) do
    receive do
      {^port, {:data, data}} ->
        on_chunk.(data)
        collect_output(port, on_chunk, [data | chunks])

      {^port, {:exit_status, 0}} ->
        {:ok, IO.iodata_to_binary(Enum.reverse(chunks))}

      {^port, {:exit_status, _status}} ->
        {:error, IO.iodata_to_binary(Enum.reverse(chunks))}
    end
  end

  defp format_step_header(step, command) do
    [
      "\n\n== ",
      step.title,
      " ==\n$ ",
      Enum.join(command, " "),
      "\n"
    ]
    |> IO.iodata_to_binary()
  end
end
