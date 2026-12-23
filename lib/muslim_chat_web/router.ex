defmodule MuslimChatWeb.Router do
  use MuslimChatWeb, :router

  import MuslimChatWeb.UserAuth

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {MuslimChatWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug :fetch_current_scope_for_user
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", MuslimChatWeb do
    pipe_through :browser

    get "/", PageController, :home
  end

  # Enable LiveDashboard and Swoosh mailbox preview in development
  if Application.compile_env(:muslim_chat, :dev_routes) do
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: MuslimChatWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end

  ## Rute yang memerlukan pengguna terautentikasi
  scope "/", MuslimChatWeb do
    pipe_through [:browser, :require_authenticated_user]

    live_session :require_authenticated_user,
      on_mount: [{MuslimChatWeb.UserAuth, :require_authenticated}] do
      live "/users/settings", UserLive.Settings, :edit
      live "/users/settings/confirm-email/:token", UserLive.Settings, :confirm_email
    end

    post "/users/update-password", UserSessionController, :update_password
  end

  ## Rute khusus Admin (role == "admin")
  scope "/", MuslimChatWeb do
    pipe_through [:browser, :require_authenticated_user, :require_admin_user]

    live_session :require_admin_user,
      on_mount: [{MuslimChatWeb.UserAuth, :require_admin}] do
      live "/admin", AdminLive, :index
    end
  end

  ## Rute publik & opsional login (memanfaatkan :current_scope bila sudah masuk)
  scope "/", MuslimChatWeb do
    pipe_through [:browser]

    live_session :current_user,
      on_mount: [{MuslimChatWeb.UserAuth, :mount_current_scope}] do
      live "/chat", ChatLive, :index
      live "/chat/:id", ChatLive, :show
      live "/quran", QuranLive, :index
      live "/quran/:surah_number", QuranLive, :show
      live "/hadis", HadithLive, :index
      live "/hadis/:id", HadithLive, :show
      live "/tafsir", TafsirLive, :index
      live "/doa", DuasLive, :index
      live "/ibadah", IbadahLive, :index

      live "/users/register", UserLive.Registration, :new
      live "/users/log-in", UserLive.Login, :new
      live "/users/log-in/:token", UserLive.Confirmation, :new
    end

    post "/users/log-in", UserSessionController, :create
    delete "/users/log-out", UserSessionController, :delete
  end
end
