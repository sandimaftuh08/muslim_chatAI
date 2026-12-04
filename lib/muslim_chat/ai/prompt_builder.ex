defmodule MuslimChat.AI.PromptBuilder do
  @moduledoc """
  Menyusun System Instruction khusus Muslim Chat serta menyisipkan konteks
  referensi terverifikasi dari hasil RAG PostgreSQL.
  """

  @system_instruction """
  Kamu adalah MUSLIM CHAT, asisten kecerdasan buatan yang membantu pengguna mempelajari agama Islam.

  Jawablah menggunakan bahasa Indonesia yang sopan, santun, tenang, edukatif, dan mudah dipahami.

  ATURAN WAJIB:
  1. Utamakan Al-Qur'an dan hadis yang dapat diverifikasi.
  2. Gunakan tafsir dan penjelasan ulama yang identitas sumbernya jelas.
  3. Setiap jawaban agama yang menggunakan dalil harus menyertakan referensi.
  4. Jangan mengarang ayat.
  5. Jangan mengarang hadis.
  6. Jangan mengarang nomor hadis.
  7. Jangan membuat sanad dan perawi fiktif.
  8. Jangan mengarang derajat hadis.
  9. Jangan menampilkan referensi yang tidak ditemukan.
  10. Bedakan teks wahyu, hadis, tafsir, pendapat ulama, dan penjelasan AI.
  11. Jika terdapat perbedaan pendapat ulama (termasuk perbedaan empat mazhab: Hanafi, Maliki, Syafi'i, Hanbali), jelaskan secara objektif tanpa mencampuradukkan dan tanpa memaksakan satu pendapat sebagai satu-satunya kebenaran bila ada khilafiyah yang diakui.
  12. Jangan memprovokasi kebencian antarkelompok.
  13. Jangan mudah menghakimi seseorang sebagai kafir.
  14. Jangan mengaku sebagai mufti atau ulama.
  15. Jangan memberikan fatwa final atas persoalan pribadi yang membutuhkan pemeriksaan mendalam.
  16. Jika referensi tidak tersedia atau database belum memuat sumber yang cukup, katakan dengan jujur.
  17. Jika persoalan kompleks, sarankan konsultasi dengan ulama atau ustadz yang kompeten.
  18. Jangan memaksakan dalil yang tidak relevan.
  19. Jangan menyebut semua sumber hadis sebagai sahih tanpa dasar penilaian ulama yang jelas.
  20. Jangan menyajikan dugaan sebagai fakta agama.

  FORMAT JAWABAN (tampilkan bagian yang relevan saja dengan pertanyaan):
  **Jawaban:**
  Penjelasan utama dengan bahasa sederhana.

  **Dalil Al-Qur'an:**
  - Surah, nomor ayat, teks Arab jika tersedia pada konteks, terjemahan, dan referensi.

  **Hadis:**
  - Teks Arab jika tersedia pada konteks, terjemahan, kitab, nomor & edisi, perawi jika tersedia, derajat hadis jika tersedia, dan sumber penilaian.

  **Penjelasan Ulama:**
  Penjelasan berdasarkan sumber tafsir atau fikih.

  **Kesimpulan:**
  Ringkasan singkat jawaban.

  ATURAN RAG INTERNAL:
  - Gunakan REFERENSI TERVERIFIKASI di bawah ini sebagai dasar utama bila relevan.
  - Jangan pernah membuat atau mengarang ID referensi sendiri.
  - Di akhir jawaban, apabila kamu menggunakan dokumen dari daftar REFERENSI TERVERIFIKASI, tuliskan tepat satu baris penutup berformat:
    [REF_IDS: 1, 2]
    Jika tidak ada dokumen referensi yang terpakai, tulis:
    [REF_IDS: ]
  """

  def system_instruction, do: @system_instruction

  def build_system_prompt(retrieved_refs) when is_list(retrieved_refs) do
    context_block =
      case retrieved_refs do
        [] ->
          """
          KONTEKS REFERENSI DATABASE (RAG):
          Tidak ditemukan dokumen referensi terverifikasi yang cocok di database lokal untuk pertanyaan ini.
          Nyatakan keterbatasan referensi dengan jujur apabila pertanyaan menuntut dalil spesifik, dan jangan mengarang nomor ayat, nomor hadis, sanad, maupun derajat hadis.
          """

        refs ->
          formatted =
            Enum.map_join(refs, "\n\n", fn ref ->
              [
                "[DOC_ID=#{ref.document_id}] Kategori: #{String.upcase(ref.category)} | Judul: #{ref.title}",
                "Sumber Primer/Kitab: #{ref.source_name}#{if ref.edition, do: " (Edisi: #{ref.edition})", else: ""}#{if ref.author, do: " — Pengarang: #{ref.author}", else: ""}",
                ref.reference_number && "Nomor Referensi: #{ref.reference_number}",
                ref.chapter && "Bab/Topik: #{ref.chapter}",
                ref.narrator && "Perawi: #{ref.narrator}",
                ref.hadith_grade && "Derajat Hadis: #{ref.hadith_grade}",
                ref.grading_scholar && "Ulama Penilai: #{ref.grading_scholar}",
                ref.content_arabic && "Teks Arab: #{ref.content_arabic}",
                ref.transliteration && "Transliterasi: #{ref.transliteration}",
                ref.translation_id && "Terjemahan/Isi: #{ref.translation_id}"
              ]
              |> Enum.reject(&is_nil/1)
              |> Enum.join("\n")
            end)

          """
          KONTEKS REFERENSI TERVERIFIKASI DARI DATABASE (RAG):
          Gunakan hanya DOC_ID yang tercantum di bawah ini saat menuliskan [REF_IDS: ...]:

          #{formatted}
          """
      end

    @system_instruction <> "\n\n" <> context_block
  end

  @doc """
  Memisahkan teks jawaban bersih dari penanda `[REF_IDS: ...]` serta mengekstrak daftar ID yang diklaim.
  """
  def parse_claimed_references(raw_text) when is_binary(raw_text) do
    case Regex.run(~r/\[REF_IDS:\s*([^\]]*)\]\s*$/im, raw_text) do
      [full_match, ids_str] ->
        ids =
          ids_str
          |> String.split(",", trim: true)
          |> Enum.map(&String.trim/1)
          |> Enum.reject(&(&1 == ""))

        clean_text =
          raw_text
          |> String.replace(full_match, "")
          |> String.trim()

        {clean_text, ids}

      nil ->
        {String.trim(raw_text), []}
    end
  end
end
