# EkaPlus — Integrasi Sales Order Detail

## 1. Tujuan

Integrasikan halaman Sales Order Detail Flutter dengan API ERPNext asli. Sales Order List sudah tersedia. Pertahankan arsitektur, state management, routing, tema light/dark, komponen dan desain existing. Pelajari source code terlebih dahulu; jangan membuat modul duplikat.

## 2. Scope

- Implementasikan Ringkasan dan Rincian Barang menggunakan data asli.
- Pertahankan empat tab: Ringkasan, Rincian Barang, Pengiriman, Invoice.
- Pertahankan icon kotak barang. Jangan menggunakan field `image` atau menambahkan image loader.
- Jangan membuat endpoint, proxy, atau perubahan backend GoBack/ERPNext.
- Jangan mengubah Sales Order List selain wiring navigasi yang diperlukan.
- Jangan menampilkan data dummy sebagai fallback. Pengiriman dan Invoice belum diintegrasikan pada tahap ini.

## 3. Alur API

### 3.1 Sales Order List (existing)

POST `https://api-ekaplusdev.ekatunggal.com/api/resource/branch_customer/method/get_customer_transactions_by_scope`

Gunakan mekanisme existing untuk scope perusahaan aktif. Contoh body:

```json
{
  "level": "gcid",
  "id": 39,
  "filters": {},
  "transaction_type": "sales_order",
  "erp_query": {
    "or_filters": [
      ["transaction_date", ">=", "2026-09-28"],
      ["status", "in", ["To Deliver and Bill", "To Deliver", "To Bill", "Closed", "Completed"]]
    ]
  },
  "order_by": "transaction_date desc",
  "page": 1
}
```

Contoh item dari `data.transactions`:

```json
{
  "name": "SO-2026-12-0141PKN",
  "transaction_no": "SO-2026-12-0141PKN-PKN",
  "branch_id": 59,
  "branch_code": "PKN",
  "branch_name": "Ekatunggal Tunas Melaju",
  "city": "Pekanbaru",
  "bcid": "PKN00004",
  "customer": "ANUGERAH KARYA ASLINDO PT",
  "grand_total": 5966250.0,
  "per_delivered": 100.0,
  "status": "Completed",
  "transaction_date": "2026-12-29"
}
```

Saat item ditekan, teruskan `name`, `branch_id` dan metadata cabang dari item terpilih. Identitas unik detail adalah pasangan `(branch_id, name)`. Jangan hardcode scope, branch ID, tanggal filter, atau nomor SO contoh. Jangan memakai `transaction_no` untuk request ERP, dan jangan memotong suffix dari `name`.

### 3.2 Ambil konfigurasi cabang

GET `https://api-ekaplusdev.ekatunggal.com/api/resource/branch/59?spec={"fields":["id","city","url","token"]}`

Gunakan branch ID dari item yang dipilih dan encode query `spec` melalui HTTP client existing. Gunakan autentikasi EkaPlus existing untuk endpoint ini.

Contoh response relevan (token disamarkan):

```json
{
  "status": "success",
  "code": "OK",
  "data": {
    "id": 59,
    "city": "Pekanbaru",
    "url": "https://pekanbaru.etmindonesia.com/",
    "token": "<api_key>:<api_secret>"
  }
}
```

Validasi response sukses, ID sesuai, URL HTTPS valid dan token tidak kosong. Jika gagal, jangan lanjut request ERP. Gunakan host ERP yang berasal dari konfigurasi cabang tepercaya; jangan menerima URL dari input bebas pengguna.

### 3.3 Ambil Sales Order Detail

GET `https://pekanbaru.etmindonesia.com/api/resource/Sales%20Order/SO-2026-12-0141PKN`

Header:

```http
Authorization: token <api_key>:<api_secret>
Accept: application/json
```

Bentuk URL secara dinamis dari `data.url` dan `name` asli, dengan encoding masing-masing path segment dan tanpa slash ganda. Gunakan HTTP client terpisah atau konfigurasi request yang memastikan token EkaPlus tidak dikirim ke ERP dan token ERP tidak dikirim ke host lain. Jangan mengikuti redirect lintas host dengan Authorization.

Parse langsung object `data` dari response ERPNext. Tidak ada kontrak API normalisasi baru. DTO/entity lokal Flutter diperbolehkan untuk mapping field, tetapi bukan perubahan response API.

## 4. Mapping Ringkasan

| UI | Sumber | Aturan |
|---|---|---|
| Nomor Sales Order | ERP `name` | Nomor asli |
| Tanggal header | `transaction_date` | Format lokal Indonesia |
| Nama PT | `customer_name` | Fallback `customer` jika kosong |
| Cabang | List `city`, fallback Branch API `city` | Tampilkan di informasi pesanan |
| Tanggal Pesanan | `transaction_date` | Jangan gunakan creation |
| Target Pengiriman | `delivery_date` | Target, bukan tanggal aktual |
| Customer PO | `po_no` | Sembunyikan jika kosong/tidak ada |
| Tanggal PO | `po_date` | Sembunyikan jika kosong/tidak ada |
| Payment Term | `payment_terms_template` | Tampilkan string asli, contoh 90 Hari |
| Status | `status`, `docstatus`, `per_delivered` | Mapping status di bawah |
| Progress Pengiriman | `per_delivered` | Persentase dari ERP |
| Progress Penagihan | `per_billed` | Bukan progress pembayaran |
| Alamat Pengiriman | `shipping_address` jika berisi alamat aktual | Jangan tampilkan ID/link alamat sebagai alamat |
| Alamat Customer | `address_display`, fallback `customer_address` jika berupa alamat aktual | Label Alamat Customer, bukan Alamat Pengiriman |

Field `company` adalah perusahaan penjual, bukan Nama PT customer. Pada contoh asli tidak terdapat alamat pengiriman khusus maupun PO. Jangan mengarang data. Jika alamat pengiriman tidak tersedia, tampilkan alamat customer dengan label yang benar jika tersedia, atau sembunyikan section alamat. Konversi HTML address/description ke plain text secara aman, pertahankan pemisah baris, jangan render HTML aktif.

Simpan status asli ERP. Mapping label UI dengan prioritas:

| Kondisi | Label |
|---|---|
| docstatus = 2 atau Cancelled | Dibatalkan |
| Closed | Ditutup |
| On Hold | Ditunda |
| docstatus = 0 atau Draft | Draft |
| Completed | Selesai |
| per_delivered >= 100 | Sudah terkirim |
| 0 < per_delivered < 100 | Terkirim sebagian |
| per_delivered = 0 | Belum dikirim |
| Tidak diketahui | Status asli atau Tidak diketahui |

Gunakan komponen status existing. Pertahankan konsistensi dengan list; jika mapping existing berbeda, periksa dan gunakan helper bersama tanpa mengubah makna status terminal. Clamp nilai progress bar ke 0–100%, tetapi jangan mengubah data mentah. Nilai persentase yang hilang bukan 0%.

## 5. Mapping Rincian Barang

Parse array ERP `data.items`.

| Field ERP | Kegunaan |
|---|---|
| `name` | ID unik baris SO, untuk detail barang dan relasi riwayat |
| `item_code` | Kode barang (jaga sebagai string) |
| `item_name` | Nama barang |
| `description` | Deskripsi barang bila dibutuhkan |
| `qty` | Jumlah pesanan |
| `uom` | Satuan transaksi |
| `rate` | Harga per satuan |
| `amount` | Subtotal barang |
| `delivery_date` | Target pengiriman per barang |
| `delivered_qty` | Jumlah terkirim |
| `returned_qty` | Jumlah retur, bila diperlukan |
| `billed_amt` | Nominal ditagihkan, bukan dibayar |
| `discount_percentage` | Diskon barang, opsional |
| `discount_amount` | Diskon per satuan, opsional |
| `is_free_item` | Penanda barang gratis (ERP 0/1) |

Pertahankan icon kotak barang existing. Tampilkan nama barang, jumlah dan satuan, harga/unit, subtotal, status pengiriman. Jika layout memungkinkan, tampilkan jumlah terkirim dari jumlah pesanan (contoh 150/150 LBR). Jangan menambah foto atau redesign besar.

Contoh potongan response ERP asli yang relevan (bukan response API baru):

```json
{
  "data": {
    "name": "SO-2026-12-0141PKN",
    "customer_name": "ANUGERAH KARYA ASLINDO PT",
    "transaction_date": "2026-12-29",
    "delivery_date": "2027-02-06",
    "payment_terms_template": "90 Hari",
    "docstatus": 1,
    "status": "Completed",
    "delivery_status": "Fully Delivered",
    "billing_status": "Fully Billed",
    "per_delivered": 100.0,
    "per_billed": 100.0,
    "currency": "IDR",
    "total": 5966250.0,
    "net_total": 5966250.0,
    "discount_amount": 0.0,
    "total_taxes_and_charges": 0.0,
    "grand_total": 5966250.0,
    "rounded_total": 5966250.0,
    "items": [
      {
        "name": "02tpedpjlm",
        "item_code": "0060100900044",
        "item_name": "HDP CT 7 MM HITAM 1.85X2.05 M",
        "qty": 150.0,
        "uom": "LBR",
        "rate": 39775.0,
        "amount": 5966250.0,
        "delivery_date": "2027-02-06",
        "delivered_qty": 150.0,
        "returned_qty": 0.0,
        "billed_amt": 5966250.0
      }
    ]
  }
}
```

### 5.1 Field turunan lokal

Jangan mengharapkan field dummy berikut tersedia di ERP. Hitung di entity/helper Flutter:

- `remaining_qty = max(qty - delivered_qty, 0)`.
- `over_delivered_qty = max(delivered_qty - qty, 0)`.
- `pending_delivery_qty = remaining_qty` untuk SO submitted aktif, 0 untuk Closed, Cancelled, Completed atau draft. On Hold dapat memiliki sisa tetapi tidak sedang aktif dijadwalkan; jangan hitung sebagai terlambat selama ditunda.
- `is_overdue`: SO submitted aktif (bukan On Hold/terminal), pending > 0, target barang valid, dan tanggal hari ini melewati target.
- `overdue_days`: selisih hari kalender lokal jika overdue, selain itu 0. Jika target tidak tersedia, jangan mengklaim terlambat.
- Jangan mengurangi returned_qty lagi dari delivered_qty tanpa verifikasi semantik ERP.
- Gunakan qty dan delivered_qty dalam satuan transaksi yang sama; dukung pecahan dan toleransi presisi sesuai project.

Status barang: terminal SO dengan sisa barang tampilkan Ditutup/Dibatalkan sesuai status, bukan janji pengiriman. Untuk baris normal: delivered_qty >= qty (qty positif) = Sudah terkirim; 0 < delivered_qty < qty = Terkirim sebagian; delivered_qty = 0 dan qty positif = Belum dikirim. Data qty tidak valid/hilang tidak boleh menghasilkan status palsu.

### 5.2 Filter dan ringkasan

- Semua (N): jumlah baris `items`, bukan jumlah qty.
- Belum Terkirim (N): jumlah baris dengan pending_delivery_qty > 0, termasuk terkirim sebagian. Untuk On Hold, tampilkan sisa dengan status ditunda bila dimasukkan ke filter; konsisten dengan definisi filter existing.
- `item_summary` dihitung lokal dari baris, bukan field wajib API.
- Gunakan ID baris `name`, bukan item_code sebagai key unik.
- Total Pesanan selalu `grand_total` dari ERP, bukan jumlah barang yang sedang difilter. Format sesuai `currency`. Jangan menjumlahkan kuantitas lintas UOM untuk menyatakan jumlah unit homogen.
- Jika ringkasan harga existing menampilkan diskon/pajak, gunakan field ERP `total`, `net_total`, `discount_amount`, `total_taxes_and_charges`, `rounding_adjustment`, `grand_total`; hindari menghitung diskon dua kali. Tidak wajib menambah section baru.

## 6. Pengiriman dan Invoice — tahap berikutnya

Response GET Sales Order tidak berisi `delivery_notes` atau `sales_invoices`. Pertahankan tab existing, tetapi jangan isi dummy atau tampilkan empty state seolah-olah sudah melakukan request. Tampilkan state netral seperti "Data pengiriman belum tersedia" / "Data invoice belum tersedia".

Integrasi berikutnya menunggu response Delivery Note dan Sales Invoice asli. Rencana relasi yang perlu diverifikasi: Delivery Note Item `against_sales_order` dan `so_detail`; Sales Invoice Item `sales_order` dan `so_detail`. Jangan membuat query/endpoint baru berdasarkan asumsi pada tahap ini. Detail barang yang sebelumnya memakai dummy history juga harus menampilkan state belum tersedia, bukan history palsu.

## 7. Implementasi Flutter

Ikuti struktur feature existing (data/domain/presentation dan Cubit/BLoC jika digunakan). Reuse repository, API client, error handling, formatter, dan widget existing. Jangan menambah dependency tanpa kebutuhan.

- Navigasi dari list membawa identitas SO dan metadata cabang.
- Repository mengambil konfigurasi branch, kemudian GET SO detail.
- DTO membaca response ERP langsung; entity lokal hanya menyimpan field yang diperlukan UI. Parse angka int/double secara aman; field opsional nullable. Jangan mengubah kode barang atau BCID menjadi integer.
- Gunakan satu hasil detail untuk Ringkasan dan Rincian Barang; perpindahan tab tidak memicu request ulang.
- Loading, success, error/retry dan empty items ditangani eksplisit. Refresh mengambil detail terbaru. Jangan fallback dummy.
- Cegah response lama menimpa halaman SO lain saat navigasi cepat. Pisahkan cache/state berdasarkan branch_id dan name; bersihkan saat scope berubah/logout.
- Pastikan light/dark mode, teks panjang, ukuran layar kecil, scroll dan format tanggal/nominal tetap benar.

## 8. Keamanan dan batasan arsitektur

Keputusan scope: Flutter mengakses ERP langsung, tanpa backend tambahan. Ini membawa risiko yang tidak bisa diselesaikan hanya dengan DTO atau penyembunyian UI: token ERP dapat diekstrak dari perangkat dan raw response sudah mengandung field sensitif (valuation_rate, gross_profit, bottom_price, komisi, stok internal, dll.).

- Jangan hardcode token atau memasukkannya ke source, fixture, analytics, crash report, log HTTP, atau UI. Simpan hanya sementara di memori jika memungkinkan.
- Jangan persist raw response ERP; map field yang diperlukan saja. Jangan tampilkan field internal.
- Validasi identitas response SO terhadap name dan customer terpilih; ini hanya pemeriksaan konsistensi client, bukan otorisasi keamanan.
- Gunakan permission ERP dan Branch API yang sudah tersedia. Verifikasi bahwa credential yang diberikan memang dibatasi untuk customer/scope yang berhak, bukan token integrasi luas. Jika tidak dapat dibuktikan, catat sebagai blocker rilis produksi; jangan mengklaim aman. Jika token telah terpapar secara tidak semestinya, laporkan kebutuhan rotasi kepada pemilik sistem.
- Jangan mengubah backend atau permission dalam task ini. Laporkan kebutuhan mitigasi kepada pemilik proyek.

## 9. Acceptance Criteria

1. Tap SO pada list membuka detail berdasarkan branch_id dan name asli.
2. SO contoh Pekanbaru menggunakan branch 59, bukan cabang aktif yang di-hardcode.
3. Ringkasan menampilkan customer, cabang, 29 Des 2026, target 6 Feb 2027, 90 Hari, progress pengiriman/penagihan 100%, status Selesai.
4. Rincian Barang menampilkan HDP CT 7 MM HITAM 1.85X2.05 M, 150 LBR, Rp39.775/unit, subtotal Rp5.966.250, sudah terkirim, icon kotak barang.
5. Semua (1), Belum Terkirim (0), Total Pesanan Rp5.966.250.
6. PO/alamat yang tidak tersedia tidak diganti data dummy; alamat customer tidak salah dilabeli alamat pengiriman.
7. Closed dengan sisa qty tidak dianggap pending aktif; status partial dan overdue diuji; nilai null tidak dianggap nol secara diam-diam.
8. Branch berbeda dengan name sama tidak tercampur; kegagalan branch/ERP, 401/403/404, timeout dan retry ditangani.
9. Pengiriman/Invoice tidak menampilkan dummy atau klaim kosong palsu.
10. Tidak ada endpoint baru, perubahan backend, gambar produk, atau regresi Sales Order List.
11. Token dan raw field sensitif tidak tercatat dalam log/persistent cache; risiko otorisasi direct ERP dilaporkan sebelum produksi.

## 10. Validasi dan laporan Codex

Jalankan formatter pada file yang diubah, `flutter analyze`, dan `flutter test` (termasuk test mapping, status, perhitungan dan repository dengan mock). Lakukan smoke test bila environment tersedia. Jangan klaim test live berhasil tanpa benar-benar menjalankannya.

Laporkan file yang diubah, mapping data, hasil test, screenshot jika tersedia, kendala API/permission, dan pekerjaan yang masih pending. Jangan melanjutkan integrasi Delivery Note atau Sales Invoice sebelum kontraknya diberikan.
