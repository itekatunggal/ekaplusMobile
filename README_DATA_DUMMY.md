# EKAPLUS Mobile — Data Dummy & Kontrak Response

Basis: ekaplusMobile-development (2).zip, versi 2.0.0+10. Patch berisi file baru/berubah saja. Salin isi ZIP ke root project (lokasi pubspec.yaml). Jangan mengganti seluruh folder lib. Tidak ada endpoint baru yang dibuat atau diasumsikan sudah tersedia.

## Status migrasi

| JSON | Sumber asli | Status patch |
|---|---|---|
| promo.json | features/promotion/data/repositories/mock_promotion_repository.dart | Terhubung ke repository, model, list/detail, cover_image |
| article.json | features/article/data/repositories/mock_article_repository.dart | Terhubung ke repository, model, list/detail, cover_image |
| customer_service.json | CustomerServiceDummyData di domain/entities/customer_service_submission.dart | Terhubung ke repository lokal dan halaman riwayat/detail |
| loyalty_calculation.json | LoyaltyCalculationCubit._dummyState | Terhubung pada mode debug; jalur API asli tetap |
| report_sales.json | report/presentation/pages/penjualan_page.dart dan tab_penjualan_page.dart | Referensi legacy; belum dibaca oleh UI |
| report_product.json | report/presentation/pages/tab_product_page.dart | Referensi legacy; belum dibaca oleh UI |
| report_receivable.json | report/presentation/pages/tab_piutang_page.dart | Referensi legacy; belum dibaca oleh UI |
| report_invoice.json | report/presentation/pages/tab_invoice_page.dart | Referensi legacy; belum dibaca oleh UI |
| report_payment.json | report/presentation/pages/tab_bayar_page.dart (duplikat di invoice) | Referensi legacy; tab pembayaran dikomentari |
| catalog_menu_legacy.json | home/presentation/widgets/all_products_modal.dart | Referensi navigasi statis, bukan API katalog |

Route report masih terdaftar, tetapi tidak ditemukan pemanggil navigasi aktif di lib. Ada duplikat widget LaporanPelangganPage di report dan invoice yang tidak ditemukan dipakai oleh route. Migrasi UI laporan lama sengaja belum dilakukan. Model report lama memakai campuran angka dan string display; jangan jadikan format tersebut kontrak produksi sebelum normalisasi. JSON legacy menyalin data bisnis, bukan warna/icon UI (kecuali nama icon untuk menu katalog). Angka dan tanggal lama dipertahankan, termasuk ketidaksesuaian tahun nomor invoice dengan tanggal tampilan.

## Mekanisme

`pubspec.yaml` mendaftarkan `data_dummy/` sebagai asset. `DummyJsonLoader` membaca `rootBundle.loadString` dan `jsonDecode`. Repository mock memakai `fromJson`, bukan membuat objek data secara hardcoded. UI tidak membaca JSON secara langsung, kecuali melalui repository/cubit yang sudah diperbarui. Saat API siap, buat implementasi remote repository dengan parser yang sama. Jangan mengubah fitur yang telah memakai API.

## Format response

- List: `{ "data": [ { ... } ] }`.
- Detail yang diusulkan: `{ "data": { ... } }` dengan struktur row yang sama. Ini belum merupakan endpoint nyata.
- Field menggunakan snake_case sesuai model yang ada. Gunakan number untuk nominal dan poin, boolean untuk flag, null untuk field opsional. Timestamp ISO 8601; fixture mempertahankan waktu lokal asli tanpa offset. Backend harus menyepakati timezone sebelum rilis.
- ID promo/artikel/CS dikonsumsi sebagai string; branch_id dan calculation_id sebagai integer. Jangan mengandalkan demo ID pada produksi.
- Promo: status active, filter start_at/end_at, branch_id null berarti global, query di title/summary. Fixture expired dipertahankan untuk pengujian. Tidak ada program/voucher terpisah di source ini.
- Artikel: status published, filter category/query, sort published_at descending. Fixture draft dipertahankan untuk pengujian. cover_image menerima URL penuh atau file reference EKAPLUS; URL Unsplash pada fixture menggantikan UUID cover lama yang sebelumnya tidak pernah dibaca oleh UI, dengan hasil visual yang sama. Empty/error memakai gradient/icon.
- Customer service: type feedback/complaint; status waiting/replied. attachment_name, admin_name, admin_reply, replied_at nullable. Belum ada POST/upload/reply API. Field type tidak boleh dipakai untuk category. Balasan lokal masih hanya tersimpan selama halaman terbuka; tidak ada klaim submit sukses ke server. Saat backend dibuat wajib scope berdasarkan user/customer yang terautentikasi.
- Loyalty: `data` berisi `ledger` dan `activities`. Ledger menggunakan field yang sudah dipakai `LoyaltyLedger.fromJson`. Activity adalah agregat UI, bukan response endpoint existing. Jika backend ingin menyediakan satu endpoint agregat, contoh ini bisa menjadi acuan; alternatifnya tetap gabungkan API existing (loyalty_point_ledger, loyalty_calculation_detail, history redemption). calculation_id 999 hanya demo dan tidak boleh dipakai memanggil detail sumber pembelian sungguhan. Existing detail sumber masih memakai API asli, jadi detail drill-down demo mungkin kosong. Category icons tetap dari API.
- Nilai loyalty dari source belum konsisten: ledger earned_point 7850, total activity earned 8300, total used 4250. Tidak diubah agar fixture asli tetap terjaga. Sepakati definisi saldo/earned/used dan scope periode sebelum menjadikan angka contoh sebagai kontrak backend.

## Penerapan backend

1. Tim backend/ePanel gunakan field JSON fitur yang sudah dimigrasi sebagai kontrak awal, review field yang belum final sebelum implementasi.
2. Buat remote repository promo dan article; saat ini injection.dart melempar StateError jika flag mock dimatikan. Jangan mematikan flag sebelum remote terdaftar.
3. Customer service perlu repository interface + remote list/detail/submit/reply dan otorisasi per pengguna; form dan reply masih belum terhubung. Pilihan kategori form adalah konfigurasi lokal, bukan fixture riwayat.
4. Jangan mengubah API loyalty existing mengikuti JSON agregat tanpa persetujuan tim. Buat endpoint agregat baru bila diperlukan; pertahankan backward compatibility.
5. Saat produksi, nonaktifkan/keluarkan semua data demo dan jangan fallback ke dummy jika API gagal. Promo/article flags saat ini true pada semua build; history CS juga masih menampilkan fixture pada semua build. Patch mempertahankan perilaku lama agar tidak mengubah kebijakan rilis tanpa persetujuan. Tambahkan release gate sebelum publish ke customer.
6. Report lama: normalisasi monetary values dan tanggal, pisahkan data dari gaya UI, gunakan konteks customer aktif; lakukan refactor terpisah jika menu diaktifkan. Placeholder foto cabang masih ada di branch_image_url.dart, bukan data bisnis dummy; branch sebenarnya sudah dari API. Avatar/shimmer/icon fallback bukan data dummy.

## Verifikasi

- Seluruh JSON diparsing dan isi fixture utama diperiksa terhadap source. Test repository promo/artikel menggunakan binding Flutter agar asset dapat dibaca melalui `rootBundle`.
- Verifikasi lokal pada 2 Desember 2026: formatter berhasil, test repository promo/artikel lulus (4 test), dan analyzer file loyalty tidak menemukan masalah.
- Analyzer seluruh proyek masih melaporkan dua warning lama di fitur wishlist (`unnecessary_null_comparison` dan `unused_element`).
- Seluruh test suite menjalankan 87 test dengan sukses dan memiliki dua kegagalan lama yang tidak terkait fixture: test About mencari teks `Ikuti Ekatunggal`, sedangkan test wishlist mencari key `wishlist-select-button` yang tidak tersedia.
- Untuk verifikasi ulang, jalankan dari root project:

```sh
flutter pub get
dart format lib/core/data lib/features/promotion lib/features/article lib/features/customer_service lib/features/loyalty/presentation/cubit/loyalty_calculation_cubit.dart
flutter analyze
flutter test
```

Cek juga Home, list/detail promo dan article, filter CS dan detail, EkaPoint debug dan release, serta gambar yang kosong/error. Periksa laporan legacy secara terpisah bila diaktifkan.

