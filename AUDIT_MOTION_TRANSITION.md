# EkaPlus | Audit Motion & Transition System

**Status 31 Desember 2026 · Fase A parsial · menunggu persetujuan.** Hanya dokumen ini dibuat. Tidak ada perubahan runtime, dependency proyek, API, kontrak data, state management, fitur atau urutan navigasi.

**Rekomendasi utama** — Uji dahulu Home/Customer → Pesanan → Ringkasan → Detail dengan transisi platform. Pertahankan layar asal saat kembali. Biarkan isi detail yang sudah tersedia tampil pada frame pertama. Tunda perubahan tema global sampai pilot lolos. Dengan cara ini risiko pada autentikasi, gesture dan dokumen ERP dapat dipisahkan dari eksperimen visual.

## Ruang lingkup dan bukti

- Acuan [README_MOTION_TRANSITION.md](README_MOTION_TRANSITION.md). Snapshot kerja di atas `6885aea`, termasuk 22 file yang sudah dimodifikasi sebelum audit (20 sumber, 2 tes), khususnya loading dan list. Hitungan mengacu ke working tree.
- Pemindaian statis 394 berkas Dart di lib, penelusuran import/export/part dari main, inspeksi router, guard, pemanggil navigasi, animasi, tema, provider, konfigurasi platform dan tes terkait. Hitungan lokasi adalah sintaks pemanggilan setelah mengabaikan komentar blok dan baris komentar penuh. Cabang alternatif ikut dihitung. Keterhubungan import tidak membuktikan layar dapat dibuka pengguna.
- Flutter stable 3.38.9, Dart 3.10.8, proyek 2.0.1+11, constraint Dart ^3.9.0, go_router terkunci 16.3.0. Uji `flutter pub add --offline --dry-run flutter_animate animations` pada **salinan sementara** pubspec dan lockfile menghasilkan flutter_animate 4.5.2, animations 2.2.0 dan transitif flutter_shaders 0.1.3. Solver kompatibel pada SDK lokal. Kompilasi dan batas minimum SDK CI belum diuji. Tidak ada pemasangan ke aplikasi.
- [main.dart](lib/main.dart#L209) memakai MaterialApp.router. [MyRouter](lib/core/routes/my_router.dart#L143) memiliki 57 GoRoute, satu ShellRoute dengan tujuh anak, navigator root melalui globalNavigatorKey dan navigator shell bersama. Tidak ada StatefulShellRoute atau stack terpisah per item. Initial location `/`. [Guard](lib/core/routes/route_guard.dart) dievaluasi lagi melalui authRouteRefresh. Pertahankan MultiBlocProvider/Listener, GetIt, AuthSessionCubit, ActiveCompanyCubit dan listener koneksi di atas router. Getter MyRouter().router membuat konfigurasi baru saat dipanggil. Jangan memicu rebuild root untuk preferensi motion.
- [FeatureFlags](lib/core/config/feature_flags.dart) mengalihkan katalog, kategori, pencarian dan wishlist ke home, registrasi perusahaan ke customer. Setelah sesi selesai diperiksa, tamu di /customer dan turunannya dialihkan ke login. /customer-service adalah jalur tersendiri. Jangan memakai transisi untuk menampilkan sesaat tujuan yang ditolak. Artikel dan riwayat program memakai flag dummy, promo memakai data non-dummy. Bedakan beban fixture dari jaringan saat mengukur.

## Risiko prioritas

| Prioritas | Bukti dan dampak potensial | Keputusan yang diusulkan |
|---|---|---|
| P0 | [Builder tema](lib/main.dart#L36) mengganti enam platform dengan dua FadeTransition, interval masuk 0,2–1 dan keluar 0–0,8 serta skala 0,94–1. [Helper lokal](lib/core/routes/my_router.dart#L110) mengulang pola di tiga rute akun dengan 260/220 ms. Durasi tema mengikuti route. Kedua jalur terpisah. Fade layar asal dan tujuan dapat memperlihatkan latar. | Hilangkan duplikasi setelah pilot. Pulihkan builder platform pada hierarki. Uji flash saat push, pop dan batal di tengah gesture. |
| P0 | Manifest Android mengaktifkan enableOnBackInvokedCallback. SDK lokal material/page_transitions_theme.dart baris 1051–1052 menyediakan PredictiveBackPageTransitionsBuilder dan CupertinoPageTransitionsBuilder. Override aplikasi melewati keduanya. | Risiko kehilangan preview Android dan swipe iOS, belum terbukti di perangkat. Jangan mengganti gesture dengan detector manual. |
| P0 | [ExitConfirmationWrapper](lib/core/shared_widgets/exit_confirmation_wrapper.dart#L68) memakai PopScope canPop false di shell dengan konfirmasi. SocialAccountCompletion juga memblokir pop. OTP, verifikasi email awal dan registrasi anggota memakai WillPopScope. | Uji batal, konfirmasi, kembali dari dialog, keyboard dan form kotor. Pertahankan veto. Migrasi kontrak back perlu persetujuan terpisah bila diperlukan. |
| P0 | Pemanggil menunggu hasil push, memegang sesi ERP, scope perusahaan, controller atau BlocProvider.value. Perubahan subtree saat animasi dapat menjalankan load ulang atau menampilkan data scope lama. | Pertahankan navigator, await, return value, mounted/current checks dan waktu dispose. Jangan memindahkan fetch ke callback animasi. |
| P1 | Shell memakai goNamed. Ketuk ulang juga menjadwalkan refresh pasca-frame untuk cabang/kategori. /report tidak ada di daftar item dan indeks jatuh ke Home. | Jangan membungkus navigator dengan AnimatedSwitcher atau menduplikasi GlobalKey. Ukur retensi tab sebelum perubahan. Jangan memperbaiki indeks report dalam scope motion. |
| P1 | PageStorageKey/keep-alive ditemukan antara lain di Home, cabang, promo, artikel, riwayat program dan wishlist. Tidak ditemukan restorationScopeId aplikasi. | Uji kembali dari detail, ganti tab dan pemulihan proses secara terpisah. State per tab dan pemulihan setelah proses mati belum dijamin. |
| P1 | AndroidManifest.xml memuat launcher, https/WhatsApp di queries. Info.plist memuat skema Google. Belum ditemukan konfigurasi App Links/Universal Links bisnis di lokasi itu. Banyak layar memerlukan state.extra, beberapa cast wajib. | Uji URL internal dingin/hangat, ID invalid, extra kosong dan auth redirect. Pisahkan dukungan URL OS dari routing internal. Catat kegagalan lama sebagai isu tersendiri. Jangan mengubah parameter, fallback, errorBuilder atau menambah rute untuk transaksi. |

## Peta seluruh rute deklaratif

**Saat ini** M berarti builder Material atau MaterialPage eksplisit yang mengikuti tema global. C berarti _smoothPage. **Target** N berarti transisi platform maju dan balik mengikuti stack. T berarti pergantian tujuan shell dengan satu fade konten 180–240 ms bila state aman, tanpa menganimasikan bar. R berarti pergantian konteks melalui go/redirect/replace sesuai pemanggil, tanpa entrance tambahan. Kombinasi berlaku sesuai operasi aktual. Baris dengan flag mati hanya mendokumentasikan desain saat fitur diaktifkan kembali. Tautan menuju deklarasi di router.

| Path dan nama | Tujuan | Kini | Target | Alur dan batasan |
|---|---|---|---|---|
| [`/splash`](lib/core/routes/my_router.dart#L162) / splash | SplashScreenPage | M | R | Opsional, bukan entry awal. go ke home. Controller 1 detik dan jeda 2 detik sudah ada. Jangan tambah jeda. |
| [`/`](lib/core/routes/my_router.dart#L174) / home | HomePage | M | T/R | Entry awal, bottom nav, hasil autentikasi dan logout. Tanpa fade pada boot. |
| [`/branches`](lib/core/routes/my_router.dart#L179) / branches | BranchDirectoryPage | M | T | Bottom nav atau lihat semua dari Home. Pertahankan refresh saat dipilih ulang. |
| [`/category`](lib/core/routes/my_router.dart#L184) / category | CategoryPage | M | T | Flag kategori mati. Hindari AnimatedSize dan Switcher bersamaan pada seluruh isi. |
| [`/customer`](lib/core/routes/my_router.dart#L189) / customer | CustomerPage | M | T/R | Hanya sesi login. Pertahankan perusahaan aktif. |
| [`/wishlist`](lib/core/routes/my_router.dart#L194) / wishlist | WishlistPage | M | T | Flag wishlist mati. Pertahankan scroll dan item. |
| [`/report`](lib/core/routes/my_router.dart#L199) / report | PenjualanPage | M | N | Shell tanpa item bottom nav. Penjualan, Produk, Piutang dan Invoice bertukar langsung via switch. Pertahankan dulu. |
| [`/account`](lib/core/routes/my_router.dart#L217) / account | AccountPage | M | T/R | Bottom nav atau selesai edit. Jangan ulang entrance header. |
| [`/customer-service`](lib/core/routes/my_router.dart#L228) / customer-service | CustomerServicePage | M | N | Home ke layanan. |
| [`/customer-service/feedback`](lib/core/routes/my_router.dart#L233) / customer-feedback | CustomerServiceFormPage | M | N | Layanan ke formulir masukan. Pertahankan fokus dan lampiran. |
| [`/customer-service/complaint`](lib/core/routes/my_router.dart#L240) / customer-complaint | CustomerServiceFormPage | M | N | Layanan ke formulir keluhan, pola sama. |
| [`/customer-service/history`](lib/core/routes/my_router.dart#L247) / customer-history | CustomerServiceHistoryPage | M | N | Layanan ke riwayat. Tanpa animasi ulang saat pagination. |
| [`/customer-service/history/:submissionId`](lib/core/routes/my_router.dart#L252) / customer-history-detail | CustomerServiceHistoryDetailPage | M | N | Riwayat ke detail atau _SubmissionNotFoundPage. Preview terpisah. |
| [`/branches/:branchId`](lib/core/routes/my_router.dart#L259) / branch-detail | BranchDetailResolverPage | M | N | Home atau direktori ke resolver lalu BranchDetailPage. Hindari entrance kedua. |
| [`/promotions`](lib/core/routes/my_router.dart#L271) / promotions | PromotionListPage | M | N | Home ke daftar. |
| [`/promotions/:id`](lib/core/routes/my_router.dart#L276) / promotion-detail | PromotionDetailResolverPage | M | N | Home atau daftar ke resolver lalu PromotionDetailPage. Pertahankan tab lokal. |
| [`/articles`](lib/core/routes/my_router.dart#L282) / articles | ArticleListPage | M | N | Terdaftar, pemanggil langsung dari Home belum ditemukan. |
| [`/articles/:id`](lib/core/routes/my_router.dart#L287) / article-detail | ArticleDetailResolverPage | M | N | Daftar ke resolver lalu ArticleDetailPage. Pertahankan initial dan fetch. |
| [`/customer/points`](lib/core/routes/my_router.dart#L298) / loyalty-points | LoyaltyPointPage | M | N | Terdaftar dengan bcid. Jalur anak juga memakai push lokal. |
| [`/customer/points/calculation`](lib/core/routes/my_router.dart#L310) / loyalty-calculation-detail | LoyaltyCalculationDetailPage | M | N | Home atau Customer. Pertahankan scope atau parameter grup. |
| [`/customer/points/earnings`](lib/core/routes/my_router.dart#L348) / loyalty-earnings | LoyaltyEarningDetailPage | M | N | Dari poin juga melalui push lokal. |
| [`/customer/points/rewards`](lib/core/routes/my_router.dart#L361) / loyalty-rewards | LoyaltyRewardListPage | M | N | Home, Customer, kalkulasi atau poin. Pertahankan availablePoint. |
| [`/customer/loyalty-programs`](lib/core/routes/my_router.dart#L374) / loyalty-program-history | LoyaltyProgramHistoryPage | M | N/R | Pilih scope ulang memakai pushReplacementNamed. Tanpa scope tampil pesan. |
| [`/customer/points/rewards/:rewardId`](lib/core/routes/my_router.dart#L395) / loyalty-reward-detail | LoyaltyRewardDetailPage | M | N | Dari daftar juga lewat push lokal. ID saja tidak menggantikan objek reward. |
| [`/customer/points/history`](lib/core/routes/my_router.dart#L414) / loyalty-history | LoyaltyHistoryPage | M | N | Dari poin juga lewat push lokal. |
| [`/customer/points/history/:redemptionId`](lib/core/routes/my_router.dart#L427) / loyalty-redemption-detail | LoyaltyRedemptionDetailPage | M | N | Riwayat ke detail. Pertahankan item yang dikirim. |
| [`/register`](lib/core/routes/my_router.dart#L449) / register | RegisterPage | M | N | Akun tamu atau login. Feedback validasi lokal. |
| [`/otp`](lib/core/routes/my_router.dart#L495) / otp | OtpVerificationPage | M | N | Register push dengan nomor. Pertahankan timer dan veto kembali. |
| [`/registerForm`](lib/core/routes/my_router.dart#L518) / registerForm | RegisterFormPage | M | N | OTP registrasi ke form lalu go login. |
| [`/login`](lib/core/routes/my_router.dart#L531) / login | LoginPage | M | N/R | Akun, Home, register, guard atau selesai registrasi. |
| [`/social-account-completion`](lib/core/routes/my_router.dart#L539) / social-account-completion | SocialAccountCompletionPage / LoginPage | M | N/R | Login atau register sosial. Pertahankan fallback dan go tujuan akhir. |
| [`/about`](lib/core/routes/my_router.dart#L566) / about | AboutPage | M | N | Akun ke informasi. Animasi bagian lokal saja. |
| [`/faq`](lib/core/routes/my_router.dart#L574) / faq | FaqPage | M | N | Akun ke FAQ. ExpansionTile bawaan. |
| [`/legal-information`](lib/core/routes/my_router.dart#L580) / legal-information | LegalInformationPage | M | N | Akun atau register. TabBarView bawaan. |
| [`/member-registration`](lib/core/routes/my_router.dart#L589) / memberRegistration | MemberRegistrationPage | M | N | Flag mati. Dari daftar atau pilihan perusahaan. Pertahankan konfirmasi form. |
| [`/member-list`](lib/core/routes/my_router.dart#L607) / memberList | MemberListPage | M | N/R | Customer atau replacement sesudah registrasi. TabBarView bawaan. |
| [`/company-selection`](lib/core/routes/my_router.dart#L619) / companySelection | CompanySelectionPage | M | N | Flag mati. Ini halaman penuh, picker aktif dibahas terpisah. |
| [`/add-bcid`](lib/core/routes/my_router.dart#L628) / addBCID | AddBCIDPage | M | N | Flag mati. Pilihan perusahaan ke tambah BCID. |
| [`/select-avatar`](lib/core/routes/my_router.dart#L635) / selectAvatar | SelectAvatarPage | M | N | Opsi foto ke avatar, pertahankan objek user. |
| [`/search`](lib/core/routes/my_router.dart#L645) / search | SearchPage | M | N | Flag mati. Jaga fokus, keyboard dan filter. |
| [`/category/:id`](lib/core/routes/my_router.dart#L659) / categoryDetail | CategoryDetailPage | M | N | Flag mati. Pertahankan ID dan metadata kategori. |
| [`/products`](lib/core/routes/my_router.dart#L672) / productPage | ProductPage | M | N | Flag mati. Ada alternatif RouteSettings.arguments. |
| [`/product/:id`](lib/core/routes/my_router.dart#L681) / productDetail | ProductDetailPage | M | N | Flag mati. Dari kartu, daftar, pencarian atau wishlist. |
| [`/products-highlight`](lib/core/routes/my_router.dart#L690) / productsHighlight | ProductsHighlight | M | N | Flag mati. Pertahankan parameter highlight. |
| [`/account/edit-profile`](lib/core/routes/my_router.dart#L708) / edit-profile | EditProfilePage | C | N | Akun ke edit. Jaga provider dan hasil pop. |
| [`/account/edit-name`](lib/core/routes/my_router.dart#L728) / edit-name | EditFullNamePage | M | N | Dari edit profil. Fokus input stabil. |
| [`/account/edit-username`](lib/core/routes/my_router.dart#L751) / edit-username | EditUsernamePage | M | N | Dari edit profil. Validasi tanpa entrance ulang. |
| [`/account/verify-password`](lib/core/routes/my_router.dart#L775) / verify-password | VerifyPasswordPage | M | N | Edit profil ke verifikasi lalu nextRoute dinamis. |
| [`/account/edit-contact`](lib/core/routes/my_router.dart#L791) / edit-contact | EditContactPage | C | N | Edit langsung atau sesudah verifikasi. Jaga mode telepon/email. |
| [`/account/otp-verification`](lib/core/routes/my_router.dart#L824) / otp-verification | OtpVerificationPage | M | N | Edit kontak ke OTP akun. Jangan restart timer. |
| [`/account/verify-contact-complete`](lib/core/routes/my_router.dart#L855) / verify-contact-complete | VerifyContactCompletePage | M | N | Tujuan nextRoute OTP kontak. |
| [`/account/verify-email-initial`](lib/core/routes/my_router.dart#L876) / verify-email-initial | VerifyEmailInitialPage | C | N | Rute verifikasi awal. Pertahankan veto dan countdown. |
| [`/account/change-password`](lib/core/routes/my_router.dart#L907) / change-password | ChangePasswordPage | M | N | Edit profil langsung atau via verifikasi. Selesai kembali ke akun. |
| [`/account/new-password`](lib/core/routes/my_router.dart#L926) / new-password | NewPasswordPage | M | N | Terdaftar, pertahankan Cubit titipan atau provider lokal. |
| [`/forgot-password-phone`](lib/core/routes/my_router.dart#L964) / forgot-password-phone | ForgotPasswordPhonePage | M | N | Login ke pemulihan. |
| [`/otp-forgot-password`](lib/core/routes/my_router.dart#L973) / otp-forgot-password | OtpVerificationPage | M | N | Pemulihan ke OTP reset dengan timer. |
| [`/new-password-reset`](lib/core/routes/my_router.dart#L1001) / new-password-reset | NewPasswordPage | M | N | OTP reset ke form sandi. Pertahankan extra dan flow. |

## Navigasi imperatif dan halaman di luar router

Ada 29 pemanggilan MaterialPageRoute (M → N) dan satu PageRouteBuilder. Nomor dalam kurung menghitung lokasi push, bukan jumlah layar. Pertahankan rootNavigator atau navigator terdekat sesuai kode. Untuk semua N, pop mengembalikan layar asal beserta posisi dan hasilnya. Jangan membuat rute bernama paralel.

| Asal | Tujuan dan perlakuan |
|---|---|
| [Home](lib/features/home/presentation/pages/home_page.dart#L80) dan [Customer](lib/features/customer/presentation/pages/customer_page.dart#L70) (5) | Keduanya membuka OrderMenuPage dan BillingPage pada root. Customer juga membuka CustomerCreditDetailPage. Bottom nav tetap di bawah route. |
| [OrderMenuPage](lib/features/salesOrder/presentation/pages/order_menu_page.dart#L13) (1) | initialSection 0 membuka SalesOrderSummaryPage. Cabang lain menyiapkan SalesOrderPage dengan SalesOrderCubit, belum dipanggil tombol menu saat ini. Jangan mengaktifkannya. |
| [Ringkasan](lib/features/salesOrder/presentation/pages/sales_order_summary_page.dart) dan [list lama](lib/features/salesOrder/presentation/pages/sales_order_page.dart#L566) (2) | SalesOrderDetailPage. Ringkasan mengirim overview, reloadOnOpen dan sesi ERP. List lama menunggu detail lebih dahulu. Pertahankan masing-masing urutan. |
| [SalesOrderDetailPage](lib/features/salesOrder/presentation/pages/sales_order_detail_page.dart#L216) (3) | SalesOrderItemDetailPage, SalesOrderDeliveryNoteDetailPage dan SalesOrderInvoiceDetailPage. Dua dokumen memakai _DocumentDetailPage. Pertahankan guard ERP. Tab utama Ringkasan, Rincian Barang, Pengiriman, Invoice. Tab item Ringkasan, Pengiriman, Invoice. Semua tetap TabBarView. |
| [BillingPage](lib/features/billing/presentation/pages/billing_page.dart#L363) dan [BillingDetailPage](lib/features/billing/presentation/pages/billing_detail_page.dart#L194) (4) | List → BillingDetailPage → SalesOrderDetailPage, SalesOrderDeliveryNoteDetailPage atau BillingDetailPage lain untuk retur. Pertahankan ValueKey per scope/cabang/dokumen, pemeriksaan perusahaan, session.close dan lazy load Ringkasan, Item, Pembayaran, Dokumen. Jangan menganimasikan pergantian scope sebagai perpindahan dokumen. |
| LoyaltyPointPage, LoyaltyRewardListPage, LoyaltyHistoryPage (3) | Satu helper untuk earning, rewards dan history. Dari daftar ke LoyaltyRewardDetailPage dan dari history ke LoyaltyRedemptionDetailPage. Pertahankan BlocProvider.value. Mengganti push dengan rute bernama dapat membuat Cubit baru. |
| LoyaltyCalculationDetailPage dan LoyaltyProgramHistoryPage (2) | _MonthlyActivityDetailPage dan LoyaltyProgramHistoryDetailPage. Pertahankan BlocBuilder sumber saat data berubah. |
| Opsi foto profil (2) | ProfilePictureViewerPage dan AdjustProfilePicturePage di root. Kembalikan hasil String crop seperti sekarang. Pertahankan zoom dan fokus saat sheet ditutup. |
| Riwayat layanan (1) | Detail → _AttachmentPreviewPage. Pertahankan ZoomableImage, gesture PhotoView dan tombol kembali. |
| CategoryPage dan SearchPage (2) | ProductPage dengan argumen kategori. Flag mati. |
| TransaksiPage, InvoicePage dan all_products_modal (4) | Jalur lama ke InvoicePage, SalesOrderPage, InvoiceDetailPage dan targetPage dinamis. Tidak terhubung dari main pada penelusuran import. Biarkan apa adanya. InvoiceDetailPage dengan TabBarView dan _ScrollPage berbeda dari dokumen invoice pesanan dan BillingDetailPage. |
| [ProductDetailPage](lib/features/product/presentation/pages/product_detail_page.dart#L412) (1 custom) | _FullScreenGalleryViewer memakai fade di atas hitam, PageView, _ImagePage, thumbnail dan zoom. Prioritaskan route platform jika gesture bermasalah. Jangan menumpuk fade dengan Hero. |

**Sumber lain di luar alur aktif** — LoyaltyCategoryDetailPage, dua LaporanPelangganPage dengan MaterialApp contoh di invoice/report, dua TabPembayaran, serta PlaceholderPage dan varian MaterialSpringbedPage, MaterialSofaPage, MaterialSpringbedAccessoriesPage, MachineSparepartPage dan FurniturePage tidak ditemukan dalam rantai import utama. Tidak ada rollout atau penghapusan. Jika diaktifkan kelak, detail mengikuti N dan konten tab mengikuti kontrol lokal.

## Komponen dan motion yang sudah ada

| Area | Kondisi dan usulan |
|---|---|
| [Theme](lib/main.dart#L212), [AppCardStyles](lib/core/theme/app_card_styles.dart) | AppColors, AppFonts, ColorScheme.fromSeed, latar scaffold dan surface putih untuk dialog, sheet dan menu. Belum ada darkTheme eksplisit. Gunakan latar opak yang sesuai saat pergantian layar. Jangan animasikan blur, shadow kartu, header atau clipping list. Uji mode sistem gelap untuk flash tanpa mengklaim dukungan tema gelap penuh. |
| Shell dan header | BottomNavBar menggunakan GestureDetector. Pertahankan target sentuh, label, urutan fokus, CustomHeaderScaffold, app bar dan balance card tetap stabil. ProfileHeader memiliki AnimatedSwitcher 180 ms. Hindari fade header kedua. ActiveCompanyDetailDialog memakai TweenAnimationBuilder 220 ms dan switcher tombol 180 ms. |
| [Loading](lib/core/shared_widgets/app_loading.dart), RefreshViewport dan [transaksi](lib/core/shared_widgets/transaction_history_widgets.dart) | Dari 51 lokasi Shimmer.fromColors, tiga di app_loading sudah membaca disableAnimationsOf. Ada pengecekan juga di transaction_overview_widgets dan detail promo. Audit per pemanggil langsung sebelum konsolidasi. Pakai AppShimmer/AppSkeletonCard sesuai bentuk akhir. Pertahankan AppPageLoading, AppPageFooter, AppRefresh, TransactionListHeader, TransactionCard dan TransactionStateCard. Jangan menggandakan footer yang memicu loadMore atau membuat key baru per frame. |
| Dialog dan picker | 18 showDialog, 12 showModalBottomSheet, tiga showCupertinoModalPopup, tiga showDatePicker dan satu showGeneralDialog kategori. Pertahankan rute modal native untuk filter transaksi, company_picker_sheet, loyalty_scope_picker_sheet, opsi akun, pemilih tanggal dan konfirmasi. Dialog kategori lama memakai fade, slide dan scale easeOutBack. Tunda penyederhanaan hingga aktif. Pertahankan barrier, drag, hasil, keyboard dan fokus. Uji NoInternetDialog saat koneksi pulih agar pop hanya menutup overlay yang benar. |
| [AppSnackbar](lib/core/shared_widgets/app_snackbar.dart#L108) | Overlay root dengan controller 280/220 ms, timer dan dispose. Beberapa halaman memakai ScaffoldMessenger. Pertahankan durasi baca, aksi dan dismissal. Uji pesan berturut-turut dan navigasi cepat. Mode minim gerak meniadakan gerakan tanpa menghapus pesan. |
| Promo, artikel dan cabang | [Promo](lib/features/promotion/presentation/pages/promotion_detail_page.dart#L988) memakai fade dan slide lokal 200 ms untuk ketentuan/simulasi dengan cek reduced motion. Pertahankan input simulasi. Belum ditemukan pemicu fullscreen promo. Jangan membuat fitur baru. OpenContainer berpotensi melewati resolver dan stack go_router. Pilih N untuk ketiga detail. Jika fullscreen disetujui kelak, Hero hanya dengan pasangan tag unik, placeholder stabil dan fallback saat masuk langsung. |
| Media dan aksesibilitas | HomeSliderWidget autoplay jika lebih dari satu, interval 6 detik, gerak 800 ms, fade gambar 300/200 ms. About berganti otomatis tiap 3 detik dengan AnimatedSize/Switcher 420 ms dan gaya 520 ms. Produk punya timer auto-slide. Matikan autoplay nonesensial saat reduced motion atau tidak terlihat, sisakan kontrol manual. Jangan menyentuh timer OTP dan koneksi. |
| Akun, bantuan, anggota | Register memakai shake elasticIn 500 ms. OTP dan verifikasi email memakai AnimatedOpacity dan error controller. Prioritaskan pesan teks dan fokus error. FAQ memakai ExpansionTile, kartu anggota AnimatedContainer. Pertahankan kontrol native, jangan beri shake saat reduced motion. |
| Katalog dan transaksi | AnimatedSize/Switcher kategori, AnimatedContainer list pesanan/invoice, wishlist dengan controller 150 ms, produk dengan AnimatedPositioned/Opacity. Dua Hero bertag product_ID dan product_image_VARIANT tidak cocok sebagai pasangan langsung. Jangan mengasumsikan flight tersedia. Uji duplikasi tag dan konflik pan, zoom, swipe. |

Lima lokasi konstruksi AnimationController eksplisit berada di splash, register, wishlist, promo dan snackbar. Verifikasi dispose termasuk saat batal atau overlay diganti. Enam TabBarView mencakup detail pesanan, item, tagihan, anggota, legal dan invoice lama. Tidak perlu menambahkan Fade Through di atas swipe bawaan.

## Arsitektur yang direkomendasikan

| Usulan di lib/core/motion/ | Tanggung jawab |
|---|---|
| app_motion.dart | Ekspor dan policy berbasis MediaQuery.disableAnimationsOf(context) pada subtree pemakai. Jangan simpan context di singleton. Tanggapi perubahan preferensi saat aplikasi berjalan. |
| app_motion_tokens.dart | instant 0 ms, fast 120 ms untuk press opsional, short 180 ms untuk pergantian keadaan kecil, normal 240 ms untuk isi tab, page 280 ms untuk route custom jika dibutuhkan, emphasis 350 ms khusus transform yang lolos review. Custom reverse 200–250 ms. easeOutCubic masuk, easeInCubic keluar, pergeseran 8–16 logical px dan skala tekan 0,98–1 bila perlu. Biarkan durasi gesture dan kurva Material mengikuti builder. |
| app_page_transitions.dart | Titik integrasi pilih platform untuk hierarchy dan satu fade ringan untuk tujuan sejajar. Hindari wrapper bila default SDK cukup. Pertahankan state.pageKey, RouteSettings, provider, result dan secondaryAnimation. Tidak ada router baru. |
| app_motion_widgets.dart | Hanya jika berulang. Pergantian placeholder ke isi pada bagian kecil, atau AnimatedSize untuk ekspansi. Gunakan key berdasarkan jenis keadaan dan identitas stabil. Hindari dua subtree interaktif, duplikasi semantics dan fokus pada anak keluar. |

**Urutan keputusan visual**

1. Jika navigasi mengubah hierarki, route memiliki seluruh gerakan layar. Gesture batal harus memulihkan posisi yang sama. Shared Axis horizontal hanya kandidat bila kebutuhan arah belum terpenuhi dan semua pengujian gesture lolos.
2. Jika tujuan setara berubah, animasikan isi sekali pada batas penggantian yang sudah ada. Jangan ikut memudarkan halaman ketika didorong detail, ketika tab sama diketuk atau ketika AuthSessionCubit emit. Jika shell tidak dapat membedakan operasi secara aman, pertahankan perilaku awal sampai ada desain teruji.
3. Jika isi tersedia langsung, tampilkan segera. Jika placeholder benar-benar terlihat, fade lokal maksimal 180 ms setelah data siap. Saat refresh, filter, pagination, rebuild atau error pertahankan isi dan indikator yang relevan. Tidak ada stagger per row, delay buatan, haptic massal atau animasi di callback bisnis.
4. Mode minim gerak memakai tampilan akhir langsung untuk motion buatan aplikasi. Skeleton statis, tanpa autoplay, shake, scale atau Hero dekoratif. Jaga feedback Material, indikator status yang dapat dibaca, semantics, kontras, keyboard, screen reader dan kontrol gesture platform. Jangan mengganti jenis route yang sedang aktif saat preferensi berubah.

## Rencana bertahap dan gerbang persetujuan

| Fase | Perubahan yang diusulkan | Syarat lanjut |
|---|---|---|
| A · audit dan baseline | Hanya dokumen ini. Setelah izin, rekam baseline tanpa patch motion pada working tree yang sama. Catat versi, perubahan lokal, perangkat, refresh rate, fixture, hasil back dan jejak DevTools. | Persetujuan desain pengguna dan baseline sebelum mengubah aplikasi. |
| B · fondasi | Setelah persetujuan, validasi ulang solver, pubspec.yaml dan lockfile. Siapkan token, policy dan tes. flutter_animate untuk interaksi kecil, animations untuk pergantian konten yang memang diperlukan. Tidak perlu Rive/Lottie. Belum mengganti tema secara global. | Tes kedua mode motion, identitas child, disposal dan rebuild. Tidak ada perubahan visual di luar pilot. |
| C · pilot | Batasi ke push SalesOrderSummaryPage → SalesOrderDetailPage. Gunakan MaterialPageRoute lokal yang mendelegasikan buildTransitions ke PageTransitionsTheme default SDK tanpa mengubah isi builder. Periksa interaksi route sebelumnya yang masih memakai fade global, termasuk secondaryAnimation. Jika menghasilkan dua efek, hentikan eksperimen lokal dan evaluasi di harness terisolasi. | Bandingkan rekaman dan metrik A/C. Kirim hasil ke pengguna dan **tunggu persetujuan pilot sebelum D**. |
| D · rollout | D1 pulihkan tema platform di main.dart, selaraskan tiga rute akun di my_router.dart dan lepas override pilot. Perubahan tema mengenai semua Material route sekaligus, uji seluruh peta. D2 verifikasi Billing, dokumen, Customer, loyalty, akses akun dan layanan. D3 shell, overlay, shimmer, promo, autoplay dan feedback lokal secara selektif. | Pisahkan commit per kelompok agar bisa dikembalikan terpisah. Hentikan rollout bila ada regresi gesture, urutan request, fokus, scope atau waktu frame. |
| E · QA | Jalankan flutter analyze, flutter test dan build target distribusi yang dikonfirmasi. Android di host ini, iOS pada macOS dengan Xcode. Tes ulang perangkat, konfigurasi dan data yang sama. | Laporkan file, keputusan, skenario, hasil nyata, kendala dan risiko tersisa tiap fase. Jangan menyatakan selesai sebelum kriteria terpenuhi. |

### Protokol pengukuran dan regresi

- **Status sekarang** — flutter devices mendeteksi Samsung SM A307GN Android 11 API 30, Windows, Chrome dan Edge. Tidak ada iOS terdeteksi. API 30 dapat menguji back konvensional. Siapkan Android 14/15 dengan predictive back aktif dan iPhone untuk swipe interaktif. Belum menjalankan analyze, test, build, aplikasi, pengujian gesture atau DevTools. FPS, latensi, memori dan jank belum diketahui.
- **Usulan metode** — Pada perangkat fisik termasuk Android kelas rendah, gunakan profile mode, data dan kondisi jaringan sebanding. Pisahkan cache dingin dan hangat. Lakukan pemanasan lalu 10 siklus push/pop per alur per versi. Rekam p50/p95 waktu UI dan raster secara terpisah, persentase frame melewati anggaran, tap ke frame pertama, waktu konten siap, decode gambar, rebuild dan memori setelah pop. Anggaran per tahap sekitar 16,7 ms di 60 Hz, 11,1 ms di 90 Hz dan 8,3 ms di 120 Hz. Jangan menyimpulkan dari rata-rata FPS.
- **Kriteria usulan** — Tidak ada regresi berulang di luar variasi baseline pada p95, frame terlambat atau latensi. Jika baseline sudah melampaui anggaran, laporkan dan telusuri sebelum memperluas efek. Tidak ada pertumbuhan controller, overlay atau memori tertahan antar-siklus. Catat angka A/C/E dan tautan trace per perangkat, jangan mengganti nilai yang belum diukur dengan nol.
- **Pilot** — Dari Home dan Customer, scroll dan filter ringkasan, buka detail, ganti empat tab, drill-down item dan dokumen, pop bertahap. Ulangi untuk data siap, lambat, kosong, offline, error/retry, rapid tap, back sebelum respons, batal gesture di tengah dan pergantian perusahaan. Bandingkan jumlah request, instance Cubit, sesi ERP, hasil pop, posisi scroll dan filter. Tidak boleh ada route ganda, flash scope lama atau entrance berulang.
- **Lintas aplikasi** — Tamu/login/logout saat berganti tab, ketuk ulang, form dan OTP dengan keyboard, dialog offline di atas sheet, pergantian scope loyalty, tautan artikel/promo/cabang dengan dan tanpa extra, URL terlindung dan tidak dikenal, pemulihan proses, gambar besar, tema sistem terang/gelap dan reduced motion sejak awal maupun saat aktif. Cek TalkBack/VoiceOver, urutan fokus, target sentuh, kontras dan akses status tanpa animasi.
- **Tes yang dapat diperluas** — route_guard_test.dart, app_loading_test.dart, sales_order_summary_page_test.dart, sales_order_erp_session_test.dart, sales_order_detail_documents_test.dart, billing_detail_page_test.dart dan promotion_detail_page_test.dart. Tambahkan pengujian widget untuk frame awal/tengah/akhir, retensi key, pembatalan dan penggantian overlay. Gunakan pump berdurasi terbatas untuk shimmer/autoplay. Gesture OS dan performa tetap perlu perangkat.

**Keputusan yang diminta** — Setujui atau revisi arah platform untuk semua detail dan pilot ringkasan pesanan. Persetujuan tahap berikut mencakup penyelesaian baseline A, fondasi B dan pilot C saja. Rollout tetap menunggu hasil pilot.

