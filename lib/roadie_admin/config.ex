defmodule RoadieAdmin.Config do
  @moduledoc false

  def load(path \\ path()) do
    with {:ok, body} <- File.read(path),
         {:ok, config} <- Jason.decode(body) do
      {:ok, config}
    else
      {:error, %Jason.DecodeError{} = error} ->
        {:error, "invalid JSON config: #{Exception.message(error)}"}

      {:error, reason} ->
        {:error, "unable to load config #{path}: #{inspect(reason)}"}
    end
  end

  def path do
    Application.fetch_env!(:roadie_admin, :roadie_config_path)
  end
end
