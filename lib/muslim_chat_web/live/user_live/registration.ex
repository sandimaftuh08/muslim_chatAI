defmodule MuslimChatWeb.UserLive.Registration do
  use MuslimChatWeb, :live_view

  alias MuslimChat.Accounts
  alias MuslimChat.Accounts.User

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_scope={@current_scope}>
      <div class="mx-auto max-w-md rounded-2xl border mc-border mc-surface p-6 sm:p-8 shadow-xl space-y-6">
        <div class="text-center space-y-3">
          <div class="flex justify-center">
            <.brand_logo size="md" show_tagline={true} />
          </div>
          <.header>
            Daftar Akun MUSLIM CHAT
            <:subtitle>
              Sudah punya akun?
              <.link navigate={~p"/users/log-in"} class="font-semibold mc-mint hover:underline">
                Masuk sekarang
              </.link>
            </:subtitle>
          </.header>
        </div>

        <.form
          for={@form}
          id="registration_form"
          phx-submit="save"
          phx-change="validate"
          class="space-y-3"
        >
          <.input
            field={@form[:name]}
            type="text"
            label="Nama Lengkap"
            placeholder="Contoh: Ahmad Fauzan"
            autocomplete="name"
            required
            phx-mounted={JS.focus()}
          />

          <.input
            field={@form[:email]}
            type="email"
            label="Email"
            placeholder="nama@contoh.com"
            autocomplete="username"
            spellcheck="false"
            required
          />

          <.input
            field={@form[:password]}
            type="password"
            label="Password (minimal 8 karakter)"
            autocomplete="new-password"
            spellcheck="false"
            required
          />

          <.button phx-disable-with="Mendaftarkan akun..." class="w-full mt-2">
            Buat Akun
          </.button>
        </.form>
      </div>
    </Layouts.app>
    """
  end

  @impl true
  def mount(_params, _session, %{assigns: %{current_scope: %{user: user}}} = socket)
      when not is_nil(user) do
    {:ok, redirect(socket, to: MuslimChatWeb.UserAuth.signed_in_path(socket))}
  end

  def mount(_params, _session, socket) do
    changeset = Accounts.change_user_registration(%User{}, %{}, validate_unique: false)

    {:ok, assign_form(socket, changeset), temporary_assigns: [form: nil]}
  end

  @impl true
  def handle_event("save", %{"user" => user_params}, socket) do
    case Accounts.register_user_with_password(user_params) do
      {:ok, user} ->
        {:noreply,
         socket
         |> put_flash(
           :info,
           "Akun #{user.email} berhasil dibuat. Silakan masuk menggunakan email dan password Anda."
         )
         |> push_navigate(to: ~p"/users/log-in")}

      {:error, %Ecto.Changeset{} = changeset} ->
        {:noreply, assign_form(socket, changeset)}
    end
  end

  def handle_event("validate", %{"user" => user_params}, socket) do
    changeset =
      Accounts.change_user_registration(%User{}, user_params,
        validate_unique: false,
        hash_password: false
      )

    {:noreply, assign_form(socket, Map.put(changeset, :action, :validate))}
  end

  defp assign_form(socket, %Ecto.Changeset{} = changeset) do
    form = to_form(changeset, as: "user")
    assign(socket, form: form)
  end
end
