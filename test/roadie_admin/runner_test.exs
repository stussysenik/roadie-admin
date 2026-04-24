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
end
