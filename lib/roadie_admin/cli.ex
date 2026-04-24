defmodule RoadieAdmin.CLI do
  @moduledoc false

  def main do
    case System.argv() do
      [mode, workflow | rest] ->
        run(mode, workflow, rest)

      _ ->
        usage()
    end
  end

  defp run(mode, workflow, rest) do
    with {:ok, run_mode} <- parse_mode(mode),
         {:ok, action} <- RoadieAdmin.Planner.parse_workflow(workflow),
         {config_path, params} <- parse_rest(rest),
         {:ok, config} <- RoadieAdmin.Config.load(config_path),
         {:ok, plan} <- RoadieAdmin.Planner.plan(action, config, params) do
      IO.puts(RoadieAdmin.Runner.render(plan))

      if run_mode == :execute and plan.mutating do
        case RoadieAdmin.Runner.run(plan) do
          {:ok, output} ->
            IO.puts(output)

          {:error, output} ->
            IO.puts(output)
            System.halt(1)
        end
      end
    else
      {:error, reason} ->
        IO.puts(:stderr, "error: #{reason}")
        usage(1)
    end
  end

  defp parse_mode("preview"), do: {:ok, :preview}
  defp parse_mode("execute"), do: {:ok, :execute}
  defp parse_mode(_), do: {:error, "mode must be preview or execute"}

  defp parse_rest([]), do: {"roadie.json", %{}}

  defp parse_rest([config_path]), do: {config_path, %{}}

  defp parse_rest([config_path, ios_mode]), do: {config_path, %{"ios_mode" => ios_mode}}

  defp parse_rest(_), do: {"roadie.json", %{}}

  defp usage(status \\ 0) do
    IO.puts("""
    Usage:
      mix run -e 'RoadieAdmin.CLI.main()' -- preview doctor [config]
      mix run -e 'RoadieAdmin.CLI.main()' -- preview android_run [config]
      mix run -e 'RoadieAdmin.CLI.main()' -- execute android_connect [config]
      mix run -e 'RoadieAdmin.CLI.main()' -- preview ios_build [config] [app|ipa]
      mix run -e 'RoadieAdmin.CLI.main()' -- execute ios_install [config] [app|ipa]
    """)

    System.halt(status)
  end
end
