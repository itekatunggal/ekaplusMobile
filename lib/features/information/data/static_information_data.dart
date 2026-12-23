class FaqItem {
  const FaqItem({
    required this.category,
    required this.question,
    required this.answer,
  });

  final String category;
  final String question;
  final String answer;
}

class LegalSection {
  const LegalSection({
    required this.title,
    this.paragraphs = const [],
    this.bulletPoints = const [],
  });

  final String title;
  final List<String> paragraphs;
  final List<String> bulletPoints;
}

class LegalDocument {
  const LegalDocument({
    required this.title,
    required this.lastUpdated,
    this.subtitle = '',
    this.dateLabel = 'Terakhir diperbarui',
    this.introduction = '',
    this.sections = const [],
  });

  final String title;
  final String lastUpdated;
  final String subtitle;
  final String dateLabel;
  final String introduction;
  final List<LegalSection> sections;

  bool get hasContent => introduction.isNotEmpty || sections.isNotEmpty;
}

/// Konten statis aplikasi.
///
/// Redaksi pada daftar FAQ dapat diperbarui langsung di file ini. Konten legal
/// sengaja belum diisi sampai dokumen resmi perusahaan dikonversi dari .docx.
const faqItems = <FaqItem>[
  FaqItem(
    category: 'Tentang EKA+',
    question: 'Apa itu EKA+?',
    answer:
        'EKA+ merupakan aplikasi layanan pelanggan Ekatunggal Group yang '
        'dirancang untuk memberikan kemudahan kepada pelanggan dalam memperoleh '
        'informasi transaksi, memantau aktivitas Sales Order, melihat Sales '
        'Invoice, melihat plafond dan tempo, memberikan informasi dan promo-promo '
        'yang ada di Ekatunggal serta menikmati berbagai keuntungan melalui '
        'program poin dan program loyalty.',
  ),
  FaqItem(
    category: 'Tentang EKA+',
    question: 'Apa manfaat menggunakan aplikasi EKA+?',
    answer:
        'Dengan menggunakan EKA+, pelanggan dapat:\n'
        '• Melihat informasi Sales Order dan Sales Invoice.\n'
        '• Memantau riwayat transaksi.\n'
        '• Mengetahui jumlah dan riwayat perolehan poin.\n'
        '• Mengakses informasi program loyalitas dan reward.\n'
        '• Memperoleh informasi layanan pelanggan secara lebih mudah.\n'
        '• Melihat informasi penggunaan plafon dan limit.',
  ),
  FaqItem(
    category: 'Tentang EKA+',
    question: 'Siapa saja yang dapat menggunakan EKA+?',
    answer:
        'Aplikasi EKA+ dapat digunakan oleh pelanggan Ekatunggal Group yang telah '
        'terdaftar sebagai pelanggan dan mendapatkan akses akun EKA+ sesuai '
        'dengan ketentuan yang berlaku.',
  ),
  FaqItem(
    category: 'Akun & Registrasi',
    question: 'Bagaimana cara mendaftar akun EKA+?',
    answer:
        'Untuk mendapatkan akun EKA+, pelanggan bisa melakukan registrasi '
        'terlebih dahulu, kemudian pelanggan dapat menghubungi Sales atau cabang '
        'ETM tempat pelanggan terdaftar. Tim ETM akan membantu proses verifikasi '
        'data pelanggan agar akun dapat digunakan untuk mengakses penuh layanan '
        'EKA+.',
  ),
  FaqItem(
    category: 'Akun & Registrasi',
    question: 'Bagaimana cara login ke aplikasi EKA+?',
    answer:
        'Pelanggan dapat melakukan login dengan memasukkan username atau nomor '
        'telepon dan password yang telah terdaftar. Pastikan informasi login yang '
        'dimasukkan sudah benar dan akun telah terverifikasi.',
  ),
  FaqItem(
    category: 'Akun & Registrasi',
    question: 'Bagaimana jika lupa password?',
    answer:
        'Apabila pelanggan lupa password, pelanggan dapat menggunakan fitur '
        '"Lupa Password" pada halaman login untuk melakukan proses pemulihan '
        'akun. Ikuti petunjuk verifikasi yang tersedia pada aplikasi. Apabila '
        'masih mengalami kendala, silakan menghubungi Layanan Pelanggan EKA+.',
  ),
  FaqItem(
    category: 'Akun & Registrasi',
    question: 'Apakah satu perusahaan dapat memiliki lebih dari satu akun?',
    answer:
        'Pelanggan dapat mengajukan lebih dari satu akses akun sesuai dengan '
        'kebutuhan operasional perusahaan, misalnya untuk kantor pusat maupun '
        'cabang perusahaan. Setiap pengajuan akun akan melalui proses verifikasi '
        'dan persetujuan ETM untuk memastikan kesesuaian hak akses.',
  ),
  FaqItem(
    category: 'Akun & Registrasi',
    question: 'Bagaimana jika akun saya tidak dapat diakses?',
    answer:
        'Apabila pelanggan mengalami kendala saat mengakses akun, pastikan '
        'koneksi internet stabil dan informasi login yang dimasukkan sudah benar. '
        'Jika kendala masih terjadi, silakan menghubungi Layanan Pelanggan EKA+ '
        'dengan menyampaikan informasi akun dan kendala yang dialami agar dapat '
        'dilakukan pemeriksaan lebih lanjut.',
  ),
  FaqItem(
    category: 'Poin',
    question: 'Apa itu EKAPoint?',
    answer:
        'EKAPoints merupakan program penghargaan bagi pelanggan Ekatunggal Group '
        'sebagai bentuk apresiasi atas loyalitas dan transaksi yang dilakukan '
        'bersama ETM. Poin yang terkumpul dapat dimanfaatkan untuk memperoleh '
        'berbagai keuntungan atau reward sesuai dengan ketentuan program yang '
        'berlaku.',
  ),
  FaqItem(
    category: 'Poin',
    question: 'Bagaimana cara mendapatkan poin?',
    answer:
        'Poin diberikan kepada pelanggan berdasarkan transaksi yang memenuhi '
        'ketentuan program EKA+ Points. Besaran poin, jenis transaksi yang '
        'memenuhi syarat, dan ketentuan pemberian poin mengikuti kebijakan '
        'program yang berlaku.',
  ),
  FaqItem(
    category: 'Poin',
    question: 'Apakah semua transaksi mendapatkan poin?',
    answer:
        'Tidak semua transaksi secara otomatis mendapatkan poin. Pemberian poin '
        'hanya berlaku untuk transaksi yang memenuhi kriteria dan ketentuan '
        'program EKAPoint. Pelanggan dapat melihat informasi transaksi yang '
        'memenuhi syarat melalui ketentuan program atau menghubungi Customer '
        'Service EKA+.',
  ),
  FaqItem(
    category: 'Poin',
    question: 'Apakah poin memiliki masa berlaku?',
    answer:
        'Masa berlaku poin mengikuti ketentuan program EKA+ Points yang berlaku. '
        'Pelanggan dapat melihat informasi masa berlaku poin melalui aplikasi '
        'EKA+ atau informasi resmi yang disampaikan oleh ETM.',
  ),
  FaqItem(
    category: 'Poin',
    question: 'Bagaimana cara menukarkan poin?',
    answer:
        'Masa berlaku poin mengikuti ketentuan program EKA+ Points yang berlaku. '
        'Pelanggan dapat melihat informasi masa berlaku poin melalui aplikasi '
        'EKA+ atau informasi resmi yang disampaikan oleh ETM.',
  ),
  FaqItem(
    category: 'Poin',
    question: 'Apakah poin dapat dipindahtangankan ke akun lain?',
    answer:
        'Poin yang diperoleh merupakan hak pelanggan yang terdaftar pada akun '
        'EKA+ dan tidak dapat dipindahtangankan ke akun lain, kecuali terdapat '
        'ketentuan khusus yang ditetapkan oleh ETM.',
  ),
  FaqItem(
    category: 'Poin',
    question: 'Bagaimana jika poin dari transaksi belum masuk?',
    answer:
        'Apabila poin dari transaksi yang memenuhi ketentuan belum tercatat pada '
        'akun EKA+, pelanggan dapat menghubungi Layanan Pelanggan EKA+ dengan '
        'menyertakan informasi transaksi terkait, seperti nomor Sales Order atau '
        'Sales Invoice. Tim ETM akan melakukan pemeriksaan dan verifikasi lebih '
        'lanjut.',
  ),
  FaqItem(
    category: 'Poin',
    question: 'Apakah poin dapat diuangkan?',
    answer:
        'Poin EKA+ tidak dapat diuangkan atau dicairkan dalam bentuk uang tunai. '
        'Poin hanya dapat digunakan untuk memperoleh reward atau manfaat lain '
        'sesuai dengan ketentuan program EKA+ Points yang berlaku.',
  ),
  FaqItem(
    category: 'Sales Order',
    question: 'Informasi apa saja yang ditampilkan pada Sales Order?',
    answer:
        'Melalui aplikasi EKA+, pelanggan dapat melihat informasi Sales Order '
        'yang telah tercatat pada sistem ETM. Informasi yang ditampilkan '
        'meliputi:\n'
        '• Nomor SO\n'
        '• Tanggal transaksi SO\n'
        '• Nama dan informasi pelanggan\n'
        '• Daftar produk yang dipesan\n'
        '• Jumlah kuantitas barang yang dipesan\n'
        '• Harga produk\n'
        '• Total nilai pesanan\n'
        '• Informasi status pesanan\n\n'
        'Ketersediaan informasi dapat menyesuaikan dengan data transaksi yang '
        'tercatat dan fitur yang tersedia pada aplikasi.',
  ),
  FaqItem(
    category: 'Sales Order',
    question: 'Bagaimana jika terdapat perbedaan jumlah atau harga pesanan?',
    answer:
        'Apabila terdapat ketidaksesuaian informasi jumlah, harga, atau detail '
        'pesanan pada Sales Order, pelanggan dapat segera menghubungi Sales atau '
        'cabang ETM terkait dengan menyertakan nomor Sales Order yang dimaksud. '
        'Tim ETM akan melakukan pengecekan berdasarkan data transaksi dan '
        'memberikan tindak lanjut sesuai hasil pemeriksaan.',
  ),
  FaqItem(
    category: 'Sales Invoice',
    question: 'Bagaimana cara melihat status pembayaran invoice?',
    answer:
        'Pelanggan dapat melihat informasi Sales Invoice melalui menu Sales '
        'Invoice pada aplikasi EKA+. Pilih nomor invoice yang ingin diperiksa '
        'untuk melihat detail tagihan dan status pembayarannya. Informasi status '
        'pembayaran akan ditampilkan berdasarkan data transaksi yang tercatat '
        'pada sistem ETM.',
  ),
  FaqItem(
    category: 'Sales Invoice',
    question: 'Bagaimana jika terdapat perbedaan nominal tagihan?',
    answer:
        'Apabila terdapat perbedaan nominal tagihan antara informasi pada '
        'aplikasi EKA+ dengan invoice atau dokumen yang diterima, pelanggan dapat '
        'segera menghubungi Sales atau cabang ETM terkait dengan menyertakan '
        'nomor invoice yang dimaksud. Tim ETM akan melakukan pemeriksaan dan '
        'verifikasi berdasarkan data transaksi yang tercatat untuk memastikan '
        'kesesuaian tagihan.',
  ),
  FaqItem(
    category: 'Sales Invoice',
    question: 'Bagaimana jika invoice belum muncul di aplikasi?',
    answer:
        'Apabila Sales Invoice belum muncul pada aplikasi EKA+, pelanggan dapat '
        'memastikan terlebih dahulu bahwa transaksi telah tercatat dan invoice '
        'telah diterbitkan oleh ETM. Jika invoice tetap belum tersedia, pelanggan '
        'dapat menghubungi Sales atau Layanan Pelanggan EKA+ dengan menyertakan '
        'nomor transaksi atau informasi pembelian terkait agar dapat dilakukan '
        'pengecekan lebih lanjut.',
  ),
  FaqItem(
    category: 'Bantuan & Pengaduan',
    question: 'Bagaimana cara menyampaikan keluhan?',
    answer:
        'Pelanggan dapat menyampaikan keluhan atau pengaduan melalui Customer '
        'Service EKA+ atau Sales di cabang ETM tempat pelanggan terdaftar. '
        'Sertakan informasi yang jelas mengenai kendala yang dialami, seperti '
        'nomor transaksi, nomor invoice, atau bukti pendukung lainnya agar tim '
        'kami dapat membantu melakukan pemeriksaan dan tindak lanjut.',
  ),
  FaqItem(
    category: 'Bantuan & Pengaduan',
    question: 'Bagaimana jika informasi transaksi tidak sesuai?',
    answer:
        'Apabila terdapat informasi transaksi yang tidak sesuai dengan data atau '
        'dokumen yang dimiliki pelanggan, silakan menghubungi Sales atau Customer '
        'Service EKA+ dengan menyertakan nomor transaksi terkait. Tim ETM akan '
        'melakukan verifikasi dan memberikan klarifikasi berdasarkan data yang '
        'tercatat pada sistem.',
  ),
  FaqItem(
    category: 'Bantuan & Pengaduan',
    question: 'Bagaimana jika terjadi kendala pada aplikasi?',
    answer:
        'Apabila aplikasi EKA+ mengalami gangguan atau tidak dapat digunakan '
        'sebagaimana mestinya, pelanggan dapat mencoba beberapa langkah berikut:\n'
        '• Memastikan koneksi internet dalam kondisi stabil.\n'
        '• Menutup dan membuka kembali aplikasi.\n'
        '• Memastikan aplikasi telah menggunakan versi terbaru.\n'
        '• Melakukan login kembali ke akun EKA+.\n\n'
        'Jika kendala masih terjadi, silakan menghubungi Layanan Pelanggan EKA+ '
        'dengan menyampaikan detail kendala yang dialami agar dapat dilakukan '
        'pemeriksaan lebih lanjut.',
  ),
  FaqItem(
    category: 'Bantuan & Pengaduan',
    question: 'Berapa lama proses penanganan pengaduan?',
    answer:
        'Setiap pengaduan akan ditindaklanjuti oleh tim ETM sesuai dengan jenis '
        'dan tingkat kendala yang disampaikan. Waktu penyelesaian dapat '
        'berbeda-beda bergantung pada kebutuhan pemeriksaan dan koordinasi '
        'antarbagian. ETM akan berupaya memberikan respons dan penyelesaian '
        'sebaik mungkin agar kebutuhan pelanggan dapat ditangani dengan baik.',
  ),
  FaqItem(
    category: 'Bantuan & Pengaduan',
    question: 'Bagaimana cara memperbarui informasi pelanggan?',
    answer:
        'Setiap pengaduan akan ditindaklanjuti oleh tim ETM sesuai dengan jenis '
        'dan tingkat kendala yang disampaikan. Waktu penyelesaian dapat '
        'berbeda-beda bergantung pada kebutuhan pemeriksaan dan koordinasi '
        'antarbagian. ETM akan berupaya memberikan respons dan penyelesaian '
        'sebaik mungkin agar kebutuhan pelanggan dapat ditangani dengan baik.',
  ),
];

// Ganti nilai berikut dengan hasil konversi dokumen resmi perusahaan.
const termsDocument = LegalDocument(
  title: 'Syarat & Ketentuan',
  lastUpdated: '',
);

const privacyDocument = LegalDocument(
  title: 'Kebijakan Privasi',
  subtitle: 'EKATUNGGAL GROUP',
  dateLabel: 'Tanggal efektif',
  lastUpdated: '1 Desember 2026',
  sections: [
    LegalSection(
      title: '1. Pendahuluan',
      paragraphs: [
        'PT Ekatunggal Tunas Mandiri (selanjutnya disebut "ETM") berkomitmen '
            'untuk menjaga keamanan dan kerahasiaan informasi serta data pribadi '
            'pelanggan yang menggunakan aplikasi EKA+.',
        'Kebijakan Privasi ini menjelaskan bagaimana ETM mengumpulkan, '
            'menggunakan, menyimpan, mengelola, dan melindungi informasi '
            'pelanggan dalam penggunaan aplikasi EKA+.',
        'Dengan menggunakan aplikasi EKA+, pelanggan dianggap telah membaca dan '
            'memahami kebijakan ini sesuai dengan dasar pemrosesan data yang '
            'berlaku.',
      ],
    ),
    LegalSection(
      title: '2. Informasi yang Dikumpulkan',
      paragraphs: [
        'Dalam penggunaan aplikasi EKA+, ETM dapat mengumpulkan informasi '
            'sebagai berikut:',
      ],
      bulletPoints: [
        'Informasi identitas pelanggan, seperti nama dan identitas perusahaan.',
        'Informasi kontak, seperti nomor telepon, alamat email, dan alamat '
            'perusahaan.',
        'Informasi akun, seperti username dan data autentikasi.',
        'Informasi transaksi, seperti Sales Order, Sales Invoice, riwayat '
            'pembelian, dan status pembayaran.',
        'Informasi program loyalitas, seperti perolehan poin, saldo poin, '
            'riwayat penukaran, dan reward.',
        'Informasi teknis penggunaan aplikasi yang diperlukan untuk keamanan '
            'dan peningkatan layanan.',
      ],
    ),
    LegalSection(
      title: '3. Tujuan Penggunaan Informasi',
      paragraphs: ['Informasi pelanggan digunakan untuk:'],
      bulletPoints: [
        'Melakukan registrasi dan verifikasi akun EKA+.',
        'Menyediakan informasi Sales Order dan Sales Invoice.',
        'Menampilkan riwayat transaksi pelanggan.',
        'Mengelola program poin dan loyalty program.',
        'Menyampaikan informasi program promosi dan penawaran ETM.',
        'Memberikan pelayanan, bantuan, dan penanganan pengaduan pelanggan.',
        'Meningkatkan keamanan, kualitas, dan pengembangan aplikasi EKA+.',
        'Memenuhi kewajiban hukum dan peraturan yang berlaku.',
      ],
    ),
    LegalSection(
      title: '4. Penyimpanan dan Keamanan Data',
      paragraphs: [
        'ETM melakukan upaya pengamanan secara teknis dan operasional untuk '
            'melindungi informasi pelanggan dari kehilangan, penyalahgunaan, '
            'perubahan, maupun akses yang tidak sah.',
        'Akses terhadap informasi pelanggan dibatasi berdasarkan kewenangan dan '
            'kebutuhan pekerjaan.',
      ],
    ),
    LegalSection(
      title: '5. Pembagian Informasi',
      paragraphs: [
        'ETM tidak menjual atau memperjualbelikan data pribadi pelanggan kepada '
            'pihak lain.',
        'Informasi pelanggan dapat digunakan atau dibagikan secara terbatas '
            'kepada pihak yang berwenang dan pihak ketiga yang mendukung '
            'operasional layanan EKA+, sepanjang diperlukan dan sesuai dengan '
            'ketentuan peraturan perundang-undangan.',
      ],
    ),
    LegalSection(
      title: '6. Hak Pelanggan',
      paragraphs: ['Pelanggan memiliki hak untuk:'],
      bulletPoints: [
        'Memperoleh informasi mengenai penggunaan data pribadinya.',
        'Meminta akses terhadap data pribadi yang diproses.',
        'Memperbarui atau memperbaiki informasi yang tidak akurat.',
        'Mengajukan permintaan penghapusan data sesuai ketentuan yang berlaku.',
        'Menarik persetujuan pemrosesan data apabila pemrosesan didasarkan pada '
            'persetujuan.',
        'Mengajukan pertanyaan, keberatan, atau pengaduan terkait penggunaan '
            'data pribadi.',
        'Permintaan dapat disampaikan melalui saluran layanan pelanggan resmi '
            'ETM.',
      ],
    ),
    LegalSection(
      title: '7. Perubahan Kebijakan Privasi',
      paragraphs: [
        'ETM dapat melakukan perubahan atau pembaruan terhadap Kebijakan Privasi '
            'ini sesuai dengan kebutuhan layanan dan ketentuan yang berlaku.',
        'Setiap perubahan akan diinformasikan melalui aplikasi EKA+ atau saluran '
            'komunikasi resmi ETM.',
      ],
    ),
    LegalSection(
      title: '8. Hubungi Kami',
      paragraphs: [
        'Apabila pelanggan memiliki pertanyaan, permintaan, atau pengaduan '
            'mengenai Kebijakan Privasi, pelanggan dapat menghubungi:',
        'PT Ekatunggal Tunas Mandiri\n'
            'Layanan Pelanggan EKA+\n'
            'Telepon/WhatsApp: 08111115365\n'
            'Email: ekatunggalofficial@gmail.com\n'
            'Instagram: ekatunggalgroup',
      ],
    ),
  ],
);
