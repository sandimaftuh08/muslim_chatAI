defmodule MuslimChat.AI.GeminiTest do
  use ExUnit.Case, async: true

  alias MuslimChat.AI.Gemini

  describe "generate_response/2 with Req.Test stub" do
    test "parses successful Gemini response" do
      Req.Test.stub(MuslimChat.GeminiSuccessStub, fn conn ->
        Req.Test.json(conn, %{
          "candidates" => [
            %{
              "content" => %{
                "parts" => [%{"text" => "**Jawaban:**\nIni adalah jawaban uji.\n[REF_IDS: 1]"}]
              }
            }
          ],
          "usageMetadata" => %{"totalTokenCount" => 42}
        })
      end)

      messages = [%{role: "user", content: "Apa arti ihsan?"}]

      assert {:ok, %{content: content, model: "gemini-test-model", usage: usage}} =
               Gemini.generate_response(messages,
                 api_key: "test-dummy-key",
                 model: "gemini-test-model",
                 system_prompt: "Instruksi uji",
                 req_options: [plug: {Req.Test, MuslimChat.GeminiSuccessStub}]
               )

      assert content =~ "Ini adalah jawaban uji."
      assert usage["totalTokenCount"] == 42
    end

    test "returns :missing_api_key when api_key is nil or empty" do
      assert {:error, :missing_api_key} =
               Gemini.generate_response([%{role: "user", content: "Halo"}], api_key: "")
    end

    test "handles 429 rate limit" do
      Req.Test.stub(MuslimChat.GeminiRateLimitStub, fn conn ->
        Plug.Conn.send_resp(conn, 429, ~s({"error":{"message":"Quota exceeded"}}))
      end)

      assert {:error, :rate_limited} =
               Gemini.generate_response([%{role: "user", content: "Halo"}],
                 api_key: "test-key",
                 req_options: [plug: {Req.Test, MuslimChat.GeminiRateLimitStub}]
               )
    end

    test "handles 401/403 invalid api key" do
      Req.Test.stub(MuslimChat.GeminiAuthStub, fn conn ->
        Plug.Conn.send_resp(conn, 403, ~s({"error":{"message":"API key not valid"}}))
      end)

      assert {:error, :invalid_api_key} =
               Gemini.generate_response([%{role: "user", content: "Halo"}],
                 api_key: "bad-key",
                 req_options: [plug: {Req.Test, MuslimChat.GeminiAuthStub}]
               )
    end

    test "handles 404 model not found" do
      Req.Test.stub(MuslimChat.GeminiModelStub, fn conn ->
        Plug.Conn.send_resp(conn, 404, ~s({"error":{"message":"Model not found"}}))
      end)

      assert {:error, :model_not_found} =
               Gemini.generate_response([%{role: "user", content: "Halo"}],
                 api_key: "test-key",
                 model: "unknown-model",
                 req_options: [plug: {Req.Test, MuslimChat.GeminiModelStub}]
               )
    end

    test "handles safety blocked and malformed responses" do
      Req.Test.stub(MuslimChat.GeminiSafetyStub, fn conn ->
        Req.Test.json(conn, %{"candidates" => [%{"finishReason" => "SAFETY"}]})
      end)

      assert {:error, :safety_blocked} =
               Gemini.generate_response([%{role: "user", content: "Halo"}],
                 api_key: "test-key",
                 req_options: [plug: {Req.Test, MuslimChat.GeminiSafetyStub}]
               )

      Req.Test.stub(MuslimChat.GeminiInvalidStub, fn conn ->
        Req.Test.json(conn, %{"unexpected" => true})
      end)

      assert {:error, :invalid_response} =
               Gemini.generate_response([%{role: "user", content: "Halo"}],
                 api_key: "test-key",
                 req_options: [plug: {Req.Test, MuslimChat.GeminiInvalidStub}]
               )
    end

    test "handles timeout and transport errors" do
      Req.Test.stub(MuslimChat.GeminiTimeoutStub, fn conn ->
        Req.Test.transport_error(conn, :timeout)
      end)

      assert {:error, :timeout} =
               Gemini.generate_response([%{role: "user", content: "Halo"}],
                 api_key: "test-key",
                 req_options: [plug: {Req.Test, MuslimChat.GeminiTimeoutStub}]
               )
    end
  end
end
