# EkaPlus — Integrasi API Pesanan dan Tagihan

## 1. Tujuan

Dokumen ini menjadi panduan implementasi untuk developer/Codex pada aplikasi EkaPlus (Flutter). Menu **Pesanan** dan **Tagihan** menggunakan satu API agregasi transaksi pelanggan dari berbagai cabang ERPNext, berdasarkan level dan ID customer yang sedang aktif.

Ketentuan Pesanan di bawah mengikuti arahan user. Ketentuan Tagihan merupakan usulan yang perlu dikonfirmasi sebelum dianggap sebagai aturan bisnis final.

## 2. Endpoint

```http
POST https://api-ekaplusdev.ekatunggal.com/api/resource/branch_customer/method/get_customer_transactions_by_scope
Content-Type: application/json
```

Gunakan base URL, HTTP client/interceptor, autentikasi, dan mekanisme penanganan session yang sudah digunakan EkaPlus. Jangan hardcode token atau mengganti konfigurasi production dengan URL development.

## 3. Parameter request

| Parameter | Tipe | Ketentuan |
|---|---|---|
| `level` | string | Level customer aktif: `nbid`, `gpid`, `gcid`, atau `bcid` (huruf kecil). |
| `id` | integer | ID customer aktif sesuai level. |
| `filters.branch` | array integer | ID satu atau beberapa cabang pilihan. Omit jika semua cabang. |
| `transaction_type` | string | `sales_order` pada menu Pesanan; `sales_invoice` pada menu Tagihan. |
| `erp_query.or_filters` | array | Kondisi alternatif transaksi (OR). |
| `order_by` | string | Pengurutan data dari API. |
| `limit` | integer | Opsional. Default backend yang telah dibahas: 0/tanpa batas; verifikasi terhadap endpoint aktual. |
| `page` | integer | Dimulai dari 1. |

### Customer aktif

Ambil level dan ID dari state customer/scope yang sedang aktif di aplikasi; jangan hardcode contoh.

| Customer aktif | level | id (contoh) |
|---|---|---:|
| NB | nbid | 1 |
| GP | gpid | 89 |
| GC | gcid | 45 |
| BC | bcid | 2 |

Jika customer aktif berubah, muat ulang transaksi berdasarkan scope baru; bersihkan hasil lama, reset page, dan validasi ulang pilihan cabang. Backend tetap bertanggung jawab memvalidasi akses terhadap scope dan cabang.

## 4. Menu Pesanan (Sales Order)

### Aturan bisnis

- `transaction_type = sales_order`.
- Tampilkan transaksi dalam 3 bulan kalender terakhir **ATAU** transaksi yang statusnya masih salah satu dari:
  - To Deliver and Bill
  - To Deliver
  - To Bill
- Gunakan `transaction_date` sebagai tanggal transaksi.
- Gunakan `order_by = transaction_date desc`.
- Jangan mengubah OR menjadi AND. Pesanan belum selesai yang lebih lama dari tiga bulan tetap harus tampil.
- Jangan menambah filter status lain yang membatasi aturan ini. Pertahankan default backend seperti docstatus jika memang diterapkan API; jangan mengasumsikan mekanisme penggabungannya tanpa memeriksa kontrak aktual.

### Contoh: GP ID 89, semua cabang

Tanggal akses 28 Desember 2026 menghasilkan batas tanggal inklusif 28 September 2026.

```json
{
  "level": "gpid",
  "id": 89,
  "transaction_type": "sales_order",
  "erp_query": {
    "or_filters": [
      ["transaction_date", ">=", "2026-09-28"],
      ["status", "in", [
        "To Deliver and Bill",
        "To Deliver",
        "To Bill"
      ]]
    ]
  },
  "order_by": "transaction_date desc",
  "page": 1
}
```

Contoh hasil logika filter (dengan asumsi semua syarat backend lainnya terpenuhi):

| Tanggal transaksi | Status | Tampil |
|---|---|---|
| 2026-12-20 | Completed | Ya |
| 2026-09-28 | Completed | Ya |
| 2026-09-27 | Completed | Tidak |
| 2026-08-15 | To Deliver | Ya |
| 2026-01-10 | To Deliver and Bill | Ya |
| 2026-01-10 | To Bill | Ya |
| 2026-08-15 | Completed | Tidak |

## 5. Menu Tagihan (Sales Invoice)

**Status: usulan aturan filter, menunggu konfirmasi user.** Endpoint dan pemilihan transaction_type sama seperti arahan user; batas waktu, syarat outstanding, dan pengurutan berikut adalah usulan.

- `transaction_type = sales_invoice`.
- Tanggal invoice menggunakan `posting_date`.
- Tampilkan invoice 3 bulan kalender terakhir **ATAU** invoice dengan `outstanding_amount > 0`.
- Gunakan `order_by = posting_date desc`.
- Invoice lama yang belum lunas tetap ditampilkan.
- Jangan menghitung ulang outstanding secara mandiri dari grand_total; gunakan nilai yang dikembalikan API.

```json
{
  "level": "gpid",
  "id": 89,
  "transaction_type": "sales_invoice",
  "erp_query": {
    "or_filters": [
      ["posting_date", ">=", "2026-09-28"],
      ["outstanding_amount", ">", 0]
    ]
  },
  "order_by": "posting_date desc",
  "page": 1
}
```

Jangan menetapkan aturan tambahan terkait retur, overdue, atau pembayaran sebelum ada konfirmasi. Gunakan status dan nilai dari API.

## 6. Filter cabang

Default ketika membuka menu: **Semua Cabang**. Jangan mengirim `filters` jika tidak ada cabang yang dipilih.

Jika pengguna memilih Bogor, ambil ID Bogor dari data cabang yang tersedia untuk scope aktif. Misalnya ID Bogor adalah 56 (hanya contoh, bukan ID yang boleh di-hardcode):

```json
{
  "level": "gpid",
  "id": 89,
  "filters": {
    "branch": [56]
  },
  "transaction_type": "sales_order",
  "erp_query": {
    "or_filters": [
      ["transaction_date", ">=", "2026-09-28"],
      ["status", "in", [
        "To Deliver and Bill",
        "To Deliver",
        "To Bill"
      ]]
    ]
  },
  "order_by": "transaction_date desc",
  "page": 1
}
```

Untuk beberapa cabang: `"filters": {"branch": [56, 59]}`.

Saat pilihan cabang berubah atau dihapus:
1. Reset page menjadi 1.
2. Kirim request ulang dengan parameter cabang baru.
3. Ganti hasil lama dengan hasil terbaru, jangan append hasil dari filter sebelumnya.
4. Jika kembali ke Semua Cabang, hilangkan objek filters dari body.

Filter cabang dilakukan oleh backend, bukan dengan menyaring list hasil satu halaman di aplikasi.

## 7. Perhitungan tanggal dinamis

Hitung tanggal sekarang dikurangi **3 bulan kalender**, bukan 90 hari. Format tanggal `yyyy-MM-dd`. Jika hari tersebut tidak tersedia pada bulan tujuan, gunakan hari terakhir bulan tujuan (contoh: 31 Mei → 28 Februari pada tahun nonkabisat).

Contoh helper Dart (sesuaikan dengan utilitas tanggal yang sudah tersedia):

```dart
String threeMonthsAgo(DateTime today) {
  final target = DateTime(today.year, today.month - 3, 1);
  final lastDay = DateTime(target.year, target.month + 1, 0).day;
  final day = today.day > lastDay ? lastDay : today.day;
  final date = DateTime(target.year, target.month, day);
  final monthText = date.month.toString().padLeft(2, '0');
  final dayText = date.day.toString().padLeft(2, '0');
  return '${date.year}-$monthText-$dayText';
}
```

Gunakan tanggal lokal sesuai konvensi zona waktu aplikasi yang sudah ada. Hitung kembali ketika memulai pengambilan data baru, tetapi pertahankan tanggal batas yang sama untuk seluruh halaman dari satu rangkaian pagination.

## 8. Contoh pembentukan body (Dart)

Contoh hanya untuk ilustrasi integrasi, bukan kode yang wajib menggantikan arsitektur aplikasi yang ada.

```dart
Map<String, dynamic> buildTransactionsBody({
  required String level,
  required int customerId,
  required bool isInvoice,
  required String fromDate,
  List<int> branchIds = const [],
  int page = 1,
  int? limit,
}) {
  final scope = level.toLowerCase();

  if (!['nbid', 'gpid', 'gcid', 'bcid'].contains(scope)) {
    throw ArgumentError('Invalid customer level');
  }
  if (customerId <= 0 || page < 1 ||
      (limit != null && limit < 0)) {
    throw ArgumentError('Invalid request parameters');
  }

  // Filter invoice berikut masih usulan; konfirmasi sebelum produksi.
  final dateField = isInvoice ? 'posting_date' : 'transaction_date';

  return {
    'level': scope,
    'id': customerId,
    if (branchIds.isNotEmpty)
      'filters': {'branch': branchIds.toSet().toList()},
    'transaction_type': isInvoice ? 'sales_invoice' : 'sales_order',
    'erp_query': {
      'or_filters': [
        [dateField, '>=', fromDate],
        if (isInvoice)
          ['outstanding_amount', '>', 0]
        else
          ['status', 'in', [
            'To Deliver and Bill',
            'To Deliver',
            'To Bill',
          ]],
      ],
    },
    'order_by': '$dateField desc',
    if (limit != null) 'limit': limit,
    'page': page,
  };
}
```

## 9. Pagination dan pengurutan

- Default request mengikuti contoh user: `page: 1` dan `limit` tidak dikirim.
- Jika menerapkan load more/pagination, kirim limit positif secara eksplisit. Ukuran halaman mengikuti standar aplikasi dan kontrak backend; contoh limit 20.
- Parameter level, id, transaction_type, filters, erp_query dan order_by tetap sama saat mengambil halaman berikutnya.
- Tentukan akhir halaman dari metadata response aktual. Jangan mengasumsikan ada total_pages atau has_next sebelum diverifikasi.
- Jangan mengurutkan ulang masing-masing halaman di client. Ikuti urutan global dari aggregator.
- Cegah request load more ganda dan duplikasi transaksi. Gunakan identitas transaksi yang stabil dan unik lintas cabang, sesuai kontrak response aktual.
- Refresh/reset ketika scope, cabang, jenis transaksi atau pengurutan berubah.

## 10. Integrasi aplikasi

Codex/developer harus memeriksa struktur feature Pesanan dan Tagihan yang sudah ada sebelum melakukan perubahan.

- Gunakan API client, repository, model/entity, dan state management (misalnya Cubit/BLoC jika sudah dipakai) yang sudah ada.
- Buat atau gunakan ulang satu fungsi pembentukan request untuk kedua menu.
- Ambil level/id dari customer aktif, bukan dari konstanta contoh.
- Pertahankan tampilan dan navigasi existing kecuali memang perlu penyesuaian filter.
- Gunakan response aktual API untuk pemetaan model. Dokumen ini tidak menyediakan contoh response yang belum diverifikasi.
- Pertahankan informasi cabang dan nomor dokumen; nomor dokumen dari beberapa cabang tidak selalu unik.
- Jika API menyertakan ringkasan nominal atau informasi kegagalan cabang, gunakan field aktualnya. Jangan menganggap total halaman sebagai total seluruh transaksi atau menyembunyikan hasil parsial.
- Kelola loading awal, refresh, empty, error dan retry sesuai pola aplikasi.
- Jika request lama selesai setelah scope/filter berubah, abaikan hasilnya agar tidak menimpa state terbaru.
- Jika API gagal, jangan tampilkan empty state seolah tidak ada transaksi.
- Jangan mengubah backend atau kontrak API hanya untuk menyesuaikan implementasi ini.

## 11. Acceptance criteria

| ID | Skenario | Hasil yang diharapkan |
|---|---|---|
| AC-01 | Customer GP ID 89 aktif | Body mengirim gpid dan 89. |
| AC-02 | Customer NB/GC/BC aktif | Level dan ID mengikuti scope aktif. |
| AC-03 | Menu Pesanan dibuka tanpa filter | sales_order, tanpa filters.branch. |
| AC-04 | Pengguna membuka menu pada 28 Desember 2026 | Batas transaction_date = 2026-09-28. |
| AC-05 | Pesanan selesai tepat pada tanggal batas | Tampil jika memenuhi syarat backend lainnya. |
| AC-06 | Pesanan belum selesai lebih lama dari 3 bulan | Tetap tampil untuk ketiga status yang ditentukan. |
| AC-07 | Pesanan selesai lebih lama dari batas | Tidak tampil jika tidak memenuhi kondisi OR lainnya. |
| AC-08 | Pilih cabang Bogor | Branch ID aktual Bogor dikirim sebagai array. |
| AC-09 | Pilih beberapa cabang | Semua ID pilihan terkirim dalam satu array. |
| AC-10 | Hapus filter cabang | filters dihilangkan dan page kembali ke 1. |
| AC-11 | Ganti scope atau cabang saat loading | Hasil request lama tidak menimpa hasil baru. |
| AC-12 | Load more (jika diaktifkan) | Parameter filter tetap; page bertambah tanpa duplikasi. |
| AC-13 | API gagal | Error dan retry sesuai standar aplikasi. |
| AC-14 | Tanggal tujuan lebih pendek | Hari dikoreksi ke akhir bulan tujuan. |
| AC-15 | Menu Tagihan dibuka | transaction_type sales_invoice; aturan filter invoice dikonfirmasi sebelum diuji final. |

## 12. Instruksi penyelesaian untuk Codex

1. Identifikasi feature Pesanan, Tagihan, customer aktif, daftar cabang, konfigurasi API dan model existing.
2. Integrasikan endpoint dan aturan request Pesanan sesuai dokumentasi.
3. Siapkan pemilihan transaction_type untuk Tagihan; konfirmasi aturan filter Tagihan sebelum menganggapnya final.
4. Pertahankan pola arsitektur dan UI existing; minimalkan perubahan di luar cakupan.
5. Verifikasi payload, response aktual, pagination, scope dan filter cabang.
6. Jalankan formatter, static analysis dan test yang relevan. Laporkan file yang berubah, hasil test, asumsi dan kendala.

**Catatan:** Dokumen ini berisi spesifikasi integrasi berdasarkan informasi user. Endpoint belum dipanggil atau diuji langsung; struktur response, autentikasi, dan detail pagination harus diverifikasi pada aplikasi/API aktual.
