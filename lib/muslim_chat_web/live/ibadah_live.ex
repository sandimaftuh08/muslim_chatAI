defmodule MuslimChatWeb.IbadahLive do
  use MuslimChatWeb, :live_view

  alias MuslimChat.Fiqh

  @tabs [
    {"", "Semua"},
    {"fiqh", "Fikih & Ibadah (4 Mazhab)"},
    {"aqidah", "Akidah & Tauhid"},
    {"akhlak", "Akhlak Muslim"},
    {"sejarah", "Sejarah Islam"}
  ]

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "Panduan Ibadah & Ilmu Islam")
     |> assign(:tabs, @tabs)
     |> assign(:selected_category, "")
     |> assign(:query, "")
     |> assign(:guides, Fiqh.list_guides())}
  end

  @impl true
  def handle_event("select_category", %{"category" => category}, socket) do
    guides = Fiqh.list_guides(category: category, query: socket.assigns.query)
    {:noreply, assign(socket, selected_category: category, guides: guides)}
  end

  def handle_event("search_guides", %{"q" => q}, socket) do
    guides = Fiqh.list_guides(category: socket.assigns.selected_category, query: q)
    {:noreply, assign(socket, query: q, guides: guides)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.workspace
      flash={@flash}
      current_scope={@current_scope}
      active_nav={:ibadah}
      page_title={@page_title}
    >
      <div class="mx-auto max-w-6xl px-4 sm:px-6 py-6 space-y-6">
        <section class="rounded-2xl border mc-border mc-surface p-5 space-y-4">
          <div class="flex flex-col md:flex-row md:items-center justify-between gap-3">
            <div>
              <h2 class="text-lg font-bold mc-text">
                Panduan Ibadah, Fikih, Akidah, Akhlak & Sejarah Islam
              </h2>
              <p class="text-xs mc-text-muted">
                Materi ibadah, perbandingan empat mazhab (Hanafi, Maliki, Syafi'i, Hanbali), tauhid, akhlak, serta sejarah peradaban Islam.
              </p>
            </div>

            <form phx-change="search_guides" id="ibadah-search-form" class="w-full md:w-80">
              <input
                type="search"
                name="q"
                id="ibadah-search-input"
                value={@query}
                phx-debounce="250"
                placeholder="Cari wudhu, shalat, zakat, mazhab..."
                class="w-full rounded-xl border mc-border mc-surface-2 px-3.5 py-2 text-sm mc-text placeholder:text-[var(--mc-text-muted)]/60 focus:outline-none focus:border-[#087A50]"
              />
            </form>
          </div>

          <div class="flex flex-wrap gap-2">
            <button
              :for={{slug, label} <- @tabs}
              type="button"
              id={"ibadah-tab-#{if slug == "", do: "all", else: slug}"}
              phx-click="select_category"
              phx-value-category={slug}
              class={[
                "px-3 py-1.5 rounded-xl text-xs font-medium border transition cursor-pointer",
                @selected_category == slug && "bg-[#087A50] text-white border-[#A7F3D0]/30",
                @selected_category != slug && "mc-surface-2 mc-border mc-text-muted hover:mc-text"
              ]}
            >
              {label}
            </button>
          </div>
        </section>

        <%= if @guides == [] do %>
          <div class="rounded-2xl border mc-border mc-surface p-6 text-center text-sm mc-text-muted">
            Belum ada panduan terverifikasi yang cocok dengan filter tersebut.
          </div>
        <% else %>
          <div id="ibadah-list" class="space-y-4">
            <article
              :for={item <- @guides}
              id={"ibadah-card-#{item.id}"}
              class="rounded-2xl border mc-border mc-surface p-5 space-y-3"
            >
              <div class="flex flex-wrap items-center justify-between gap-2 border-b mc-border pb-2.5">
                <div class="flex items-center gap-2">
                  <span class="px-2.5 py-0.5 rounded-full text-[11px] font-semibold uppercase bg-[#087A50]/25 mc-mint">
                    {item.category}
                  </span>
                  <span :if={item.chapter} class="text-xs mc-gold font-medium">{item.chapter}</span>
                </div>
                <span class="text-xs mc-text-muted">{item.source.source_name}</span>
              </div>

              <h3 class="text-base font-bold mc-text">{item.title}</h3>

              <p
                :if={item.content_arabic}
                class="mc-arabic text-xl text-right mc-text"
                lang="ar"
                dir="rtl"
              >
                {item.content_arabic}
              </p>

              <p class="text-sm mc-text leading-relaxed whitespace-pre-line">
                {item.translation_id}
              </p>

              <div class="pt-2 flex items-center justify-between text-xs mc-text-muted">
                <span>Referensi: {item.reference_number || item.source.author || "-"}</span>
                <.link
                  navigate={~p"/chat?#{%{q: "Jelaskan lebih lanjut mengenai #{item.title}"}}"}
                  class="mc-mint font-semibold hover:underline"
                >
                  Tanya AI lebih rinci &rarr;
                </.link>
              </div>
            </article>
          </div>
        <% end %>
      </div>
    </Layouts.workspace>
    """
  end
end
