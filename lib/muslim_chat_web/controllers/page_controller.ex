defmodule MuslimChatWeb.PageController do
  use MuslimChatWeb, :controller

  alias MuslimChat.Knowledge

  def home(conn, _params) do
    stats = %{
      verified_sources: Knowledge.source_stats().verified,
      category_counts: Knowledge.count_verified_documents_by_category()
    }

    render(conn, :home, stats: stats, page_title: "MUSLIM CHAT — Your Intelligent Islamic Assistant")
  end
end
