defmodule RoadieAdmin.Auth do
  @moduledoc false

  def credentials do
    config = Application.get_env(:roadie_admin, :basic_auth, %{})

    %{
      username: blank_to_nil(config[:username]),
      password: blank_to_nil(config[:password])
    }
  end

  def enabled? do
    %{username: username, password: password} = credentials()
    is_binary(username) and is_binary(password)
  end

  def mode_label do
    if enabled?(), do: "Protected", else: "Local mode"
  end

  defp blank_to_nil(nil), do: nil
  defp blank_to_nil(""), do: nil
  defp blank_to_nil(value), do: value
end
