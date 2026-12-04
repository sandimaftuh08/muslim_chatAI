import Config

config :muslim_chat, MuslimChatWeb.Endpoint,
  cache_static_manifest: "priv/static/cache_manifest.json"

config :muslim_chat, MuslimChatWeb.Endpoint,
  force_ssl: [
    rewrite_on: [:x_forwarded_proto],
    exclude: [
      hosts: ["localhost", "127.0.0.1"]
    ]
  ]

# Configure Swoosh API Client
config :swoosh, api_client: Swoosh.ApiClient.Req

# Disable Swoosh Local Memory Storage
config :swoosh, local: false

# Do not print debug messages in production
config :logger, level: :info
