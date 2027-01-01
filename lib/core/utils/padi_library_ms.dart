/// The library pages in Bahasa Melayu, by page id: title, text and extra
/// words people ask with. Written from the English pages, whose sources they
/// share. Not yet checked by someone who knows padi. Like the English, they
/// hold no chemical product names and no doses.
library;

const padiPagesMs = <String, (String, String, List<String>)>{
  'brown_planthopper': (
    'Bena perang',
    'Serangga kecil berwarna perang, kira-kira 4 mm, yang menghisap cecair di '
        'bahagian bawah pokok. Periksa pangkal rumpun yang teduh. Pokok menjadi '
        'kuning, kemudian perang dan kering bertompok, dipanggil hangus bena. '
        'Ia paling serius dari peringkat beranak hingga berbunga.\n\n'
        'Apa yang membantu: tanam varieti toleran pada masa yang hampir sama '
        'dengan jiran, bahagikan nitrogen, dan keringkan sawah 3 hingga 4 hari '
        'apabila serangan baru bermula. Labah-labah, kumbang kura-kura dan '
        'pepatung memakannya. Menyembur racun serangga spektrum luas membunuh '
        'musuh semula jadi ini dan boleh memburukkan serangan, jadi tanya '
        'pejabat pertanian sebelum menyembur.',
    ['bena', 'bena perang', 'hangus'],
  ),
  'stem_borer': (
    'Ulat pengorek batang',
    'Ulat beberapa jenis rama-rama mengorek ke dalam batang. Sebelum berbunga, '
        'pucuk tengah mati dan mudah dicabut (mati pucuk). Selepas berbunga, '
        'tangkai berdiri putih dan hampa (uban). Cari lubang kecil dan najis, '
        'dan belah batang untuk mencari ulat. Serangan tikus dan karah tangkai '
        'boleh kelihatan serupa.\n\n'
        'Apa yang membantu: tanam serentak dengan jiran, kutip kelompok telur '
        'di tapak semaian, potong hujung daun sebelum mencedung, naikkan air '
        'sekali-sekala untuk melemaskan telur, bahagikan nitrogen, dan selepas '
        'menuai potong tunggul rendah, bajak dan genangkan air.',
    [
      'pengorek',
      'ulat batang',
      'mati pucuk',
      'uban',
      'rama rama',
      'padi hampa'
    ],
  ),
  'rice_seed_bug': (
    'Kesing (pianggang)',
    'Serangga panjang dan halus berwarna perang, kira-kira 15 mm, yang berbau '
        'busuk apabila diganggu. Dari peringkat berbunga hingga biji '
        'masih lembut, ia menghisap biji padi yang menjadi kecil, kecut, berubah warna '
        'atau hampa. Periksa pada awal pagi atau lewat petang.\n\n'
        'Apa yang membantu: bersihkan rumpai di dalam dan sekitar sawah sebelum '
        'menanam, dan tanam serentak dengan jiran supaya kesing tidak berpindah '
        'dari sawah ke sawah. Jaring sapu sesuai untuk petak kecil. Jika anda '
        'jumpa lebih kurang 10 ekor dalam 20 rumpun, tanya pejabat pertanian '
        'tentang rawatan.',
    ['kesing', 'pianggang', 'cenangau', 'kutu busuk', 'biji hampa'],
  ),
  'leaf_folder': (
    'Ulat gulung daun',
    'Ulat hijau yang melekatkan tepi daun dengan benang sutera dan makan di '
        'dalam gulungan. Ia meninggalkan jalur keputihan, dan sawah yang teruk '
        'diserang boleh kelihatan seperti hangus.\n\n'
        'Apa yang membantu: tanaman biasanya pulih daripada kerosakan dalam 40 '
        'hari pertama, jadi jangan menyembur awal. Buang rumpai di batas, '
        'jangan guna terlalu banyak nitrogen, dan bajak atau genangkan tunggul '
        'selepas menuai. Banyak musuh semula jadi menyerangnya.',
    ['ulat lipat daun', 'ulat gulung daun', 'daun tergulung', 'daun terlipat'],
  ),
  'golden_apple_snail': (
    'Siput gondang emas',
    'Siput besar dengan kelompok telur merah jambu terang di atas paras air. Ia '
        'memotong anak benih muda betul-betul di atas tanah. Sawah tabur terus '
        'paling terjejas.\n\n'
        'Apa yang membantu: rendahkan air kepada 1 atau 2 cm semasa pokok masih '
        'muda, kutip siput dan telur dengan tangan, cacak kayu pancang di sawah '
        'supaya siput bertelur di tempat yang mudah dikutip, dan gali parit '
        'cetek di sepanjang tepi untuk mengumpulnya. Mencedung anak benih '
        'berumur 3 hingga 4 minggu mengurangkan kehilangan pokok berbanding '
        'tabur terus. Itik boleh membantu apabila anak benih berumur kira-kira '
        '4 minggu.',
    ['siput', 'siput gondang', 'telur merah jambu', 'anak benih hilang'],
  ),
  'rats': (
    'Tikus',
    'Tikus makan pada waktu malam. Tandanya ialah anak padi dipotong serong '
        'dekat pangkal, anak benih hilang, biji padi dimakan, serta lubang dan '
        'laluan di batas.\n\n'
        'Apa yang membantu: bekerjasama dengan jiran, tanam dalam tempoh 2 '
        'minggu antara satu sama lain, dan mula memerangkap sebelum tikus '
        'membiak, pada awal musim. Pastikan batas sempit (bawah 30 cm), tutup '
        'lubang, bersihkan rumpai dan kutip padi yang tumpah. Jika tikus '
        'menjadi masalah setiap tahun, sistem perangkap berpagar membantu: '
        'petak kecil ditanam 2 hingga 3 minggu lebih awal, dipagar dengan '
        'perangkap pada pagarnya. Guna umpan berdaftar sahaja, jauh daripada '
        'kanak-kanak dan haiwan.',
    ['tikus', 'lubang tikus'],
  ),
  'tungro': (
    'Tungro (penyakit merah) dan bena hijau',
    'Tungro ialah penyakit virus yang dibawa oleh bena hijau. Daun muda '
        'kelihatan berbelang, daun tua menjadi kuning hingga kuning jingga, dan '
        'pokok terbantut. Pokok sakit mula kelihatan setompok demi setompok, '
        'kemudian merebak. Imbasan dalam aplikasi ini tidak dapat '
        'mengesannya.\n\n'
        'Apa yang membantu: pokok yang sakit tidak boleh diubati. Tanam varieti '
        'rintang, tanam serentak dengan jiran, rehatkan sawah tanpa padi '
        'kira-kira sebulan jika serangan teruk, jauhkan tapak semaian daripada '
        'sawah yang dijangkiti, elakkan nitrogen berlebihan, buang rumpai jenis '
        'rumput dan bajak tanaman yang teruk. Maklumkan pejabat pertanian anda.',
    ['tungro', 'penyakit merah', 'bena hijau', 'virus', 'terbantut'],
  ),
  'sheath_blight': (
    'Hawar seludang',
    'Penyakit kulat yang bermula dekat paras air sebagai tompok bujur hijau '
        'kelabu pada seludang daun. Tompok menjadi putih kelabu dengan tepi '
        'perang dan naik ke daun sebagai tompok berbelang. Imbasan dalam '
        'aplikasi ini tidak dapat mengesannya.\n\n'
        'Apa yang membantu: jangan tanam terlalu rapat, elakkan nitrogen '
        'berlebihan, keringkan sawah beberapa hari semasa anak padi paling '
        'banyak, dan bajak tunggul serta rumpai selepas menuai. Tanya pejabat '
        'pertanian jika ia terus merebak.',
    ['hawar seludang', 'seludang', 'paras air'],
  ),
  'leaf_streak': (
    'Jalur daun bakteria',
    'Bakteria yang menghasilkan jalur halus, gelap dan kelihatan basah di '
        'antara urat daun. Jalur menjadi kuning hingga perang, kadangkala '
        'dengan titisan berwarna ambar. Tandanya bertepi lurus, manakala hawar '
        'daun bakteria bertepi beralun. Imbasan dalam aplikasi ini tidak dapat '
        'mengesannya.\n\n'
        'Ia hidup dalam jerami lama, merebak melalui air, hujan dan benih, dan '
        'masuk melalui luka, termasuk kerosakan serangga. Guna benih bersih, '
        'buang jerami yang dijangkiti dan tanya pejabat pertanian anda.',
    ['jalur daun', 'jalur antara urat'],
  ),
  'false_smut': (
    'Bertih (smut palsu)',
    'Penyakit kulat yang mengubah sesetengah biji padi menjadi bebola seperti '
        'baldu, lebih dua kali ganda saiz biji padi, mula-mula jingga dan '
        'kemudian hitam kehijauan. Biasanya hanya beberapa biji pada '
        'setangkai terkena. Cuaca panas, lembap dan mendung semasa berbunga '
        'menggalakkannya.\n\n'
        'Apa yang membantu: guna benih sah, buang bebola awal sebelum ia '
        'melepaskan spora, gunakan nitrogen secara sederhana, dan selepas '
        'menuai buang atau bajak jerami dan tunggul.',
    ['bertih', 'smut', 'bebola pada biji', 'bebola jingga', 'bebola hitam'],
  ),
  'stem_rot': (
    'Reput batang',
    'Penyakit kulat yang bermula sebagai tompok hitam pada seludang daun dekat '
        'air, kemudian mereputkan batang. Pokok rebah dan biji padi berkapur atau '
        'hampa. Terlalu banyak nitrogen dan terlalu sedikit kalium '
        'memburukkannya.\n\n'
        'Apa yang membantu: seimbangkan nitrogen dan kalium, keringkan sawah '
        'sekali-sekala, dan bajak jerami serta tunggul selepas menuai.',
    ['reput batang', 'padi rebah', 'batang reput'],
  ),
  'nitrogen': (
    'Masa membaja nitrogen',
    'Kurang nitrogen: daun tua menjadi hijau kekuningan pucat dan anak padi '
        'sedikit. Terlalu banyak: lebih banyak perosak dan penyakit.\n\n'
        'Beri nitrogen secara berperingkat, bukan sekali gus. Carta warna daun '
        'membantu anda membuat keputusan: dari kira-kira 14 hari selepas '
        'mencedung hingga selepas pembentukan bulir, setiap 7 hingga 10 hari, '
        'letakkan daun termuda yang terbuka penuh daripada 10 pokok pada carta, '
        'di bawah bayang badan anda. Jika purata warnanya lebih pucat daripada '
        'paras yang disyorkan untuk varieti anda, beri baja tambahan. Pejabat '
        'pertanian boleh memberi kadar untuk tanah anda.',
    ['baja', 'urea', 'nitrogen', 'carta warna daun', 'daun kuning', 'daun pucat'],
  ),
  'phosphorus_potassium': (
    'Kekurangan fosforus dan kalium',
    'Kurang fosforus: pokok terbantut dan hijau gelap, daun tegak, batang '
        'halus dan anak padi sedikit.\n\n'
        'Kurang kalium: hujung dan tepi daun tua menjadi kuning keperangan atau '
        'mendapat tompok mati perang gelap, dan daun atas pendek serta '
        'melendut.\n\n'
        'Ujian tanah menunjukkan apa yang kurang. Tambah nutrien yang kurang '
        'mengikut nasihat pejabat pertanian.',
    ['fosforus', 'kalium', 'potasium', 'kekurangan', 'baja', 'ujian tanah'],
  ),
  'zinc_iron': (
    'Kekurangan zink dan keracunan besi',
    'Kurang zink: tompok perang seperti debu pada daun atas pokok yang '
        'terbantut, selalunya 2 hingga 4 minggu selepas mencedung, dengan '
        'pertumbuhan tidak sekata.\n\n'
        'Terlalu banyak besi, biasa di tanah asid yang ditenggelami air: daun '
        'menjadi perang atau gangsa dan akar lemah. Apa yang membantu: baja '
        'seimbang, terutamanya kalium, mengapur tanah berasid, varieti toleran, '
        'dan mengeringkan sawah sekitar pertengahan peringkat beranak.',
    ['zink', 'besi', 'daun gangsa', 'air berkarat'],
  ),
  'acid_soil': (
    'Tanah berasid',
    'Sesetengah tanah sawah di Malaysia, kebanyakannya di dataran pantai, '
        'sangat berasid. Ia mengandungi terlalu banyak aluminium dan besi serta '
        'terlalu sedikit fosforus, jadi hasil rendah.\n\n'
        'Pengapuran, biasanya dengan batu kapur magnesium, membetulkannya. Uji '
        'tanah dahulu dan tanya pejabat pertanian berapa banyak perlu digunakan.',
    ['asid', 'masam', 'kapur', 'tanah berasid', 'tanah'],
  ),
  'water': (
    'Jimat air: basah dan kering berselang',
    'Pengairan basah dan kering berselang menjimatkan air tanpa mengurangkan '
        'hasil. Mulakan 1 hingga 2 minggu selepas mencedung, atau 2 hingga 3 '
        'minggu lebih lewat jika banyak rumpai. Benamkan paip berlubang 15 cm '
        'ke dalam tanah. Apabila air di dalamnya turun ke 15 cm di bawah '
        'permukaan, genangkan semula hingga kira-kira 5 cm.\n\n'
        'Pastikan sawah digenangi air dari seminggu sebelum hingga seminggu '
        'selepas berbunga.',
    ['air', 'jimat air', 'pengairan', 'saliran', 'kering', 'genang'],
  ),
  'weedy_rice': (
    'Padi angin',
    'Padi angin kelihatan hampir sama dengan padi tanaman, luruh awal dan '
        'merebak terutamanya melalui benih kotor. Jika dibiarkan, ia boleh '
        'mengambil sehingga 70% hasil.\n\n'
        'Apa yang membantu: guna benih sah yang bersih, hapuskannya awal sebelum '
        'berbiji, bersihkan jentera yang datang dari sawah lain, dan sediakan '
        'tanah dengan baik. MARDI mempunyai kaedah tabur terus basah, ClearWR, '
        'untuk mengurangkannya dalam dua musim. Tanya pejabat pertanian tentang '
        'kaedah itu.',
    ['padi angin', 'rumpai', 'clearwr'],
  ),
  'grass_weeds': (
    'Rumpai jenis rumput',
    'Rumput sambau dan rumput miang bersaing kuat dengan padi muda, terutamanya '
        'di sawah tabur terus.\n\n'
        'Apa yang membantu: guna benih bersih, ratakan tanah, jaga batas, '
        'tenggelamkan sawah apabila tanaman sudah teguh, dan cabut rumput yang '
        'tinggal sebelum berbiji. Untuk racun rumpai, tanya pejabat pertanian '
        'yang mana berdaftar sekarang.',
    ['rumput', 'rumpai', 'sambau', 'miang'],
  ),
  'land_and_planting': (
    'Penyediaan tanah dan penanaman',
    'Lumpurkan dan ratakan sawah dengan baik. Tabur terus memerlukan tanah yang '
        'lebih rata dan kawalan air yang lebih baik daripada mencedung. Guna '
        'benih sah yang bersih.\n\n'
        'Mencedung: pindahkan anak benih semasa muda, sejurus selepas dicabut, '
        '2 hingga 3 anak benih serumpun, cetek, jarak kira-kira 20 x 20 cm. '
        'Sulam tempat kosong dalam 7 hingga 10 hari.\n\n'
        'Tabur terus basah menggunakan kira-kira 60 kg benih sehektar mengikut '
        'sumber yang digunakan di sini; nasihat setempat mungkin berbeza.',
    [
      'mencedung',
      'benih',
      'kadar benih',
      'jarak tanam',
      'tapak semaian',
      'tanam',
      'semai',
      'bajak',
      'ratakan'
    ],
  ),
  'growth_stages': (
    'Peringkat tumbesaran dan musim',
    'Padi membesar dalam tiga fasa. Vegetatif: percambahan, anak benih dan '
        'beranak (penapakan); tempohnya bergantung pada varieti. Pembiakan: kira-kira 35 '
        'hari, dari pembentukan bulir hingga bunting, terbit dan berbunga. '
        'Pemasakan: kira-kira 30 hari, dari peringkat biji susu hingga '
        'biji masak.\n\n'
        'Malaysia mempunyai dua musim setahun: musim utama, kira-kira Ogos '
        'hingga Februari, dan luar musim, kira-kira Mac hingga Julai, yang '
        'memerlukan pengairan. Tarikh berbeza mengikut kawasan.',
    [
      'peringkat',
      'beranak',
      'penapakan',
      'bunting',
      'berbunga',
      'pemasakan',
      'berapa lama',
      'musim'
    ],
  ),
  'varieties': (
    'Varieti padi di Malaysia',
    'Angka daripada kajian 2023; hasil sebenar bergantung pada sawah.\n'
        'MR219: 105 hingga 112 hari, 6.5 hingga 10.5 t/ha.\n'
        'MR297 (Siraj): 110 hingga 115 hari, 8.6 hingga 9.5 t/ha, dibiak untuk '
        'rintang karah dan tungro.\n'
        'MR303 (Sempadan): 104 hingga 106 hari, sehingga 10 t/ha, untuk tanah '
        'kurang subur.\n'
        'MR253: 100 hingga 104 hari, 5.5 hingga 6.8 t/ha, untuk tanah gambut '
        'dan berasid.\n\n'
        'Kerintangan boleh menurun selepas beberapa tahun, dan varieti baharu '
        'diperkenalkan. Tanya pejabat pertanian benih sah yang mana patut '
        'digunakan musim ini.',
    ['varieti', 'jenis padi', 'benih', 'hasil', 'siraj', 'sempadan'],
  ),
  'harvest': (
    'Bila hendak menuai',
    'Tuai apabila 80 hingga 85% biji padi berwarna jerami, biasanya kira-kira 30 '
        'hari selepas berbunga, pada kelembapan biji 20 hingga 25%. Biji '
        'di bahagian bawah tangkai hendaklah keras.\n\n'
        'Lerai dalam masa 24 jam dan jangan biarkan padi yang dipotong dalam '
        'timbunan besar.',
    ['tuai', 'menuai', 'penuaian', 'lerai', 'masak'],
  ),
  'drying_storage': (
    'Mengering dan menyimpan padi',
    'Keringkan padi secepat mungkin di atas alas atau lantai yang bersih, dalam '
        'lapisan setebal 3 hingga 5 cm, dan balikkan sekurang-kurangnya setiap '
        '30 minit. Lindungi daripada hujan.\n\n'
        'Simpan pada kelembapan 14% atau kurang, dan benih pada 12% atau '
        'kurang, di tempat yang sejuk, kering dan bersih. Bekas kedap udara '
        'paling baik untuk benih. Menyimpan dalam bentuk padi (bersekam) lebih '
        'tahan daripada beras.',
    ['jemur', 'kering', 'simpan', 'kelembapan', 'kulat', 'penyimpanan'],
  ),
  'spray_safety': (
    'Menyembur dengan selamat',
    'Guna produk berdaftar sahaja dan ikut label. Tanya pejabat pertanian jika '
        'anda tidak pasti.\n\n'
        'Pakai topeng, gogal, sarung tangan, but, topi dan pakaian labuh semasa '
        'membancuh dan menyembur. Jangan makan, minum atau merokok. Mandi '
        'selepas itu dan basuh pakaian tersebut secara berasingan. Simpan bahan '
        'kimia dalam bekas asalnya, berkunci dan jauh daripada kanak-kanak dan '
        'makanan. Jangan sekali-kali guna semula bekas kosong.\n\n'
        'Jika seseorang keracunan, dapatkan bantuan perubatan segera dan bawa '
        'label bersama.',
    ['sembur', 'racun', 'racun perosak', 'bahan kimia', 'keracunan', 'selamat'],
  ),
};
