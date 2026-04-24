defmodule RoadieAdmin.PlannerTest do
  use ExUnit.Case, async: true

  alias RoadieAdmin.Planner

  @config %{
    "sshOptions" => ["-o", "BatchMode=yes"],
    "builder" => %{
      "sshTarget" => "mac-build",
      "projectPath" => "~/src/my_flutter_app"
    },
    "android" => %{
      "deviceIP" => "192.168.43.12",
      "adbPort" => 42073,
      "flutterTarget" => "lib/main.dart",
      "flutterFlavor" => "dev"
    },
    "ios" => %{
      "buildMode" => "app",
      "installer" => %{
        "sshTarget" => "road-thinkpad",
        "artifactDestinationPath" => "~/Desktop/Runner.app"
      }
    }
  }

  test "android run includes adb connect and flutter run" do
    {:ok, plan} = Planner.plan(:android_run, @config, %{})
    [step] = plan.steps

    assert step.ssh_target == "mac-build"
    assert step.command =~ "'adb' 'connect' '192.168.43.12:42073'"

    assert step.command =~
             "'flutter' 'run' '-d' '192.168.43.12:42073' '--target' 'lib/main.dart' '--flavor' 'dev'"
  end

  test "ios install copies artifact and installs remotely" do
    {:ok, plan} = Planner.plan(:ios_install, @config, %{})
    [copy_step, install_step] = plan.steps

    assert copy_step.command == [
             "scp",
             "-r",
             "-o",
             "BatchMode=yes",
             "mac-build:~/src/my_flutter_app/build/ios/iphoneos/Runner.app",
             "road-thinkpad:~/Desktop/Runner.app"
           ]

    assert install_step.ssh_target == "road-thinkpad"
    assert install_step.command == "'ideviceinstaller' '-i' '~/Desktop/Runner.app'"
  end
end
