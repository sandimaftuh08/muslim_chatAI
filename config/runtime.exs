import Config

# Load local .env in dev/test if present (without overriding existing OS env vars)
if config_env() in [:dev, :test] and File.exists?(".env") do
  for line <- File.stream!(".env") do
    trimmed = String.trim(line)

    if trimmed != "" and not String.starts_with?(trimmed, "#") do
      case String.split(trimmed, "=", parts: 2) do
        [key, val] ->
          key = String.trim(key)
          val = val |> String.trim() |> String.trim("\"") |> String.trim("'")
          if System.get_env(key) == nil and key != "", do: System.put_env(key, val)

        _ ->
          :ok
      end
    end
  end
end

if System.get_env("PHX_SERVER") do
  config :muslim_chat, MuslimChatWeb.Endpoint, server: true
end

config :muslim_chat, MuslimChatWeb.Endpoint,
  http: [port: String.to_integer(System.get_env("PORT", "4000"))]

# AI Provider configuration (Gemini API key & model via environment variables)
config :muslim_chat, :ai,
  provider: MuslimChat.AI.Gemini,
  gemini_api_key: System.get_env("GEMINI_API_KEY"),
  gemini_model: System.get_env("GEMINI_MODEL") || "gemini-2.5-flash",
  max_message_length: String.to_integer(System.get_env("AI_MAX_MESSAGE_LENGTH") || "4000"),
  request_timeout_ms: String.to_integer(System.get_env("AI_TIMEOUT_MS") || "30000")

if config_env() == :dev do
  config :muslim_chat, MuslimChatWeb.Endpoint,
    live_reload: [
      web_console_logger: true,
      patterns: [
        ~r"priv/static/(?!uploads/).*\.(js|css|png|jpeg|jpg|gif|svg)$"E,
        ~r"priv/gettext/.*\.po$"E,
        ~r"lib/muslim_chat_web/router\.ex$"E,
        ~r"lib/muslim_chat_web/(controllers|live|components)/.*\.(ex|heex)$"E
      ]
    ]
end

if config_env() == :prod do
  database_url =
    System.get_env("DATABASE_URL") ||
      raise """
      environment variable DATABASE_URL is missing.
      For example: ecto://USER:PASS@HOST/DATABASE
      """

  maybe_ipv6 = if System.get_env("ECTO_IPV6") in ~w(true 1), do: [:inet6], else: []

  config :muslim_chat, MuslimChat.Repo,
    url: database_url,
    pool_size: String.to_integer(System.get_env("POOL_SIZE") || "10"),
    socket_options: maybe_ipv6

  secret_key_base =
    System.get_env("SECRET_KEY_BASE") ||
      raise """
      environment variable SECRET_KEY_BASE is missing.
      You can generate one by calling: mix phx.gen.secret
      """

  host = System.get_env("PHX_HOST") || "example.com"

  config :muslim_chat, :dns_cluster_query, System.get_env("DNS_CLUSTER_QUERY")

  config :muslim_chat, MuslimChatWeb.Endpoint,
    url: [host: host, port: 443, scheme: "https"],
    http: [
      ip: {0, 0, 0, 0, 0, 0, 0, 0}
    ],
    secret_key_base: secret_key_base
end
