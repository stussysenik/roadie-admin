import Config

config :roadie_admin, RoadieAdmin.Endpoint,
  host: System.get_env("ROADIE_HOST") || "127.0.0.1",
  port: String.to_integer(System.get_env("PORT") || "4000")

config :roadie_admin, :roadie_config_path, System.get_env("ROADIE_CONFIG") || "roadie.json"

config :roadie_admin,
       :run_store_path,
       System.get_env("ROADIE_RUN_STORE") || "var/roadie-runs.json"

config :roadie_admin, :basic_auth,
  username: System.get_env("ROADIE_ADMIN_USERNAME"),
  password: System.get_env("ROADIE_ADMIN_PASSWORD")

config :roadie_admin, :start_server, true

import_config "#{config_env()}.exs"
