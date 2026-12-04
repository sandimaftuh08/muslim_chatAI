defmodule MuslimChat.Quran.Surahs do
  @moduledoc """
  Daftar katalog 114 surah Al-Qur'an (nomor, nama Arab, nama Latin, arti Bahasa Indonesia,
  jumlah ayat, dan kategori turunnya surah).
  """

  @surahs [
    %{
      number: 1,
      arabic: "الفاتحة",
      latin: "Al-Fatihah",
      translation_id: "Pembukaan",
      ayah_count: 7,
      revelation: "Makkiyah"
    },
    %{
      number: 2,
      arabic: "البقرة",
      latin: "Al-Baqarah",
      translation_id: "Sapi Betina",
      ayah_count: 286,
      revelation: "Madaniyah"
    },
    %{
      number: 3,
      arabic: "آل عمران",
      latin: "Ali 'Imran",
      translation_id: "Keluarga Imran",
      ayah_count: 200,
      revelation: "Madaniyah"
    },
    %{
      number: 4,
      arabic: "النساء",
      latin: "An-Nisa'",
      translation_id: "Wanita",
      ayah_count: 176,
      revelation: "Madaniyah"
    },
    %{
      number: 5,
      arabic: "المائدة",
      latin: "Al-Ma'idah",
      translation_id: "Jamuan (Hidangan Makanan)",
      ayah_count: 120,
      revelation: "Madaniyah"
    },
    %{
      number: 6,
      arabic: "الأنعام",
      latin: "Al-An'am",
      translation_id: "Binatang Ternak",
      ayah_count: 165,
      revelation: "Makkiyah"
    },
    %{
      number: 7,
      arabic: "الأعراف",
      latin: "Al-A'raf",
      translation_id: "Tempat yang Tertinggi",
      ayah_count: 206,
      revelation: "Makkiyah"
    },
    %{
      number: 8,
      arabic: "الأنفال",
      latin: "Al-Anfal",
      translation_id: "Harta Rampasan Perang",
      ayah_count: 75,
      revelation: "Madaniyah"
    },
    %{
      number: 9,
      arabic: "التوبة",
      latin: "At-Taubah",
      translation_id: "Pengampunan",
      ayah_count: 129,
      revelation: "Madaniyah"
    },
    %{
      number: 10,
      arabic: "يونس",
      latin: "Yunus",
      translation_id: "Nabi Yunus",
      ayah_count: 109,
      revelation: "Makkiyah"
    },
    %{
      number: 11,
      arabic: "هود",
      latin: "Hud",
      translation_id: "Nabi Hud",
      ayah_count: 123,
      revelation: "Makkiyah"
    },
    %{
      number: 12,
      arabic: "يوسف",
      latin: "Yusuf",
      translation_id: "Nabi Yusuf",
      ayah_count: 111,
      revelation: "Makkiyah"
    },
    %{
      number: 13,
      arabic: "الرعد",
      latin: "Ar-Ra'd",
      translation_id: "Guruh (Petir)",
      ayah_count: 43,
      revelation: "Madaniyah"
    },
    %{
      number: 14,
      arabic: "إبراهيم",
      latin: "Ibrahim",
      translation_id: "Nabi Ibrahim",
      ayah_count: 52,
      revelation: "Makkiyah"
    },
    %{
      number: 15,
      arabic: "الحجر",
      latin: "Al-Hijr",
      translation_id: "Gunung Al-Hijr",
      ayah_count: 99,
      revelation: "Makkiyah"
    },
    %{
      number: 16,
      arabic: "النحل",
      latin: "An-Nahl",
      translation_id: "Lebah",
      ayah_count: 128,
      revelation: "Makkiyah"
    },
    %{
      number: 17,
      arabic: "الإسراء",
      latin: "Al-Isra'",
      translation_id: "Perjalanan Malam",
      ayah_count: 111,
      revelation: "Makkiyah"
    },
    %{
      number: 18,
      arabic: "الكهف",
      latin: "Al-Kahf",
      translation_id: "Penghuni-Penghuni Gua",
      ayah_count: 110,
      revelation: "Makkiyah"
    },
    %{
      number: 19,
      arabic: "مريم",
      latin: "Maryam",
      translation_id: "Maryam",
      ayah_count: 98,
      revelation: "Makkiyah"
    },
    %{
      number: 20,
      arabic: "طه",
      latin: "Taha",
      translation_id: "Taha",
      ayah_count: 135,
      revelation: "Makkiyah"
    },
    %{
      number: 21,
      arabic: "الأنبياء",
      latin: "Al-Anbiya'",
      translation_id: "Para Nabi",
      ayah_count: 112,
      revelation: "Makkiyah"
    },
    %{
      number: 22,
      arabic: "الحج",
      latin: "Al-Hajj",
      translation_id: "Haji",
      ayah_count: 78,
      revelation: "Madaniyah"
    },
    %{
      number: 23,
      arabic: "المؤمنون",
      latin: "Al-Mu'minun",
      translation_id: "Orang-Orang Mukmin",
      ayah_count: 118,
      revelation: "Makkiyah"
    },
    %{
      number: 24,
      arabic: "النور",
      latin: "An-Nur",
      translation_id: "Cahaya",
      ayah_count: 64,
      revelation: "Madaniyah"
    },
    %{
      number: 25,
      arabic: "الفرقان",
      latin: "Al-Furqan",
      translation_id: "Pembeda",
      ayah_count: 77,
      revelation: "Makkiyah"
    },
    %{
      number: 26,
      arabic: "الشعراء",
      latin: "Asy-Syu'ara'",
      translation_id: "Penyair",
      ayah_count: 227,
      revelation: "Makkiyah"
    },
    %{
      number: 27,
      arabic: "النمل",
      latin: "An-Naml",
      translation_id: "Semut",
      ayah_count: 93,
      revelation: "Makkiyah"
    },
    %{
      number: 28,
      arabic: "القصص",
      latin: "Al-Qasas",
      translation_id: "Kisah-Kisah",
      ayah_count: 88,
      revelation: "Makkiyah"
    },
    %{
      number: 29,
      arabic: "العنكبوت",
      latin: "Al-'Ankabut",
      translation_id: "Laba-Laba",
      ayah_count: 69,
      revelation: "Makkiyah"
    },
    %{
      number: 30,
      arabic: "الروم",
      latin: "Ar-Rum",
      translation_id: "Bangsa Romawi",
      ayah_count: 60,
      revelation: "Makkiyah"
    },
    %{
      number: 31,
      arabic: "لقمان",
      latin: "Luqman",
      translation_id: "Luqman",
      ayah_count: 34,
      revelation: "Makkiyah"
    },
    %{
      number: 32,
      arabic: "السجدة",
      latin: "As-Sajdah",
      translation_id: "Sajdah",
      ayah_count: 30,
      revelation: "Makkiyah"
    },
    %{
      number: 33,
      arabic: "الأحزاب",
      latin: "Al-Ahzab",
      translation_id: "Golongan-Golongan yang Bersekutu",
      ayah_count: 73,
      revelation: "Madaniyah"
    },
    %{
      number: 34,
      arabic: "سبأ",
      latin: "Saba'",
      translation_id: "Kaum Saba'",
      ayah_count: 54,
      revelation: "Makkiyah"
    },
    %{
      number: 35,
      arabic: "فاطر",
      latin: "Fatir",
      translation_id: "Pencipta",
      ayah_count: 45,
      revelation: "Makkiyah"
    },
    %{
      number: 36,
      arabic: "يس",
      latin: "Yasin",
      translation_id: "Yasin",
      ayah_count: 83,
      revelation: "Makkiyah"
    },
    %{
      number: 37,
      arabic: "الصافات",
      latin: "As-Saffat",
      translation_id: "Barisan-Barisan",
      ayah_count: 182,
      revelation: "Makkiyah"
    },
    %{
      number: 38,
      arabic: "ص",
      latin: "Sad",
      translation_id: "Shad",
      ayah_count: 88,
      revelation: "Makkiyah"
    },
    %{
      number: 39,
      arabic: "الزمر",
      latin: "Az-Zumar",
      translation_id: "Rombongan-Rombongan",
      ayah_count: 75,
      revelation: "Makkiyah"
    },
    %{
      number: 40,
      arabic: "غافر",
      latin: "Ghafir",
      translation_id: "Yang Mengampuni",
      ayah_count: 85,
      revelation: "Makkiyah"
    },
    %{
      number: 41,
      arabic: "فصلت",
      latin: "Fussilat",
      translation_id: "Yang Dijelaskan",
      ayah_count: 54,
      revelation: "Makkiyah"
    },
    %{
      number: 42,
      arabic: "الشورى",
      latin: "Asy-Syura",
      translation_id: "Musyawarah",
      ayah_count: 53,
      revelation: "Makkiyah"
    },
    %{
      number: 43,
      arabic: "الزخرف",
      latin: "Az-Zukhruf",
      translation_id: "Perhiasan",
      ayah_count: 89,
      revelation: "Makkiyah"
    },
    %{
      number: 44,
      arabic: "الدخان",
      latin: "Ad-Dukhan",
      translation_id: "Kabut",
      ayah_count: 59,
      revelation: "Makkiyah"
    },
    %{
      number: 45,
      arabic: "الجاثية",
      latin: "Al-Jasiyah",
      translation_id: "Yang Bertekuk Lutut",
      ayah_count: 37,
      revelation: "Makkiyah"
    },
    %{
      number: 46,
      arabic: "الأحقاف",
      latin: "Al-Ahqaf",
      translation_id: "Bukit-Bukit Pasir",
      ayah_count: 35,
      revelation: "Makkiyah"
    },
    %{
      number: 47,
      arabic: "محمد",
      latin: "Muhammad",
      translation_id: "Nabi Muhammad",
      ayah_count: 38,
      revelation: "Madaniyah"
    },
    %{
      number: 48,
      arabic: "الفتح",
      latin: "Al-Fath",
      translation_id: "Kemenangan",
      ayah_count: 29,
      revelation: "Madaniyah"
    },
    %{
      number: 49,
      arabic: "الحجرات",
      latin: "Al-Hujurat",
      translation_id: "Kamar-Kamar",
      ayah_count: 18,
      revelation: "Madaniyah"
    },
    %{
      number: 50,
      arabic: "ق",
      latin: "Qaf",
      translation_id: "Qaf",
      ayah_count: 45,
      revelation: "Makkiyah"
    },
    %{
      number: 51,
      arabic: "الذاريات",
      latin: "Az-Zariyat",
      translation_id: "Angin yang Menerbangkan",
      ayah_count: 60,
      revelation: "Makkiyah"
    },
    %{
      number: 52,
      arabic: "الطور",
      latin: "At-Tur",
      translation_id: "Bukit",
      ayah_count: 49,
      revelation: "Makkiyah"
    },
    %{
      number: 53,
      arabic: "النجم",
      latin: "An-Najm",
      translation_id: "Bintang",
      ayah_count: 62,
      revelation: "Makkiyah"
    },
    %{
      number: 54,
      arabic: "القمر",
      latin: "Al-Qamar",
      translation_id: "Bulan",
      ayah_count: 55,
      revelation: "Makkiyah"
    },
    %{
      number: 55,
      arabic: "الرحمن",
      latin: "Ar-Rahman",
      translation_id: "Yang Maha Pemurah",
      ayah_count: 78,
      revelation: "Madaniyah"
    },
    %{
      number: 56,
      arabic: "الواقعة",
      latin: "Al-Waqi'ah",
      translation_id: "Hari Kiamat",
      ayah_count: 96,
      revelation: "Makkiyah"
    },
    %{
      number: 57,
      arabic: "الحديد",
      latin: "Al-Hadid",
      translation_id: "Besi",
      ayah_count: 29,
      revelation: "Madaniyah"
    },
    %{
      number: 58,
      arabic: "المجادلة",
      latin: "Al-Mujadilah",
      translation_id: "Wanita yang Mengajukan Gugatan",
      ayah_count: 22,
      revelation: "Madaniyah"
    },
    %{
      number: 59,
      arabic: "الحشر",
      latin: "Al-Hasyr",
      translation_id: "Pengusiran",
      ayah_count: 24,
      revelation: "Madaniyah"
    },
    %{
      number: 60,
      arabic: "الممتحنة",
      latin: "Al-Mumtahanah",
      translation_id: "Wanita yang Diuji",
      ayah_count: 13,
      revelation: "Madaniyah"
    },
    %{
      number: 61,
      arabic: "الصف",
      latin: "As-Saff",
      translation_id: "Satu Barisan",
      ayah_count: 14,
      revelation: "Madaniyah"
    },
    %{
      number: 62,
      arabic: "الجمعة",
      latin: "Al-Jumu'ah",
      translation_id: "Hari Jum'at",
      ayah_count: 11,
      revelation: "Madaniyah"
    },
    %{
      number: 63,
      arabic: "المنافقون",
      latin: "Al-Munafiqun",
      translation_id: "Orang-Orang yang Munafik",
      ayah_count: 11,
      revelation: "Madaniyah"
    },
    %{
      number: 64,
      arabic: "التغابن",
      latin: "At-Tagabun",
      translation_id: "Hari Dinampakkan Kesalahan-Kesalahan",
      ayah_count: 18,
      revelation: "Madaniyah"
    },
    %{
      number: 65,
      arabic: "الطلاق",
      latin: "At-Talaq",
      translation_id: "Talak",
      ayah_count: 12,
      revelation: "Madaniyah"
    },
    %{
      number: 66,
      arabic: "التحريم",
      latin: "At-Tahrim",
      translation_id: "Mengharamkan",
      ayah_count: 12,
      revelation: "Madaniyah"
    },
    %{
      number: 67,
      arabic: "الملك",
      latin: "Al-Mulk",
      translation_id: "Kerajaan",
      ayah_count: 30,
      revelation: "Makkiyah"
    },
    %{
      number: 68,
      arabic: "القلم",
      latin: "Al-Qalam",
      translation_id: "Pena",
      ayah_count: 52,
      revelation: "Makkiyah"
    },
    %{
      number: 69,
      arabic: "الحاقة",
      latin: "Al-Haqqah",
      translation_id: "Hari Kiamat",
      ayah_count: 52,
      revelation: "Makkiyah"
    },
    %{
      number: 70,
      arabic: "المعارج",
      latin: "Al-Ma'arij",
      translation_id: "Tempat Naik",
      ayah_count: 44,
      revelation: "Makkiyah"
    },
    %{
      number: 71,
      arabic: "نوح",
      latin: "Nuh",
      translation_id: "Nabi Nuh",
      ayah_count: 28,
      revelation: "Makkiyah"
    },
    %{
      number: 72,
      arabic: "الجن",
      latin: "Al-Jinn",
      translation_id: "Jin",
      ayah_count: 28,
      revelation: "Makkiyah"
    },
    %{
      number: 73,
      arabic: "المزمل",
      latin: "Al-Muzzammil",
      translation_id: "Orang yang Berselimut",
      ayah_count: 20,
      revelation: "Makkiyah"
    },
    %{
      number: 74,
      arabic: "المدثر",
      latin: "Al-Muddassir",
      translation_id: "Orang yang Berkemul",
      ayah_count: 56,
      revelation: "Makkiyah"
    },
    %{
      number: 75,
      arabic: "القيامة",
      latin: "Al-Qiyamah",
      translation_id: "Hari Kiamat",
      ayah_count: 40,
      revelation: "Makkiyah"
    },
    %{
      number: 76,
      arabic: "الإنسان",
      latin: "Al-Insan",
      translation_id: "Manusia",
      ayah_count: 31,
      revelation: "Madaniyah"
    },
    %{
      number: 77,
      arabic: "المرسلات",
      latin: "Al-Mursalat",
      translation_id: "Malaikat-Malaikat yang Diutus",
      ayah_count: 50,
      revelation: "Makkiyah"
    },
    %{
      number: 78,
      arabic: "النبأ",
      latin: "An-Naba'",
      translation_id: "Berita Besar",
      ayah_count: 40,
      revelation: "Makkiyah"
    },
    %{
      number: 79,
      arabic: "النازعات",
      latin: "An-Nazi'at",
      translation_id: "Malaikat-Malaikat yang Mencabut",
      ayah_count: 46,
      revelation: "Makkiyah"
    },
    %{
      number: 80,
      arabic: "عبس",
      latin: "'Abasa",
      translation_id: "Ia Bermuka Masam",
      ayah_count: 42,
      revelation: "Makkiyah"
    },
    %{
      number: 81,
      arabic: "التكوير",
      latin: "At-Takwir",
      translation_id: "Menggulung",
      ayah_count: 29,
      revelation: "Makkiyah"
    },
    %{
      number: 82,
      arabic: "الانفطار",
      latin: "Al-Infitar",
      translation_id: "Terbelah",
      ayah_count: 19,
      revelation: "Makkiyah"
    },
    %{
      number: 83,
      arabic: "المطففين",
      latin: "Al-Mutaffifin",
      translation_id: "Orang-Orang yang Curang",
      ayah_count: 36,
      revelation: "Makkiyah"
    },
    %{
      number: 84,
      arabic: "الانشقاق",
      latin: "Al-Insyiqaq",
      translation_id: "Terbelah",
      ayah_count: 25,
      revelation: "Makkiyah"
    },
    %{
      number: 85,
      arabic: "البروج",
      latin: "Al-Buruj",
      translation_id: "Gugusan Bintang",
      ayah_count: 22,
      revelation: "Makkiyah"
    },
    %{
      number: 86,
      arabic: "الطارق",
      latin: "At-Tariq",
      translation_id: "Yang Datang di Malam Hari",
      ayah_count: 17,
      revelation: "Makkiyah"
    },
    %{
      number: 87,
      arabic: "الأعلى",
      latin: "Al-A'la",
      translation_id: "Yang Paling Tinggi",
      ayah_count: 19,
      revelation: "Makkiyah"
    },
    %{
      number: 88,
      arabic: "الغاشية",
      latin: "Al-Gasyiyah",
      translation_id: "Hari Pembalasan",
      ayah_count: 26,
      revelation: "Makkiyah"
    },
    %{
      number: 89,
      arabic: "الفجر",
      latin: "Al-Fajr",
      translation_id: "Fajar",
      ayah_count: 30,
      revelation: "Makkiyah"
    },
    %{
      number: 90,
      arabic: "البلد",
      latin: "Al-Balad",
      translation_id: "Negeri",
      ayah_count: 20,
      revelation: "Makkiyah"
    },
    %{
      number: 91,
      arabic: "الشمس",
      latin: "Asy-Syams",
      translation_id: "Matahari",
      ayah_count: 15,
      revelation: "Makkiyah"
    },
    %{
      number: 92,
      arabic: "الليل",
      latin: "Al-Lail",
      translation_id: "Malam",
      ayah_count: 21,
      revelation: "Makkiyah"
    },
    %{
      number: 93,
      arabic: "الضحى",
      latin: "Ad-Duha",
      translation_id: "Waktu Duha",
      ayah_count: 11,
      revelation: "Makkiyah"
    },
    %{
      number: 94,
      arabic: "الشرح",
      latin: "Asy-Syarh",
      translation_id: "Melapangkan",
      ayah_count: 8,
      revelation: "Makkiyah"
    },
    %{
      number: 95,
      arabic: "التين",
      latin: "At-Tin",
      translation_id: "Buah Tin",
      ayah_count: 8,
      revelation: "Makkiyah"
    },
    %{
      number: 96,
      arabic: "العلق",
      latin: "Al-'Alaq",
      translation_id: "Segumpal Darah",
      ayah_count: 19,
      revelation: "Makkiyah"
    },
    %{
      number: 97,
      arabic: "القدر",
      latin: "Al-Qadr",
      translation_id: "Kemuliaan",
      ayah_count: 5,
      revelation: "Makkiyah"
    },
    %{
      number: 98,
      arabic: "البينة",
      latin: "Al-Bayyinah",
      translation_id: "Pembuktian",
      ayah_count: 8,
      revelation: "Madaniyah"
    },
    %{
      number: 99,
      arabic: "الزلزلة",
      latin: "Az-Zalzalah",
      translation_id: "Kegoncangan",
      ayah_count: 8,
      revelation: "Madaniyah"
    },
    %{
      number: 100,
      arabic: "العاديات",
      latin: "Al-'Adiyat",
      translation_id: "Berlari Kencang",
      ayah_count: 11,
      revelation: "Makkiyah"
    },
    %{
      number: 101,
      arabic: "القارعة",
      latin: "Al-Qari'ah",
      translation_id: "Hari Kiamat",
      ayah_count: 11,
      revelation: "Makkiyah"
    },
    %{
      number: 102,
      arabic: "التكاثر",
      latin: "At-Takasur",
      translation_id: "Bermegah-Megahan",
      ayah_count: 8,
      revelation: "Makkiyah"
    },
    %{
      number: 103,
      arabic: "العصر",
      latin: "Al-'Asr",
      translation_id: "Masa",
      ayah_count: 3,
      revelation: "Makkiyah"
    },
    %{
      number: 104,
      arabic: "الهمزة",
      latin: "Al-Humazah",
      translation_id: "Pengumpat",
      ayah_count: 9,
      revelation: "Makkiyah"
    },
    %{
      number: 105,
      arabic: "الفيل",
      latin: "Al-Fil",
      translation_id: "Gajah",
      ayah_count: 5,
      revelation: "Makkiyah"
    },
    %{
      number: 106,
      arabic: "قريش",
      latin: "Quraisy",
      translation_id: "Suku Quraisy",
      ayah_count: 4,
      revelation: "Makkiyah"
    },
    %{
      number: 107,
      arabic: "الماعون",
      latin: "Al-Ma'un",
      translation_id: "Barang-Barang yang Berguna",
      ayah_count: 7,
      revelation: "Makkiyah"
    },
    %{
      number: 108,
      arabic: "الكوثر",
      latin: "Al-Kausar",
      translation_id: "Nikmat yang Berlimpah",
      ayah_count: 3,
      revelation: "Makkiyah"
    },
    %{
      number: 109,
      arabic: "الكافرون",
      latin: "Al-Kafirun",
      translation_id: "Orang-Orang Kafir",
      ayah_count: 6,
      revelation: "Makkiyah"
    },
    %{
      number: 110,
      arabic: "النصر",
      latin: "An-Nasr",
      translation_id: "Pertolongan",
      ayah_count: 3,
      revelation: "Madaniyah"
    },
    %{
      number: 111,
      arabic: "المسد",
      latin: "Al-Lahab",
      translation_id: "Gejolak Api",
      ayah_count: 5,
      revelation: "Makkiyah"
    },
    %{
      number: 112,
      arabic: "الإخلاص",
      latin: "Al-Ikhlas",
      translation_id: "Ikhlas",
      ayah_count: 4,
      revelation: "Makkiyah"
    },
    %{
      number: 113,
      arabic: "الفلق",
      latin: "Al-Falaq",
      translation_id: "Waktu Subuh",
      ayah_count: 5,
      revelation: "Makkiyah"
    },
    %{
      number: 114,
      arabic: "الناس",
      latin: "An-Nas",
      translation_id: "Umat Manusia",
      ayah_count: 6,
      revelation: "Makkiyah"
    }
  ]

  def all, do: @surahs

  def get(number) when is_integer(number) do
    Enum.find(@surahs, &(&1.number == number))
  end

  def get(number) when is_binary(number) do
    case Integer.parse(String.trim(number)) do
      {n, ""} -> get(n)
      _ -> nil
    end
  end

  def search(query) when is_binary(query) do
    q = query |> String.trim() |> String.downcase()

    if q == "" do
      @surahs
    else
      Enum.filter(@surahs, fn s ->
        Integer.to_string(s.number) == q or
          String.contains?(String.downcase(s.latin), q) or
          String.contains?(String.downcase(s.translation_id), q) or
          String.contains?(s.arabic, String.trim(query))
      end)
    end
  end
end
