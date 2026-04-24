defmodule RoadieAdmin.Planner do
  @moduledoc false

  def plan(:doctor, config, _params) do
    steps =
      [
        remote_step(
          "Check builder SSH access and adb",
          builder_target(config),
          ssh_options(config),
          builder_checks(config)
        )
      ] ++ installer_check(config)

    {:ok, %{title: "Doctor", mutating: false, steps: steps}}
  end

  def plan(:plan_all, config, params) do
    with {:ok, doctor} <- plan(:doctor, config, params) do
      mode = build_mode(config, params)

      steps =
        doctor.steps ++
          maybe_steps(config["android"], fn ->
            {:ok, connect} = plan(:android_connect, config, params)
            connect.steps
          end) ++
          maybe_steps(project_path(config) && config["android"], fn ->
            {:ok, run} = plan(:android_run, config, params)
            run.steps
          end) ++
          maybe_steps(project_path(config) && config["ios"], fn ->
            {:ok, build} = plan(:ios_build, config, %{"ios_mode" => mode})
            build.steps
          end) ++
          maybe_steps(project_path(config) && get_in(config, ["ios", "installer"]), fn ->
            {:ok, install} = plan(:ios_install, config, %{"ios_mode" => mode})
            install.steps
          end)

      {:ok, %{title: "Full Preview", mutating: false, steps: steps}}
    end
  end

  def plan(:android_connect, config, _params) do
    with {:ok, android} <- fetch(config, "android") do
      {:ok,
       %{
         title: "Android Connect",
         mutating: true,
         steps: [
           remote_step(
             "Connect remote builder adb to Android device",
             builder_target(config),
             ssh_options(config),
             Enum.join(
               [join(["adb", "connect", android_serial(android)]), join(["adb", "devices"])],
               " && "
             )
           )
         ]
       }}
    end
  end

  def plan(:android_logs, config, _params) do
    with {:ok, android} <- fetch(config, "android") do
      {:ok,
       %{
         title: "Android Logs",
         mutating: true,
         steps: [
           remote_step(
             "Open remote Android logcat session",
             builder_target(config),
             ssh_options(config),
             Enum.join(
               [join(["adb", "connect", android_serial(android)]), join(["adb", "logcat"])],
               " && "
             )
           )
         ]
       }}
    end
  end

  def plan(:android_run, config, _params) do
    with {:ok, android} <- fetch(config, "android"),
         {:ok, project_path} <- require_project_path(config, "android runs") do
      flutter =
        ["flutter", "run", "-d", android_serial(android)] ++
          maybe_arg("--target", android["flutterTarget"]) ++
          maybe_arg("--flavor", android["flutterFlavor"])

      {:ok,
       %{
         title: "Android Live Run",
         mutating: true,
         steps: [
           remote_step(
             "Connect adb and run Flutter on the remote builder",
             builder_target(config),
             ssh_options(config),
             Enum.join(
               [
                 "cd #{shell_quote(project_path)}",
                 join(["adb", "connect", android_serial(android)]),
                 join(flutter)
               ],
               " && "
             )
           )
         ]
       }}
    end
  end

  def plan(:ios_build, config, params) do
    with {:ok, ios} <- fetch(config, "ios"),
         {:ok, project_path} <- require_project_path(config, "iOS builds") do
      mode = build_mode(config, params)

      {build_command, artifact_hint} =
        case mode do
          "ipa" -> {["flutter", "build", "ipa", "--debug"], "build/ios/ipa/Runner.ipa"}
          _ -> {["flutter", "build", "ios", "--debug"], "build/ios/iphoneos/Runner.app"}
        end

      {:ok,
       %{
         title: "iOS Build",
         mutating: true,
         steps: [
           remote_step(
             "Build iOS artifact on the remote builder",
             builder_target(config),
             ssh_options(config),
             Enum.join(
               [
                 "cd #{shell_quote(project_path)}",
                 ios_build_command(build_command, ios),
                 join(["printf", "%s\\n", artifact_hint])
               ],
               " && "
             )
           )
         ]
       }}
    end
  end

  def plan(:ios_install, config, params) do
    with {:ok, ios} <- fetch(config, "ios"),
         {:ok, installer} <- fetch(ios, "installer"),
         {:ok, project_path} <- require_project_path(config, "iOS install handoff") do
      mode = build_mode(config, params)
      source = artifact_source_path(project_path, mode)

      {:ok,
       %{
         title: "iOS Install",
         mutating: true,
         steps: [
           %{
             type: :local,
             title: "Copy the built artifact from builder to installer",
             command:
               ["scp", "-r"] ++
                 ssh_options(config) ++
                 [
                   "#{builder_target(config)}:#{source}",
                   "#{installer["sshTarget"]}:#{installer["artifactDestinationPath"]}"
                 ]
           },
           remote_step(
             "Install the copied artifact on the road machine",
             installer["sshTarget"],
             ssh_options(config),
             join(["ideviceinstaller", "-i", installer["artifactDestinationPath"]])
           )
         ]
       }}
    end
  end

  def workflow_label(:doctor), do: "Doctor"
  def workflow_label(:plan_all), do: "Plan All"
  def workflow_label(:android_connect), do: "Android Connect"
  def workflow_label(:android_logs), do: "Android Logs"
  def workflow_label(:android_run), do: "Android Run"
  def workflow_label(:ios_build), do: "iOS Build"
  def workflow_label(:ios_install), do: "iOS Install"

  def workflow_summary(:doctor),
    do: "Verify the reachable tools and installer hosts before spending time on a build."

  def workflow_summary(:plan_all),
    do: "Preview the entire path from doctor checks through build and install handoff."

  def workflow_summary(:android_connect),
    do: "Pair the builder with the Android device over wireless adb."

  def workflow_summary(:android_logs),
    do: "Open remote logcat from the builder against the configured Android device."

  def workflow_summary(:android_run),
    do: "Run Flutter on the builder and stream the session back into the console."

  def workflow_summary(:ios_build),
    do:
      "Build the iOS artifact on the Mac and stream readable Xcode output back into the run log."

  def workflow_summary(:ios_install),
    do: "Copy the built artifact across hosts and install it on the attached iPhone."

  def available_workflows do
    [:doctor, :plan_all, :android_connect, :android_logs, :android_run, :ios_build, :ios_install]
  end

  def parse_workflow(workflow) do
    case workflow do
      "doctor" -> {:ok, :doctor}
      "plan_all" -> {:ok, :plan_all}
      "android_connect" -> {:ok, :android_connect}
      "android_logs" -> {:ok, :android_logs}
      "android_run" -> {:ok, :android_run}
      "ios_build" -> {:ok, :ios_build}
      "ios_install" -> {:ok, :ios_install}
      _ -> {:error, "unknown workflow"}
    end
  end

  defp installer_check(config) do
    if installer = get_in(config, ["ios", "installer"]) do
      [
        remote_step(
          "Check installer host for ideviceinstaller",
          installer["sshTarget"],
          ssh_options(config),
          join(["command", "-v", "ideviceinstaller"])
        )
      ]
    else
      []
    end
  end

  defp remote_step(title, ssh_target, ssh_options, command) do
    %{
      type: :remote,
      title: title,
      ssh_target: ssh_target,
      ssh_options: ssh_options,
      command: command
    }
  end

  defp builder_target(config), do: get_in(config, ["builder", "sshTarget"])
  defp ssh_options(config), do: config["sshOptions"] || []
  defp project_path(config), do: get_in(config, ["builder", "projectPath"])

  defp builder_checks(config) do
    (["adb", "flutter"] ++ maybe_ios_checks(config))
    |> Enum.map(&join(["command", "-v", &1]))
    |> Enum.join(" && ")
  end

  defp maybe_ios_checks(config) do
    case config["ios"] do
      nil -> []
      ios -> ["xcodebuild"] ++ maybe_ios_formatter_check(ios)
    end
  end

  defp maybe_ios_formatter_check(%{"logFormatter" => "xcbeautify"}), do: ["xcbeautify"]
  defp maybe_ios_formatter_check(_ios), do: []

  defp require_project_path(config, capability) do
    case project_path(config) do
      nil -> {:error, "builder.projectPath is required for #{capability}"}
      "" -> {:error, "builder.projectPath is required for #{capability}"}
      value -> {:ok, value}
    end
  end

  defp fetch(map, key) do
    case Map.get(map, key) do
      nil -> {:error, "#{key} config is missing"}
      value -> {:ok, value}
    end
  end

  defp maybe_arg(_flag, nil), do: []
  defp maybe_arg(_flag, ""), do: []
  defp maybe_arg(flag, value), do: [flag, value]

  defp android_serial(android), do: "#{android["deviceIP"]}:#{android["adbPort"]}"

  defp maybe_steps(nil, _fun), do: []
  defp maybe_steps(false, _fun), do: []
  defp maybe_steps(_, fun), do: fun.()

  defp build_mode(config, params) do
    params["ios_mode"] || get_in(config, ["ios", "buildMode"]) || "app"
  end

  defp ios_build_command(build_command, %{"logFormatter" => "xcbeautify"}) do
    "set -o pipefail && #{join(build_command)} 2>&1 | xcbeautify"
  end

  defp ios_build_command(build_command, _ios), do: join(build_command)

  defp artifact_source_path(project_path, mode) do
    case mode do
      "ipa" -> "#{project_path}/build/ios/ipa/Runner.ipa"
      _ -> "#{project_path}/build/ios/iphoneos/Runner.app"
    end
  end

  def join(args) do
    Enum.map_join(args, " ", &shell_quote/1)
  end

  def shell_quote(value) do
    "'" <> String.replace(to_string(value), "'", "'\"'\"'") <> "'"
  end
end
