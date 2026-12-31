# EkaPlus — Motion & Transition System

## 1. Objective

Meningkatkan kualitas pengalaman pengguna EkaPlus melalui animasi dan transisi yang smooth, natural, konsisten, modern, dan profesional. Motion harus membantu pengguna memahami perubahan konteks, bukan sekadar dekorasi.

Implementasi dilakukan pada tahap Application Experience & Polish setelah fitur utama stabil. Jangan mengubah business logic, API, kontrak data, Cubit/BLoC, atau alur bisnis untuk kepentingan animasi.

## 2. Dependencies

Gunakan:

```bash
flutter pub add flutter_animate
flutter pub add animations
```

- `flutter_animate`: animasi widget dan micro-interaction.
- `animations`: Material Motion (Shared Axis, Fade Through, Container Transform).
- Flutter native: Hero, AnimatedSwitcher, AnimatedContainer, AnimatedSize, PageRouteBuilder, serta mekanisme navigasi yang sudah digunakan proyek.

Periksa kompatibilitas Flutter SDK dan dependency terlebih dahulu. Jangan menambahkan package lain tanpa alasan teknis yang jelas. Rive dan Lottie tidak diperlukan untuk scope awal.

## 3. Mandatory audit before implementation

1. Periksa pubspec.yaml, routing, navigation stack, nested navigator, bottom navigation, shared widgets, theme, dan state management.
2. Inventarisasi seluruh halaman dan transisi yang sudah ada.
3. Identifikasi komponen yang dapat menggunakan motion secara global tanpa duplikasi.
4. Periksa perilaku Android back/predictive back, iOS swipe-back, deep link, dan pemulihan state.
5. Susun mapping transisi berdasarkan alur navigasi aktual sebelum melakukan perubahan.

Pertahankan router yang ada; jangan migrasi ke go_router atau mengganti arsitektur hanya untuk animasi. Laporkan temuan dan rencana implementasi terlebih dahulu.

## 4. Architecture

Struktur usulan, sesuaikan dengan konvensi repository:

```text
lib/core/motion/
  app_motion.dart
  app_motion_tokens.dart
  app_page_transitions.dart
  app_motion_widgets.dart
```

- `app_motion.dart`: public exports dan akses motion policy.
- `app_motion_tokens.dart`: duration, curve, distance, scale.
- `app_page_transitions.dart`: integrasi route dan transition builders.
- `app_motion_widgets.dart`: reusable widget animation jika dibutuhkan.

Integrasikan reduced-motion policy melalui MediaQuery.disableAnimationsOf(context) atau API yang kompatibel dengan SDK proyek. Hindari singleton yang menyimpan BuildContext. Jangan membuat abstraction yang tidak digunakan.

## 5. Motion tokens

| Token | Default | Usage |
|---|---:|---|
| instant | 0 ms | Reduced motion |
| fast | 120 ms | Press feedback |
| short | 180 ms | State change, dialog |
| normal | 240 ms | Fade, tab content |
| page | 280 ms | Hierarchical navigation |
| emphasis | 350 ms | Container transform |

Gunakan curve easeOutCubic untuk entrance custom dan easeInCubic untuk exit custom. Untuk Material Motion, pertahankan kurva bawaan package jika sesuai. Reverse transition sekitar 200–250 ms untuk custom route; jangan memaksakan token pada native gesture-driven transitions.

Widget entrance displacement: 8–16 logical pixels. Press scale opsional: 0.98–1.00. Nilai ini merupakan baseline desain, bukan aturan mutlak.

## 6. Transition mapping

| Context | Transition | Guidance |
|---|---|---|
| Dashboard ke modul | Native route / Shared Axis horizontal | Pertahankan native back gesture |
| List pesanan ke detail | Native route / subtle slide + fade | Konsisten pada seluruh detail transaksi |
| List tagihan ke detail | Sama dengan pesanan | Jangan membuat pola khusus per modul |
| List promo ke detail | Container Transform (OpenContainer) jika sesuai | Gunakan native route jika card/gesture tidak kompatibel |
| Gambar promo ke fullscreen | Hero | Tag unik, placeholder stabil |
| Bottom navigation | Fade Through / subtle fade | Pertahankan state, scroll, dan navigator tiap tab |
| Tab dalam halaman | Fade Through / native tab animation | Hindari animasi ganda |
| Filter / pilih perusahaan | Native modal bottom sheet | Slide up bawaan Flutter |
| Dialog | Native dialog / subtle fade + scale | Pertahankan focus dan semantics |
| Loading ke content | Subtle fade / AnimatedSwitcher | Jangan menunda konten yang sudah tersedia |
| Expand/collapse | AnimatedSize | Hindari layout shift yang tidak perlu |
| Success/error feedback | Subtle fade atau native snackbar | Jangan menghambat interaksi |

Gunakan satu pola untuk konteks navigasi yang sama. Jangan menambahkan transition kedua di dalam halaman apabila route sudah memberikan motion yang cukup. Reverse animation harus natural dan tidak mengganggu gesture.

## 7. Widget motion rules

- Animasi entrance hanya pada momen yang bermakna, bukan setiap rebuild Cubit/BLoC.
- Jangan menganimasikan semua row ketika scroll, pagination, refresh, atau filter.
- Pertahankan stable keys, scroll position, input focus, dan form values.
- Gunakan stagger hanya untuk kelompok kecil pada initial entrance jika memang membantu.
- Skeleton harus mengikuti ukuran layout final; hindari shimmer berlebihan atau animasi tanpa batas yang tidak diperlukan.
- Gunakan feedback tombol bawaan Material terlebih dahulu. Jangan membuat tap delay.
- Haptic feedback bersifat opsional dan hanya untuk aksi yang bermakna; jangan menambahkan pada setiap tap.
- Hindari bounce, rotasi, zoom besar, parallax berlebihan, dan animasi dekoratif yang menghambat pekerjaan pengguna.

Contoh reusable entrance (sesuaikan dengan versi SDK/package):

```dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

Widget motionEntrance(BuildContext context, Widget child) {
  if (MediaQuery.disableAnimationsOf(context)) return child;

  return child
      .animate()
      .fadeIn(duration: 240.ms, curve: Curves.easeOutCubic)
      .moveY(begin: 12, end: 0, duration: 240.ms,
          curve: Curves.easeOutCubic);
}
```

Contoh bukan instruksi untuk membungkus seluruh widget. Gunakan pada subtree yang stabil dan pindahkan nilai duration/curve ke motion tokens pada implementasi final.

## 8. Accessibility and platform behavior

- Hormati reduced motion; hilangkan motion non-esensial atau gunakan perubahan instan.
- Pertahankan semantics, screen reader, focus order, dan touch targets.
- Jangan mengandalkan animasi sebagai satu-satunya indikator status.
- Jangan mengorbankan Android predictive back atau iOS interactive swipe-back demi custom transition. Jika tidak kompatibel, prioritaskan native route.
- Pastikan dialog dan bottom sheet tetap dapat ditutup sesuai perilaku yang sudah ada.

## 9. Performance requirements

- Target rendering mengikuti refresh rate perangkat; pada 60 Hz, frame budget sekitar 16.7 ms.
- Profiling menggunakan Flutter DevTools dalam profile mode pada perangkat fisik, termasuk Android spesifikasi rendah.
- Periksa UI/raster frame time, jank, image decoding, memory, dan unnecessary rebuilds.
- Hindari animasi blur, shadow, clipping, dan opacity pada subtree besar jika terbukti mahal.
- Dispose AnimationController jika menggunakan controller manual.
- Jangan menambah delay buatan pada navigation, API request, atau loading.
- Bandingkan performa sebelum dan sesudah; laporkan hasil aktual, bukan asumsi FPS.

## 10. Implementation phases

### Phase A — Audit and baseline
- Inventarisasi routes, shared components, dan existing animations.
- Catat baseline performa dan masalah gesture.
- Finalisasi transition mapping berdasarkan source code.

### Phase B — Motion foundation
- Tambahkan dependency yang kompatibel.
- Buat motion tokens dan reduced-motion policy.
- Integrasikan reusable route transition dengan router yang ada.

### Phase C — Pilot implementation
- Terapkan pada satu alur transaksi, misalnya list pesanan ke detail.
- Uji navigation, back gesture, rapid tap, loading, error, dan rebuild.
- Review visual dan performa sebelum rollout.

### Phase D — Global rollout
- Terapkan pola yang disetujui pada seluruh modul relevan.
- Tambahkan motion pada promo, tab, bottom sheet, dan state changes secara selektif.
- Hapus duplikasi animasi jika ditemukan.

### Phase E — QA and final polish
- Jalankan flutter analyze dan flutter test.
- Jalankan build target yang didukung proyek.
- Uji perangkat Android dan iOS yang tersedia, light/dark mode, reduced motion, deep link, back gesture, scroll restoration, dan navigasi cepat.
- Lakukan regression test seluruh fitur yang terdampak.

## 11. Acceptance criteria

- [ ] Motion tokens terpusat dan konsisten.
- [ ] Transisi diterapkan berdasarkan konteks navigasi, bukan dekorasi.
- [ ] Tidak ada perubahan business logic, API, atau state management yang tidak diperlukan.
- [ ] Tidak ada animasi ganda, flicker, tap delay, atau entrance berulang akibat rebuild.
- [ ] State tab, scroll, form, dan navigation stack tetap terjaga.
- [ ] Native back behavior dan deep link tidak mengalami regresi.
- [ ] Reduced motion berfungsi.
- [ ] Light/dark mode tidak mengalami flash warna saat transisi.
- [ ] Profiling tidak menunjukkan regresi performa material pada alur yang diuji.
- [ ] Analyze, test, dan build yang dijalankan berhasil; keterbatasan pengujian dilaporkan.

## 12. Instructions for Codex

Jangan langsung mengubah semua halaman. Mulai dengan audit dan proposal mapping, kemudian implementasikan foundation dan pilot. Lanjutkan rollout setelah pilot disetujui. Gunakan shared components yang sudah ada dan pertahankan konvensi kode proyek. Jangan melakukan refactor unrelated.

Pada setiap phase, laporkan:
- Temuan dan keputusan desain/teknis.
- File yang dibuat atau diubah.
- Transisi yang diterapkan dan alasan pemilihannya.
- Hasil analyze, test, build, dan profiling yang benar-benar dijalankan.
- Risiko, keterbatasan, dan pekerjaan yang belum selesai.

Jangan menyatakan phase selesai jika acceptance criteria belum terpenuhi atau pengujian yang diperlukan belum dilakukan.

## 13. Scope note

Dokumen ini adalah spesifikasi awal berdasarkan kebutuhan EkaPlus, bukan hasil audit repository. Struktur folder, routing integration, durasi, dan mapping merupakan usulan yang harus diverifikasi terhadap source code aktual. Prioritaskan pengalaman yang cepat, konsisten, dan stabil daripada jumlah animasi.
