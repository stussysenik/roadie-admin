defmodule RoadieAdmin.RunnerTest do
  use ExUnit.Case, async: true

  alias RoadieAdmin.Runner

  test "streams output chunks while running a local command" do
    parent = self()

    plan = %{
      title: "Echo",
      mutating: true,
      steps: [
        %{
          type: :local,
          title: "Print hello",
          command: ["sh", "-c", "printf hello"]
        }
      ]
    }

    assert {:ok, output} =
             Runner.run(plan, fn chunk ->
               send(parent, {:chunk, chunk})
             end)

    assert output =~ "hello"
    assert_received {:chunk, chunk}
    assert chunk =~ "Print hello" or chunk =~ "hello"
  end

  test "renders remote commands through bash for pipefail-safe plans" do
    command =
      Runner.concrete_command(%{
        type: :remote,
        title: "Remote",
        ssh_target: "mac-build",
        ssh_options: ["-o", "BatchMode=yes"],
        command: "set -o pipefail && printf ok"
      })

    assert command == [
             "ssh",
             "-o",
             "BatchMode=yes",
             "mac-build",
             "bash -lc 'set -o pipefail && printf ok'"
           ]
  end
end
