defmodule MuslimChatWeb.UserLive.Login do
  use MuslimChatWeb, :live_view

  alias MuslimChat.Accounts

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <div class="mx-auto max-w-md rounded-2xl border mc-border mc-surface p-6 sm:p-8 shadow-xl space-y-5">
        <div class="text-center space-y-3">
          <div class="flex justify-center">
            <.brand_logo size="md" show_tagline={true} />
          </div>
          <.header>
            Masuk ke MUSLIM CHAT
            <:subtitle>
              <%= if @current_scope && @current_scope.user do %>
                Anda perlu autentikasi ulang untuk mengubah pengaturan sensitif akun.
              <% else %>
                Belum punya akun? <.link
                  navigate={~p"/users/register"}
                  class="font-semibold mc-mint hover:underline"
                  phx-no-format
                >Daftar akun baru</.link>
              <% end %>
            </:subtitle>
          </.header>
        </div>

        <.form
          :let={f}
          for={@form}
          id="login_form_password"
          action={~p"/users/log-in"}
          phx-submit="submit_password"
          phx-trigger-action={@trigger_submit}
          class="space-y-3"
        >
          <.input
            readonly={!!(@current_scope && @current_scope.user)}
            field={f[:email]}
            type="email"
            label="Email"
            autocomplete="username"
            spellcheck="false"
            required
            phx-mounted={JS.focus()}
          />
          <.input
            field={@form[:password]}
            type="password"
            label="Password"
            autocomplete="current-password"
            spellcheck="false"
            required
          />
          <.button class="w-full" name={@form[:remember_me].name} value="true">
            Masuk dan Tetap Login <span aria-hidden="true">→</span>
          </.button>
          <.button variant="secondary" class="w-full">
            Masuk Sesi Ini Saja
          </.button>
        </.form>

        <div class="flex items-center gap-3 text-xs mc-text-muted">
          <div class="h-px flex-1 bg-[var(--mc-border)]" />
          <span>atau masuk via tautan email</span>
          <div class="h-px flex-1 bg-[var(--mc-border)]" />
        </div>

        <.form
          :let={f}
          for={@form}
          id="login_form_magic"
          action={~p"/users/log-in"}
          phx-submit="submit_magic"
          class="space-y-3"
        >
          <.input
            readonly={!!(@current_scope && @current_scope.user)}
            field={f[:email]}
            type="email"
            label="Email untuk Magic Link"
            autocomplete="username"
            spellcheck="false"
            required
          />
          <.button variant="secondary" class="w-full">
            Log in with email <span aria-hidden="true">→</span>
          </.button>
        </.form>

        <div
          :if={local_mail_adapter?()}
          class="rounded-xl border mc-border mc-surface-2 p-3 text-xs mc-text-muted"
        >
          Mode development aktif. Email magic link lokal dapat dilihat di <.link
            href="/dev/mailbox"
            class="mc-mint underline"
          >/dev/mailbox</.link>.
        </div>
      </div>
    </Layouts.app>
    """
  end

  @impl true
  def mount(_params, _session, socket) do
    email =
      Phoenix.Flash.get(socket.assigns.flash, :email) ||
        get_in(socket.assigns, [:current_scope, Access.key(:user), Access.key(:email)])

    form = to_form(%{"email" => email}, as: "user")

    {:ok, assign(socket, form: form, trigger_submit: false)}
  end

  @impl true
  def handle_event("submit_password", _params, socket) do
    {:noreply, assign(socket, :trigger_submit, true)}
  end

  def handle_event("submit_magic", %{"user" => %{"email" => email}}, socket) do
    if user = Accounts.get_user_by_email(email) do
      Accounts.deliver_login_instructions(
        user,
        &url(~p"/users/log-in/#{&1}")
      )
    end

    info =
      "If your email is in our system, you will receive instructions for logging in shortly."

    {:noreply,
     socket
     |> put_flash(:info, info)
     |> push_navigate(to: ~p"/users/log-in")}
  end

  defp local_mail_adapter? do
    Application.get_env(:muslim_chat, MuslimChat.Mailer)[:adapter] == Swoosh.Adapters.Local
  end
end
