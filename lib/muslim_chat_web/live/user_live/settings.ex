defmodule MuslimChatWeb.UserLive.Settings do
  use MuslimChatWeb, :live_view

  on_mount {MuslimChatWeb.UserAuth, :require_sudo_mode}

  alias MuslimChat.{Accounts, Conversations}

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.workspace
      flash={@flash}
      current_scope={@current_scope}
      active_nav={:settings}
      page_title="Profil & Pengaturan Akun"
    >
      <div class="mx-auto max-w-3xl px-4 sm:px-6 py-8 space-y-6">
        <section class="rounded-2xl border mc-border mc-surface p-6 space-y-4">
          <div class="flex flex-wrap items-center justify-between gap-4 border-b mc-border pb-4">
            <div class="flex items-center gap-3">
              <div class="size-12 rounded-full bg-[#087A50] text-white flex items-center justify-center text-lg font-bold">
                {String.first(@current_scope.user.name || @current_scope.user.email)
                |> String.upcase()}
              </div>
              <div>
                <h2 class="text-lg font-bold mc-text">
                  {@current_scope.user.name || "Pengguna Muslim Chat"}
                </h2>
                <p class="text-xs mc-text-muted">
                  {@current_scope.user.email} · Peran:
                  <span class="uppercase mc-mint font-semibold">{@current_scope.user.role}</span>
                </p>
              </div>
            </div>

            <.link
              navigate={~p"/chat"}
              class="mc-btn-primary px-4 py-2 rounded-xl text-xs font-semibold"
            >
              Buka Riwayat Chat ({length(@conversations)})
            </.link>
          </div>

          <.form for={@profile_form} id="profile_form" phx-submit="update_profile" class="space-y-3">
            <.input field={@profile_form[:name]} type="text" label="Nama Profil" required />
            <.button variant="primary" phx-disable-with="Menyimpan...">Simpan Profil</.button>
          </.form>
        </section>

        <section class="rounded-2xl border mc-border mc-surface p-6 space-y-4">
          <h3 class="text-base font-bold mc-text">Ubah Alamat Email</h3>
          <.form
            for={@email_form}
            id="email_form"
            phx-submit="update_email"
            phx-change="validate_email"
            class="space-y-3"
          >
            <.input
              field={@email_form[:email]}
              type="email"
              label="Email"
              autocomplete="username"
              spellcheck="false"
              required
            />
            <.button variant="primary" phx-disable-with="Mengubah...">Change Email</.button>
          </.form>
        </section>

        <section class="rounded-2xl border mc-border mc-surface p-6 space-y-4">
          <h3 class="text-base font-bold mc-text">Ubah Password</h3>
          <.form
            for={@password_form}
            id="password_form"
            action={~p"/users/update-password"}
            method="post"
            phx-change="validate_password"
            phx-submit="update_password"
            phx-trigger-action={@trigger_submit}
            class="space-y-3"
          >
            <input
              name={@password_form[:email].name}
              type="hidden"
              id="hidden_user_email"
              spellcheck="false"
              value={@current_email}
            />
            <.input
              field={@password_form[:password]}
              type="password"
              label="Password Baru"
              autocomplete="new-password"
              spellcheck="false"
              required
            />
            <.input
              field={@password_form[:password_confirmation]}
              type="password"
              label="Konfirmasi Password Baru"
              autocomplete="new-password"
              spellcheck="false"
            />
            <.button variant="primary" phx-disable-with="Menyimpan...">
              Save Password
            </.button>
          </.form>
        </section>
      </div>
    </Layouts.workspace>
    """
  end

  @impl true
  def mount(%{"token" => token}, _session, socket) do
    socket =
      case Accounts.update_user_email(socket.assigns.current_scope.user, token) do
        {:ok, _user} ->
          put_flash(socket, :info, "Email changed successfully.")

        {:error, _} ->
          put_flash(socket, :error, "Email change link is invalid or it has expired.")
      end

    {:ok, push_navigate(socket, to: ~p"/users/settings")}
  end

  def mount(_params, _session, socket) do
    scope = socket.assigns.current_scope
    user = scope.user
    profile_changeset = Accounts.change_user_profile(user)
    email_changeset = Accounts.change_user_email(user, %{}, validate_unique: false)
    password_changeset = Accounts.change_user_password(user, %{}, hash_password: false)
    conversations = Conversations.list_conversations(scope)

    socket =
      socket
      |> assign(:current_email, user.email)
      |> assign(:conversations, conversations)
      |> assign(:profile_form, to_form(profile_changeset, as: "profile"))
      |> assign(:email_form, to_form(email_changeset))
      |> assign(:password_form, to_form(password_changeset))
      |> assign(:trigger_submit, false)

    {:ok, socket}
  end

  @impl true
  def handle_event("update_profile", %{"profile" => params}, socket) do
    user = socket.assigns.current_scope.user

    case Accounts.update_user_profile(user, params) do
      {:ok, updated_user} ->
        updated_scope = %{socket.assigns.current_scope | user: updated_user}

        {:noreply,
         socket
         |> assign(:current_scope, updated_scope)
         |> assign(
           :profile_form,
           to_form(Accounts.change_user_profile(updated_user), as: "profile")
         )
         |> put_flash(:info, "Profil berhasil diperbarui.")}

      {:error, changeset} ->
        {:noreply, assign(socket, :profile_form, to_form(changeset, as: "profile"))}
    end
  end

  def handle_event("validate_email", params, socket) do
    %{"user" => user_params} = params

    email_form =
      socket.assigns.current_scope.user
      |> Accounts.change_user_email(user_params, validate_unique: false)
      |> Map.put(:action, :validate)
      |> to_form()

    {:noreply, assign(socket, email_form: email_form)}
  end

  def handle_event("update_email", params, socket) do
    %{"user" => user_params} = params
    user = socket.assigns.current_scope.user
    true = Accounts.sudo_mode?(user)

    case Accounts.change_user_email(user, user_params) do
      %{valid?: true} = changeset ->
        Accounts.deliver_user_update_email_instructions(
          Ecto.Changeset.apply_action!(changeset, :insert),
          user.email,
          &url(~p"/users/settings/confirm-email/#{&1}")
        )

        info = "A link to confirm your email change has been sent to the new address."
        {:noreply, socket |> put_flash(:info, info)}

      changeset ->
        {:noreply, assign(socket, :email_form, to_form(changeset, action: :insert))}
    end
  end

  def handle_event("validate_password", params, socket) do
    %{"user" => user_params} = params

    password_form =
      socket.assigns.current_scope.user
      |> Accounts.change_user_password(user_params, hash_password: false)
      |> Map.put(:action, :validate)
      |> to_form()

    {:noreply, assign(socket, password_form: password_form)}
  end

  def handle_event("update_password", params, socket) do
    %{"user" => user_params} = params
    user = socket.assigns.current_scope.user
    true = Accounts.sudo_mode?(user)

    case Accounts.change_user_password(user, user_params) do
      %{valid?: true} = changeset ->
        {:noreply, assign(socket, trigger_submit: true, password_form: to_form(changeset))}

      changeset ->
        {:noreply, assign(socket, password_form: to_form(changeset, action: :insert))}
    end
  end
end
