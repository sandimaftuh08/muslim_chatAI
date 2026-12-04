defmodule MuslimChat.Knowledge.IslamicSource do
  use Ecto.Schema
  import Ecto.Changeset

  @source_types ~w(quran hadith tafsir fiqh aqidah akhlak sejarah doa)
  @verification_statuses ~w(unverified verified rejected)

  schema "islamic_sources" do
    field :source_name, :string
    field :source_type, :string
    field :author, :string
    field :publisher, :string
    field :edition, :string
    field :source_url, :string
    field :license_information, :string
    field :verification_status, :string, default: "unverified"

    has_many :documents, MuslimChat.Knowledge.IslamicDocument, foreign_key: :source_id

    timestamps(type: :utc_datetime)
  end

  def source_types, do: @source_types
  def verification_statuses, do: @verification_statuses

  def changeset(source, attrs) do
    source
    |> cast(attrs, [
      :source_name,
      :source_type,
      :author,
      :publisher,
      :edition,
      :source_url,
      :license_information,
      :verification_status
    ])
    |> validate_required([:source_name, :source_type])
    |> validate_inclusion(:source_type, @source_types)
    |> validate_inclusion(:verification_status, @verification_statuses)
    |> validate_length(:source_name, min: 2, max: 255)
    |> unique_constraint([:source_name, :source_type, :edition],
      name: :islamic_sources_name_type_edition_index
    )
  end

  def verification_changeset(source, status) do
    source
    |> cast(%{verification_status: status}, [:verification_status])
    |> validate_required([:verification_status])
    |> validate_inclusion(:verification_status, @verification_statuses)
  end
end
