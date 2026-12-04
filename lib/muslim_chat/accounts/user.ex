defmodule MuslimChat.Accounts.User do
  use Ecto.Schema
  import Ecto.Changeset

  @roles ~w(user admin)

  schema "users" do
    field :name, :string
    field :email, :string
    field :role, :string, default: "user"
    field :password, :string, virtual: true, redact: true
    field :hashed_password, :string, redact: true
    field :confirmed_at, :utc_datetime
    field :authenticated_at, :utc_datetime, virtual: true

    timestamps(type: :utc_datetime)
  end

  def roles, do: @roles

  def admin?(%__MODULE__{role: "admin"}), do: true
  def admin?(_), do: false

  @doc """
  A user changeset for full password-based registration (name, email, password).
  """
  def registration_changeset(user, attrs, opts \\ []) do
    user
    |> cast(attrs, [:name, :email, :password])
    |> validate_name()
    |> validate_email(Keyword.put(opts, :check_changed, false))
    |> validate_password(opts)
  end

  @doc """
  A user changeset for updating display name in user profile.
  """
  def profile_changeset(user, attrs) do
    user
    |> cast(attrs, [:name])
    |> validate_name()
  end

  @doc """
  A user changeset for changing user role (admin action only).
  """
  def role_changeset(user, attrs) do
    user
    |> cast(attrs, [:role])
    |> validate_required([:role])
    |> validate_inclusion(:role, @roles)
  end

  defp validate_name(changeset) do
    changeset
    |> validate_required([:name], message: "nama wajib diisi")
    |> validate_length(:name, min: 2, max: 100)
  end

  @doc """
  A user changeset for registering or changing the email.

  It requires the email to change otherwise an error is added.
  """
  def email_changeset(user, attrs, opts \\ []) do
    user
    |> cast(attrs, [:email])
    |> validate_email(opts)
  end

  defp validate_email(changeset, opts) do
    changeset =
      changeset
      |> validate_required([:email])
      |> validate_format(:email, ~r/^[^@,;\s]+@[^@,;\s]+$/,
        message: "must have the @ sign and no spaces"
      )
      |> validate_length(:email, max: 160)

    changeset =
      if Keyword.get(opts, :validate_unique, true) do
        changeset
        |> unsafe_validate_unique(:email, MuslimChat.Repo)
        |> unique_constraint(:email)
      else
        changeset
      end

    if Keyword.get(opts, :check_changed, true) and Keyword.get(opts, :validate_unique, true) do
      validate_email_changed(changeset)
    else
      changeset
    end
  end

  defp validate_email_changed(changeset) do
    if get_field(changeset, :email) && get_change(changeset, :email) == nil do
      add_error(changeset, :email, "did not change")
    else
      changeset
    end
  end

  @doc """
  A user changeset for changing the password.
  """
  def password_changeset(user, attrs, opts \\ []) do
    user
    |> cast(attrs, [:password])
    |> validate_confirmation(:password, message: "does not match password")
    |> validate_password(opts)
  end

  defp validate_password(changeset, opts) do
    min_length = Keyword.get(opts, :min_password_length, 12)

    changeset
    |> validate_required([:password])
    |> validate_length(:password, min: min_length, max: 72)
    |> maybe_hash_password(opts)
  end

  defp maybe_hash_password(changeset, opts) do
    hash_password? = Keyword.get(opts, :hash_password, true)
    password = get_change(changeset, :password)

    if hash_password? && password && changeset.valid? do
      changeset
      |> put_change(:hashed_password, Pbkdf2.hash_pwd_salt(password))
      |> delete_change(:password)
    else
      changeset
    end
  end

  @doc """
  Confirms the account by setting `confirmed_at`.
  """
  def confirm_changeset(user) do
    now = DateTime.utc_now(:second)
    change(user, confirmed_at: now)
  end

  @doc """
  Verifies the password.
  """
  def valid_password?(%MuslimChat.Accounts.User{hashed_password: hashed_password}, password)
      when is_binary(hashed_password) and byte_size(password) > 0 do
    Pbkdf2.verify_pass(password, hashed_password)
  end

  def valid_password?(_, _) do
    Pbkdf2.no_user_verify()
    false
  end
end
