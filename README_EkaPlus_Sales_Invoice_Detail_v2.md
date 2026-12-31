# EkaPlus — Integrasi Detail Sales Invoice & Payment Entry (Revisi)

## 1. Tujuan dan scope
Integrasikan halaman `BillingDetailPage` pada modul billing Flutter dengan API ERPNext asli. Pertahankan `CustomHeaderScaffold`, `AppBalanceCard`, `BillingInvoiceStatusBadge`, tema, layout dan empat tab Ringkasan, Item, Pembayaran, Dokumen. Jangan redesign, membuat backend baru, atau mengubah kontrak aggregator. Reuse ERP client dan halaman detail SO/DN existing jika tersedia. Jangan menggunakan gambar produk; gunakan icon kotak barang.

Kode existing menerima `BillingInvoice invoice` dan callback `reload`; saat ini Termin, Subtotal, Diskon, Pajak, Sudah Dibayar dan Nota Kredit masih placeholder, serta tiga tab menggunakan `_unavailableTab`. Periksa model, repository, navigation dan state management sebelum mengubah kode; sesuaikan dengan pola proyek, bukan membuat arsitektur paralel.

## 2. Alur API
1. List tagihan tetap menggunakan POST `https://api-ekaplusdev.ekatunggal.com/api/resource/branch_customer/method/get_customer_transactions_by_scope` dengan `transaction_type: sales_invoice` dan scope perusahaan aktif. Pertahankan filter/pagination existing.
2. Saat invoice dipilih, bawa `branch_id`, nomor dokumen ERP asli (`name`), identitas customer dan metadata cabang dari row aggregator. Jangan menggunakan nomor tampilan yang ditambah kode cabang sebagai identifier ERP.
3. Ambil konfigurasi cabang melalui GET `/api/resource/branch/{branch_id}?spec={"fields":["id","city","url","token"]}` sesuai mekanisme existing. Contoh branch_id 59 (Pekanbaru).
4. GET `{branch.url}/api/resource/Sales%20Invoice/{encoded_original_name}` dengan Authorization `token <api_key:api_secret>` sesuai format token existing. Encode path segment dan query menggunakan URI builder.

Contoh aktual:
```http
GET https://pekanbaru.etmindonesia.com/api/resource/Sales%20Invoice/SJPKN-2026-12-ET-00044
```
Response detail adalah `{"data": {...}}`, bukan `data.invoices` (dummy) atau `data: [...]` (list). `data.items` dan `data.payment_schedule` adalah child arrays. Tidak perlu filter Sales Order untuk detail tagihan.

Gunakan identitas cache gabungan branch_id + name + scope akun. Validasi customer invoice sesuai customer yang diizinkan pada cabang tersebut. Validasi UI bukan pengganti otorisasi server; token ERP harus memiliki permission minimum dan pembatasan customer yang benar. Jangan hardcode token, mencatat token/response mentah atau menyimpan data sensitif dalam cache yang tidak aman. Jika token memiliki akses lintas customer, catat sebagai blocker keamanan produksi; jangan menganggap filter client cukup. Tidak ada perubahan backend dalam scope ini.

## 3. Mapping header dan Ringkasan
| UI / model | Sumber | Contoh |
|---|---|---|
| id / invoiceNumber | data.name | SJPKN-2026-12-ET-00044 |
| companyName (customer) | data.customer_name, fallback customer | ANUGERAH KARYA ASLINDO PT |
| customer identity | data.customer | ANUGERAH KARYA ASLINDO PT |
| seller (opsional) | data.company | perusahaan penerbit, bukan customer |
| branchId / branchCode / branchName / branchCity | aggregator/branch context | 59 / PKN / metadata existing / Pekanbaru |
| postingDate | posting_date | 2026-12-30 |
| dueDate | due_date | 2027-03-30 |
| paymentTerm | payment_terms_template | 90 Hari |
| status | status | Unpaid |
| docstatus | docstatus | 1 |
| currency | currency | IDR |
| subtotal | total | 11610000 |
| netTotal | net_total | 11610000 |
| discountAmount | discount_amount | 0 |
| taxAmount | total_taxes_and_charges | 0 |
| grandTotal | grand_total | 11610000 |
| roundedTotal | rounded_total | 11610000 |
| roundingAdjustment | rounding_adjustment | 0 |
| disableRoundedTotal | disable_rounded_total | 0 |
| outstandingAmount | outstanding_amount | 11610000 |
| isReturn / returnAgainst | is_return / return_against | 0 / null |
| updateStock | update_stock | 0 |
| purchaseOrderNumber / Date | po_no / po_date | null / null |
| paidAmount aktual | total alokasi Payment Entry yang valid; bukan pembayaran tunai murni | null sampai query lengkap |
| creditNoteAmount aktual | sumber alokasi nota kredit (belum tersedia) | null |

Opsional jika UI membutuhkan: customer_address, address_display (sanitize HTML), shipping_address, tax_status, is_pos, is_debit_note, party_account_currency, conversion_rate. Jangan tampilkan field internal.

### Business logic nominal dan status
- Pertahankan total invoice `grand_total` sebagai nilai existing. Bila pembulatan aktif dan `rounded_total` valid, gunakan nilai setelah pembulatan sebagai basis kewajiban/progress, tampilkan pembulatan jika berbeda. Pastikan basis mata uang sama dengan outstanding (contoh IDR; mata uang lain perlu validasi party_account_currency/conversion_rate). Jangan hitung ulang outstanding dari item.
- Diskon header adalah diskon tambahan, bukan total seluruh diskon item. Jangan mengurangi dua kali. Gunakan nilai ERP, bukan menjumlah ulang pajak/diskon dengan asumsi.
- Progress sisa = outstanding / basis kewajiban, clamp 0..1 untuk invoice normal positif. Progress terselesaikan = 1 - rasio sisa. Jangan bagi nol; retur, draft, cancelled dan nominal negatif perlu tampilan tersendiri, bukan progress lunas otomatis.
- `grand_total - outstanding_amount` bukan pembayaran aktual: bisa termasuk credit note, JE, write-off, advance, pembulatan. Jangan mengisi label Sudah Dibayar dari selisih ini. Ganti label Sudah Dibayar menjadi Alokasi Payment Entry jika menampilkan total alokasi termasuk Kontra. Tampilkan `-` sampai query lengkap. Bila menampilkan selisih, label harus Tagihan Terselesaikan dan basis konsisten.
- `paid_amount` header dan `payments` Sales Invoice bukan riwayat pembayaran kredit lengkap. Jangan gunakan untuk menyimpulkan total pembayaran.
- Status: docstatus 0 Draft, 2 Dibatalkan; is_return 1 Retur; Paid Lunas; Unpaid Belum lunas; Partly Paid / Partially Paid Dibayar sebagian; Overdue Lewat jatuh tempo; Credit Note Issued Nota Kredit diterbitkan. Status tidak dikenal tampilkan aman, jangan default Lunas. Pertahankan mapping existing jika setara.
- Hitung selisih hari kalender dari due_date dan tanggal lokal hari ini (bukan posting_date). Banner overdue hanya invoice submitted normal dengan outstanding positif dan due date lewat; hari ini, mendatang, null, lunas ditangani terpisah. Jangan hardcode tanggal dummy as_of_date. Gunakan formatter id_ID.

## 4. Tab Item
Parse seluruh `data.items`, urutkan idx bila tersedia. Jangan filter sales_order pada menu Tagihan. Jangan dedup berdasarkan item_code; satu produk dapat muncul di beberapa baris.

| Field ERP | Penggunaan |
|---|---|
| name, idx | ID unik baris dan urutan |
| item_code, item_name, description | identitas barang |
| qty, uom | kuantitas dan satuan |
| rate, amount | harga satuan dan subtotal baris |
| discount_percentage, discount_amount | diskon item (opsional, jangan dikurangi ulang) |
| net_rate, net_amount | harga dan nominal bersih |
| sales_order, so_detail | referensi SO dan baris SO |
| delivery_note, dn_detail | referensi DN dan baris DN |

Gunakan icon inventory/package existing. Tampilkan nama, kode, qty + UOM, rate, amount. Tampilkan diskon jika relevan. Subtotal footer dari header total; total invoice dari header grand_total. Jangan menjumlah qty lintas UOM; jumlah item adalah jumlah baris. Jangan mengasumsikan tarif pajak 11% dari dummy. `item_tax_rate` tidak selalu mencerminkan tarif efektif. `delivered_qty` Sales Invoice Item bukan indikator pengiriman aktual.

Contoh aktual: 1 item `ti2drc83j2`, kode `0060100900038`, HDP CT 7 MM HITAM 1.78X1.98 M, 300 LBR × Rp38.700 = Rp11.610.000. SO `SO-2026-12-0125PKN-1`, so_detail `altq798ns7`, DN `BBK-2026-12-ET-00044`, dn_detail `an0564na1i`.

## 5. Tab Pembayaran
### Implementasikan sekarang: Jadwal Pembayaran
Parse `data.payment_schedule[]`:
- name, idx: identitas/urutan termin.
- description (fallback payment_term jika tersedia), due_date, invoice_portion.
- payment_amount, outstanding, paid_amount, discounted_amount (opsional).

Tampilkan setiap termin, tanggal jatuh tempo, nominal dan sisa termin yang tercatat ERP. Jangan menganggap paid_amount termin sebagai bukti transfer. Jangan menyamakan jadwal dengan riwayat transaksi. Jika kosong setelah fetch berhasil, tampilkan Jadwal pembayaran tidak tersedia. Jika nominal termin berbeda dengan outstanding header, jangan menimpa outstanding header.

Contoh: 90 Hari, 30 Mar 2027, 100%, Rp11.610.000, outstanding Rp11.610.000.

### Implementasikan: Riwayat Payment Entry
Filter list berikut telah berhasil diuji oleh user pada ERPNext Pekanbaru. Detail PR contoh belum diberikan; validasi kontrak child references saat integrasi. Gunakan client ERP dan konfigurasi cabang yang sama dengan invoice aktif.

**GET** `{branch.url}/api/resource/Payment%20Entry`

Query `filters` (JSON, encode via URI builder):
```json
[
  ["Payment Entry Reference", "reference_doctype", "=", "Sales Invoice"],
  ["Payment Entry Reference", "reference_name", "=", "SJPKN-2026-11-ET-00035"],
  ["docstatus", "=", 1],
  ["party_type", "=", "Customer"],
  ["payment_type", "=", "Receive"]
]
```
Ganti reference_name dengan `data.name` invoice aktif (nomor ERP asli, bukan nomor tampilan dengan suffix cabang). Jika memungkinkan tambahkan filter `party` sesuai `data.customer`; filter tambahan ini belum diuji. Query yang berhasil memakai `fields=["*"]`; untuk implementasi gunakan `fields=["name"]` (optimasi belum diuji), `order_by=posting_date desc, name desc`, `limit_page_length=100`, `limit_start=0`. Ambil semua halaman sampai halaman terakhir, deduplikasi nama, dan jangan berhenti hanya karena satu halaman berisi duplikat. Batasi concurrency detail. Jika pagination gagal, hasil tidak lengkap.

Response list aktual (subset):
```json
{"data":[{"name":"PR-2026-12-00083","docstatus":1,"payment_type":"Receive","party_type":"Customer","party":"BINTANG SINAR RIAU PT","posting_date":"2026-12-29","mode_of_payment":"Kontra","paid_amount":15740000,"status":"Submitted"}]}
```

**GET detail** `{branch.url}/api/resource/Payment%20Entry/{encoded_name}`

Contoh: `https://pekanbaru.etmindonesia.com/api/resource/Payment%20Entry/PR-2026-12-00083`.

| Field header | Penggunaan |
|---|---|
| name | Nomor Payment Entry |
| posting_date | Tanggal transaksi |
| mode_of_payment | Metode sesuai ERP, termasuk Kontra |
| reference_no, reference_date | Referensi opsional; sembunyikan jika kosong |
| docstatus, status | Validasi submitted, status dokumen |
| party_type, party, payment_type, company | Validasi customer, jenis dan perusahaan penerbit |
| references | Child table alokasi |
| paid_from_account_currency | Validasi mata uang piutang customer |

| Field references[] | Penggunaan |
|---|---|
| name | ID unik alokasi |
| reference_doctype | Harus Sales Invoice |
| reference_name | Harus nomor ERP invoice aktif |
| allocated_amount | Nominal alokasi invoice |

Business logic:
- Validasi header detail docstatus=1, party_type=Customer, payment_type=Receive, party sama dengan invoice.customer, company sama dengan invoice.company. Tolak dokumen di luar scope; jangan tampilkan data customer lain. Validasi mata uang alokasi terhadap basis outstanding; contoh IDR, jangan menjumlah lintas mata uang tanpa aturan konversi tervalidasi.
- Filter child rows dengan kedua kondisi reference_doctype dan reference_name pada baris yang sama. Deduplikasi berdasarkan ID baris (jangan berdasarkan invoice saja); jumlahkan semua baris valid dalam satu PE. Satu card per PE. Jika tidak ada baris cocok, jangan tampilkan PE sebagai pembayaran invoice; catat mismatch secara aman. Jangan ubah tanda nominal dengan abs; alokasi negatif/refund perlu penanganan khusus dan jangan diklaim sebagai penerimaan positif.
- Gunakan allocated_amount, bukan paid_amount, received_amount, total_allocated_amount atau parsing remarks. Jumlahkan alokasi seluruh PE valid untuk total Alokasi Payment Entry. Gunakan presisi nominal sesuai mata uang; parse num int/double.
- Kontra bukan bukti transfer tunai. Pertahankan nama tab Pembayaran, gunakan judul Riwayat Penyelesaian Tagihan dan label Alokasi Payment Entry. Tampilkan metode asli, tanggal, nomor PE, nominal alokasi, status Tercatat. Jangan tampilkan saldo bank, nomor rekening internal, remarks mentah atau alokasi invoice lain.
- Outstanding tetap dari Sales Invoice. Jangan kurangi lagi dengan total PE. JE, credit note, refund (Pay), advance/reconciliation, write-off belum tercakup secara lengkap. Nota Kredit tetap null/placeholder. Jangan menyebut total PE sebagai total seluruh penyelesaian atau uang diterima.
- Lazy load saat tab Pembayaran atau Dokumen Pembayaran dibuka; share state/cache berdasarkan scope+branch+invoice, refresh invalidasi bersama detail invoice. Ringkasan menampilkan total ketika hasil lengkap tersedia (atau fetch saat ringkasan membutuhkan). Bedakan loading, kosong setelah sukses, error/retry, hasil parsial. Hasil parsial jangan ditampilkan sebagai total final. Query sukses kosong berarti tidak ada Payment Entry Receive terkait, bukan tidak pernah ada penyelesaian.

Contoh aktual list PR-2026-12-00083 menunjukkan Rp15.740.000 untuk lima invoice. Berdasarkan remarks, invoice 00035 mendapat Rp5.750.000; empat lainnya Rp450.000, Rp5.750.000, Rp3.650.000, Rp140.000. Ini hanya acuan test; detail PR belum diberikan. Fixture sintetis untuk parser (bukan response detail terverifikasi):
```json
{"data":{"name":"PR-2026-12-00083","docstatus":1,"party_type":"Customer","payment_type":"Receive","party":"BINTANG SINAR RIAU PT","company":"PT EKATUNGGAL TUNAS MANDIRI - PEKANBARU","posting_date":"2026-12-29","mode_of_payment":"Kontra","paid_from_account_currency":"IDR","status":"Submitted","references":[{"name":"fixture-1","reference_doctype":"Sales Invoice","reference_name":"SJPKN-2026-11-ET-00035","allocated_amount":5750000},{"name":"fixture-2","reference_doctype":"Sales Invoice","reference_name":"SJPKN-2026-11-ET-00008","allocated_amount":5750000}]}}
```
Fixture hanya memuat dua dari lima baris untuk menguji filter. Expected: satu card PR, Rp5.750.000, Kontra, 29 Des 2026. Jangan mencampur contoh customer ini dengan invoice 00044 milik ANUGERAH KARYA ASLINDO PT. Validasi detail asli sebelum menyatakan integrasi lulus.

## 6. Tab Dokumen
- Pesanan terkait: nilai unik nonblank `items[].sales_order`; navigasi ke detail SO existing menggunakan branch context yang sama dan GET `/api/resource/Sales%20Order/{name}`.
- Pengiriman terkait: nilai unik nonblank `items[].delivery_note`; navigasi ke detail DN existing menggunakan GET `/api/resource/Delivery%20Note/{name}`.
- PO customer: po_no, po_date jika tersedia. Jangan buat link ERP palsu dari nomor PO eksternal.
- Retur: return_against jika tersedia, link ke invoice terkait dengan otorisasi yang sama.
- Dokumen pembayaran: tampilkan nomor Payment Entry valid dari state riwayat yang sama; jika ada detail UI, tampilkan hanya alokasi invoice aktif. Jangan buat URL PDF atau nomor bukti dummy.
- update_stock=1 dapat berarti pengeluaran stok melalui invoice tanpa DN; jangan menyatakan pengiriman gagal karena DN kosong.
- Jika menampilkan subtotal per dokumen terkait, label sebagai subtotal barang dalam invoice ini, bukan total dokumen SO/DN.
- Cegah navigasi silang customer/cabang dan loop navigasi otomatis. Gunakan push route hanya atas tindakan user.

Contoh: 1 SO `SO-2026-12-0125PKN-1`, 1 DN `BBK-2026-12-ET-00044`. Invoice lain yang sudah diberikan (`SJPKN-2026-12-ET-00043-1`) memiliki dua SO, satu DN dan dua item; semua item harus tampil dari menu Tagihan. Jika halaman invoice dipakai dari SO, pertahankan konteks scoped existing secara eksplisit; total dan outstanding tetap keseluruhan invoice, bukan hasil alokasi proporsional.

## 7. Contoh response minimal untuk fixture test
Ini subset response asli untuk test parser, bukan kontrak backend baru.
```json
{
  "data": {
    "name": "SJPKN-2026-12-ET-00044",
    "customer": "ANUGERAH KARYA ASLINDO PT",
    "customer_name": "ANUGERAH KARYA ASLINDO PT",
    "posting_date": "2026-12-30",
    "due_date": "2027-03-30",
    "payment_terms_template": "90 Hari",
    "docstatus": 1,
    "status": "Unpaid",
    "currency": "IDR",
    "is_return": 0,
    "update_stock": 0,
    "total": 11610000,
    "net_total": 11610000,
    "discount_amount": 0,
    "total_taxes_and_charges": 0,
    "grand_total": 11610000,
    "rounded_total": 11610000,
    "rounding_adjustment": 0,
    "disable_rounded_total": 0,
    "outstanding_amount": 11610000,
    "po_no": "",
    "items": [{
      "name": "ti2drc83j2", "idx": 1,
      "item_code": "0060100900038",
      "item_name": "HDP CT 7 MM HITAM 1.78X1.98 M",
      "description": "HDP CT 7 MM HITAM 1.78X1.98 M",
      "qty": 300, "uom": "LBR", "rate": 38700,
      "amount": 11610000, "net_amount": 11610000,
      "net_rate": 38700, "discount_percentage": 0, "discount_amount": 0,
      "sales_order": "SO-2026-12-0125PKN-1", "so_detail": "altq798ns7",
      "delivery_note": "BBK-2026-12-ET-00044", "dn_detail": "an0564na1i"
    }],
    "payment_schedule": [{
      "name": "ti2fituk1o", "idx": 1, "description": "90 Hari",
      "due_date": "2027-03-30", "invoice_portion": 100,
      "payment_amount": 11610000, "outstanding": 11610000,
      "paid_amount": 0, "discounted_amount": 0
    }],
    "payments": [], "advances": [], "taxes": []
  }
}
```

## 8. Implementasi Flutter
- Periksa `features/billing/data/models/billing_invoice.dart` dan repository/client/route existing. Pertahankan kompatibilitas list; tambah detail model atau field nullable sesuai arsitektur existing. Pisahkan mapping aggregator dan ERP detail; merge metadata cabang dari row list, jangan hilangkan saat refresh.
- Parse angka JSON sebagai num (int/double), konversi secara aman; optional field null/absent/empty ditangani tanpa crash. Jangan default nominal wajib yang hilang ke 0; laporkan parse error. Parse date-only tanpa pergeseran timezone. Gunakan flag 0/1 sesuai ERP.
- Ambil detail saat halaman dibuka, bukan hanya saat pull-to-refresh. Tampilkan header list sementara bila sesuai, tetapi jangan menyatakan tab kosong sebelum detail berhasil. Satu request detail untuk semua tab, jangan fetch ulang tiap pindah tab. Refresh mengambil detail terbaru dan memperbarui seluruh tab secara konsisten. Cegah stale response setelah scope berubah atau widget dispose.
- Bedakan loading, loaded-empty, error/retry, dan fitur belum tersedia. Pertahankan data terakhir saat refresh gagal dengan pesan error yang jelas. Tangani 401/403/404, timeout, malformed JSON. Jangan fallback ke dummy di production.
- Abaikan field internal seperti incoming_rate, warehouse, actual_qty, income_account, expense_account, cost_center, commission, owner, modified_by, sales_team dan sales_team_person; jangan log raw response.

## 9. Acceptance criteria dan pengujian
- Invoice 00044: header nomor asli, customer benar, Pekanbaru, 30 Des 2026, jatuh tempo 30 Mar 2027, termin 90 Hari, Belum lunas, total/sisa Rp11.610.000, sisa 100%.
- Ringkasan subtotal Rp11.610.000, diskon/pajak Rp0, alokasi Payment Entry belum diketahui sampai query berhasil; nota kredit tetap belum diketahui.
- Item tepat satu baris 300 LBR × Rp38.700, subtotal Rp11.610.000, icon barang.
- Pembayaran tepat satu jadwal termin, nominal/sisa Rp11.610.000, tanpa riwayat palsu; hasil PE untuk 00044 belum diuji.
- Dokumen tepat satu SO dan satu DN, navigasi memakai nomor asli dan cabang benar.
- Invoice 00043-1: dua item, dua SO, satu DN, total dan outstanding Rp18.737.250; tidak terfilter SO saat dibuka dari Tagihan.
- Uji numeric int/double, field opsional null/absent, duplicate reference, item_code sama beda baris, multi-UOM, multi-termin, partial/paid/overdue/due today, return/cancelled, rounding, zero total, update_stock tanpa DN, request gagal, refresh, scope/cabang berbeda dan unauthorized customer. Gunakan fixture sintetis yang diberi label untuk kasus yang belum ada response asli.
- Jalankan dart format, flutter analyze dan flutter test sesuai setup proyek. Laporkan file yang berubah, hasil test, kendala API/permission dan fitur yang belum tersedia. Jangan mengklaim lulus bila belum dijalankan.

### Pengujian tambahan Payment Entry
- Fixture 00035: satu PR, alokasi Rp5.750.000, bukan Rp15.740.000; metode Kontra bukan transfer.
- Uji beberapa PE untuk satu invoice, beberapa baris alokasi dalam satu PE, duplikasi list dan child ID, reference_doctype berbeda, party/cabang berbeda, draft/cancelled/Pay, null reference_no, angka desimal, currency mismatch, alokasi negatif, pagination dan kegagalan salah satu detail.
- Query sukses kosong tampilkan tidak ada Payment Entry terkait; error/partial jangan menjadi Rp0. Outstanding header tidak berubah setelah load PE. Tab Dokumen dan Pembayaran memakai hasil yang sama.

## 10. Batasan dan keputusan
Dokumentasi ini berdasarkan kode halaman existing, dummy sebelumnya dan response ERP yang diberikan, bukan audit repository lengkap. Endpoint detail sudah dicontohkan user; akses live tidak diuji. Tab Pembayaran mencakup jadwal dan Payment Entry Receive. Filter list telah berhasil pada contoh user; detail PR-2026-12-00083 dan optimasi query belum tervalidasi. JE, credit note, refund, rekening resmi dan URL bukti pembayaran di luar scope saat ini. Desain isi tab kosong mengikuti komponen existing; tidak ada redesign. Direct ERP API tetap sesuai keputusan proyek, dengan risiko otorisasi token yang harus ditinjau sebelum produksi.
