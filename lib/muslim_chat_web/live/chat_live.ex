defmodule MuslimChatWeb.ChatLive do
  use MuslimChatWeb, :live_view

  alias MuslimChat.AI.ChatService
  alias MuslimChat.{Conversations, Feedback, Markdown, Messages}

  @sample_questions [
    "Apa saja rukun Islam?",
    "Bagaimana tata cara shalat yang benar?",
    "Apa dalil tentang keutamaan sedekah?",
    "Bagaimana cara melakukan shalat tahajud?",
    "Apa tafsir Surah Al-Ikhlas?",
    "Bagaimana hukum berbohong dalam Islam?",
    "Apa perbedaan zakat fitrah dan zakat mal?"
  ]

  @impl true
  def mount(_params, _session, socket) do
    scope = socket.assigns[:current_scope]
    conversations = Conversations.list_conversations(scope)

    socket =
      socket
      |> assign(:page_title, "AI Chat Islam")
      |> assign(:sample_questions, @sample_questions)
      |> assign(:conversations, conversations)
      |> assign(:active_conversation, nil)
      |> assign(:chat_search, "")
      |> assign(:question_input, "")
      |> assign(:editing_title?, false)
      |> assign(:title_form, to_form(%{"title" => ""}, as: "conversation"))
      |> assign(:loading, false)
      |> assign(:error_banner, nil)
      |> assign(:guest_messages, [])
      |> assign(:user_ratings, %{})
      |> assign(:has_messages?, false)
      |> stream(:messages, [])

    {:ok, socket}
  end

  @impl true
  def handle_params(%{"id" => id}, _uri, socket) do
    scope = socket.assigns[:current_scope]

    case parse_id(id) do
      nil ->
        {:noreply,
         socket
         |> put_flash(:error, "Percakapan tidak ditemukan.")
         |> push_patch(to: ~p"/chat")}

      conv_id ->
        case Conversations.get_conversation(scope, conv_id) do
          nil ->
            {:noreply,
             socket
             |> put_flash(:error, "Percakapan tidak ditemukan atau Anda tidak memiliki akses.")
             |> push_patch(to: ~p"/chat")}

          conv ->
            messages = Messages.list_messages(conv)
            ratings = Feedback.list_user_ratings(scope, Enum.map(messages, & &1.id))

            {:noreply,
             socket
             |> assign(:active_conversation, conv)
             |> assign(:page_title, conv.title)
             |> assign(:editing_title?, false)
             |> assign(
               :title_form,
               to_form(Conversations.change_conversation(conv), as: "conversation")
             )
             |> assign(:user_ratings, ratings)
             |> assign(:has_messages?, messages != [])
             |> assign(:error_banner, nil)
             |> stream(:messages, messages, reset: true)}
        end
    end
  end

  def handle_params(params, _uri, socket) do
    prefill = Map.get(params, "q", "")

    socket =
      socket
      |> assign(:active_conversation, nil)
      |> assign(:page_title, "Percakapan Baru")
      |> assign(:editing_title?, false)
      |> assign(
        :has_messages?,
        socket.assigns.guest_messages != [] and is_nil(current_user(socket))
      )
      |> assign(:error_banner, nil)
      |> assign(:question_input, prefill)

    socket =
      if Map.has_key?(params, "new") do
        socket
        |> assign(:guest_messages, [])
        |> assign(:has_messages?, false)
        |> stream(:messages, [], reset: true)
      else
        if current_user(socket) do
          socket
          |> assign(:has_messages?, false)
          |> stream(:messages, [], reset: true)
        else
          socket
        end
      end

    {:noreply, socket}
  end

  @impl true
  def handle_event("search_conversations", %{"q" => query}, socket) do
    conversations = Conversations.list_conversations(socket.assigns[:current_scope], query)
    {:noreply, assign(socket, conversations: conversations, chat_search: query)}
  end

  def handle_event("use_sample_question", %{"question" => question}, socket) do
    {:noreply,
     socket
     |> assign(:question_input, question)
     |> push_event("fill-chat-input", %{text: question})}
  end

  def handle_event("clear_input", _params, socket) do
    {:noreply,
     socket
     |> assign(:question_input, "")
     |> push_event("clear-chat-input", %{})}
  end

  def handle_event("update_input", %{"question" => q}, socket) do
    {:noreply, assign(socket, :question_input, q)}
  end

  def handle_event("send_message", %{"question" => question}, socket) do
    trimmed = String.trim(question || "")

    cond do
      socket.assigns.loading ->
        {:noreply, socket}

      trimmed == "" ->
        {:noreply,
         assign(socket, :error_banner, "Silakan tulis pertanyaan keislaman Anda terlebih dahulu.")}

      true ->
        scope = socket.assigns[:current_scope]
        conv = socket.assigns.active_conversation
        guest_history = socket.assigns.guest_messages

        optimistic_user_msg = %{
          id: "pending-user-#{System.unique_integer([:positive])}",
          role: "user",
          content: trimmed,
          references_metadata: []
        }

        socket =
          socket
          |> assign(:loading, true)
          |> assign(:error_banner, nil)
          |> assign(:question_input, "")
          |> assign(:has_messages?, true)
          |> push_event("clear-chat-input", %{})
          |> stream_insert(:messages, optimistic_user_msg)
          |> start_async(:ai_reply, fn ->
            if scope && scope.user do
              ChatService.ask(scope, conv, trimmed)
            else
              ChatService.ask(nil, guest_history, trimmed, rate_key: "guest:#{inspect(self())}")
            end
          end)

        {:noreply, socket}
    end
  end

  def handle_event("toggle_edit_title", _params, socket) do
    {:noreply, assign(socket, :editing_title?, !socket.assigns.editing_title?)}
  end

  def handle_event("save_title", %{"conversation" => params}, socket) do
    scope = socket.assigns[:current_scope]
    conv = socket.assigns.active_conversation

    if conv && scope && scope.user do
      case Conversations.update_conversation(scope, conv, params) do
        {:ok, updated} ->
          conversations = Conversations.list_conversations(scope, socket.assigns.chat_search)

          {:noreply,
           socket
           |> assign(:active_conversation, updated)
           |> assign(:page_title, updated.title)
           |> assign(:conversations, conversations)
           |> assign(:editing_title?, false)
           |> put_flash(:info, "Judul percakapan diperbarui.")}

        {:error, changeset} ->
          {:noreply, assign(socket, :title_form, to_form(changeset, as: "conversation"))}
      end
    else
      {:noreply, socket}
    end
  end

  def handle_event("delete_conversation", _params, socket) do
    scope = socket.assigns[:current_scope]
    conv = socket.assigns.active_conversation

    if conv && scope && scope.user do
      {:ok, _} = Conversations.delete_conversation(scope, conv)
      conversations = Conversations.list_conversations(scope, socket.assigns.chat_search)

      {:noreply,
       socket
       |> assign(:conversations, conversations)
       |> assign(:active_conversation, nil)
       |> put_flash(:info, "Percakapan berhasil dihapus.")
       |> push_patch(to: ~p"/chat")}
    else
      {:noreply, socket}
    end
  end

  def handle_event("rate_message", %{"message_id" => raw_id, "rating" => rating}, socket) do
    scope = socket.assigns[:current_scope]

    with id when not is_nil(id) <- parse_id(raw_id),
         msg <- Messages.get_message!(id),
         {:ok, _entry} <- Feedback.submit_feedback(scope, msg, %{rating: rating}) do
      ratings = Map.put(socket.assigns.user_ratings, msg.id, rating)

      {:noreply,
       socket
       |> assign(:user_ratings, ratings)
       |> stream_insert(:messages, msg)
       |> put_flash(:info, "Terima kasih atas masukan Anda.")}
    else
      _ -> {:noreply, socket}
    end
  end

  @impl true
  def handle_async(:ai_reply, {:ok, {:ok, result}}, socket) do
    scope = socket.assigns[:current_scope]

    socket =
      if result.conversation && scope && scope.user do
        messages = Messages.list_messages(result.conversation)
        conversations = Conversations.list_conversations(scope, socket.assigns.chat_search)
        ratings = Feedback.list_user_ratings(scope, Enum.map(messages, & &1.id))

        socket
        |> assign(:loading, false)
        |> assign(:active_conversation, result.conversation)
        |> assign(:page_title, result.conversation.title)
        |> assign(:conversations, conversations)
        |> assign(:user_ratings, ratings)
        |> assign(
          :title_form,
          to_form(Conversations.change_conversation(result.conversation), as: "conversation")
        )
        |> assign(:has_messages?, messages != [])
        |> stream(:messages, messages, reset: true)
      else
        guest_messages =
          socket.assigns.guest_messages ++
            [
              %{
                id: result.user_message.id,
                role: "user",
                content: result.user_message.content,
                references_metadata: []
              },
              %{
                id: result.assistant_message.id,
                role: "assistant",
                content: result.assistant_message.content,
                references_metadata: result.references
              }
            ]

        socket
        |> assign(:loading, false)
        |> assign(:guest_messages, guest_messages)
        |> assign(:has_messages?, true)
        |> stream(:messages, guest_messages, reset: true)
      end

    {:noreply, socket}
  end

  def handle_async(:ai_reply, {:ok, {:error, reason}}, socket) do
    {:noreply,
     socket
     |> assign(:loading, false)
     |> assign(:error_banner, ChatService.format_error(reason))}
  end

  def handle_async(:ai_reply, {:exit, _reason}, socket) do
    {:noreply,
     socket
     |> assign(:loading, false)
     |> assign(
       :error_banner,
       "Proses AI terhenti tak terduga. Silakan kirim ulang pertanyaan Anda."
     )}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.workspace
      flash={@flash}
      current_scope={@current_scope}
      active_nav={:chat}
      page_title={@page_title}
      conversations={@conversations}
      active_conversation_id={@active_conversation && @active_conversation.id}
      chat_search={@chat_search}
    >
      <div class="flex flex-col h-full">
        <%!-- Bar Pengelolaan Percakapan Aktif --%>
        <div
          :if={@active_conversation}
          id="active-conversation-bar"
          class="border-b mc-border mc-surface/60 px-4 sm:px-6 py-2.5 flex flex-wrap items-center justify-between gap-3"
        >
          <%= if @editing_title? do %>
            <.form
              for={@title_form}
              id="rename-conversation-form"
              phx-submit="save_title"
              class="flex items-center gap-2 flex-1 max-w-md"
            >
              <input
                type="text"
                name="conversation[title]"
                value={@active_conversation.title}
                id="rename-conversation-input"
                required
                class="flex-1 rounded-lg border mc-border mc-surface-2 px-3 py-1.5 text-sm mc-text focus:outline-none focus:border-[#087A50]"
              />
              <.button type="submit" id="save-title-btn" class="px-3 py-1.5 text-xs">Simpan</.button>
              <button
                type="button"
                phx-click="toggle_edit_title"
                class="px-2.5 py-1.5 text-xs mc-text-muted hover:mc-text cursor-pointer"
              >
                Batal
              </button>
            </.form>
          <% else %>
            <div class="flex items-center gap-2 min-w-0">
              <.icon name="hero-chat-bubble-left-right" class="size-4 mc-mint shrink-0" />
              <span class="text-sm font-semibold mc-text truncate">{@active_conversation.title}</span>
            </div>

            <div class="flex items-center gap-2">
              <button
                type="button"
                id="edit-conversation-title-btn"
                phx-click="toggle_edit_title"
                class="inline-flex items-center gap-1 px-2.5 py-1.5 rounded-lg text-xs mc-surface-2 border mc-border mc-text-muted hover:mc-text transition cursor-pointer"
              >
                <.icon name="hero-pencil-square" class="size-3.5" />
                <span>Ubah Judul</span>
              </button>
              <button
                type="button"
                id="delete-conversation-btn"
                phx-click="delete_conversation"
                data-confirm="Hapus percakapan ini secara permanen?"
                class="inline-flex items-center gap-1 px-2.5 py-1.5 rounded-lg text-xs border border-red-500/30 text-red-300 hover:bg-red-500/15 transition cursor-pointer"
              >
                <.icon name="hero-trash" class="size-3.5" />
                <span>Hapus</span>
              </button>
            </div>
          <% end %>
        </div>

        <%!-- Area Pesan + Welcome Screen --%>
        <div
          id="chat-scroll-container"
          phx-hook="ChatAutoScroll"
          class="flex-1 overflow-y-auto px-4 sm:px-6 py-6"
        >
          <div class="mx-auto max-w-4xl space-y-6">
            <%!-- Sapaan & Contoh Pertanyaan bila belum ada pesan --%>
            <section
              :if={!@has_messages?}
              id="chat-welcome-panel"
              class="rounded-2xl border mc-border mc-surface p-6 sm:p-8 space-y-6"
            >
              <div class="space-y-2.5">
                <div class="inline-flex items-center gap-2">
                  <.brand_logo size="md" show_tagline={true} />
                </div>
                <h2 class="text-xl sm:text-2xl font-bold mc-text pt-2">
                  Assalamu'alaikum, selamat datang di Muslim Chat
                </h2>
                <p class="text-sm sm:text-base mc-text-muted leading-relaxed">
                  Tanyakan persoalan seputar Al-Qur'an, hadis, tafsir, fikih empat mazhab, akidah, akhlak, sejarah Islam, maupun doa dan dzikir harian. Jawaban disusun dengan merujuk sumber terverifikasi dari Knowledge Base.
                </p>
              </div>

              <div class="space-y-3">
                <p class="text-xs font-semibold uppercase tracking-wider mc-gold">
                  Contoh Pertanyaan yang Dapat Diklik
                </p>
                <div class="grid sm:grid-cols-2 gap-2.5">
                  <button
                    :for={{q, idx} <- Enum.with_index(@sample_questions)}
                    type="button"
                    id={"sample-question-#{idx}"}
                    phx-click="use_sample_question"
                    phx-value-question={q}
                    class="text-left rounded-xl border mc-border mc-surface-2 hover:border-[#A7F3D0]/45 px-4 py-3 text-sm mc-text flex items-center justify-between gap-2 transition cursor-pointer group"
                  >
                    <span>{q}</span>
                    <.icon
                      name="hero-arrow-up-right"
                      class="size-4 mc-mint opacity-60 group-hover:opacity-100 shrink-0"
                    />
                  </button>
                </div>
              </div>
            </section>

            <%!-- Daftar Pesan Stream --%>
            <div id="chat-messages-stream" phx-update="stream" class="space-y-5">
              <div :for={{dom_id, msg} <- @streams.messages} id={dom_id}>
                <%= if msg.role == "user" do %>
                  <div class="flex justify-end">
                    <div class="max-w-[88%] sm:max-w-[78%] rounded-2xl rounded-tr-sm bg-[#087A50] text-white px-4 py-3 text-sm sm:text-[15px] leading-relaxed shadow-sm whitespace-pre-wrap">
                      {msg.content}
                    </div>
                  </div>
                <% else %>
                  <article class="rounded-2xl rounded-tl-sm border mc-border mc-surface p-4 sm:p-5 space-y-4 shadow-sm">
                    <div class="flex items-center justify-between gap-2 border-b mc-border pb-2.5">
                      <div class="flex items-center gap-2">
                        <img src="/images/logo.svg" alt="" class="size-5 rounded-md" />
                        <span class="text-xs font-bold tracking-wider uppercase mc-mint">
                          MUSLIM CHAT
                        </span>
                      </div>

                      <div class="flex items-center gap-1.5">
                        <button
                          type="button"
                          id={"copy-response-btn-#{msg.id}"}
                          phx-hook="CopyToClipboard"
                          data-copy-target={"ai-msg-body-#{msg.id}"}
                          data-copied-label="Tersalin!"
                          class="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg text-xs mc-surface-2 border mc-border mc-text-muted hover:mc-text transition cursor-pointer"
                        >
                          <.icon name="hero-clipboard-document" class="size-3.5" />
                          <span>Salin</span>
                        </button>

                        <button
                          :if={is_integer(msg.id)}
                          type="button"
                          id={"like-btn-#{msg.id}"}
                          phx-click="rate_message"
                          phx-value-message_id={msg.id}
                          phx-value-rating="like"
                          title="Jawaban bermanfaat"
                          class={[
                            "p-1.5 rounded-lg border transition cursor-pointer",
                            Map.get(@user_ratings, msg.id) == "like" &&
                              "bg-[#087A50]/35 border-[#A7F3D0]/50 mc-mint",
                            Map.get(@user_ratings, msg.id) != "like" &&
                              "mc-surface-2 mc-border mc-text-muted hover:mc-text"
                          ]}
                        >
                          <.icon name="hero-hand-thumb-up" class="size-3.5" />
                        </button>

                        <button
                          :if={is_integer(msg.id)}
                          type="button"
                          id={"dislike-btn-#{msg.id}"}
                          phx-click="rate_message"
                          phx-value-message_id={msg.id}
                          phx-value-rating="dislike"
                          title="Perlu perbaikan"
                          class={[
                            "p-1.5 rounded-lg border transition cursor-pointer",
                            Map.get(@user_ratings, msg.id) == "dislike" &&
                              "bg-red-500/20 border-red-400/50 text-red-300",
                            Map.get(@user_ratings, msg.id) != "dislike" &&
                              "mc-surface-2 mc-border mc-text-muted hover:mc-text"
                          ]}
                        >
                          <.icon name="hero-hand-thumb-down" class="size-3.5" />
                        </button>
                      </div>
                    </div>

                    <div id={"ai-msg-body-#{msg.id}"} class="mc-prose">
                      {Phoenix.HTML.raw(Markdown.to_safe_html(msg.content))}
                    </div>

                    <%!-- Kartu Referensi Terverifikasi --%>
                    <div
                      :if={is_list(msg.references_metadata) and msg.references_metadata != []}
                      class="pt-3 border-t mc-border space-y-2.5"
                    >
                      <p class="text-xs font-semibold uppercase tracking-wider mc-gold flex items-center gap-1.5">
                        <.icon name="hero-shield-check" class="size-4" />
                        <span>Referensi Terverifikasi ({length(msg.references_metadata)})</span>
                      </p>

                      <div class="grid sm:grid-cols-2 gap-3">
                        <div
                          :for={ref <- msg.references_metadata}
                          class="rounded-xl border mc-border mc-surface-2 p-3.5 space-y-1.5 text-xs"
                        >
                          <div class="flex items-center justify-between gap-2">
                            <span class="px-2 py-0.5 rounded-full bg-[#087A50]/30 mc-mint font-semibold uppercase text-[10px]">
                              {ref["category"]}
                            </span>
                            <span class="mc-gold font-medium truncate">{ref["source_name"]}</span>
                          </div>
                          <p class="font-bold mc-text text-sm">{ref["title"]}</p>
                          <p :if={ref["reference_number"]} class="mc-text-muted">
                            No. Referensi: <span class="mc-text">{ref["reference_number"]}</span>
                          </p>
                          <p :if={ref["narrator"]} class="mc-text-muted">
                            Perawi: <span class="mc-text">{ref["narrator"]}</span>
                          </p>
                          <p :if={ref["hadith_grade"]} class="mc-text-muted">
                            Derajat: <span class="mc-mint font-medium">{ref["hadith_grade"]}</span>
                            <span :if={ref["grading_scholar"]}> ({ref["grading_scholar"]})</span>
                          </p>
                          <p
                            :if={ref["content_arabic"]}
                            class="mc-arabic text-base mc-text pt-1"
                            lang="ar"
                            dir="rtl"
                          >
                            {ref["content_arabic"]}
                          </p>
                          <p :if={ref["translation_id"]} class="mc-text-muted italic line-clamp-3">
                            "{ref["translation_id"]}"
                          </p>
                        </div>
                      </div>
                    </div>
                  </article>
                <% end %>
              </div>
            </div>

            <%!-- Loading Indicator --%>
            <div
              :if={@loading}
              id="chat-loading-indicator"
              class="rounded-2xl border mc-border mc-surface p-4 flex items-center gap-3 text-sm mc-mint"
            >
              <.icon name="hero-arrow-path" class="size-5 motion-safe:animate-spin shrink-0" />
              <span>Sedang mencari referensi terverifikasi & menyusun jawaban...</span>
            </div>

            <%!-- Error Banner --%>
            <div
              :if={@error_banner}
              id="chat-error-banner"
              class="rounded-xl border border-red-500/40 bg-[var(--mc-danger-bg)] px-4 py-3 text-sm text-[var(--mc-danger-text)] flex items-start gap-2.5"
            >
              <.icon name="hero-exclamation-triangle" class="size-5 shrink-0 mt-0.5" />
              <span>{@error_banner}</span>
            </div>
          </div>
        </div>

        <%!-- Composer Input Pesan --%>
        <div class="shrink-0 border-t mc-border mc-surface/90 backdrop-blur-md px-4 sm:px-6 py-3.5">
          <form
            id="chat-message-form"
            phx-submit="send_message"
            class="mx-auto max-w-4xl space-y-2"
          >
            <div class="rounded-2xl border mc-border-strong mc-surface-2 p-2.5 flex flex-col gap-2">
              <textarea
                id="chat-question-input"
                name="question"
                rows="2"
                maxlength="4000"
                phx-hook="ChatComposer"
                phx-change="update_input"
                placeholder="Tulis pertanyaan agama Islam Anda di sini... (Enter untuk kirim, Shift+Enter baris baru)"
                class="w-full resize-none bg-transparent px-2 py-1 text-sm sm:text-[15px] mc-text placeholder:text-[var(--mc-text-muted)]/60 focus:outline-none"
              >{@question_input}</textarea>

              <div class="flex items-center justify-between gap-2 pt-1 border-t mc-border/60">
                <span class="text-[11px] mc-text-muted px-1">
                  Enter kirim · Shift+Enter baris baru · {String.length(@question_input)}/4000
                </span>

                <div class="flex items-center gap-2">
                  <button
                    type="button"
                    id="clear-chat-input-btn"
                    phx-click="clear_input"
                    class="px-3 py-1.5 rounded-xl text-xs font-medium mc-text-muted hover:mc-text hover:bg-white/5 transition cursor-pointer"
                  >
                    Hapus
                  </button>

                  <button
                    type="submit"
                    id="send-chat-btn"
                    disabled={@loading}
                    class="mc-btn-primary px-4 py-2 rounded-xl text-xs sm:text-sm font-semibold inline-flex items-center gap-1.5 disabled:opacity-50 cursor-pointer"
                  >
                    <.icon name="hero-paper-airplane" class="size-4" />
                    <span>Kirim</span>
                  </button>
                </div>
              </div>
            </div>
          </form>
        </div>
      </div>
    </Layouts.workspace>
    """
  end

  defp current_user(socket) do
    case socket.assigns[:current_scope] do
      %{user: user} when not is_nil(user) -> user
      _ -> nil
    end
  end

  defp parse_id(id) when is_integer(id), do: id

  defp parse_id(id) when is_binary(id) do
    case Integer.parse(id) do
      {num, ""} -> num
      _ -> nil
    end
  end

  defp parse_id(_), do: nil
end
