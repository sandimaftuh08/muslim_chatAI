defmodule MuslimChat.KnowledgeFeaturesTest do
  use MuslimChat.DataCase, async: true

  alias MuslimChat.{Duas, Fiqh, Hadith, Knowledge, Quran, Tafsir}
  alias MuslimChat.Knowledge.Importer

  setup do
    {:ok, q_src} =
      Knowledge.create_source(%{
        source_name: "[FIXTURE] Al-Qur'an Uji",
        source_type: "quran",
        verification_status: "verified"
      })

    {:ok, h_src} =
      Knowledge.create_source(%{
        source_name: "[FIXTURE] Sahih Bukhari Uji",
        source_type: "hadith",
        verification_status: "verified"
      })

    {:ok, t_src} =
      Knowledge.create_source(%{
        source_name: "[FIXTURE] Tafsir Ibnu Katsir Uji",
        source_type: "tafsir",
        author: "Ibnu Katsir",
        verification_status: "verified"
      })

    {:ok, d_src} =
      Knowledge.create_source(%{
        source_name: "[FIXTURE] Doa Uji",
        source_type: "doa",
        verification_status: "verified"
      })

    {:ok, f_src} =
      Knowledge.create_source(%{
        source_name: "[FIXTURE] Fikih Uji",
        source_type: "fiqh",
        verification_status: "verified"
      })

    {:ok, q_doc} =
      Knowledge.create_document(%{
        source_id: q_src.id,
        category: "quran",
        title: "[FIXTURE] QS. Al-Ikhlas Ayat 1",
        reference_number: "112:1",
        content_arabic: "قُلْ هُوَ اللَّهُ أَحَدٌ",
        translation_id: "Katakanlah, Dialah Allah Yang Maha Esa.",
        metadata: %{"surah_number" => 112}
      })

    {:ok, h_doc} =
      Knowledge.create_document(%{
        source_id: h_src.id,
        category: "hadith",
        title: "[FIXTURE] Hadis Niat",
        reference_number: "1",
        chapter: "Wahyu",
        narrator: "Umar bin Khattab",
        hadith_grade: "Sahih",
        grading_scholar: "Bukhari & Muslim",
        translation_id: "Setiap amal tergantung pada niatnya."
      })

    {:ok, t_doc} =
      Knowledge.create_document(%{
        source_id: t_src.id,
        category: "tafsir",
        title: "[FIXTURE] Tafsir Al-Ikhlas",
        reference_number: "112:1-4",
        translation_id: "Penjelasan tauhid murni pada surah Al-Ikhlas.",
        metadata: %{"surah_number" => 112}
      })

    {:ok, _d_doc} =
      Knowledge.create_document(%{
        source_id: d_src.id,
        category: "doa",
        title: "[FIXTURE] Doa Sebelum Tidur",
        chapter: "doa_sebelum_tidur",
        translation_id: "Dengan nama-Mu ya Allah aku mati dan hidup.",
        metadata: %{"dua_category" => "doa_sebelum_tidur"}
      })

    {:ok, _f_doc} =
      Knowledge.create_document(%{
        source_id: f_src.id,
        category: "fiqh",
        title: "[FIXTURE] Tata Cara Wudhu",
        chapter: "Thaharah",
        translation_id: "Membasuh wajah, tangan, mengusap kepala, membasuh kaki."
      })

    %{q_doc: q_doc, h_doc: h_doc, t_doc: t_doc}
  end

  test "Quran catalog has 114 surahs and searches verified verses", %{q_doc: q_doc} do
    assert length(Quran.list_surahs()) == 114
    assert [%{number: 112, latin: "Al-Ikhlas"}] = Quran.list_surahs("Al-Ikhlas")

    verses = Quran.list_verses_for_surah(112)
    assert Enum.any?(verses, &(&1.id == q_doc.id))

    found = Quran.search_verses("Maha Esa")
    assert Enum.any?(found, &(&1.document_id == q_doc.id))
  end

  test "Hadith, Tafsir, Duas, and Fiqh contexts filter verified records", %{
    h_doc: h_doc,
    t_doc: t_doc
  } do
    assert Enum.any?(Hadith.list_hadiths(query: "niat"), &(&1.id == h_doc.id))
    assert Enum.any?(Tafsir.list_tafsirs(query: "Al-Ikhlas"), &(&1.id == t_doc.id))
    assert length(Duas.list_duas(category: "doa_sebelum_tidur")) >= 1
    assert length(Fiqh.list_guides(category: "fiqh", query: "Wudhu")) >= 1
  end

  test "Importer imports JSON and CSV as unverified and validates upload metadata" do
    assert :ok = Importer.validate_upload_metadata("data.json", "application/json", 1024)

    assert {:error, _} =
             Importer.validate_upload_metadata("malware.exe", "application/octet-stream", 1024)

    assert {:error, _} =
             Importer.validate_upload_metadata("big.json", "application/json", 10_000_000)

    json_payload =
      Jason.encode!(%{
        "source" => %{
          "source_name" => "[FIXTURE] Dataset JSON Uji",
          "source_type" => "hadith",
          "edition" => "Test 1"
        },
        "documents" => [
          %{
            "title" => "[FIXTURE] Hadis dari JSON",
            "reference_number" => "99",
            "translation_id" => "Isi terjemahan JSON uji."
          }
        ]
      })

    assert {:ok, %{imported: 1, source: src}} = Importer.import_json(json_payload)
    assert src.verification_status == "unverified"

    csv_payload = """
    category,title,translation_id,reference_number
    doa,[FIXTURE] Doa dari CSV,Terjemahan doa CSV uji,HR. Uji No. 2
    """

    assert {:ok, %{imported: 1, source: csv_src}} =
             Importer.import_csv(csv_payload, %{
               "source_name" => "[FIXTURE] Dataset CSV Uji",
               "source_type" => "doa",
               "edition" => "CSV 1"
             })

    assert csv_src.verification_status == "unverified"
  end
end
