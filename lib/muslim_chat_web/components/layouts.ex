defmodule MuslimChatWeb.Layouts do
  @moduledoc """
  Layout utama MUSLIM CHAT:
  - `<Layouts.app>` untuk halaman Landing, Login, Register, dan Pengaturan
  - `<Layouts.workspace>` dengan Sidebar Kiri (buka/tutup desktop & drawer mobile),
    pencarian histori chat, New Chat, serta navigasi ilmu Islam.
  """
  use MuslimChatWeb, :html

  embed_templates "layouts/*"

  attr :flash, :map, required: true
  attr :current_scope, :map, default: nil
  attr :full_width, :boolean, default: false
  slot :inner_block, required: true

  def app(assigns) do
    ~H"""
    <div class="min-h-screen flex flex-col mc-bg mc-text">
      <header class="sticky top-0 z-30 border-b mc-border bg-[var(--mc-bg)]/90 backdrop-blur-md">
        <div class="mx-auto max-w-7xl px-4 sm:px-6 lg:px-8 h-16 flex items-center justify-between gap-4">
          <.link navigate={~p"/"} class="flex items-center">
            <.brand_logo size="md" />
          </.link>

          <nav class="hidden md:flex items-center gap-1 text-sm font-medium">
            <.link
              navigate={~p"/chat"}
              class="px-3 py-2 rounded-lg mc-text-muted hover:mc-text hover:bg-[var(--mc-surface-2)] transition"
            >
              AI Chat
            </.link>
            <.link
              navigate={~p"/quran"}
              class="px-3 py-2 rounded-lg mc-text-muted hover:mc-text hover:bg-[var(--mc-surface-2)] transition"
            >
              Al-Qur'an
            </.link>
            <.link
              navigate={~p"/hadis"}
              class="px-3 py-2 rounded-lg mc-text-muted hover:mc-text hover:bg-[var(--mc-surface-2)] transition"
            >
              Hadis
            </.link>
            <.link
              navigate={~p"/tafsir"}
              class="px-3 py-2 rounded-lg mc-text-muted hover:mc-text hover:bg-[var(--mc-surface-2)] transition"
            >
              Tafsir
            </.link>
            <.link
              navigate={~p"/doa"}
              class="px-3 py-2 rounded-lg mc-text-muted hover:mc-text hover:bg-[var(--mc-surface-2)] transition"
            >
              Doa & Dzikir
            </.link>
            <.link
              navigate={~p"/ibadah"}
              class="px-3 py-2 rounded-lg mc-text-muted hover:mc-text hover:bg-[var(--mc-surface-2)] transition"
            >
              Panduan Ibadah
            </.link>
          </nav>

          <div class="flex items-center gap-2.5">
            <.theme_toggle />

            <%= if @current_scope && @current_scope.user do %>
              <.link
                :if={@current_scope.user.role == "admin"}
                navigate={~p"/admin"}
                class="hidden sm:inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-semibold border border-[#C5A35B]/40 text-[#C5A35B] hover:bg-[#C5A35B]/10 transition"
              >
                <.icon name="hero-shield-check" class="size-4" /> Admin
              </.link>
              <.link
                navigate={~p"/users/settings"}
                class="hidden sm:inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-sm mc-surface-2 border mc-border hover:border-[var(--mc-border-strong)] transition"
              >
                <.icon name="hero-user-circle" class="size-4 mc-mint" />
                <span class="max-w-28 truncate">{@current_scope.user.name || @current_scope.user.email}</span>
              </.link>
              <.link
                href={~p"/users/log-out"}
                method="delete"
                class="hidden sm:inline-flex items-center px-2.5 py-1.5 rounded-lg text-xs font-medium mc-text-muted hover:text-red-300 hover:bg-red-500/10 transition"
              >
                Keluar
              </.link>
              <.link
                navigate={~p"/chat"}
                class="mc-btn-primary px-3.5 py-2 rounded-xl text-xs sm:text-sm font-semibold"
              >
                Buka Chat
              </.link>
            <% else %>
              <.link
                navigate={~p"/users/log-in"}
                class="px-3 py-2 rounded-xl text-sm font-medium mc-text-muted hover:mc-text hover:bg-[var(--mc-surface-2)] transition"
              >
                Masuk
              </.link>
              <.link
                navigate={~p"/users/register"}
                class="mc-btn-primary px-3.5 py-2 rounded-xl text-sm font-semibold"
              >
                Daftar
              </.link>
            <% end %>
          </div>
        </div>
      </header>

      <main class={["flex-1", !@full_width && "px-4 py-10 sm:px-6 lg:px-8"]}>
        <%= if @full_width do %>
          {render_slot(@inner_block)}
        <% else %>
          <div class="mx-auto max-w-3xl">
            {render_slot(@inner_block)}
          </div>
        <% end %>
      </main>

      <.flash_group flash={@flash} />
    </div>
    """
  end

  @doc """
  Workspace Layout dengan Sidebar Kiri untuk halaman Chat, Al-Qur'an, Hadis, Tafsir,
  Doa & Dzikir, Panduan Ibadah, dan Admin Dashboard.
  Mendukung drawer mobile serta buka/tutup sidebar di desktop.
  """
  attr :flash, :map, required: true
  attr :current_scope, :map, default: nil
  attr :active_nav, :atom, default: :chat
  attr :page_title, :string, default: "MUSLIM CHAT"
  attr :conversations, :list, default: []
  attr :active_conversation_id, :any, default: nil
  attr :chat_search, :string, default: ""
  slot :inner_block, required: true

  def workspace(assigns) do
    ~H"""
    <div id="workspace-shell" class="min-h-screen flex mc-bg mc-text">
      <%!-- Backdrop mobile drawer --%>
      <div
        id="mobile-sidebar-backdrop"
        class="fixed inset-0 z-40 bg-black/60 backdrop-blur-xs hidden lg:hidden"
        phx-click={
          JS.add_class("hidden", to: "#mobile-sidebar-backdrop")
          |> JS.add_class("-translate-x-full", to: "#left-sidebar")
        }
      />

      <%!-- Sidebar Kiri (Deep Green) --%>
      <aside
        id="left-sidebar"
        class="fixed lg:sticky top-0 left-0 z-50 h-screen w-72 shrink-0 mc-sidebar border-r mc-border flex flex-col transition-all duration-200 -translate-x-full lg:translate-x-0"
      >
        <%!-- Header Sidebar + Logo --%>
        <div class="p-4 border-b mc-border flex items-center justify-between gap-2">
          <.link navigate={~p"/"} class="flex items-center min-w-0">
            <.brand_logo size="sm" />
          </.link>
          <button
            type="button"
            id="close-mobile-sidebar-btn"
            aria-label="Tutup sidebar"
            class="lg:hidden p-1.5 rounded-lg mc-text-muted hover:mc-text hover:bg-white/10 cursor-pointer"
            phx-click={
              JS.add_class("hidden", to: "#mobile-sidebar-backdrop")
              |> JS.add_class("-translate-x-full", to: "#left-sidebar")
            }
          >
            <.icon name="hero-x-mark" class="size-5" />
          </button>
        </div>

        <%!-- Tombol New Chat & Search Chat --%>
        <div class="p-3 space-y-2.5 border-b mc-border">
          <.link
            navigate={~p"/chat?new=1"}
            id="sidebar-new-chat-btn"
            class="w-full mc-btn-primary px-3.5 py-2.5 rounded-xl text-sm font-semibold flex items-center justify-center gap-2 shadow-sm"
          >
            <.icon name="hero-plus-circle" class="size-5" />
            <span>New Chat</span>
          </.link>

          <%= if @active_nav == :chat && @current_scope && @current_scope.user do %>
            <form phx-change="search_conversations" id="sidebar-search-chat-form">
              <div class="relative">
                <.icon
                  name="hero-magnifying-glass"
                  class="size-4 mc-text-muted absolute left-3 top-2.5"
                />
                <input
                  type="search"
                  name="q"
                  id="sidebar-search-chat-input"
                  value={@chat_search}
                  placeholder="Cari histori chat..."
                  phx-debounce="250"
                  class="w-full rounded-xl border mc-border bg-black/15 pl-9 pr-3 py-2 text-xs mc-text placeholder:text-[var(--mc-text-muted)]/60 focus:outline-none focus:border-[#A7F3D0]"
                />
              </div>
            </form>
          <% end %>
        </div>

        <%!-- Menu Navigasi Ilmu Islam + Riwayat Chat --%>
        <div class="flex-1 overflow-y-auto px-3 py-3 space-y-5">
          <div>
            <p class="px-2 mb-1.5 text-[11px] font-semibold uppercase tracking-wider mc-text-muted/80">
              Menu Utama
            </p>
            <nav class="space-y-1">
              <.sidebar_nav_item
                navigate={~p"/chat"}
                active={@active_nav == :chat}
                icon="hero-chat-bubble-left-right"
                label="AI Chat Islam"
              />
              <.sidebar_nav_item
                navigate={~p"/quran"}
                active={@active_nav == :quran}
                icon="hero-book-open"
                label="Al-Qur'an (114 Surah)"
              />
              <.sidebar_nav_item
                navigate={~p"/hadis"}
                active={@active_nav == :hadis}
                icon="hero-document-text"
                label="Hadis"
              />
              <.sidebar_nav_item
                navigate={~p"/tafsir"}
                active={@active_nav == :tafsir}
                icon="hero-academic-cap"
                label="Tafsir"
              />
              <.sidebar_nav_item
                navigate={~p"/doa"}
                active={@active_nav == :doa}
                icon="hero-sparkles"
                label="Doa dan Dzikir"
              />
              <.sidebar_nav_item
                navigate={~p"/ibadah"}
                active={@active_nav == :ibadah}
                icon="hero-scale"
                label="Panduan Ibadah"
              />
            </nav>
          </div>

          <%!-- Riwayat Percakapan --%>
          <%= if @active_nav == :chat do %>
            <div>
              <div class="px-2 mb-1.5 flex items-center justify-between">
                <p class="text-[11px] font-semibold uppercase tracking-wider mc-text-muted/80">
                  Riwayat Percakapan
                </p>
              </div>
              <%= if @current_scope && @current_scope.user do %>
                <%= if @conversations == [] do %>
                  <p class="px-2 py-2 text-xs mc-text-muted/75">
                    Belum ada histori percakapan tersimpan.
                  </p>
                <% else %>
                  <ul id="sidebar-conversation-list" class="space-y-1">
                    <li :for={conv <- @conversations} id={"sidebar-conv-#{conv.id}"}>
                      <.link
                        patch={~p"/chat/#{conv.id}"}
                        class={[
                          "flex items-center gap-2 px-2.5 py-2 rounded-xl text-xs transition truncate",
                          @active_conversation_id == conv.id &&
                            "bg-[#087A50]/35 mc-text border border-[#A7F3D0]/30 font-semibold",
                          @active_conversation_id != conv.id &&
                            "mc-text-muted hover:mc-text hover:bg-white/5"
                        ]}
                      >
                        <.icon name="hero-chat-bubble-oval-left" class="size-3.5 shrink-0 mc-mint" />
                        <span class="truncate">{conv.title}</span>
                      </.link>
                    </li>
                  </ul>
                <% end %>
              <% else %>
                <div class="mx-1 rounded-xl border mc-border bg-black/15 p-3 text-xs mc-text-muted space-y-2">
                  <p>Mode percobaan tanpa akun aktif. Masuk untuk menyimpan histori permanen.</p>
                  <.link
                    navigate={~p"/users/log-in"}
                    class="inline-flex items-center gap-1 mc-mint font-semibold hover:underline"
                  >
                    Masuk / Daftar <.icon name="hero-arrow-right" class="size-3" />
                  </.link>
                </div>
              <% end %>
            </div>
          <% end %>

          <%!-- Menu Pengaturan & Admin --%>
          <div>
            <p class="px-2 mb-1.5 text-[11px] font-semibold uppercase tracking-wider mc-text-muted/80">
              Akun & Sistem
            </p>
            <nav class="space-y-1">
              <%= if @current_scope && @current_scope.user do %>
                <.sidebar_nav_item
                  navigate={~p"/users/settings"}
                  active={@active_nav == :settings}
                  icon="hero-cog-6-tooth"
                  label="Pengaturan & Profil"
                />
                <.sidebar_nav_item
                  :if={@current_scope.user.role == "admin"}
                  navigate={~p"/admin"}
                  active={@active_nav == :admin}
                  icon="hero-shield-check"
                  label="Admin Dashboard"
                />
              <% else %>
                <.sidebar_nav_item
                  navigate={~p"/users/log-in"}
                  active={false}
                  icon="hero-arrow-right-on-rectangle"
                  label="Masuk"
                />
                <.sidebar_nav_item
                  navigate={~p"/users/register"}
                  active={false}
                  icon="hero-user-plus"
                  label="Daftar Akun"
                />
              <% end %>
            </nav>
          </div>
        </div>

        <%!-- Footer Profil Pengguna + Theme Toggle --%>
        <div class="p-3 border-t mc-border space-y-2.5">
          <div class="flex items-center justify-between gap-2 px-1">
            <span class="text-xs mc-text-muted">Tema Tampilan</span>
            <.theme_toggle />
          </div>

          <%= if @current_scope && @current_scope.user do %>
            <div class="flex items-center justify-between gap-2 rounded-xl bg-black/15 border mc-border px-3 py-2">
              <.link navigate={~p"/users/settings"} class="flex items-center gap-2 min-w-0">
                <div class="size-8 rounded-full bg-[#087A50] text-white flex items-center justify-center text-xs font-bold shrink-0">
                  {String.first(@current_scope.user.name || @current_scope.user.email)
                  |> String.upcase()}
                </div>
                <div class="min-w-0">
                  <p class="text-xs font-semibold mc-text truncate">
                    {@current_scope.user.name || "Pengguna"}
                  </p>
                  <p class="text-[11px] mc-text-muted truncate">{@current_scope.user.email}</p>
                </div>
              </.link>
              <.link
                href={~p"/users/log-out"}
                method="delete"
                id="sidebar-logout-btn"
                title="Keluar"
                class="p-1.5 rounded-lg mc-text-muted hover:text-red-300 hover:bg-red-500/10 transition shrink-0"
              >
                <.icon name="hero-arrow-left-on-rectangle" class="size-4" />
              </.link>
            </div>
          <% end %>
        </div>
      </aside>

      <%!-- Konten Utama --%>
      <div class="flex-1 min-w-0 flex flex-col h-screen overflow-hidden">
        <%!-- Topbar kompak dengan tombol buka/tutup sidebar (desktop & mobile) --%>
        <header class="h-14 shrink-0 border-b mc-border mc-surface/70 backdrop-blur-md px-4 flex items-center justify-between gap-3">
          <div class="flex items-center gap-2.5 min-w-0">
            <button
              type="button"
              id="open-mobile-sidebar-btn"
              aria-label="Buka menu navigasi"
              class="lg:hidden p-2 rounded-lg mc-surface-2 border mc-border mc-text cursor-pointer"
              phx-click={
                JS.remove_class("hidden", to: "#mobile-sidebar-backdrop")
                |> JS.remove_class("-translate-x-full", to: "#left-sidebar")
              }
            >
              <.icon name="hero-bars-3" class="size-5" />
            </button>
            <button
              type="button"
              id="toggle-desktop-sidebar-btn"
              aria-label="Buka atau tutup sidebar"
              class="hidden lg:inline-flex p-1.5 rounded-lg mc-surface-2 border mc-border mc-text-muted hover:mc-text cursor-pointer"
              phx-click={JS.toggle_class("lg:hidden", to: "#left-sidebar")}
            >
              <.icon name="hero-bars-3-bottom-left" class="size-5" />
            </button>
            <h1 class="text-sm sm:text-base font-semibold mc-text truncate">{@page_title}</h1>
          </div>

          <div class="flex items-center gap-2">
            <span class="hidden sm:inline-flex items-center gap-1.5 text-[11px] px-2.5 py-1 rounded-full border border-[#C5A35B]/35 bg-[#C5A35B]/10 mc-gold font-medium">
              <.icon name="hero-shield-check" class="size-3.5" /> Referensi Terverifikasi
            </span>
          </div>
        </header>

        <main class="flex-1 min-h-0 overflow-y-auto">
          {render_slot(@inner_block)}
        </main>
      </div>

      <.flash_group flash={@flash} />
    </div>
    """
  end

  attr :navigate, :string, required: true
  attr :active, :boolean, default: false
  attr :icon, :string, required: true
  attr :label, :string, required: true

  defp sidebar_nav_item(assigns) do
    ~H"""
    <.link
      navigate={@navigate}
      class={[
        "flex items-center gap-2.5 px-3 py-2 rounded-xl text-sm font-medium transition",
        @active && "bg-[#087A50]/35 mc-text border border-[#A7F3D0]/25 shadow-xs",
        !@active && "mc-text-muted hover:mc-text hover:bg-white/5"
      ]}
    >
      <.icon name={@icon} class={["size-4 shrink-0", @active && "mc-mint", !@active && "opacity-80"]} />
      <span class="truncate">{@label}</span>
    </.link>
    """
  end

  @doc """
  Menampilkan kelompok pesan flash.
  """
  attr :flash, :map, required: true
  attr :id, :string, default: "flash-group"

  def flash_group(assigns) do
    ~H"""
    <div id={@id} aria-live="polite">
      <.flash kind={:info} flash={@flash} />
      <.flash kind={:error} flash={@flash} />

      <.flash
        id="client-error"
        kind={:error}
        title={gettext("Koneksi terputus")}
        phx-disconnected={
          show(".phx-client-error #client-error")
          |> JS.remove_attribute("hidden", to: ".phx-client-error #client-error")
        }
        phx-connected={hide("#client-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Menghubungkan kembali...")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>

      <.flash
        id="server-error"
        kind={:error}
        title={gettext("Terjadi gangguan server")}
        phx-disconnected={
          show(".phx-server-error #server-error")
          |> JS.remove_attribute("hidden", to: ".phx-server-error #server-error")
        }
        phx-connected={hide("#server-error") |> JS.set_attribute({"hidden", ""})}
        hidden
      >
        {gettext("Menghubungkan kembali...")}
        <.icon name="hero-arrow-path" class="ml-1 size-3 motion-safe:animate-spin" />
      </.flash>
    </div>
    """
  end

  @doc """
  Toggle tema Dark Mode dan Light Mode dengan identitas hijau konsisten.
  """
  def theme_toggle(assigns) do
    ~H"""
    <div
      class="inline-flex items-center rounded-full border mc-border mc-surface-2 p-0.5"
      role="group"
      aria-label="Pengaturan tema warna"
    >
      <button
        type="button"
        id="theme-toggle-light"
        title="Mode Terang"
        class="p-1.5 rounded-full mc-text-muted hover:mc-text [[data-theme=light]_&]:bg-[#087A50] [[data-theme=light]_&]:text-white transition cursor-pointer"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="light"
      >
        <.icon name="hero-sun-micro" class="size-3.5" />
      </button>

      <button
        type="button"
        id="theme-toggle-dark"
        title="Mode Gelap (Forest Green)"
        class="p-1.5 rounded-full mc-text-muted hover:mc-text [[data-theme=dark]_&]:bg-[#087A50] [[data-theme=dark]_&]:text-white transition cursor-pointer"
        phx-click={JS.dispatch("phx:set-theme")}
        data-phx-theme="dark"
      >
        <.icon name="hero-moon-micro" class="size-3.5" />
      </button>
    </div>
    """
  end
end
