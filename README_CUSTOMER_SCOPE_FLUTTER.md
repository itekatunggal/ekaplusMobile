# EKAPLUS Mobile — Flutter Preview Customer Context, Ekapoin, Sales Order & Sales Invoice

## Status dan cara pakai

Paket tambahan Flutter native berdasarkan source `ekaplusMobile-development (2).zip` dan desain HTML hasil diskusi. Ini **debug-only preview yang bisa dijalankan sebagai aplikasi Flutter**, bukan penggantian flow production. Entry point terpisah sengaja dibuat agar pengujian GP/GC/BC tidak mengirim customer dummy ke ERP asli, tidak membutuhkan login, dan tidak merusak ActiveCompanyCubit, route, kredensial cabang atau loyalty lama. Tidak mengubah `main.dart`, `pubspec.yaml`, source lama maupun `loyalty_calculation.json` sebelumnya.

Ekstrak ZIP ke root project yang memiliki `pubspec.yaml`. Folder `data_dummy/` sudah terdaftar sebagai assets di project asli. Jalankan:

```bash
flutter pub get
flutter run --debug -t lib/main_customer_preview.dart
```

Untuk kembali menjalankan aplikasi existing:

```bash
flutter run -t lib/main.dart
```

Untuk developer/Codex sebelum merge:

```bash
dart format lib/main_customer_preview.dart lib/features/customer_scope_preview test/features/customer_scope_preview
flutter analyze lib/main_customer_preview.dart lib/features/customer_scope_preview test/features/customer_scope_preview
flutter test test/features/customer_scope_preview/preview_repository_test.dart
```

Flutter/Dart SDK tidak tersedia di lingkungan pembuat paket; perintah di atas belum dijalankan. Uji layout pada lebar 320/360/390 dp dan font scaling sebelum integrasi. Tidak ada klaim compile atau runtime test lulus. Data fixture diperiksa secara terpisah dengan Python.

## File tambahan

- `lib/main_customer_preview.dart`: entry debug-only, tanpa init API/auth.
- `lib/features/customer_scope_preview/data/preview_repository.dart`: scope hierarchy, member_of, aggregate dan filter ledger/transaction.
- `lib/features/customer_scope_preview/presentation/preview_app.dart`: shell Home/Customer/Akun, reusable picker, timeline bulanan, ticket card, dashboard dan daftar/detail SO/SI.
- `data_dummy/preview_customer_context.json`: nodes, profil membership dan tanggal snapshot.
- `data_dummy/preview_ekapoin.json`: ledger poin per BC dan bulan.
- `data_dummy/preview_sales_order.json`: 17 dokumen SO.
- `data_dummy/preview_sales_invoice.json`: 12 invoice, jatuh tempo, pembayaran per invoice.
- `test/features/customer_scope_preview/preview_repository_test.dart`: pengujian repository/fixture.

Semua JSON menggunakan envelope `data`. Nama `preview_*` sengaja terpisah dari fixture lama. ID, periode dan nilai merupakan data ilustrasi, bukan customer Honda sebenarnya.

## Flow yang disepakati

1. Customer aktif global GP/GC/BC dipilih melalui bottom sheet dengan radio dan konfirmasi. Home dan Customer menggunakan state yang sama. Pilih salah satu profil membership untuk simulasi hak akses; pilihan aktif demo hanya in-memory (tidak menimpa SessionManager asli).
2. Ekapoin di Home/Customer menghitung saldo dari ledger BC sesuai scope. Klik Rincian Poin membuka picker hierarki dengan card poin gold, tanpa radio/tombol konfirmasi, langsung masuk saat baris dipilih. GP, GC, BC dapat dibuka; customer aktif BC langsung masuk. Expand/collapse terpisah dari klik baris. Pencarian tersedia. Loyalty scope tidak mengubah global.
3. Rincian Poin berisi saldo total dan timeline per bulan, maksimal 3 aktivitas preview. Klik Lihat Rincian Bulan membuka halaman bulan berisi semua aktivitas, perolehan kategori berbentuk ticket card, dan summary bulanan. Tidak menampilkan kategori di halaman timeline utama. Data dasar hanya earned; filter Digunakan menghasilkan empty state. Formula simulasi `available=earned-used-reserved`.
4. Sales Order membuka dashboard GP/GC/BC terlebih dahulu. Hero card berisi jumlah dan nilai pesanan berjalan, status To Bill, To Deliver, To Deliver and Bill. Tidak ada total piutang, aging ataupun jumlah invoice pada dashboard SO. Ringkasan pengiriman, pesanan selesai dan breakdown perusahaan/cabang di bawahnya. Lihat Daftar Pesanan membuka picker GC/BC; GP hanya container hierarki. BC langsung ke list.
5. Sales Invoice membuka dashboard piutang, belum/lewat jatuh tempo, summary invoice dan pembayaran, aging serta per perusahaan/cabang. Lihat Daftar Invoice membuka picker GC/BC; GP bukan target list. BC langsung masuk. Filter Semua/Belum Lunas/Lewat Jatuh Tempo/Lunas; Belum Lunas mencakup overdue dan partial payment. Detail invoice menampilkan sisa tagihan, barang dan alokasi pembayaran.
6. Daftar SO/SI memiliki scope lokal dan tombol Ganti, search, status filter, pagination lokal (5 per batch, scroll/load more), empty state. Detail dibuka dari dokumen yang dipilih. Back dari detail mempertahankan state daftar karena memakai Navigator push. Nomor dokumen antar-cabang bisa sama, identitas menggunakan branch_id + name di dalam masing-masing doctype. Global customer tidak berubah saat scope rincian atau transaksi berganti.

## Expected fixture

| Scope | Ekapoin | SO berjalan | Piutang | Overdue |
|---|---:|---:|---:|---:|
| Honda Group GP |350|12|225.000.000|50.000.000|
| Honda Motor PT GC |150|7|130.000.000|30.000.000|
| Bogor BC |100|4|85.000.000|20.000.000|
| Palembang BC |50|3|45.000.000|10.000.000|
| Honda Mobil PT GC / Medan BC |80|3|60.000.000|15.000.000|
| Honda Music PT GC / Sidoarjo BC |120|2|35.000.000|5.000.000|

GP bulan Oktober 140 poin, November 210 poin. Honda Motor Oktober 60 (Kawat 37, Busa 15, Plastik 8), November 90. SO: 4 To Bill, 3 To Deliver, 5 To Deliver and Bill, 5 Completed. Nilai SO berjalan dihitung dari fixture = Rp147.050.000, bukan nominal ilustrasi Rp110.500.000 pada mockup terakhir. 8 pesanan belum selesai dikirim. SI: 12 invoice senilai Rp330.000.000, alokasi pembayaran Rp105.000.000, outstanding Rp225.000.000 (Rp175.000.000 belum jatuh tempo, Rp50.000.000 overdue); 8 belum lunas termasuk 4 overdue, 4 lunas. Semua tanggal mengacu snapshot 3 Desember 2026, bukan waktu HP.

## Instruksi integrasi ke aplikasi existing setelah preview disetujui

- Baca `design.md` dan gunakan AppColors, AppFonts, AppCardStyles, CustomHeaderScaffold yang sudah direuse pada preview. Pertahankan home banner, fitur daftar cabang aktif, promo, artikel, account, kredit, reward dan registrasi asli. Konten non-target pada preview hanya placeholder.
- Jangan mengganti `ActiveCompanyCubit` langsung dengan data dummy. Buat `CustomerContextCubit` global dengan ref_type/ref_id (identitas gabungan), membership valid, state loading/error dan persist per user pada SessionManager. Logout atau perpindahan akun harus clear/revalidate context. Pilihan dummy tidak boleh disimpan ke sesi asli. Jangan map GP/GC ke BC pertama; fitur legacy yang membutuhkan satu BC harus meminta BC eksplisit. Branch Ekatunggal untuk browse promo/sales tetap state tersendiri.
- Integrasi Home `_HomeHero`, `_LoyaltyCard`, Customer `CustomerCompanyCard`, `CustomerLoyaltyPointCard` dengan global context. Reuse picker sebagai shared widget. Pertahankan route detail lama selama API belum siap; migrasikan halaman loyalty existing secara bertahap menggunakan pola `_MonthlyTimeline`, `_MonthlyActivityDetailPage` dan ticket card. Tambahkan state lokal `LoyaltyScope` dan `TransactionScope`; default sesuai global, validasi scope descendant dan akses di setiap API.
- `SalesOrderPage` dan `InvoicePage` existing saat ini mengambil BC aktif / kredensial cabang; jangan teruskan ID dummy ke service itu. Ganti entry transaksi melalui dashboard baru setelah API read model siap, dan adaptasi daftar/detail existing agar menerima scope eksplisit. Termasuk entry Quick Services di Home, bukan hanya menu Customer. Saat production tidak boleh ada endpoint yang menerima GP untuk daftar transaksi.
- Repository preview memuat dataset JSON lokal sekali, kemudian agregasi/filter. Ini bukan simulasi traffic jaringan atau kontrak API final. Backend nanti menyediakan summary GP/GC/BC (termasuk summary child untuk picker) dan paginated GC/BC list; tidak mengunduh seluruh transaksi GP. Detail gunakan `branch_id`, `doctype`, `document_name`. Gunakan query parameter scope, filter, search, cursor/page; tangani loading, error, retry, partial sync, stale response, empty, dedup, pagination. Aturan window 6 bulan pada fixture memakai tanggal dokumen; untuk production sepakatkan cutoff berdasarkan tanggal selesai/lunas jika memang diminta riwayat penyelesaian 6 bulan.
- ERPNext sumber utama; sinkronisasi incremental ke read model backend dengan status partial sync, timestamps, rekonsiliasi dokumen batal/terhapus. Endpoint summary SO tidak berisi piutang; summary SI sumber authoritative outstanding dan aging. Nilai SO berjalan adalah grand total dokumen open, bukan nilai barang belum dikirim atau piutang. Pembayaran riil dapat melibatkan credit note, write-off, retur, multi-currency dan alokasi lintas invoice; jangan gunakan formula preview total-outstanding sebagai paid riil tanpa rekonsiliasi backend.
- Poin per BC adalah asumsi dummy. Apabila saldo real dimiliki GP, allocation debit/credit/reserve perlu disepakati sebelum membuka redeem per GC/BC. Jangan aktifkan redeem dengan dummy.
- Jangan ubah source production sebelum lulus analyze/test dan review visual. Tambahkan widget/integration tests untuk pilih scope, back, pergantian akun, search, empty, dan race requests sebelum merge.

