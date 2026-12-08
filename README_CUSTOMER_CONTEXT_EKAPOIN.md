# EKAPLUS Mobile — Customer Context GP/GC/BC & Ekapoin

**Status:** spesifikasi implementasi tahap 1 untuk Codex (Flutter). Backend scope-aware belum siap.  
**Target:** simulasi pengalaman API yang sesungguhnya dengan fixture lokal, bukan hardcode angka di widget.  
**Referensi:** source EKAPLUS Mobile yang sudah ada, `design.md`, dan fixture pada `data_dummy/`.

## 1. Instruksi utama untuk Codex

Implementasikan fitur sampai berfungsi, bukan sekadar membuat contoh UI atau menambah README. Sebelum coding, baca `design.md`, `pubspec.yaml`, `lib/main.dart`, `lib/injection.dart`, konfigurasi feature flags, router, seluruh penggunaan `ActiveCompanyCubit`, `activeBcid`, `SessionManager`, `LoyaltyService`, dan halaman loyalty. Ikuti struktur clean architecture/BLoC yang ada. Pertahankan penamaan, komponen desain, navigasi, autentikasi, dan fitur yang tidak terkait. Jangan melakukan refactor besar tanpa kebutuhan. Jangan hapus fitur produk yang sedang di-hide.

Tahap ini hanya mengimplementasikan:

- Pemilihan customer global GP/GC/BC berdasarkan `member_of`, hierarki, hak akses, dan status yang valid.
- Penyimpanan dan pemulihan customer aktif, sinkron antara Home dan Customer.
- Ekapoin: saldo, rincian perolehan berdasarkan kategori, sumber/cabang perolehan, aktivitas/riwayat, serta loading/error/empty state sesuai scope.
- Fixture JSON, repository dummy dan interface untuk API production; dependency injection dan pengujian.

**Tidak termasuk:** pengembangan halaman Sales Order, Sales Invoice, Payment Entry, piutang, agregator ERP, integrasi backend baru, perubahan schema DB, penukaran poin/redeem baru, voucher, program, promo. Siapkan fondasi untuk tahap berikutnya saja. Jangan memanggil endpoint scope-aware yang belum disediakan backend.

## 2. Kondisi source yang ditemukan

| File/komponen | Kondisi dan tindakan |
|---|---|
| `lib/features/member/domain/entities/active_member_company.dart` | Sudah menyimpan informasi membership, GP, GC, BC; `displayName` berorientasi GC/BC. Pertahankan entity legacy dan tambah model scope eksplisit. |
| `lib/features/member/data/datasources/member_remote_datasource.dart` | Sudah menangani hierarki dan membership; audit sebelum menambah resolver, jangan duplikasi query. |
| `lib/features/member/presentation/cubit/active_company_cubit.dart` | `ActiveCompanyReady` menyimpan `companies`, `activeCompany`, `activeBcid`; `setActiveCompany` menolak pilihan tanpa BCID. Tambahkan dukungan context hierarkis. |
| `lib/features/member/presentation/widgets/company_picker_sheet.dart` | Pemilihan aktif berdasarkan BCID. Ubah menjadi picker hierarkis bersama Home dan Customer. |
| `lib/core/utils/session_manager.dart` | Hive menyimpan `active_branch_customer_id`; tambah penyimpanan scope terikat user dan mode data. |
| `lib/features/home/presentation/pages/home_page.dart` | Membuat `CustomerPointSummaryCubit(LoyaltyService())` sendiri. |
| `lib/features/customer/presentation/pages/customer_page.dart` | Membuat summary Cubit terpisah; audit navigasi dan cache `_lastReadyState`. |
| `lib/features/loyalty/presentation/cubit/customer_point_summary_cubit.dart` | `load(gpid, bcid:)` mensyaratkan keduanya dan menggunakan `getBalance(bcid)`; sudah ada `_requestVersion`. |
| `lib/features/loyalty/presentation/cubit/loyalty_calculation_cubit.dart` | `useDummyData = kDebugMode`, membaca satu ledger dummy statis; mode dummy masih mencoba API ikon kategori. Jalur real mengambil ledger GP dan redemption BC; tidak dapat dianggap sudah scoped GC/BC. |
| `lib/features/loyalty/presentation/cubit/loyalty_point_cubit.dart` | Konstruktor dan metode masih menggunakan BCID; audit seluruh route, reward, history, earning detail. |
| `lib/features/loyalty/data/services/loyalty_service.dart` | `getBalance`, `getEarnings`, `getHistory`, `getRewards`, `redeem` masih BCID; `_post` juga mensyaratkan BCID. Jangan mengubah kontrak live secara sepihak. |
| `lib/core/data/dummy_json_loader.dart` | `object(file)` membaca envelope JSON; gunakan ulang. |
| `lib/core/config/feature_flags.dart` | Sudah ada feature flags dummy promo/artikel. Tambah flag khusus customer context/loyalty yang konsisten. |
| `lib/main.dart` | Provider global ActiveCompanyCubit; listener auth load/reset; listener sync ke `SelectedBranchCubit` berdasarkan `branchId`. Audit agar GP/GC tidak memaksa cabang ERP arbitrer. |
| `lib/injection.dart` | Tempat mendaftarkan repository dan use case. Hindari membuat service/repository baru langsung di widget. |
| `pubspec.yaml` | `data_dummy/` sudah terdaftar sebagai asset. Periksa kembali setelah menambah file. |

Nama path tambahan di bawah merupakan usulan, bukan kewajiban jika pola repo lebih sesuai. Periksa source aktual dan seluruh call-site, termasuk navigasi, deep link, refresh, halaman akun/identitas customer, dan legacy feature.

## 3. Konsep bisnis dan hierarki

- GP (`gpid`): Grup Perusahaan, membawahi beberapa GC.
- GC (`gcid`): Perusahaan, membawahi beberapa BC.
- BC (`bcid`): Branch Customer, customer pada satu cabang ERP. BCID bukan ID cabang ERP (`branch_id`) maupun kode customer ERP (`bc_ref`/`name`).
- Global Customer Context: customer aktif aplikasi, berupa GP/GC/BC. Ekapoin mengikuti scope ini.

```text
Honda Group (GP 1001)                        350
├── Honda Motor PT (GC 2001)                 150
│   ├── Bogor (BC 101)                       100
│   └── Palembang (BC 102)                    50
├── Honda Mobil PT (GC 2002)                  80
│   └── Medan (BC 103)                        80
└── Honda Music PT (GC 2003)                 120
    └── Sidoarjo (BC 104)                    120
```

Saldo pada GP dan GC merupakan agregasi data BC yang unik, bukan saldo terpisah yang diinput manual. Dalam simulasi awal tidak ada redemption/reservasi/expiry sehingga earned = available. Angka/kategori/nama Honda merupakan ilustrasi lokal, bukan data customer nyata.

## 4. Hak akses membership

| Membership aktif | Pilihan yang diizinkan |
|---|---|
| GP 1001 | GP 1001, semua GC turunannya, semua BC turunannya |
| GC 2001 | GC 2001 dan BC 101/102; GP boleh menjadi label hierarki non-selectable saja |
| BC 101 | Hanya BC 101; ancestor boleh menjadi label non-selectable |
| Beberapa membership | Union scope yang sah, dedup berdasarkan `(ref_type, ref_id)` |
| Tidak ada membership | Empty state; jangan mengakses loyalty API atau menampilkan saldo customer lain |

Gunakan status aktif/approved yang sesuai dengan aturan existing `MemberStatusHelper` dan backend. Status sharing/owner tetap mengikuti aturan existing; jangan otomatis memberi hak transaksi/redemption hanya karena bisa melihat scope. Membership revoked, expired, pending, atau inactive tidak memberi akses baru. Pertahankan UX customer registration/pending sesuai implementasi existing, jangan menghapusnya. Jangan naik ke ancestor hanya karena user memiliki akses ke sebuah descendant. Jangan infer akses dari `gpid`/`gcid` yang menempel pada BC. Validate pilihan dari daftar scope sah pada saat load, switch, restore, refresh dan deep link. Backend kelak wajib mengulangi validasi berdasarkan user token, bukan mempercayai daftar BC dari client.

## 5. Model dan state global

Contoh konsep Dart (sesuaikan coding style dan implementasi aktual):

```dart
enum CustomerScopeType { gpid, gcid, bcid }

class CustomerContext extends Equatable {
  final CustomerScopeType refType;
  final int refId;
  final String displayName;
  final int? gpid;
  final int? gcid;
  final int? bcid;
  final int? branchId;
  final String? branchCustomerCode;
  // constructor, serialization, props, validation, copyWith
}
```

Scope identity adalah pasangan `refType` dan `refId`, bukan angka ID saja. GP tidak memiliki GC/BC/branch aktif; GC tidak memiliki BC/branch aktif. BC boleh memiliki referensi parent. Daftar descendant BC berasal dari resolver tree yang tervalidasi, bukan ID palsu atau hardcode. `branchCustomerCode` legacy hanya dipakai bila API existing membutuhkan kode BC string; `refId` adalah ID numerik internal. Jangan substitusi satu sama lain tanpa mapping.

**Satu sumber kebenaran global:** rekomendasi evolusi `ActiveCompanyCubit` yang sudah global menjadi context-aware, tambahkan `activeContext`, `availableContexts` dan tree; jangan menjalankan dua state global yang saling bertentangan. Nama `CustomerContextCubit` boleh dipakai jika melakukan migrasi semua konsumen dengan aman. Pertahankan adapter legacy `activeCompany`/`activeBcid` hanya untuk BC eksplisit yang valid; jangan mengembalikan BC pertama ketika scope GP/GC. Audit semua konsumen untuk menghindari null crash atau request tak sah. Fitur legacy BC-only wajib meminta pilihan BC tersendiri, tampilkan alasan dengan UX yang wajar, atau dipertahankan di mode legacy; tidak boleh diam-diam mengganti global context.

`SessionManager`: simpan key baru berisi user ID (atau identitas sesi yang setara), data mode, `ref_type`, `ref_id`; tidak perlu persist seluruh payload. Migrasi `active_branch_customer_id` hanya bila pilihan BC masih sah untuk user yang sama. Default untuk session tanpa pilihan: pilih scope tertinggi yang diizinkan; jika beberapa scope setingkat, urut stabil berdasarkan nama lalu ID. Pilihan valid terakhir lebih diutamakan. Saat akses dicabut pilih fallback sah; jika tidak ada, clear context dan cache. Logout/pergantian user/mode harus membatalkan request dan membersihkan state/persisted data yang tidak sesuai. Jangan mempertahankan state lama dari user sebelumnya saat load gagal.

`SelectedBranchCubit`/branch directory bukan Customer Context. Ketika scope GP/GC dipilih, jangan memilih ERP cabang pertama secara otomatis atau menyembunyikan branch directory. Untuk BC, pertahankan behavior sinkronisasi yang memang diperlukan; untuk GP/GC, pertahankan cabang direktori yang dipilih user bila valid atau clear hanya link customer-branch sesuai aturan existing. Uji branch picker, daftar sales, dan Home.

## 6. Desain UI dan navigasi

Baca `design.md` dan gunakan widget/warna/font/radius/shadow existing. Tidak perlu redesign total Home. Pertahankan banner, promo, artikel, nav, dan komponen branch directory. Gunakan satu reusable customer picker di Home dan Customer, serta existing dialog/sheet pattern dan SafeArea.

### 6.1 Card customer aktif

| Scope | Judul | Subtitle contoh |
|---|---|---|
| GP | HONDA GROUP | Grup Perusahaan • 3 perusahaan • 4 cabang |
| GC | HONDA MOTOR PT | Perusahaan • 2 cabang |
| BC | HONDA MOTOR PT | Customer aktif • Bogor |

Tombol `Ganti` menggunakan style sekarang. Label UI customer-facing tidak perlu menunjukkan GPID/GCID/BCID. Untuk BC, pastikan kota terlihat sehingga dua BC tidak ambigu. Ekapoin card tetap menonjol dengan saldo `Poin Tersedia`, tombol `Rincian Poin` dan loading placeholder. Jangan tampilkan 0 ketika masih loading/error; 0 hanya untuk response sukses tanpa poin.

### 6.2 Picker hierarki

- Judul `Pilih Customer`, bantuan singkat `Pilih grup, perusahaan, atau cabang`.
- Tree GP → GC → BC, indentation jelas, expand/collapse terpisah dari aksi pilih. Parent selectable jika punya hak, bukan hanya header. Highlight/check pilihan aktif menggunakan scope identity.
- Buka otomatis path customer aktif, search nama grup/perusahaan/kota bila diperlukan; hasil pencarian tetap menjaga ancestor dan permission. Konten scrollable, aman dari system bar. User tanpa akses hanya melihat scope sendiri.
- Tap pilihan valid → commit global state → persist → tutup sheet → trigger refresh saldo dan UI. Jika sama, tidak perlu request ulang. Batal tidak mengubah state. Jangan memanggil API saldo untuk setiap baris picker.

### 6.3 Ekapoin

Home dan Customer menampilkan saldo dari repository/snapshot yang sama. Rincian Poin harus mengikuti scope terpilih, bukan GPID lama atau BC sebelumnya. Pertahankan desain card dan ticket category yang sudah ada, icon mapping/normalisasi lokal dan header existing. Jangan tampilkan label periode/tahun sebagai judul saldo utama; metadata periode dan masa berlaku tetap boleh ditampilkan sesuai desain existing.

- Header nama scope + saldo tersedia; perolehan dan penggunaan dibedakan.
- Perolehan berdasarkan kategori: jumlah earned pada scope, bukan saldo available; kategori drill-down sumber BC dari dataset yang sama. Jika GP, breakdown per GC/BC; GC per BC; BC tidak perlu breakdown hierarki berulang. Tampilkan sumber/cabang perolehan, dan riwayat dengan tanggal, judul, poin, jenis, perusahaan/cabang.
- Gunakan kategori yang sudah ada; fallback icon lokal tanpa HTTP untuk mode dummy. Jangan mengarang omzet/rate pembagi yang tidak ada di fixture; tampilkan field tersebut jika tersedia saja, atau tandai belum tersedia.
- Semua route loyalty yang reachable harus konsisten: summary, detail, history, kategori/source detail, termasuk legacy `LoyaltyPointPage` jika masih dapat dibuka. Navigasi dari scope aktif tidak boleh mengambil detail GP penuh secara tidak sengaja. Gunakan snapshot scope route yang jelas; jika context berubah saat page terbuka, refresh sesuai pilihan terbaru atau tutup page lama dengan aman. Tidak boleh mencampur dua scope.
- Reward/redeem existing: jangan aktifkan transaksi sungguhan di mode dummy. Jika UI masih menampilkan CTA reward, nonaktifkan tindakan yang memerlukan backend dengan pesan singkat; jangan request BC arbitrer. Mode real pertahankan redeem BC existing sesuai hak dan alur existing; tidak menambah redeem GP/GC dalam tahap ini.

## 7. Fixture JSON dan simulasi API

Salin kedua file JSON yang disertakan ke `data_dummy/`. `customer_context.json` adalah file baru. `loyalty_calculation.json` menggantikan **fixture dummy** lama yang bersaldo statis 7850, bukan data produksi. Jangan menimpa perubahan lain di repo tanpa review. Fixture baru mengubah `data.ledger` menjadi `data.calculation` metadata dan `data.activities` menjadi data atomic berbasis BC; migrasikan pembaca lama bersama-sama. JSON adalah data sumber untuk mock repository; response yang dikembalikan repository adalah DTO API yang sama bentuknya dengan remote repository, bukan memaksa raw fixture persis sama dengan response endpoint.

### 7.1 `data_dummy/customer_context.json`

Berisi `data.group_parents` (tree GP/GC/BC), `data.profiles` (membership per skenario test) dan `data.default_profile = gp_owner`. Profile lain: `gc_member`, `bc_member`, `overlapping`, `no_membership`. Profile hanya disediakan pada dev/test; pilih melalui konfigurasi `--dart-define` atau test injection, jangan menambah account switching palsu di production UI.

### 7.2 `data_dummy/loyalty_calculation.json`

Berisi `data.calculation` metadata periode dan aktivitas dengan `id`, `calculation_id`, `gpid`, `gcid`, `bcid`, `bc_ref`, `branch_id`, `type`, `title`, `description`, `point`, `occurred_at`, `category_points`, `category_sources`. `category_sources` adalah detail alokasi kategori pada BC, tidak dijumlahkan kembali ke saldo (hanya breakdown). Fixture tidak menyimpan aggregate saldo hardcode. Tambahkan validasi hubungan IDs dan jumlah kategori terhadap earned. Jangan mengasumsikan source ERP `bc_refs` yang berisi banyak BC otomatis bisa dialokasikan merata.

| Scope | Earned | Redeemed | Reserved | Available | Kawat | Busa | Plastik | Aksesoris |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| GP 1001 | 350 | 0 | 0 | 350 | 160 | 90 | 70 | 30 |
| GC 2001 | 150 | 0 | 0 | 150 | 90 | 40 | 20 | 0 |
| BC 101 | 100 | 0 | 0 | 100 | 60 | 40 | 0 | 0 |
| BC 102 | 50 | 0 | 0 | 50 | 30 | 0 | 20 | 0 |
| GC 2002 / BC 103 | 80 | 0 | 0 | 80 | 0 | 50 | 0 | 30 |
| GC 2003 / BC 104 | 120 | 0 | 0 | 120 | 70 | 0 | 50 | 0 |

Algoritme mock:
1. Resolve allowed scopes berdasarkan profile dan tree.
2. Validate scope request; resolve set BC unik yang memang termasuk scope dan authorized.
3. Filter activity berdasarkan BC set, validasi parent mapping; gunakan satu event per unique ID. Duplicate ID dengan data konflik harus dianggap fixture error, bukan dijumlah dua kali.
4. Untuk fixture awal, sum earned, used, reserved, available = earned - used - reserved (hanya poin eligible). Poin digunakan/reserved adalah magnitude positif. Penukaran approved tidak boleh juga dihitung sebagai pending reserve; cancellation/release tidak mengurangi available. Untuk test expiry, pisahkan eligible vs historical earned dan jangan mengurangi expiry dua kali. Jangan menutupi saldo negatif karena fixture invalid dengan clamp diam-diam.
5. Group earned by kategori dan group per BC/GC; history descending `occurred_at`, tie-break ID; paginate bila dibutuhkan, hitung summary dari seluruh scope bukan halaman pertama.
6. Bentuk DTO yang sama untuk semua consumers. `LoyaltyLedger` scoped sintetis jika UI existing memerlukannya; `earned_point` dihitung bukan menyalin saldo GP. `LoyaltyBalance` mempertahankan field `total_point`, `redeemed_point`, `reserved_point`, `available_point`, `buckets` sesuai parser existing; gunakan bucket scoped, jangan mengarang ID backend untuk dipakai pada write.

### 7.3 Repository dan DI

```text
Home / Customer / Rincian Poin
  → ActiveCompanyCubit (Customer Context global)
  → Loyalty read Cubit(s) / scoped snapshot state
  → EkapoinRepository (typed request/response)
      ├─ DummyEkapoinRepository → DummyJsonLoader → filter/aggregate
      └─ RemoteEkapoinRepository → HTTP (kontrak future; belum diaktifkan)
```

Tambahkan abstraction `CustomerContextRepository` untuk hierarchy/membership dan `EkapoinRepository` untuk `getBalance(scope)`, `getDetails(scope)`, `getHistory(scope, page/limit)`, `getCategorySources(scope, category, ...)` atau satu `getSnapshot(scope)` dan paginated details jika lebih tepat. Reuse existing DTO/models bila compatible. DTO harus membawa scope identity dan metadata freshness/error; pisahkan domain, datasource, repository, presentation. Gunakan DI di `lib/injection.dart`. Satu scoped read store/repository cache dapat melayani summary Home dan Customer; jangan hitung agregasi masing-masing widget atau melakukan request berulang saat build. Dummy dan remote memproduksi model read yang sama, bukan if dummy pada UI.

Mode data:
- Flag eksplisit, misal `EKAPLUS_CUSTOMER_CONTEXT_DEMO=true` dari `--dart-define`, dibatasi build debug/dev non-production (`kDebugMode` atau flavor dev yang terverifikasi). Default false. Jangan hanya `kDebugMode` otomatis; jangan mengandalkan flag dari server/customer. Production harus fail closed dan tetap memakai mode legacy yang sudah berfungsi sampai API baru tersedia.
- `EKAPLUS_CUSTOMER_CONTEXT_PROFILE=gp_owner` default khusus demo; test dapat inject profile lain. Demo membership sepenuhnya lokal, hanya pada session dev yang sudah login/diotorisasi untuk demo atau harness test. Jangan memalsukan token, mengganti autentikasi, memakai fixture sebagai bukti hak akses real, atau mengirim ID dummy ke API. Jangan menampilkan dummy pada guest atau user production. Tampilkan penanda `Data simulasi` pada dev build.
- Aktifkan customer picker hierarkis dan scoped read secara atomik; jangan mencampur membership real dengan poin dummy atau scope dummy dengan service live. Mode real existing tetap berjalan BC-only sampai remote scoped siap. Audit existing `LoyaltyCalculationCubit.useDummyData = kDebugMode` agar tidak menimbulkan mismatch. Isolasi panggilan icon, source detail, rewards, dan customer lookup di area fitur dummy; layanan lain yang tidak terkait boleh tetap real, tetapi tidak boleh menerima ID/kode dummy. Jika perlu, nonaktifkan navigasi legacy BC-only dalam demo dengan pesan yang jelas.
- Untuk production release, flag demo tidak boleh efektif. Pastikan aset fixture tidak mengandung PII/credential. Tidak ada network request membership/loyalty pada jalur simulasi ini. Jangan melakukan fallback dummy saat API live gagal.

Contoh menjalankan (sesuaikan flavor existing):

```bash
flutter run --dart-define=EKAPLUS_CUSTOMER_CONTEXT_DEMO=true \
  --dart-define=EKAPLUS_CUSTOMER_CONTEXT_PROFILE=gp_owner
```

## 8. Kontrak API future (usulan, belum tersedia)

Existing method `POST /api/resource/loyalty_redemption/method/get_balance` sekarang mengirim `bcid`. Jangan merusak caller existing atau menganggap endpoint sudah menerima `ref_type` dan `ref_id`. Sepakati kontrak dengan backend sebelum aktivasi. Usulan perluasan request:

```json
{"ref_type":"gcid","ref_id":2001}
```

Contoh response balance GC (envelope ilustratif; samakan dengan parser final backend):

```json
{
  "data": {
    "customer_context": {"ref_type":"gcid","ref_id":2001,"display_name":"Honda Motor PT"},
    "total_point":150,
    "redeemed_point":0,
    "reserved_point":0,
    "available_point":150,
    "customer_breakdown":[
      {"bcid":101,"branch_city":"Bogor","available_point":100},
      {"bcid":102,"branch_city":"Palembang","available_point":50}
    ]
  }
}
```

Contoh ini tidak menampilkan `buckets`; implementasi DTO tetap harus memenuhi field existing yang dibutuhkan parser, termasuk bucket bila tersedia. Usulan kontrak detail (`loyalty_calculation/method/get_customer_point_detail`) dan history (`loyalty_redemption/method/get_history`) memakai scope yang sama, dengan paging/sort stabil dan response identitas scope. Endpoint hierarchy harus mengembalikan hanya pilihan/descendant yang boleh dilihat user, termasuk data ancestor untuk presentasi bila perlu. Backend resolve scope sendiri dan enforce authorization pada setiap request. Hindari client fan-out ke setiap BC untuk menghitung saldo jika backend sudah memiliki agregasi.

**Blocker backend yang harus dikonfirmasi:** ledger sekarang digunakan berdasarkan GPID, sementara balance existing BCID. Apakah saldo benar-benar dialokasikan sampai BC atau merupakan pool bersama GP? Agar available GP/GC/BC bisa dijumlahkan sesuai contoh Honda, earning, redemption, reserve, expiry, dan adjustment harus mempunyai alokasi BC yang konsisten dan bisa diaudit. Jika pool GP tidak dialokasikan, jangan menyajikan available GC/BC yang dikarang; tampilkan hanya perolehan scoped dan saldo pool yang berlabel jelas, atau tunggu keputusan backend. Jangan mengubah aturan redemption pada tahap ini. Fixture mengasumsikan alokasi BC; asumsi ini bukan bukti model backend saat ini.

## 9. Flow runtime

```text
Login real pada lingkungan demo / auth existing pada production
  → Load membership dan resolve allowed context
  → Restore pilihan valid atau pilih default tertinggi
  → Publish context ke state global
  → Home & Customer render nama scope dan load saldo scoped
  → Tap Ganti → pilih GP/GC/BC → validate → persist → publish
  → Clear/invalidate data scope lama → fetch/derive snapshot scope baru
  → Tap Rincian Poin → detail/kategori/history untuk scope yang sama
  → Pull-to-refresh → revalidate access + reload snapshot
  → Logout/change user → invalidate request, state, cache, session keys
```

Handle loading, success, zero, error/retry, no membership. Gunakan request version/token yang sudah ada (`_requestVersion`, `_calculationRequestVersion`) atau mekanisme setara pada setiap async load. Key cache minimal user/mode/refType/refId; clear saat auth/access berubah. Jangan menampilkan saldo dari customer lama ketika scope berubah. Data lama hanya boleh dipertahankan pada refresh scope dan user yang sama, dengan state stale yang jelas. Guard `isClosed`, batalkan atau abaikan request lama. Jangan melakukan `load` berulang di `build`; trigger via listener/state change dan refresh. Handle perubahan scope saat request detail/history masih berlangsung. Untuk pagination reset page dan daftar saat scope berganti.

## 10. Fondasi transaksi ke depan — dokumentasi saja

Konsep **Summary First, Detail on Demand** karena sekitar 15 ERP cabang berdiri sendiri. Jangan implementasi fitur transaksi baru pada PR ini.

| Fitur | GP | GC | BC |
|---|---|---|---|
| Ekapoin | Summary + detail | Summary + detail | Summary + detail |
| Dashboard transaksi/piutang | Summary | Summary | Summary |
| Daftar/detail SO, SI, item dalam proses, pembayaran | Wajib pilih GC/BC | GC atau BC turunan | BC |

Global Customer Context tetap GP/GC/BC. Transaction Scope terpisah dan bersifat lokal di halaman transaksi; hanya GC/BC yang diizinkan dan berada di bawah context global. Jika global GP, tampilkan ringkasan grup (total piutang, belum/lewat jatuh tempo, pesanan berjalan, invoice belum lunas, dsb). Sebelum membuka daftar transaksi, pilih GC/BC. Jika global GC, dapat langsung melihat GC atau mempersempit ke BC; jika BC, gunakan BC. Memilih transaction scope tidak mengubah global context/Ekapoin. Jika scope global berubah atau user kehilangan akses, reset scope transaksi. Contoh: global Honda Group, transaksi Bogor → saat kembali Home saldo masih 350.

Backend ideal: incremental sync dari ERP ke read model EKAPLUS (SO berjalan dan histori selesai 6 bulan; SI outstanding tanpa batas umur dan lunas 6 bulan; item outstanding, pembayaran 6 bulan; mapping customer dan summary). Jadwal awal usulan 5–15 menit, tune berdasarkan load; rekonsiliasi status/delete/cancel dan watermark. Summary dari snapshot yang sama, bukan fan-out ERP setiap user membuka page; data freshness/partial sync ditampilkan, bukan menganggap ERP offline punya saldo 0. Detail GC tetap dapat mencakup banyak ERP; read model tetap dibutuhkan. Endpoint summary menerima GP/GC/BC; daftar transaksi menerima GC/BC dan pagination; backend menolak GP untuk daftar serta validate scope global bila disertakan. Identitas dokumen unik `(branch_id, doctype, document_name)` karena nomor bisa sama antar ERP. ERP tetap source of truth. Jangan expose token ERP ke mobile.

Nantinya gunakan fixture customer yang sama untuk data transaksi dan summary yang diturunkan darinya. Folder existing sudah punya `report_sales.json`, `report_invoice.json`, `report_payment.json`, `report_receivable.json` dan `report_product.json`; jangan ubah schema/nama sekarang. Tahap berikutnya boleh menambah fixture `customer_transaction_summary.json` serta dataset transaksi sesuai kontrak backend, tanpa menduplikasi angka manual. Jangan implementasikan worker/endpoint transaksi sekarang.

## 11. Urutan implementasi

1. Audit source dan design, seluruh consumer BCID dan routes loyalty; catat compatibility plan.
2. Tambah model scope, tree resolver, membership permission filter, fixture dan unit tests.
3. Tambah data-mode guard dan repository dummy/abstraction, DI; migrasikan legacy reader fixture; pastikan scope future belum dikirim ke endpoint live.
4. Evolusi state global dan session persistence; lifecycle auth, branch directory compatibility, migration legacy BC.
5. Update picker dan customer card Home/Customer sesuai design; handle nonselectable ancestors dan no membership.
6. Migrasi summary dan seluruh reachable read-only Ekapoin detail/history/source ke repository yang sama. Guard real writes dan legacy features saat demo.
7. Tambah tests, jalankan format/analyze/test, smoke test flow demo dan legacy; perbaiki error yang diperkenalkan. Jangan menyembunyikan error dengan ignore lint global.
8. Laporkan file ditambah/diubah, cara menjalankan, hasil pengujian, blocker backend dan sisa risiko. Jangan mengklaim berhasil jika command tidak bisa dijalankan.

## 12. Acceptance criteria / test matrix

| ID | Skenario | Expected |
|---|---|---|
| T01 | GP owner, sesi fresh | 8 pilihan sah, default GP, saldo 350 |
| T02 | Pilih GC 2001 | Home/Customer/detail 150, kategori 90/40/20/0, hanya aktivitas BC 101/102 |
| T03 | Pilih BC 101 → 102 | 100 → 50, detail dan history sesuai; tidak ada data lama |
| T04 | Pilih GC 2002/BC 103, GC 2003/BC 104 | 80/80 dan 120/120 |
| T05 | GP detail | 350, kategori 160/90/70/30, 4 aktivitas earned, breakdown GC 150/80/120 |
| T06 | `gc_member` | 3 pilihan: GC 2001, BC 101/102; tidak boleh mengakses GP/sibling melalui direct repository call |
| T07 | `bc_member` | Hanya BC 101, saldo 100; parent bukan opsi selectable |
| T08 | `overlapping` | 8 pilihan unik, GP 350 bukan 600; tidak double-count |
| T09 | `no_membership` | Empty state, tanpa request loyalty dan tanpa cache user sebelumnya |
| T10 | Simpan GC, restart/reopen | Restore GC jika valid, saldo tetap 150 |
| T11 | Membership revoked/invalid stored scope | Fallback authorized atau clear, tidak menampilkan data lama |
| T12 | Switch GP → GC → BC cepat, response tertunda | Response scope lama diabaikan; final 100 jika BC 101 |
| T13 | Logout/change user saat fetch | Request lama tidak menimpa state user baru |
| T14 | Tambahkan event `used` 20 BC 101 dalam test fixture (bukan default) | BC 80, GC 130, GP 330, earned category tetap 350 GP |
| T15 | Tambahkan event `reserved` 10 BC 101 dalam test terpisah | BC 90, GC 140, GP 340; tidak dianggap earned atau used |
| T16 | BC valid tanpa aktivitas dalam test terpisah | Sukses saldo 0, empty state detail/riwayat |
| T17 | JSON invalid/loader failure | Error + retry, tidak fallback saldo customer lain |
| T18 | Pull-to-refresh berulang | Tidak duplikasi activity; satu snapshot konsisten |
| T19 | Demo mode | Tidak ada HTTP membership/loyalty/read source/redeem; marker demo tampil |
| T20 | Production/flag off | Tidak menampilkan data Honda; alur BC existing berjalan tanpa request scoped yang belum didukung |
| T21 | Pilih GP/GC, buka legacy BC-only | Tidak auto-pilih BC pertama, tidak mengirim dummy ID; prompt/guard yang jelas |
| T22 | Cabang direktori dan Home lain | Tidak crash atau berubah sembarangan ketika scope GP/GC dipilih |
| T23 | Category source & history pagination | Seluruh record hanya pada scope, total tidak dihitung dari page pertama |
| T24 | Duplikat ID aktivitas dan invalid mapping dalam test | Dedup identik / error konflik; parent ID tidak bocor ke sibling |
| T25 | Data demo dan real bergantian | Cache/session key tidak tercampur; no dummy fallback dari real error |

Minimal unit tests: resolver scope, permission, dedup, aggregate, DTO mapping, persist/restore, stale responses. Widget/BLoC tests: picker, Home/Customer sync, rincian scoped, error/empty. Integration/smoke test jika environment memungkinkan. Jalankan `dart format` pada file yang berubah, `flutter analyze`, `flutter test`; catat baseline issue vs issue baru. Uji ukuran layar kecil/SafeArea, theme sesuai `design.md`, tanpa mengubah bottom nav.

## 13. Definition of Done

- User demo GP dapat memilih semua level, saldo dan rincian sesuai tabel, Home/Customer selalu sinkron.
- Dummy berasal dari dua JSON, tidak ada hardcode Honda/350/150 dalam UI produksi; satu sumber data untuk summary dan detail.
- Membership scoped aman, persistence per user, no stale data leakage, no request live dari jalur dummy.
- Fitur existing dan desain tetap konsisten; route BC-only tidak menerima scope yang salah; production tidak berubah perilaku sampai backend siap.
- Tidak ada pekerjaan Sales Order/Sales Invoice baru atau redeem baru dalam PR ini.
- Codex melaporkan perubahan, tests yang lulus/gagal/tidak dijalankan, dan keputusan compatibility. Backend contract dan aturan alokasi saldo masih usulan, tidak diklaim telah tersedia.
