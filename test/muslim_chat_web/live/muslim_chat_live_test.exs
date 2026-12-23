defmodule MuslimChatWeb.MuslimChatLiveTest do
  use MuslimChatWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import MuslimChat.AccountsFixtures

  alias MuslimChat.Accounts.User
  alias MuslimChat.{Conversations, Knowledge, Messages, Repo}

  describe "ChatLive" do
    test "renders welcome panel, sample questions, and allows rename/delete/feedback for logged-in user",
         %{conn: conn} do
      user = user_fixture()
      scope = user_scope_fixture(user)
      {:ok, conv} = Conversations.create_conversation(scope, %{title: "Pertanyaan Rukun Islam"})

      {:ok, _u_msg} =
        Messages.create_message(conv, %{role: "user", content: "Apa saja rukun Islam?"})

      {:ok, a_msg} =
        Messages.create_message(conv, %{
          role: "assistant",
          content: "**Jawaban:**\nRukun Islam ada lima perkara."
        })

      conn = log_in_user(conn, user)
      {:ok, lv, html} = live(conn, ~p"/chat/#{conv.id}")

      assert html =~ "Pertanyaan Rukun Islam"
      assert html =~ "Rukun Islam ada lima perkara."
      assert has_element?(lv, "#chat-message-form")
      assert has_element?(lv, "#copy-response-btn-#{a_msg.id}")
      assert has_element?(lv, "#like-btn-#{a_msg.id}")

      # Like message
      lv |> element("#like-btn-#{a_msg.id}") |> render_click()
      assert render(lv) =~ "Terima kasih atas masukan Anda."

      # Rename conversation
      lv |> element("#edit-conversation-title-btn") |> render_click()

      lv
      |> form("#rename-conversation-form", conversation: %{title: "Diskusi Rukun Islam Baru"})
      |> render_submit()

      assert render(lv) =~ "Diskusi Rukun Islam Baru"

      # Delete conversation
      lv |> element("#delete-conversation-btn") |> render_click()
      assert_patch(lv, ~p"/chat")
    end

    test "blocks user from accessing another user's conversation", %{conn: conn} do
      owner = user_fixture()
      other = user_fixture()

      {:ok, conv} =
        Conversations.create_conversation(user_scope_fixture(owner), %{title: "Privat"})

      conn = log_in_user(conn, other)

      assert {:error, {:live_redirect, %{to: "/chat", flash: %{"error" => _}}}} =
               live(conn, ~p"/chat/#{conv.id}")
    end

    test "allows clicking sample question on /chat without login", %{conn: conn} do
      {:ok, lv, html} = live(conn, ~p"/chat")

      assert html =~ "Assalamu&#39;alaikum, selamat datang di Muslim Chat"
      assert has_element?(lv, "#sample-question-0")

      lv |> element("#sample-question-0") |> render_click()
      assert render(lv) =~ "Apa saja rukun Islam?"
    end
  end

  describe "Islamic Knowledge Pages" do
    test "Quran, Hadith, Tafsir, Duas, and Ibadah pages render cleanly", %{conn: conn} do
      for path <- ["/quran", "/quran/112", "/hadis", "/tafsir", "/doa", "/ibadah"] do
        {:ok, _lv, html} = live(conn, path)
        assert html =~ "MUSLIM"
      end
    end
  end

  describe "AdminLive access control and verification" do
    test "redirects non-admin users away from /admin", %{conn: conn} do
      user = user_fixture()

      assert {:error, {:redirect, %{to: "/chat"}}} =
               conn
               |> log_in_user(user)
               |> live(~p"/admin")
    end

    test "allows admin to view stats, verify source, and record audit log", %{conn: conn} do
      {:ok, admin} =
        user_fixture()
        |> User.role_changeset(%{role: "admin"})
        |> Repo.update()

      {:ok, unverified} =
        Knowledge.create_source(%{
          source_name: "[FIXTURE] Sumber Admin Uji",
          source_type: "hadith",
          verification_status: "unverified"
        })

      conn = log_in_user(conn, admin)
      {:ok, lv, html} = live(conn, ~p"/admin")

      assert html =~ "Admin Dashboard"
      assert has_element?(lv, "#admin-tab-sources")

      lv |> element("#admin-tab-sources") |> render_click()
      assert has_element?(lv, "#verify-source-btn-#{unverified.id}")

      lv |> element("#verify-source-btn-#{unverified.id}") |> render_click()
      assert Knowledge.get_source!(unverified.id).verification_status == "verified"

      lv |> element("#admin-tab-audit") |> render_click()
      assert render(lv) =~ "set_source_verification"
    end
  end
end
