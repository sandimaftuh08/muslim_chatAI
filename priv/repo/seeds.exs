# Script seed data awal MUSLIM CHAT (idempotent)
# Menjalankan: mix run priv/repo/seeds.exs
#
# Catatan Akurasi & Lisensi:
# - Hanya memuat referensi pokok yang teks Arab, nomor, perawi, dan sumbernya jelas & terverifikasi.
# - Tidak mengarang ayat atau hadis. Dataset Al-Qur'an 114 surah penuh & Kutubus Sittah penuh
#   dapat diimpor bertahap melalui Admin Dashboard (/admin -> Import JSON / CSV).

alias MuslimChat.Accounts
alias MuslimChat.Accounts.User
alias MuslimChat.Knowledge
alias MuslimChat.Knowledge.{IslamicDocument, IslamicSource}
alias MuslimChat.Repo

require Logger

defmodule MuslimChat.SeedHelper do
  def ensure_verified_source(attrs) do
    case Repo.get_by(IslamicSource,
           source_name: attrs.source_name,
           source_type: attrs.source_type,
           edition: attrs.edition
         ) do
      nil ->
        {:ok, source} =
          attrs
          |> Map.put(:verification_status, "verified")
          |> Knowledge.create_source()

        source

      existing ->
        if existing.verification_status != "verified" do
          {:ok, updated} = Knowledge.set_source_verification(existing, "verified")
          updated
        else
          existing
        end
    end
  end

  def ensure_document(source, attrs) do
    case Repo.get_by(IslamicDocument,
           source_id: source.id,
           category: attrs.category,
           title: attrs.title
         ) do
      nil ->
        {:ok, doc} =
          attrs
          |> Map.put(:source_id, source.id)
          |> Knowledge.create_document()

        doc

      existing ->
        existing
    end
  end
end

# 1. Seed akun Admin default (hanya dev/test bila env diset atau fallback dev lokal)
admin_email = System.get_env("SEED_ADMIN_EMAIL") || "admin@muslimchat.local"
admin_password = System.get_env("SEED_ADMIN_PASSWORD") || "AdminMuslimChat123!"

case Accounts.get_user_by_email(admin_email) do
  nil ->
    {:ok, admin} =
      Accounts.register_user_with_password(%{
        name: "Administrator Muslim Chat",
        email: admin_email,
        password: admin_password
      })

    {:ok, _admin} =
      admin
      |> User.role_changeset(%{role: "admin"})
      |> Repo.update()

    Logger.info("Akun admin dev dibuat: #{admin_email}")

  _existing ->
    :ok
end

# 2. Sumber Al-Qur'an (Kemenag RI)
quran_source =
  MuslimChat.SeedHelper.ensure_verified_source(%{
    source_name: "Al-Qur'an dan Terjemahannya (Kementerian Agama RI)",
    source_type: "quran",
    author: "Lajnah Pentashihan Mushaf Al-Qur'an",
    publisher: "Kementerian Agama Republik Indonesia",
    edition: "Edisi Penyempurnaan 2019",
    source_url: "https://quran.kemenag.go.id",
    license_information:
      "Referensi publik resmi Kementerian Agama RI untuk penggunaan non-komersial dan edukasi dengan atribusi sumber."
  })

quran_verses = [
  %{
    category: "quran",
    title: "QS. Al-Fatihah Ayat 1 (Basmalah)",
    reference_number: "1:1",
    chapter: "Surah Al-Fatihah",
    content_arabic: "بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ",
    transliteration: "Bismillahir-rahmanir-rahim",
    translation_id: "Dengan nama Allah Yang Maha Pengasih, Maha Penyayang.",
    metadata: %{"surah_number" => 1, "ayah_number" => 1}
  },
  %{
    category: "quran",
    title: "QS. Al-Fatihah Ayat 2",
    reference_number: "1:2",
    chapter: "Surah Al-Fatihah",
    content_arabic: "الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ",
    transliteration: "Al-hamdu lillahi rabbil-'alamin",
    translation_id: "Segala puji bagi Allah, Tuhan seluruh alam.",
    metadata: %{"surah_number" => 1, "ayah_number" => 2}
  },
  %{
    category: "quran",
    title: "QS. Al-Baqarah Ayat 255 (Ayat Kursi)",
    reference_number: "2:255",
    chapter: "Surah Al-Baqarah",
    content_arabic:
      "اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّومُ ۚ لَا تَأْخُذُهُ سِنَةٌ وَلَا نَوْمٌ ۚ لَهُ مَا فِي السَّمَاوَاتِ وَمَا فِي الْأَرْضِ",
    transliteration:
      "Allahu la ilaha illa huwal-hayyul-qayyum, la ta'khuzuhu sinatuw wa la naum, lahu ma fis-samawati wa ma fil-ard",
    translation_id:
      "Allah, tidak ada tuhan selain Dia. Yang Mahahidup, Yang terus-menerus mengurus (makhluk-Nya), tidak mengantuk dan tidak tidur. Milik-Nya apa yang ada di langit dan apa yang ada di bumi.",
    metadata: %{"surah_number" => 2, "ayah_number" => 255}
  },
  %{
    category: "quran",
    title: "QS. Al-Baqarah Ayat 261 (Keutamaan Sedekah)",
    reference_number: "2:261",
    chapter: "Surah Al-Baqarah",
    content_arabic:
      "مَثَلُ الَّذِينَ يُنْفِقُونَ أَمْوَالَهُمْ فِي سَبِيلِ اللَّهِ كَمَثَلِ حَبَّةٍ أَنْبَتَتْ سَبْعَ سَنَابِلَ فِي كُلِّ سُنْبُلَةٍ مِائَةُ حَبَّةٍ ۗ وَاللَّهُ يُضَاعِفُ لِمَنْ يَشَاءُ",
    transliteration:
      "Masalul-lazina yunfiquna amwalahum fi sabilillahi kamasali habbatin ambatat sab'a sanabila fi kulli sumbulatim mi'atu habbah, wallahu yuda'ifu limay yasya'",
    translation_id:
      "Perumpamaan orang yang menginfakkan hartanya di jalan Allah seperti sebutir biji yang menumbuhkan tujuh tangkai, pada setiap tangkai ada seratus biji. Allah melipatgandakan bagi siapa yang Dia kehendaki.",
    metadata: %{"surah_number" => 2, "ayah_number" => 261}
  },
  %{
    category: "quran",
    title: "QS. Al-Isra' Ayat 79 (Shalat Tahajud)",
    reference_number: "17:79",
    chapter: "Surah Al-Isra'",
    content_arabic: "وَمِنَ اللَّيْلِ فَتَهَجَّدْ بِهِ نَافِلَةً لَكَ عَسَىٰ أَنْ يَبْعَثَكَ رَبُّكَ مَقَامًا مَحْمُودًا",
    transliteration:
      "Wa minal-laili fa tahajjad bihi nafilatal laka 'asa ay yab'asaka rabbuka maqamam mahmuda",
    translation_id:
      "Dan pada sebagian malam, lakukanlah shalat tahajud (sebagai suatu ibadah) tambahan bagimu: mudah-mudahan Tuhanmu mengangkatmu ke tempat yang terpuji.",
    metadata: %{"surah_number" => 17, "ayah_number" => 79}
  },
  %{
    category: "quran",
    title: "QS. Al-Ikhlas Ayat 1",
    reference_number: "112:1",
    chapter: "Surah Al-Ikhlas",
    content_arabic: "قُلْ هُوَ اللَّهُ أَحَدٌ",
    transliteration: "Qul huwallahu ahad",
    translation_id: "Katakanlah (Muhammad), 'Dialah Allah, Yang Maha Esa.'",
    metadata: %{"surah_number" => 112, "ayah_number" => 1}
  },
  %{
    category: "quran",
    title: "QS. Al-Ikhlas Ayat 2",
    reference_number: "112:2",
    chapter: "Surah Al-Ikhlas",
    content_arabic: "اللَّهُ الصَّمَدُ",
    transliteration: "Allahus-samad",
    translation_id: "Allah tempat meminta segala sesuatu.",
    metadata: %{"surah_number" => 112, "ayah_number" => 2}
  },
  %{
    category: "quran",
    title: "QS. Al-Ikhlas Ayat 3",
    reference_number: "112:3",
    chapter: "Surah Al-Ikhlas",
    content_arabic: "لَمْ يَلِدْ وَلَمْ يُولَدْ",
    transliteration: "Lam yalid wa lam yulad",
    translation_id: "(Allah) tidak beranak dan tidak pula diperanakkan.",
    metadata: %{"surah_number" => 112, "ayah_number" => 3}
  },
  %{
    category: "quran",
    title: "QS. Al-Ikhlas Ayat 4",
    reference_number: "112:4",
    chapter: "Surah Al-Ikhlas",
    content_arabic: "وَلَمْ يَكُنْ لَهُ كُفُوًا أَحَدٌ",
    transliteration: "Wa lam yakul lahu kufuwan ahad",
    translation_id: "Dan tidak ada sesuatu yang setara dengan Dia.",
    metadata: %{"surah_number" => 112, "ayah_number" => 4}
  }
]

Enum.each(quran_verses, &MuslimChat.SeedHelper.ensure_document(quran_source, &1))

# 3. Sumber Hadis
bukhari_source =
  MuslimChat.SeedHelper.ensure_verified_source(%{
    source_name: "Sahih Bukhari",
    source_type: "hadith",
    author: "Imam Muhammad bin Ismail Al-Bukhari",
    publisher: "Darul Tuq an-Najah",
    edition: "Penomoran Muhammad Fu'ad Abdul Baqi",
    license_information: "Teks klasik domain publik dengan atribusi penomoran standar."
  })

muslim_source =
  MuslimChat.SeedHelper.ensure_verified_source(%{
    source_name: "Sahih Muslim",
    source_type: "hadith",
    author: "Imam Muslim bin Al-Hajjaj An-Naisaburi",
    publisher: "Dar Ihya' At-Turats Al-'Arabi",
    edition: "Penomoran Muhammad Fu'ad Abdul Baqi",
    license_information: "Teks klasik domain publik dengan atribusi penomoran standar."
  })

MuslimChat.SeedHelper.ensure_document(bukhari_source, %{
  category: "hadith",
  title: "Hadis tentang Niat dan Keikhlasan Amal",
  reference_number: "1",
  chapter: "Permulaan Wahyu (Bad'ul Wahyi)",
  narrator: "Umar bin Khattab radhiyallahu 'anhu",
  hadith_grade: "Sahih",
  grading_scholar: "Imam Al-Bukhari & Imam Muslim (Muttafaqun 'Alaih)",
  content_arabic: "إِنَّمَا الأَعْمَالُ بِالنِّيَّاتِ، وَإِنَّمَا لِكُلِّ امْرِئٍ مَا نَوَى",
  translation_id:
    "Sesungguhnya setiap amal perbuatan tergantung pada niatnya, dan sesungguhnya setiap orang hanya akan mendapatkan sesuai dengan apa yang diniatkannya."
})

MuslimChat.SeedHelper.ensure_document(bukhari_source, %{
  category: "hadith",
  title: "Larangan Berbohong dan Keutamaan Kejujuran",
  reference_number: "6094",
  chapter: "Kitab Adab — Bab Kejujuran dan Dusta",
  narrator: "Abdullah bin Mas'ud radhiyallahu 'anhu",
  hadith_grade: "Sahih",
  grading_scholar: "Imam Al-Bukhari & Imam Muslim (Muttafaqun 'Alaih)",
  content_arabic:
    "عَلَيْكُمْ بِالصِّدْقِ، فَإِنَّ الصِّدْقَ يَهْدِي إِلَى الْبِرِّ، وَإِنَّ الْبِرَّ يَهْدِي إِلَى الْجَنَّةِ... وَإِيَّاكُمْ وَالْكَذِبَ، فَإِنَّ الْكَذِبَ يَهْدِي إِلَى الْفُجُورِ، وَإِنَّ الْفُجُورَ يَهْدِي إِلَى النَّارِ",
  translation_id:
    "Hendaklah kalian bersikap jujur, karena kejujuran mengantarkan kepada kebaikan, dan kebaikan mengantarkan ke surga... Dan jauhilah dusta (berbohong), karena dusta mengantarkan kepada kedurhakaan, dan kedurhakaan mengantarkan ke neraka."
})

MuslimChat.SeedHelper.ensure_document(muslim_source, %{
  category: "hadith",
  title: "Rukun Islam yang Lima",
  reference_number: "16",
  chapter: "Kitab Iman — Bab Rukun Islam",
  narrator: "Abdullah bin Umar radhiyallahu 'anhuma",
  hadith_grade: "Sahih",
  grading_scholar: "Imam Al-Bukhari (No. 8) & Imam Muslim (No. 16)",
  content_arabic:
    "بُنِيَ الإِسْلاَمُ عَلَى خَمْسٍ: شَهَادَةِ أَنْ لاَ إِلَهَ إِلاَّ اللَّهُ وَأَنَّ مُحَمَّدًا رَسُولُ اللَّهِ، وَإِقَامِ الصَّلاَةِ، وَإِيتَاءِ الزَّكَاةِ، وَالْحَجِّ، وَصَوْمِ رَمَضَانَ",
  translation_id:
    "Islam dibangun di atas lima perkara: bersaksi bahwa tiada tuhan selain Allah dan Nabi Muhammad adalah utusan Allah, mendirikan shalat, menunaikan zakat, berhaji, dan berpuasa di bulan Ramadan."
})

MuslimChat.SeedHelper.ensure_document(muslim_source, %{
  category: "hadith",
  title: "Sedekah Tidak Mengurangi Harta",
  reference_number: "2588",
  chapter: "Kitab Al-Birr wash-Shilah — Bab Keutamaan Sedekah",
  narrator: "Abu Hurairah radhiyallahu 'anhu",
  hadith_grade: "Sahih",
  grading_scholar: "Imam Muslim",
  content_arabic: "مَا نَقَصَتْ صَدَقَةٌ مِنْ مَالٍ، وَمَا زَادَ اللَّهُ عَبْدًا بِعَفْوٍ إِلَّا عِزًّا",
  translation_id:
    "Sedekah tidaklah mengurangi harta. Tidaklah Allah menambahkan kepada seorang hamba yang pemaaf melainkan kemuliaan."
})

# 4. Sumber Tafsir
ibnu_katsir =
  MuslimChat.SeedHelper.ensure_verified_source(%{
    source_name: "Tafsir Ibnu Katsir (Ringkasan Terverifikasi)",
    source_type: "tafsir",
    author: "Al-Hafizh Imaduddin Ibnu Katsir",
    publisher: "Referensi Tafsir Bil Ma'tsur",
    edition: "Ringkasan Surah Al-Ikhlas & Ayat Kursi",
    license_information: "Ringkasan materi tafsir klasik dengan atribusi pengarang."
  })

MuslimChat.SeedHelper.ensure_document(ibnu_katsir, %{
  category: "tafsir",
  title: "Tafsir Surah Al-Ikhlas (Kemurnian Tauhid)",
  reference_number: "112:1-4",
  chapter: "Tafsir Surah Al-Ikhlas",
  content_arabic: "قُلْ هُوَ اللَّهُ أَحَدٌ ۝ اللَّهُ الصَّمَدُ",
  translation_id:
    "Ibnu Katsir menjelaskan bahwa Surah Al-Ikhlas turun sebagai jawaban atas pertanyaan kaum musyrikin mengenai sifat Rabb. 'Ahad' menegaskan keesaan Allah yang tidak berbilang dan tidak memiliki tandingan. 'Ash-Shamad' berarti Allah tempat bergantung seluruh makhluk dalam setiap hajat, sedangkan Allah tidak membutuhkan siapa pun. Ayat 3-4 menolak segala bentuk penyerupaan (tasybih), keturunan, maupun sekutu bagi Allah SWT.",
  metadata: %{"surah_number" => 112}
})

# 5. Sumber Doa & Dzikir
doa_source =
  MuslimChat.SeedHelper.ensure_verified_source(%{
    source_name: "Hishnul Muslim (Kumpulan Doa & Dzikir Shahih)",
    source_type: "doa",
    author: "Syaikh Sa'id bin Ali Al-Qahthani",
    publisher: "Referensi Doa & Dzikir",
    edition: "Edisi Terjemah Indonesia",
    license_information: "Kutipan doa dengan pencatatan sumber hadis masing-masing."
  })

duas = [
  %{
    category: "doa",
    title: "Doa Sebelum Tidur",
    chapter: "doa_sebelum_tidur",
    reference_number: "HR. Bukhari No. 6324",
    content_arabic: "بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا",
    transliteration: "Bismikallahumma amutu wa ahya",
    translation_id: "Dengan nama-Mu ya Allah, aku mati dan aku hidup.",
    metadata: %{"dua_category" => "doa_sebelum_tidur"}
  },
  %{
    category: "doa",
    title: "Doa Bangun Tidur",
    chapter: "doa_bangun_tidur",
    reference_number: "HR. Bukhari No. 6312",
    content_arabic: "الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ النُّشُورُ",
    transliteration: "Alhamdulillahilladzi ahyana ba'da ma amatana wa ilaihin-nusyur",
    translation_id:
      "Segala puji bagi Allah yang telah menghidupkan kami kembali setelah mematikan kami, dan hanya kepada-Nya kami kembali.",
    metadata: %{"dua_category" => "doa_bangun_tidur"}
  },
  %{
    category: "doa",
    title: "Doa Sebelum Makan",
    chapter: "doa_makan",
    reference_number: "HR. Abu Dawud No. 3767 & Tirmidzi No. 1858",
    content_arabic: "بِسْمِ اللَّهِ",
    transliteration: "Bismillah (jika lupa di awal: Bismillahi awwalahu wa akhirahu)",
    translation_id: "Dengan menyebut nama Allah.",
    metadata: %{"dua_category" => "doa_makan"}
  },
  %{
    category: "doa",
    title: "Doa Untuk Kedua Orang Tua",
    chapter: "doa_sehari_hari",
    reference_number: "QS. Al-Isra' (17): 24",
    content_arabic: "رَبِّ ارْحَمْهُمَا كَمَا رَبَّيَانِي صَغِيرًا",
    transliteration: "Rabbir-hamhuma kama rabbayani shaghira",
    translation_id:
      "Wahai Tuhanku, sayangilah keduanya sebagaimana mereka berdua telah mendidik aku waktu kecil.",
    metadata: %{"dua_category" => "doa_sehari_hari"}
  },
  %{
    category: "doa",
    title: "Dzikir Sayyidul Istighfar (Pagi & Petang)",
    chapter: "dzikir_pagi",
    reference_number: "HR. Bukhari No. 6306",
    content_arabic:
      "اللَّهُمَّ أَنْتَ رَبِّي لَا إِلَهَ إِلَّا أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لَا يَغْفِرُ الذُّنُوبَ إِلَّا أَنْتَ",
    transliteration:
      "Allahumma anta rabbi la ilaha illa anta khalaqtani wa ana 'abduka wa ana 'ala 'ahdika wa wa'dika mastatha'tu...",
    translation_id:
      "Ya Allah, Engkau adalah Tuhanku, tidak ada tuhan yang berhak disembah selain Engkau. Engkau telah menciptakanku dan aku adalah hamba-Mu. Aku berusaha menepati janji-Mu semampuku. Aku berlindung kepada-Mu dari keburukan perbuatanku, aku mengakui nikmat-Mu kepadaku dan mengakui dosaku, maka ampunilah aku.",
    metadata: %{"dua_category" => "dzikir_pagi"}
  },
  %{
    category: "doa",
    title: "Dzikir Tasbih, Tahmid, Takbir Setelah Shalat",
    chapter: "dzikir_setelah_shalat",
    reference_number: "HR. Muslim No. 597",
    content_arabic: "سُبْحَانَ اللَّهِ (٣٣×) ۝ الْحَمْدُ لِلَّهِ (٣٣×) ۝ اللَّهُ أَكْبَرُ (٣٣×)",
    transliteration: "Subhanallah (33x), Alhamdulillah (33x), Allahu Akbar (33x)",
    translation_id:
      "Mahasuci Allah (33x), Segala puji bagi Allah (33x), Allah Mahabesar (33x), lalu disempurnakan bacaan tahlil menjadi 100.",
    metadata: %{"dua_category" => "dzikir_setelah_shalat"}
  }
]

Enum.each(duas, &MuslimChat.SeedHelper.ensure_document(doa_source, &1))

# 6. Sumber Fikih & Panduan Ibadah (4 Mazhab)
fiqh_source =
  MuslimChat.SeedHelper.ensure_verified_source(%{
    source_name: "Ringkasan Fikih Empat Mazhab (Al-Fiqh 'ala Al-Madzahib Al-Arba'ah)",
    source_type: "fiqh",
    author: "Syaikh Abdurrahman Al-Jaziri (Ringkasan Akademik)",
    publisher: "Referensi Fikih Komparatif",
    edition: "Panduan Ibadah Muslim Chat",
    license_information: "Ringkasan edukatif perbandingan empat mazhab dengan atribusi jelas."
  })

MuslimChat.SeedHelper.ensure_document(fiqh_source, %{
  category: "fiqh",
  title: "Tata Cara Shalat Wajib & Perbedaan Ringkas Empat Mazhab",
  chapter: "Bab Shalat",
  reference_number: "Fikih Ibadah — Shalat",
  translation_id:
    "Rukun utama shalat yang disepakati jumhur ulama meliputi: niat di dalam hati, takbiratul ihram, berdiri bagi yang mampu pada shalat fardhu, membaca Al-Fatihah, rukuk dengan thuma'ninah, i'tidal, sujud dua kali dengan thuma'ninah, duduk di antara dua sujud, tasyahud akhir, duduk tasyahud akhir, membaca shalawat Nabi, salam, dan tertib.\n\nPerbedaan Mazhab (contoh pembacaan Basmalah pada Al-Fatihah):\n- Mazhab Syafi'i: Basmalah adalah bagian ayat dari Al-Fatihah dan disunnahkan dibaca jahr saat shalat jahriyah.\n- Mazhab Hanafi & Hanbali: Basmalah dibaca sirr (pelan) sebelum Al-Fatihah.\n- Mazhab Maliki: Makruh membaca Basmalah dalam shalat fardhu (dalam riwayat masyhur mazhab), langsung membaca Alhamdulillahi rabbil-'alamin.\nSeluruh perbedaan ini berada dalam koridor ijtihad yang diakui dan tidak saling membatalkan keabsahan shalat."
})

MuslimChat.SeedHelper.ensure_document(fiqh_source, %{
  category: "fiqh",
  title: "Perbedaan Zakat Fitrah dan Zakat Mal",
  chapter: "Bab Zakat",
  reference_number: "Fikih Ibadah — Zakat",
  translation_id:
    "1. Zakat Fitrah: Wajib bagi setiap muslim yang hidup di akhir Ramadan dan awal Syawal serta memiliki kelebihan makanan pokok pada malam/hari raya. Besarnya 1 sha' makanan pokok (sekitar 2,5 kg hingga 3 kg beras menurut mayoritas ulama Indonesia). Di Mazhab Hanafi diperbolehkan menunaikan nilainya dalam bentuk uang jika lebih maslahat bagi fakir miskin; sedangkan mayoritas Syafi'i, Maliki, dan Hanbali mengutamakan makanan pokok.\n2. Zakat Mal (Harta): Wajib atas harta yang memenuhi syarat nishab (batas minimal, misal setara 85 gram emas untuk emas/uang/perdagangan) dan haul (dimiliki genap 1 tahun hijriah, kecuali hasil pertanian yang ditunaikan saat panen). Kadar umumnya 2,5% untuk emas, perak, tabungan, dan perniagaan."
})

MuslimChat.SeedHelper.ensure_document(fiqh_source, %{
  category: "fiqh",
  title: "Panduan Shalat Tahajud (Qiyamul Lail)",
  chapter: "Bab Shalat Sunnah",
  reference_number: "QS. Al-Isra' 17:79 & HR. Bukhari No. 990",
  translation_id:
    "Shalat Tahajud adalah shalat sunnah malam yang dikerjakan setelah shalat Isya dan setelah bangun dari tidur. Waktu utamanya pada sepertiga malam terakhir sebelum waktu Subuh. Dikerjakan minimal 2 rakaat dengan salam setiap 2 rakaat (matsna-matsna), sebagaimana sabda Nabi SAW dalam HR. Bukhari No. 990, dan dapat ditutup dengan shalat Witir 1 atau 3 rakaat."
})

MuslimChat.SeedHelper.ensure_document(fiqh_source, %{
  category: "aqidah",
  title: "Rukun Islam dan Rukun Iman",
  chapter: "Pokok Keimanan",
  reference_number: "HR. Muslim No. 8 (Hadis Jibril)",
  translation_id:
    "Rukun Islam ada 5: (1) Dua kalimat syahadat, (2) Mendirikan shalat, (3) Menunaikan zakat, (4) Puasa Ramadan, (5) Menunaikan ibadah haji bagi yang mampu.\nRukun Iman ada 6: Iman kepada (1) Allah SWT, (2) Para Malaikat-Nya, (3) Kitab-kitab-Nya, (4) Para Rasul-Nya, (5) Hari Akhir, dan (6) Qada dan Qadar (ketetapan baik maupun buruk dari Allah)."
})

MuslimChat.SeedHelper.ensure_document(fiqh_source, %{
  category: "sejarah",
  title: "Ringkasan Masa Khulafaur Rasyidin",
  chapter: "Sejarah Kekhalifahan Awal",
  reference_number: "Sirah & Tarikh Islam",
  translation_id:
    "Setelah wafatnya Rasulullah SAW pada tahun 11 H (632 M), kepemimpinan umat Islam dilanjutkan oleh empat Khulafaur Rasyidin: (1) Abu Bakar Ash-Shiddiq (11–13 H), menjaga kesatuan umat dan memulai penghimpunan mushaf Al-Qur'an; (2) Umar bin Khattab (13–23 H), memperluas wilayah dakwah dan menata administrasi negara serta kalender Hijriah; (3) Utsman bin Affan (23–35 H), membakukan Mushaf Utsmani untuk menyeragamkan bacaan umat; (4) Ali bin Abi Thalib (35–40 H), memelihara ilmu dan keadilan di tengah ujian internal umat."
})

Logger.info("Seed MUSLIM CHAT selesai dijalankan dengan sukses.")
