defmodule MuslimChatWeb.AdminLive do
  use MuslimChatWeb, :live_view

  alias MuslimChat.{Admin, Feedback, Knowledge}
  alias MuslimChat.Knowledge.{Importer, IslamicDocument, IslamicSource}

  @impl true
  def mount(_params, _session, socket) do
    socket =
      socket
      |> assign(:page_title, "Admin Dashboard — Knowledge Base & Audit")
      |> assign(:active_tab, :overview)
      |> assign(:source_form, to_form(Knowledge.change_source(%IslamicSource{}), as: "source"))
      |> assign(
        :document_form,
        to_form(Knowledge.change_document(%IslamicDocument{}), as: "document")
      )
      |> assign(:csv_source_name, "")
      |> assign(:csv_source_type, "hadith")
      |> assign(:csv_author, "")
      |> assign(:csv_edition, "")
      |> assign(:csv_license, "")
      |> allow_upload(:dataset,
        accept: ~w(.json .csv),
        max_entries: 1,
        max_file_size: Importer.max_file_bytes()
      )
      |> reload_admin_data()

    {:ok, socket}
  end

  @impl true
  def handle_event("switch_tab", %{"tab" => tab}, socket) do
    valid = ~w(overview sources documents import feedback audit)

    if tab in valid do
      {:noreply, assign(socket, :active_tab, String.to_atom(tab))}
    else
      {:noreply, socket}
    end
  end

  def handle_event("create_source", %{"source" => params}, socket) do
    # Sumber baru wajib berstatus unverified sampai diverifikasi admin secara eksplisit
    safe_params = Map.put(params, "verification_status", "unverified")

    case Knowledge.create_source(safe_params) do
      {:ok, source} ->
        Admin.log_action(socket.assigns.current_scope, "create_source", %{
          "source_id" => source.id,
          "source_name" => source.source_name,
          "source_type" => source.source_type
        })

        {:noreply,
         socket
         |> assign(:source_form, to_form(Knowledge.change_source(%IslamicSource{}), as: "source"))
         |> reload_admin_data()
         |> put_flash(
           :info,
           "Sumber '#{source.source_name}' ditambahkan dengan status Belum Diverifikasi."
         )}

      {:error, changeset} ->
        {:noreply, assign(socket, :source_form, to_form(changeset, as: "source"))}
    end
  end

  def handle_event("verify_source", %{"id" => raw_id, "status" => status}, socket)
      when status in ["unverified", "verified", "rejected"] do
    with {id, ""} <- Integer.parse(to_string(raw_id)),
         source when not is_nil(source) <- Knowledge.get_source(id),
         {:ok, updated} <- Knowledge.set_source_verification(source, status) do
      Admin.log_action(socket.assigns.current_scope, "set_source_verification", %{
        "source_id" => updated.id,
        "source_name" => updated.source_name,
        "status" => status
      })

      {:noreply,
       socket
       |> reload_admin_data()
       |> put_flash(
         :info,
         "Status sumber '#{updated.source_name}' diubah menjadi #{status_label(status)}."
       )}
    else
      _ -> {:noreply, put_flash(socket, :error, "Gagal memperbarui status verifikasi sumber.")}
    end
  end

  def handle_event("delete_source", %{"id" => raw_id}, socket) do
    with {id, ""} <- Integer.parse(to_string(raw_id)),
         source when not is_nil(source) <- Knowledge.get_source(id),
         {:ok, _} <- Knowledge.delete_source(source) do
      Admin.log_action(socket.assigns.current_scope, "delete_source", %{
        "source_id" => id,
        "source_name" => source.source_name
      })

      {:noreply,
       socket
       |> reload_admin_data()
       |> put_flash(:info, "Sumber '#{source.source_name}' beserta dokumennya telah dihapus.")}
    else
      _ -> {:noreply, put_flash(socket, :error, "Gagal menghapus sumber.")}
    end
  end

  def handle_event("create_document", %{"document" => params}, socket) do
    case Knowledge.create_document(params) do
      {:ok, doc} ->
        Admin.log_action(socket.assigns.current_scope, "create_document", %{
          "document_id" => doc.id,
          "category" => doc.category,
          "title" => doc.title
        })

        {:noreply,
         socket
         |> assign(
           :document_form,
           to_form(Knowledge.change_document(%IslamicDocument{}), as: "document")
         )
         |> reload_admin_data()
         |> put_flash(:info, "Dokumen '#{doc.title}' disimpan dan diindeks untuk FTS.")}

      {:error, changeset} ->
        {:noreply, assign(socket, :document_form, to_form(changeset, as: "document"))}
    end
  end

  def handle_event("delete_document", %{"id" => raw_id}, socket) do
    with {id, ""} <- Integer.parse(to_string(raw_id)) do
      doc = Knowledge.get_document!(id)
      {:ok, _} = Knowledge.delete_document(doc)

      Admin.log_action(socket.assigns.current_scope, "delete_document", %{
        "document_id" => id,
        "title" => doc.title
      })

      {:noreply,
       socket
       |> reload_admin_data()
       |> put_flash(:info, "Dokumen '#{doc.title}' berhasil dihapus.")}
    end
  rescue
    Ecto.NoResultsError ->
      {:noreply, put_flash(socket, :error, "Dokumen tidak ditemukan.")}
  end

  def handle_event("validate_upload", params, socket) do
    {:noreply,
     socket
     |> assign(
       :csv_source_name,
       Map.get(params, "csv_source_name", socket.assigns.csv_source_name)
     )
     |> assign(
       :csv_source_type,
       Map.get(params, "csv_source_type", socket.assigns.csv_source_type)
     )
     |> assign(:csv_author, Map.get(params, "csv_author", socket.assigns.csv_author))
     |> assign(:csv_edition, Map.get(params, "csv_edition", socket.assigns.csv_edition))
     |> assign(:csv_license, Map.get(params, "csv_license", socket.assigns.csv_license))}
  end

  def handle_event("import_dataset", params, socket) do
    csv_meta = %{
      "source_name" => Map.get(params, "csv_source_name", socket.assigns.csv_source_name),
      "source_type" => Map.get(params, "csv_source_type", socket.assigns.csv_source_type),
      "author" => Map.get(params, "csv_author", socket.assigns.csv_author),
      "edition" => Map.get(params, "csv_edition", socket.assigns.csv_edition),
      "license_information" => Map.get(params, "csv_license", socket.assigns.csv_license)
    }

    uploaded_results =
      consume_uploaded_entries(socket, :dataset, fn %{path: path}, entry ->
        with :ok <-
               Importer.validate_upload_metadata(
                 entry.client_name,
                 entry.client_type,
                 entry.client_size
               ),
             {:ok, content} <- File.read(path) do
          ext = entry.client_name |> Path.extname() |> String.downcase()

          res =
            if ext == ".json" do
              Importer.import_json(content)
            else
              Importer.import_csv(content, csv_meta)
            end

          {:ok, res}
        else
          {:error, msg} -> {:ok, {:error, msg}}
        end
      end)

    case uploaded_results do
      [{:ok, %{imported: count, source: source, errors: errs}}] ->
        Admin.log_action(socket.assigns.current_scope, "import_dataset", %{
          "source_id" => source.id,
          "source_name" => source.source_name,
          "imported_count" => count,
          "error_count" => length(errs)
        })

        {:noreply,
         socket
         |> reload_admin_data()
         |> put_flash(
           :info,
           "Import selesai: #{count} dokumen masuk ke '#{source.source_name}' (status: Belum Diverifikasi)."
         )}

      [{:error, reason}] ->
        {:noreply, put_flash(socket, :error, "Gagal import: #{reason}")}

      [] ->
        {:noreply, put_flash(socket, :error, "Pilih file .json atau .csv terlebih dahulu.")}
    end
  end

  def handle_event("delete_feedback", %{"id" => raw_id}, socket) do
    with {id, ""} <- Integer.parse(to_string(raw_id)),
         {:ok, _} <- Feedback.delete_feedback(id) do
      Admin.log_action(socket.assigns.current_scope, "delete_feedback", %{"feedback_id" => id})

      {:noreply,
       socket
       |> reload_admin_data()
       |> put_flash(:info, "Entri feedback dihapus.")}
    else
      _ -> {:noreply, put_flash(socket, :error, "Gagal menghapus feedback.")}
    end
  end

  defp reload_admin_data(socket) do
    socket
    |> assign(:stats, Admin.dashboard_stats())
    |> assign(:sources, Knowledge.list_sources())
    |> assign(:documents, Knowledge.list_documents(limit: 100))
    |> assign(:feedback_list, Feedback.list_recent_feedback(30))
    |> assign(:audit_logs, Admin.list_audit_logs(40))
  end

  defp status_label("verified"), do: "Terverifikasi"
  defp status_label("unverified"), do: "Belum Diverifikasi"
  defp status_label("rejected"), do: "Ditolak"
  defp status_label(other), do: other

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.workspace
      flash={@flash}
      current_scope={@current_scope}
      active_nav={:admin}
      page_title={@page_title}
    >
      <div class="mx-auto max-w-7xl px-4 sm:px-6 py-6 space-y-6">
        <%!-- Tab Navigasi Admin --%>
        <div class="flex flex-wrap gap-2 border-b mc-border pb-4">
          <button
            :for={
              {tab, label} <- [
                {:overview, "Ringkasan Statistik"},
                {:sources, "Sumber & Verifikasi"},
                {:documents, "Dokumen Pengetahuan"},
                {:import, "Import JSON / CSV"},
                {:feedback, "Feedback Pengguna"},
                {:audit, "Audit Log"}
              ]
            }
            type="button"
            id={"admin-tab-#{tab}"}
            phx-click="switch_tab"
            phx-value-tab={tab}
            class={[
              "px-3.5 py-2 rounded-xl text-xs sm:text-sm font-medium border transition cursor-pointer",
              @active_tab == tab && "bg-[#087A50] text-white border-[#A7F3D0]/30",
              @active_tab != tab && "mc-surface mc-border mc-text-muted hover:mc-text"
            ]}
          >
            {label}
          </button>
        </div>

        <%!-- TAB: OVERVIEW --%>
        <section :if={@active_tab == :overview} id="admin-overview-panel" class="space-y-6">
          <div class="grid sm:grid-cols-2 lg:grid-cols-4 gap-4">
            <div class="rounded-2xl border mc-border mc-surface p-5">
              <p class="text-xs mc-text-muted">Total Pengguna</p>
              <p class="text-2xl font-bold mc-mint mt-1">{@stats.users_count}</p>
            </div>
            <div class="rounded-2xl border mc-border mc-surface p-5">
              <p class="text-xs mc-text-muted">Total Percakapan</p>
              <p class="text-2xl font-bold mc-mint mt-1">{@stats.conversations_count}</p>
            </div>
            <div class="rounded-2xl border mc-border mc-surface p-5">
              <p class="text-xs mc-text-muted">Total Pertanyaan User</p>
              <p class="text-2xl font-bold mc-mint mt-1">{@stats.questions_count}</p>
            </div>
            <div class="rounded-2xl border mc-border mc-surface p-5">
              <p class="text-xs mc-text-muted">Dokumen Knowledge Base</p>
              <p class="text-2xl font-bold mc-gold mt-1">{@stats.documents_count}</p>
            </div>
          </div>

          <div class="grid md:grid-cols-2 gap-4">
            <div class="rounded-2xl border mc-border mc-surface p-5 space-y-3">
              <h3 class="text-sm font-bold mc-text">Status Verifikasi Sumber</h3>
              <div class="grid grid-cols-3 gap-3 text-center">
                <div class="rounded-xl mc-surface-2 border mc-border p-3">
                  <p class="text-lg font-bold mc-mint">{@stats.sources.verified}</p>
                  <p class="text-[11px] mc-text-muted">Terverifikasi</p>
                </div>
                <div class="rounded-xl mc-surface-2 border mc-border p-3">
                  <p class="text-lg font-bold mc-gold">{@stats.sources.unverified}</p>
                  <p class="text-[11px] mc-text-muted">Belum Diverifikasi</p>
                </div>
                <div class="rounded-xl mc-surface-2 border mc-border p-3">
                  <p class="text-lg font-bold text-red-400">{@stats.sources.rejected}</p>
                  <p class="text-[11px] mc-text-muted">Ditolak</p>
                </div>
              </div>
            </div>

            <div class="rounded-2xl border mc-border mc-surface p-5 space-y-3">
              <h3 class="text-sm font-bold mc-text">Statistik Feedback AI</h3>
              <div class="grid grid-cols-3 gap-3 text-center">
                <div class="rounded-xl mc-surface-2 border mc-border p-3">
                  <p class="text-lg font-bold mc-mint">{@stats.feedback.likes}</p>
                  <p class="text-[11px] mc-text-muted">Like</p>
                </div>
                <div class="rounded-xl mc-surface-2 border mc-border p-3">
                  <p class="text-lg font-bold text-red-400">{@stats.feedback.dislikes}</p>
                  <p class="text-[11px] mc-text-muted">Dislike</p>
                </div>
                <div class="rounded-xl mc-surface-2 border mc-border p-3">
                  <p class="text-lg font-bold mc-text">{@stats.feedback.total}</p>
                  <p class="text-[11px] mc-text-muted">Total</p>
                </div>
              </div>
            </div>
          </div>
        </section>

        <%!-- TAB: SOURCES --%>
        <section :if={@active_tab == :sources} id="admin-sources-panel" class="space-y-6">
          <div class="rounded-2xl border mc-border mc-surface p-5 space-y-4">
            <h3 class="text-base font-bold mc-text">Tambah Sumber Pengetahuan Islam</h3>
            <.form
              for={@source_form}
              id="admin-create-source-form"
              phx-submit="create_source"
              class="grid sm:grid-cols-2 lg:grid-cols-3 gap-3"
            >
              <.input field={@source_form[:source_name]} label="Nama Sumber / Kitab" required />
              <.input
                field={@source_form[:source_type]}
                type="select"
                label="Jenis Sumber"
                options={[
                  {"Al-Qur'an", "quran"},
                  {"Hadis", "hadith"},
                  {"Tafsir", "tafsir"},
                  {"Fikih", "fiqh"},
                  {"Akidah", "aqidah"},
                  {"Akhlak", "akhlak"},
                  {"Sejarah", "sejarah"},
                  {"Doa & Dzikir", "doa"}
                ]}
              />
              <.input field={@source_form[:author]} label="Pengarang / Penyusun" />
              <.input field={@source_form[:publisher]} label="Penerbit" />
              <.input field={@source_form[:edition]} label="Edisi / Tahun" />
              <.input field={@source_form[:license_information]} label="Informasi Lisensi" />
              <div class="sm:col-span-2 lg:col-span-3">
                <.button type="submit">Simpan Sumber (Status: Belum Diverifikasi)</.button>
              </div>
            </.form>
          </div>

          <.table id="admin-sources-table" rows={@sources}>
            <:col :let={s} label="Sumber">
              <p class="font-semibold mc-text">{s.source_name}</p>
              <p class="text-xs mc-text-muted">{s.author || "-"} · Edisi: {s.edition || "-"}</p>
            </:col>
            <:col :let={s} label="Kategori">
              <span class="px-2 py-0.5 rounded-full text-xs mc-surface-2 border mc-border uppercase">
                {s.source_type}
              </span>
            </:col>
            <:col :let={s} label="Status">
              <span class={[
                "px-2.5 py-0.5 rounded-full text-xs font-semibold",
                s.verification_status == "verified" && "bg-[#087A50]/30 mc-mint",
                s.verification_status == "unverified" && "bg-[#C5A35B]/20 mc-gold",
                s.verification_status == "rejected" && "bg-red-500/20 text-red-300"
              ]}>
                {status_label(s.verification_status)}
              </span>
            </:col>
            <:action :let={s}>
              <button
                type="button"
                id={"verify-source-btn-#{s.id}"}
                phx-click="verify_source"
                phx-value-id={s.id}
                phx-value-status="verified"
                class="px-2.5 py-1 rounded-lg text-xs bg-[#087A50] text-white cursor-pointer"
              >
                Verifikasi
              </button>
              <button
                type="button"
                id={"reject-source-btn-#{s.id}"}
                phx-click="verify_source"
                phx-value-id={s.id}
                phx-value-status="rejected"
                class="px-2.5 py-1 rounded-lg text-xs mc-surface-2 border mc-border mc-text-muted cursor-pointer"
              >
                Tolak
              </button>
              <button
                type="button"
                id={"delete-source-btn-#{s.id}"}
                phx-click="delete_source"
                phx-value-id={s.id}
                data-confirm="Hapus sumber ini beserta seluruh dokumennya?"
                class="px-2.5 py-1 rounded-lg text-xs border border-red-500/30 text-red-300 cursor-pointer"
              >
                Hapus
              </button>
            </:action>
          </.table>
        </section>

        <%!-- TAB: DOCUMENTS --%>
        <section :if={@active_tab == :documents} id="admin-documents-panel" class="space-y-6">
          <div class="rounded-2xl border mc-border mc-surface p-5 space-y-4">
            <h3 class="text-base font-bold mc-text">Tambah Dokumen Pengetahuan</h3>
            <.form
              for={@document_form}
              id="admin-create-document-form"
              phx-submit="create_document"
              class="grid sm:grid-cols-2 gap-3"
            >
              <.input
                field={@document_form[:source_id]}
                type="select"
                label="Sumber Kitab"
                options={
                  Enum.map(
                    @sources,
                    &{"#{&1.source_name} (#{status_label(&1.verification_status)})", &1.id}
                  )
                }
                required
              />
              <.input
                field={@document_form[:category]}
                type="select"
                label="Kategori"
                options={Enum.map(IslamicDocument.categories(), &{String.upcase(&1), &1})}
                required
              />
              <.input field={@document_form[:title]} label="Judul Dokumen" required />
              <.input field={@document_form[:reference_number]} label="Nomor Ayat / Hadis" />
              <.input field={@document_form[:chapter]} label="Bab / Topik" />
              <.input field={@document_form[:narrator]} label="Perawi (untuk Hadis)" />
              <.input field={@document_form[:hadith_grade]} label="Derajat Hadis" />
              <.input field={@document_form[:grading_scholar]} label="Ulama Penilai" />
              <div class="sm:col-span-2">
                <.input
                  field={@document_form[:content_arabic]}
                  type="textarea"
                  label="Teks Arab"
                  rows="2"
                />
              </div>
              <div class="sm:col-span-2">
                <.input
                  field={@document_form[:transliteration]}
                  type="textarea"
                  label="Transliterasi"
                  rows="2"
                />
              </div>
              <div class="sm:col-span-2">
                <.input
                  field={@document_form[:translation_id]}
                  type="textarea"
                  label="Terjemahan / Penjelasan (Bahasa Indonesia)"
                  rows="3"
                  required
                />
              </div>
              <div class="sm:col-span-2">
                <.button type="submit">Simpan & Indeks Dokumen</.button>
              </div>
            </.form>
          </div>

          <.table id="admin-documents-table" rows={@documents}>
            <:col :let={d} label="Dokumen">
              <p class="font-semibold mc-text">{d.title}</p>
              <p class="text-xs mc-text-muted">
                {d.source.source_name} · Ref: {d.reference_number || "-"}
              </p>
            </:col>
            <:col :let={d} label="Kategori">
              <span class="uppercase text-xs mc-mint font-semibold">{d.category}</span>
            </:col>
            <:col :let={d} label="Status Sumber">
              <span class="text-xs mc-text-muted">{status_label(d.source.verification_status)}</span>
            </:col>
            <:action :let={d}>
              <button
                type="button"
                phx-click="delete_document"
                phx-value-id={d.id}
                data-confirm="Hapus dokumen ini?"
                class="px-2.5 py-1 rounded-lg text-xs border border-red-500/30 text-red-300 cursor-pointer"
              >
                Hapus
              </button>
            </:action>
          </.table>
        </section>

        <%!-- TAB: IMPORT JSON / CSV --%>
        <section
          :if={@active_tab == :import}
          id="admin-import-panel"
          class="rounded-2xl border mc-border mc-surface p-6 space-y-5"
        >
          <div>
            <h3 class="text-base font-bold mc-text">Import Dataset JSON & CSV</h3>
            <p class="text-xs mc-text-muted mt-1">
              Maksimal 5 MB (.json atau .csv). Setiap sumber baru dari hasil import otomatis berstatus
              <strong>Belum Diverifikasi</strong>
              sampai disetujui oleh admin.
            </p>
          </div>

          <form
            phx-submit="import_dataset"
            phx-change="validate_upload"
            id="admin-import-form"
            class="space-y-4"
          >
            <div class="grid sm:grid-cols-2 lg:grid-cols-3 gap-3">
              <.input
                name="csv_source_name"
                value={@csv_source_name}
                label="Nama Sumber (wajib jika CSV)"
                placeholder="Contoh: Sahih Bukhari"
              />
              <.input
                name="csv_source_type"
                type="select"
                value={@csv_source_type}
                label="Jenis Sumber (jika CSV)"
                options={Enum.map(IslamicSource.source_types(), &{String.upcase(&1), &1})}
              />
              <.input name="csv_author" value={@csv_author} label="Pengarang (CSV)" />
              <.input name="csv_edition" value={@csv_edition} label="Edisi (CSV)" />
              <.input name="csv_license" value={@csv_license} label="Lisensi (CSV)" />
            </div>

            <div class="rounded-xl border border-dashed mc-border-strong mc-surface-2 p-5 space-y-2">
              <.live_file_input upload={@uploads.dataset} class="text-sm mc-text" />
              <p :for={err <- upload_errors(@uploads.dataset)} class="text-xs text-red-400">
                Upload error: {inspect(err)}
              </p>
            </div>

            <.button type="submit">Mulai Import Dataset</.button>
          </form>
        </section>

        <%!-- TAB: FEEDBACK --%>
        <section :if={@active_tab == :feedback} id="admin-feedback-panel">
          <.table id="admin-feedback-table" rows={@feedback_list}>
            <:col :let={f} label="Rating">
              <span class={[
                "px-2 py-0.5 rounded-full text-xs font-semibold uppercase",
                f.rating == "like" && "bg-[#087A50]/30 mc-mint",
                f.rating == "dislike" && "bg-red-500/20 text-red-300"
              ]}>
                {f.rating}
              </span>
            </:col>
            <:col :let={f} label="Pengguna">
              <span class="text-xs mc-text">{(f.user && f.user.email) || "Tamu"}</span>
            </:col>
            <:col :let={f} label="Cuplikan Jawaban">
              <p class="text-xs mc-text-muted line-clamp-2">{f.message && f.message.content}</p>
            </:col>
            <:action :let={f}>
              <button
                type="button"
                phx-click="delete_feedback"
                phx-value-id={f.id}
                class="px-2.5 py-1 rounded-lg text-xs border border-red-500/30 text-red-300 cursor-pointer"
              >
                Hapus
              </button>
            </:action>
          </.table>
        </section>

        <%!-- TAB: AUDIT LOG --%>
        <section :if={@active_tab == :audit} id="admin-audit-panel">
          <.table id="admin-audit-table" rows={@audit_logs}>
            <:col :let={log} label="Waktu">
              <span class="text-xs mc-text-muted">{Calendar.strftime(
                log.inserted_at,
                "%Y-%m-%d %H:%M:%S"
              )}</span>
            </:col>
            <:col :let={log} label="Admin">
              <span class="text-xs mc-text">{(log.user && log.user.email) || "Sistem"}</span>
            </:col>
            <:col :let={log} label="Aksi">
              <span class="text-xs font-semibold mc-mint">{log.action}</span>
            </:col>
            <:col :let={log} label="Detail">
              <code class="text-xs mc-text-muted">{Jason.encode!(log.details)}</code>
            </:col>
          </.table>
        </section>
      </div>
    </Layouts.workspace>
    """
  end
end
