import Config

# Configure your database
config :muslim_chat, MuslimChat.Repo,
  username: "postgres",
  password: "PasswordBaruKu123",
  hostname: "127.0.0.1",
  database: "muslim_chat_dev",
  stacktrace: true,
  show_sensitive_data_on_connection_error: true,
  pool_size: 10

# For development, we disable any cache and enable
# debugging and code reloading.
config :muslim_chat, MuslimChatWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}],
  check_origin: false,
  code_reloader: true,
  debug_errors: true,
  secret_key_base: "7Ayg+iY1BaXGyXy43+B57QQsayCqF5rGaL5gvSJqHkdntXAg5JQLJ5E+SELBqrvn",
  watchers: [
    esbuild: {Esbuild, :install_and_run, [:muslim_chat, ~w(--sourcemap=inline --watch)]},
    tailwind: {Tailwind, :install_and_run, [:muslim_chat, ~w(--watch)]}
  ]

# Enable dev routes for dashboard and mailbox
config :muslim_chat, dev_routes: true

# Do not include metadata nor timestamps in development logs
config :logger, :default_formatter, format: "[$level] $message\n"

# Set a higher stacktrace during development. Avoid configuring such
# in production as building large stacktraces may be expensive.
config :phoenix, :stacktrace_depth, 20

# Initialize plugs at runtime for faster development compilation
config :phoenix, :plug_init_mode, :runtime

config :phoenix_live_view,
  debug_heex_annotations: true,
  debug_attributes: true,
  enable_expensive_runtime_checks: true

# Disable swoosh api client as it is only required for production adapters.
config :swoosh, :api_client, false
