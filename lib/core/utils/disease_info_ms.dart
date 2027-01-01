import 'disease_info.dart';

/// [diseaseGuidesEn] in Bahasa Melayu, in the same order. Not yet checked by
/// someone who knows padi.
const diseaseGuidesMs = <DiseaseGuide>[
  DiseaseGuide(
    id: 'rice_blast',
    name: 'Karah Padi',
    look: 'Tanda panjang, tirus di kedua-dua hujung',
    description: 'Penyakit kulat, juga dipanggil karah daun, karah pangkal '
        'daun atau karah tangkai. Ia boleh menyerang padi dari peringkat anak '
        'benih hingga pengisian bijirin.',
    symptoms: [
      'Bermula sebagai bintik kecil putih atau hijau kelabu dengan tepi gelap.',
      'Membesar menjadi tanda panjang dan tirus dengan tengah pucat dan tepi '
          'perang.',
      'Tanda boleh bercantum dan mengeringkan seluruh daun.',
      'Ia juga boleh menyerang tangkai di bawah gugusan padi. Bijirin menjadi '
          'hampa atau pecah.',
    ],
    spread: [
      'Angin dan percikan hujan.',
      'Daun yang sentiasa basah, malam yang sejuk dan embun.',
      'Tanah kering dan terlalu banyak nitrogen.',
    ],
    care: [
      'Kurangkan nitrogen berlebihan dan bahagikan pembajaan sepanjang musim.',
      'Pastikan paras air sentiasa stabil.',
      'Guna benih bersih dan varieti rintang pada musim depan.',
    ],
    chemical: 'Pertimbangkan racun kulat berdaftar apabila risiko tinggi atau '
        'penyakit baru bermula. Ikut label dan tanya pejabat pertanian anda '
        'yang mana patut digunakan.',
    confusedWith: {
      'brown_spot': 'Tanda lebih bulat, selalunya dengan tepi kuning.',
      'leaf_scald': 'Jalur dari hujung daun, bukan tanda berasingan.',
    },
    source: 'IRRI Rice Knowledge Bank, UC IPM',
  ),
  DiseaseGuide(
    id: 'brown_spot',
    name: 'Bintik Perang',
    look: 'Banyak tanda kecil bulat atau bujur',
    description: 'Penyakit kulat yang biasa pada padi yang tertekan, di tanah '
        'kurang subur atau sawah kurang air. Ia boleh muncul pada mana-mana '
        'peringkat.',
    symptoms: [
      'Bermula sebagai bintik kecil perang atau perang keunguan.',
      'Membesar menjadi tanda bulat atau bujur, ada yang bertengah kelabu atau '
          'bertepi kuning.',
      'Banyak bintik boleh bercantum dan mematikan sebahagian daun.',
      'Pada bijirin, ia meninggalkan bintik perang dan menurunkan mutu.',
    ],
    spread: [
      'Benih, jerami dan rumpai yang dijangkiti.',
      'Spora yang dibawa udara.',
      'Tanah kurang subur, saliran lemah dan kekurangan air.',
    ],
    care: [
      'Uji tanah dan betulkan kekurangannya, terutamanya kalium dan silikon.',
      'Baiki pengairan dan saliran.',
      'Buang jerami yang dijangkiti dan rumpai jenis rumput.',
      'Guna benih bersih, dan jangan simpan benih daripada tanaman yang teruk '
          'dijangkiti.',
    ],
    chemical: 'Rawatan benih atau semburan berdaftar boleh digunakan apabila '
        'serangan tinggi. Ikut label dan nasihat setempat.',
    confusedWith: {'rice_blast': 'Tanda lebih panjang, tirus di kedua hujung.'},
    source: 'CABI Plantwise, IRRI, EPPO',
  ),
  DiseaseGuide(
    id: 'bacterial_leaf_blight',
    name: 'Hawar Daun Bakteria',
    look: 'Jalur pucat dengan tepi beralun',
    description: 'Penyakit bakteria, juga dipanggil BLB atau kresek. Lebih '
        'awal ia bermula, lebih banyak hasil boleh hilang.',
    symptoms: [
      'Jalur kelihatan basah bermula di hujung daun, tepi daun atau pada luka.',
      'Ia memanjang di sepanjang daun dan menjadi kuning, warna jerami atau '
          'putih kelabu, dengan tepi beralun.',
      'Titisan seperti susu boleh muncul pada tanda baru pada pagi yang '
          'lembap.',
      'Anak benih boleh layu, menggulung dan mati.',
    ],
    spread: [
      'Angin kuat dan hujan lebat.',
      'Air banjir dan air pengairan daripada pokok yang dijangkiti.',
      'Luka pada daun, dan terlalu banyak nitrogen.',
    ],
    care: [
      'Elakkan nitrogen berlebihan.',
      'Pastikan sawah mempunyai saliran yang baik.',
      'Buang rumpai, anak padi liar serta jerami dan tunggul yang dijangkiti.',
      'Jangan masuk ke sawah semasa daun basah supaya daun tidak luka.',
      'Tanam varieti rintang pada musim depan.',
    ],
    chemical: 'Semburan jarang menyembuhkan penyakit ini. Ikut nasihat pejabat '
        'pertanian dan guna produk berdaftar sahaja, mengikut label.',
    confusedWith: {
      'leaf_scald': 'Jalur dari hujung daun, bukan tanda berasingan.',
    },
    source: 'IRRI Rice Knowledge Bank, Britannica',
  ),
  DiseaseGuide(
    id: 'leaf_scald',
    name: 'Lecur Daun',
    look: 'Jalur cerah dan gelap dari hujung daun',
    description: 'Penyakit kulat yang mengeringkan bahagian besar daun tua, '
        'kebanyakannya pada akhir musim.',
    symptoms: [
      'Tompok hijau kelabu yang kelihatan basah bermula di hujung atau tepi '
          'daun.',
      'Ia merebak menjadi jalur perang muda dan perang kemerahan.',
      'Tepi yang sedang merebak boleh kelihatan kuning atau keemasan.',
      'Bahagian yang mati kering menjadi warna jerami.',
    ],
    spread: [
      'Cuaca lembap dan percikan air.',
      'Pokok ditanam terlalu rapat, dan terlalu banyak nitrogen.',
      'Benih dan tunggul yang dijangkiti.',
    ],
    care: [
      'Elakkan nitrogen berlebihan.',
      'Jarakkan pokok dengan lebih luas pada musim depan.',
      'Buang rumpai di dalam dan sekitar sawah.',
      'Bajak tunggul di tempat yang disyorkan.',
      'Mulakan musim depan dengan benih sah yang bersih. Tidak banyak yang '
          'boleh dibuat setelah ia merebak.',
    ],
    chemical: 'Rawatan benih atau semburan daun berdaftar mungkin membantu di '
        'sesetengah sawah. Ikut label dan nasihat setempat.',
    confusedWith: {
      'bacterial_leaf_blight': 'Daun yang baru dipotong dan dicelup dalam air '
          'jernih mengeluarkan aliran seperti susu.',
      'rice_blast': 'Tanda lebih panjang, tirus di kedua hujung.',
    },
    source: 'RRDI Sri Lanka, Plantix, IRRI',
  ),
];
