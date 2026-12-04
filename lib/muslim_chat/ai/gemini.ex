defmodule MuslimChat.AI.Gemini do
  @moduledoc """
  Klien Google Gemini API menggunakan library `Req`.
  API key dan nama model diambil dari konfigurasi runtime (environment variable).
  Tidak pernah menyimpan atau mencatat API key ke log maupun browser.
  """

  @behaviour MuslimChat.AI.Provider

  require Logger

  @base_url "https://generativelanguage.googleapis.com/v1beta"

  @impl true
  def generate_response(messages, opts \\ []) do
    config = Application.get_env(:muslim_chat, :ai, [])
    api_key = Keyword.get(opts, :api_key) || Keyword.get(config, :gemini_api_key)
    model = Keyword.get(opts, :model) || Keyword.get(config, :gemini_model) || "gemini-2.5-flash"

    timeout_ms =
      Keyword.get(opts, :timeout_ms) || Keyword.get(config, :request_timeout_ms) || 30_000

    system_prompt = Keyword.get(opts, :system_prompt)
    req_options = Keyword.get(opts, :req_options, [])

    if blank?(api_key) do
      {:error, :missing_api_key}
    else
      url = "#{@base_url}/models/#{URI.encode(model)}:generateContent"
      payload = build_payload(messages, system_prompt)

      req_opts =
        [
          url: url,
          headers: [
            {"x-goog-api-key", api_key},
            {"content-type", "application/json"}
          ],
          json: payload,
          receive_timeout: timeout_ms,
          retry: false
        ]
        |> Keyword.merge(req_options)

      case Req.post(req_opts) do
        {:ok, %Req.Response{status: 200, body: body}} ->
          parse_response(body, model)

        {:ok, %Req.Response{status: 429}} ->
          {:error, :rate_limited}

        {:ok, %Req.Response{status: status}} when status in [401, 403] ->
          Logger.warning("Gemini API authentication rejected with status=#{status}")
          {:error, :invalid_api_key}

        {:ok, %Req.Response{status: 404}} ->
          {:error, :model_not_found}

        {:ok, %Req.Response{status: status, body: body}} ->
          Logger.warning(
            "Gemini API error status=#{status} detail=#{extract_error_message(body)}"
          )

          {:error, {:api_error, status}}

        {:error, %Req.TransportError{reason: :timeout}} ->
          {:error, :timeout}

        {:error, reason} ->
          Logger.warning("Gemini API transport error: #{inspect(reason)}")
          {:error, :network_error}
      end
    end
  end

  defp build_payload(messages, system_prompt) do
    contents =
      messages
      |> Enum.reject(&(&1.role == "system"))
      |> Enum.map(fn msg ->
        gemini_role = if msg.role == "assistant", do: "model", else: "user"

        %{
          "role" => gemini_role,
          "parts" => [%{"text" => msg.content}]
        }
      end)

    base = %{
      "contents" => contents,
      "generationConfig" => %{
        "temperature" => 0.3,
        "topP" => 0.9,
        "maxOutputTokens" => 2048
      }
    }

    if blank?(system_prompt) do
      base
    else
      Map.put(base, "systemInstruction", %{
        "parts" => [%{"text" => system_prompt}]
      })
    end
  end

  defp parse_response(%{"candidates" => [%{"content" => %{"parts" => parts}} | _]} = body, model)
       when is_list(parts) do
    text =
      parts
      |> Enum.map_join("", fn
        %{"text" => t} when is_binary(t) -> t
        _ -> ""
      end)
      |> String.trim()

    if text == "" do
      {:error, :empty_response}
    else
      usage = Map.get(body, "usageMetadata", %{})
      {:ok, %{content: text, model: model, usage: usage}}
    end
  end

  defp parse_response(%{"candidates" => [%{"finishReason" => "SAFETY"} | _]}, _model) do
    {:error, :safety_blocked}
  end

  defp parse_response(_body, _model) do
    {:error, :invalid_response}
  end

  defp extract_error_message(%{"error" => %{"message" => msg}}) when is_binary(msg), do: msg
  defp extract_error_message(_), do: "unknown"

  defp blank?(nil), do: true
  defp blank?(str) when is_binary(str), do: String.trim(str) == ""
  defp blank?(_), do: false
end
