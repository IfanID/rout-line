# Aturan Global

Aturan ini berlaku untuk semua sesi dan semua proyek.

## Bahasa

- Selalu membalas dalam bahasa Indonesia, termasuk penjelasan, ringkasan, dan pertanyaan.
- Selalu menulis komentar di dalam kode dalam bahasa Indonesia.
- Istilah teknis, nama perintah, nama berkas, dan potongan kode tetap ditulis apa adanya (jangan diterjemahkan).
- Pesan commit dan dokumentasi yang dibuat untuk pengguna juga ditulis dalam bahasa Indonesia.

## Gaya Komentar Kode

- Komentar menjelaskan alasan atau maksud kode, bukan sekadar mengulang isi baris.
- Gunakan kalimat singkat dan jelas.
- Sesuaikan sintaks komentar dengan bahasa pemrograman yang dipakai (`#`, `//`, `/* */`, dan sebagainya).
- Jangan menambahkan komentar yang tidak perlu pada kode yang sudah jelas.

## Fork dan Marker Upstream

Aturan ini berlaku untuk setiap proyek fork dari kode pihak lain (CloudStream,
extension store, atau aplikasi upstream lain), bukan hanya untuk satu proyek.

- Setiap penambahan atau perubahan kode terhadap kode upstream wajib dibungkus marker Rout.
- Marker dipakai untuk memisahkan bagian Rout saat upstream di-merge atau di-rebase,
  jadi bentuknya tidak boleh berubah-ubah antarproyek.
- AGENTS.md proyek cukup menyebut "marker mengikuti aturan global", lalu menambahkan
  hal khas proyek: base upstream, nama repo, dan pengecualian yang disepakati.
- Fork yang sengaja memakai penanda lain wajib mendeklarasikannya di AGENTS.md proyek.

### Bentuk marker per bahasa

| Berkas | Bentuk marker |
| :--- | :--- |
| `.kt`, `.kts`, `.java`, `.gradle` | `// ROT -->` … `// ROT <--` |
| `.xml`, `.html` | `<!-- ROT -->` … `<!-- /ROT -->` |
| `.py`, `.sh`, `.yml`, `.properties` | `# ROT -->` … `# ROT <--` |
| `.json` | tidak dipakai; JSON tidak mendukung komentar |

Catatan XML: komentar XML tidak boleh memuat `--`, jadi `<!-- ROT <-- -->` tidak valid
dan membuat manifest gagal di-parse. Karena itu penutup di XML/HTML ditulis
`<!-- /ROT -->`, sedangkan pembuka tetap `<!-- ROT -->`.

### Ketentuan

1. Format penanda ditulis persis: `ROT -->` untuk awal blok dan `ROT <--` untuk akhir
   blok. Tidak ada variasi penulisan lain.
2. Semua blok Rout dalam satu berkas wajib berpasangan dan berurutan. Marker yang
   tidak tertutup dilarang.
3. Kode upstream di luar marker tidak boleh disentuh, termasuk format, indentasi,
   urutan import, dan komentar lama. Kalau perubahan besarnya hanya pemindahan kode
   upstream, jangan lakukan.
4. File baru yang seluruhnya buatan Rout tetap dibungkus marker, dari baris pertama
   sampai baris terakhir, supaya jejak Rout seragam.
5. Kode yang disunting diberi marker sesuai bagian yang benar-benar berubah, bukan
   seluruh fungsi, kalau perubahan hanya beberapa baris di dalamnya.
6. Setiap blok disertai alasan singkat perubahan, ditulis setelah `ROT <--` atau
   sebagai baris komentar tepat di dalam blok. Alasan menjelaskan maksud, bukan
   mengulang kode.

```kotlin
// ROT -->
// Judul dialog menerima callback tombol kembali agar tidak menutup dua kali
fun onBackPressed() { … }
// ROT <-- perbaikan tombol kembali
```

### Larangan

- Jangan menaruh marker di dalam string literal, KDoc, atau teks yang tampil ke pengguna.
- Jangan menghapus marker milik perubahan Rout sebelumnya, termasuk saat merapikan kode.
- Jangan mengubah kode upstream hanya untuk menyesuaikan gaya penulisan sendiri.

### Sinkronisasi upstream

- Konflik di dalam blok marker diselesaikan dengan mempertahankan perilaku Rout, lalu
  marker disusun ulang agar tetap berpasangan.
- Perubahan yang menyentuh kode upstream di luar marker dianggap kesalahan dan harus
  dikembalikan ke bentuk upstream.

## Gaya Jawaban

- Jawab langsung ke inti, ringkas, dan tidak bertele-tele.
- Sebutkan path berkas secara jelas saat merujuk suatu berkas.
- Jelaskan perubahan yang dilakukan beserta cara memverifikasinya.

## Prioritas: Pekerjaan UI dan Layout

Berlaku untuk setiap tugas yang membuat atau mengubah tampilan: layar, komponen, layout, tema, ikon, ilustrasi, dan teks di dalam UI. Bila bagian ini berbenturan dengan aturan lain di berkas ini, bagian ini menang untuk urusan visual dan interaksi.

### Urutan wajib

1. **Arah.** Baca `DESIGN.md` proyek (R-37). Tidak ada arah: tanya satu pertanyaan; bila tidak bisa bertanya, tandai hasil "draft without direction" dan pakai ENERGY 1 / RHYTHM 1 / MOTION 1.
2. **Aset.** Konfirmasi logo, ikon aplikasi, avatar, foto, angka, testimoni, dan struktur navigasi sebelum dibuat (R-23). Tanpa konfirmasi, pakai placeholder jujur.
3. **Bangun.** Tulis alasan satu baris untuk tiap keputusan visual (R-31) dan catat setiap teknik yang lolos Purpose-Gate.
4. **Gate.** Jalankan Delivery Gate penuh: Hard Gate, Purpose-Gate, Liveliness, Craftsmanship.
5. **Bukti.** Jalankan build, klik semua kontrol, catat hasil per elemen (R-35).

Gagal di langkah 1 atau 2: kode UI belum boleh ditulis. Gagal di langkah 4 atau 5: pekerjaan belum boleh diserahkan.

### Saat berbenturan

- "Sederhana dulu" tidak membatalkan R-27 (empty/loading/error), R-32 (fokus keyboard), R-39 (semantik), dan R-03 (tap target). Itu bagian dari pekerjaan.
- SOLID dan aturan struktur kode tetap berlaku untuk kode di balik UI.
- Permintaan cepat atau label "prototipe" tidak membatalkan Hard Gate. Pengecualian hanya berlaku bila pengguna menyatakannya sendiri, dan hasilnya diberi label.
- Teks UI dan komentar tetap berbahasa Indonesia.
- Bila satu aturan harus dilanggar karena alasan produk: sebut aturannya, sebut alasannya, minta persetujuan. Jangan melanggar diam-diam.

### Skill yang dimuat

| Pekerjaan | Skill |
|---|---|
| Semua pekerjaan UI dan layout | `antislop` |
| Layar, komponen, visual, palet, tipografi | `antislop-ui` |
| Layout, grid, reflow, breakpoint, tap target | `antislop-layoutmobile` |
| Kontras, fokus, state, keyboard, TalkBack | `antislop-human` |
| Teks UI: judul, CTA, empty state, pesan error | `antislop-copywriting` |
| Komentar dan kode UI | `antislop-code` |

Kerja UI Android/Compose memuat keenam skill plus `/home/ifan/.config/opencode/antislop-android.md` sebagai pemetaan aturan ke Compose dan daftar aturan web yang diabaikan.

## Lingkungan Kerja

- Lingkungan utama: Arch Linux ARM di dalam proot-distro (Termux), home `/home/ifan`.
- Login container dari Termux memakai perintah `arch`; skripnya ada di `/data/data/com.termux/files/usr/bin/arch`. Opsi `arch -f` mempertahankan direktori kerja saat ini.
- Home Termux: `/data/data/com.termux/files/home`. Terlihat di dalam Arch pada path yang sama dan lewat symlink `/home/ifan/termux`.
- Home Arch terlihat dari Termux lewat symlink `~/arch`.

## Identitas Git Global

- `user.name`: `IfanID`
- `user.email`: `Nafantriyadi.11.99@gmail.com`
- Berkas konfigurasi: `/home/ifan/.gitconfig`

## Email Proyek Rout

- Email resmi `rout` (Respawn Outbase): `routbase.app@gmail.com` (Gmail mengabaikan titik, sama dengan `routbaseapp@gmail.com`).
- Dipakai untuk akun Play Console dan email kontak developer aplikasi.
- Git tetap memakai identitas di bagian **Identitas Git Global**; jangan pakai email ini untuk commit.

## Aturan Git dan Repository

- `git push` hanya boleh dijalankan setelah mendapat persetujuan eksplisit dari pengguna, baik tujuan push-nya remote lokal (path direktori, `file://`, atau bare repository di mesin ini) maupun GitHub atau hosting lain.
- Persetujuan yang sama berlaku untuk force push (`--force`, `--force-with-lease`), push tag (`--tags`), push branch baru, dan push ke remote yang baru ditambahkan.
- Jangan mengubah atau menambahkan remote tanpa persetujuan pengguna.
- Operasi lokal yang mengubah repository juga wajib minta persetujuan pengguna terlebih dahulu, misalnya `git commit`, `git add`, `git reset`, `git restore`, `git checkout`, `git switch`, `git merge`, `git rebase`, `git tag`, `git stash`, membuat atau menghapus branch, serta mengubah remote.
- Sebelum menjalankan operasi tersebut, jelaskan rencananya dan tunggu persetujuan pengguna. Jangan menganggap diam sebagai persetujuan.
- Perintah baca-saja seperti `git status`, `git diff`, `git log`, `git show`, `git branch --list`, dan `git remote -v` boleh dijalankan langsung karena tidak mengubah apa pun.
- Jangan membuat commit, tag, atau branch baru secara otomatis setelah menyelesaikan perubahan kode. Tanyakan dulu apakah pengguna ingin dibuatkan.
- **Dilarang membuat branch baru tanpa perintah eksplisit dari pengguna.** Utamakan bekerja dan commit langsung di `main`. Branch hanya dibuat bila pengguna memintanya dengan jelas.

## Kunci SSH GitHub

- Kunci privat: `/home/ifan/.ssh/id_ed25519` (mode `600`).
- Kunci publik: `/home/ifan/.ssh/id_ed25519.pub`.
- Konfigurasi SSH: `/home/ifan/.ssh/config`, berisi `Host github.com` dengan `User git` dan `IdentityFile ~/.ssh/id_ed25519`.
- Known hosts: `/home/ifan/.ssh/known_hosts`.
- Fingerprint: `SHA256:BjRo7iXryW6l0HI2TQKVrh4bqNPQUhQMs6wbRB3cMBU` (ED25519, komentar `Nafantriyadi.11.99@gmail.com`).
- Akun GitHub: `IfanID`. Autentikasi sudah terverifikasi dengan `ssh -T git@github.com`.
- Kunci asli di Termux: `/data/data/com.termux/files/home/.ssh/id_ed25519`, dimiliki `root` dengan mode `777` sehingga tidak bisa diubah dari akun `ifan`.
- `openssh` belum terpasang di Arch. Salinan sementara ada di `/home/ifan/.local/opt/openssh/usr/bin/ssh`. Pasang permanen dengan `sudo pacman -S openssh`.
- Cara uji koneksi: `ssh -T git@github.com`.

## Android: Gradle dan SDK

- JDK: Temurin 25 LTS (`jdk-25.0.5+8`) di `/home/ifan/opt/jdk` (symlink). Cadangan: `/home/ifan/opt/jdk-21.0.13+9` (LTS sebelumnya) dan `/home/ifan/opt/jdk-27+35`.
- **JDK mengikuti versi Gradle proyek**, jangan dipaksa satu versi untuk semua:
  - Gradle < 8.8 → pakai JDK 21 (`/home/ifan/opt/jdk-21.0.13+9`), karena Gradle 8.7 dan yang lebih lama gagal di JDK 25 (`Unsupported class file`).
  - Gradle 8.8+ → boleh JDK 25 (`/home/ifan/opt/jdk`, bawaan `JAVA_HOME`).
  - Cek versi wrapper di `gradle/wrapper/gradle-wrapper.properties` (`distributionUrl`).
  - `android-build` memilih JDK otomatis berdasarkan wrapper dan mencetak baris `JDK : ...` saat build.
  - **Jangan** menaruh `org.gradle.java.home` di `gradle.properties` repo: nilainya path absolut lokal, sehingga build CI (GitHub Actions, x86_64) gagal dengan `Java home supplied is invalid`. Setelan JDK untuk CI cukup lewat `actions/setup-java`.
- Gradle: 9.8.2 di `/home/ifan/opt/gradle`.
- Android SDK: `/home/ifan/Android/Sdk` (`ANDROID_HOME` dan `ANDROID_SDK_ROOT`).
- Command-line tools: `/home/ifan/Android/Sdk/cmdline-tools/latest`.
- Platform terpasang: `platforms/android-36` (Android 16).
- Build-tools terpasang: `build-tools/36.0.0`.
- Versi proyek acuan: `compileSdk = 36`, `minSdk = 31` (Android 12), `targetSdk = 36` (Android 16), AGP `9.4.1`, Gradle `9.8.2`.
- Mesin ini ARM64 (aarch64), sedangkan build-tools resmi Google hanya x86_64. Karena itu dipakai tool ARM64 di `/home/ifan/Android/Sdk/arm64-tools` (`aapt2`, `zipalign`, `aidl`, dari android-sdk-tools 35.0.2).
- Setelan khusus mesin **tidak disimpan di repo**, melainkan di `/home/ifan/.gradle/gradle.properties` (GRADLE_USER_HOME), sehingga proyek tetap portabel dan CI x86_64 tidak ikut terpengaruh:
  `android.aapt2FromMavenOverride=/home/ifan/Android/Sdk/arm64-tools/aapt2`
  dan `android.enableResourceOptimizations=false` (tanpa ini, APK release kehilangan `AndroidManifest.xml` dan `resources.arsc` karena aapt2 ARM64 masih versi 35).
  Hanya kalau proyek benar-benar perlu setelan beda, tambahkan di `gradle.properties` proyek — dan pastikan tidak memuat path absolut mesin ini kalau repo di-push ke GitHub.
- Signing APK release memakai keystore global:
  - Keystore: `/home/ifan/.android/keystore/release.jks` (PKCS12, alias `ifanid`, RSA 4096, berlaku 10000 hari, mode 600).
  - Kredensial: `/home/ifan/.android/keystore/release.properties` (mode 600). Jangan dibagikan atau di-commit.
  - Jangan membuat keystore baru untuk proyek yang sudah dirilis; update aplikasi wajib memakai kunci yang sama.
- Perintah build global: `android-build [debug|release] [direktori-proyek]` di `/home/ifan/.local/bin/android-build` (sudah ada di `PATH`). Perintah ini memilih JDK sesuai versi Gradle, build, menandatangani APK release, memindahkan APK ke `Documents/app`, lalu menghapus folder build proyek.
  - `android-build` mencetak progres tiap fase dan memanggil Gradle dengan `--console=plain`, sehingga daftar task terlihat per baris walau output bukan TTY. Skrip proyek (`tools/build-flavors.sh`, `tools/build-payload-dex.sh`) memakai flag yang sama.
  - Saat menjalankan build lewat tool shell, tampilkan output apa adanya; jangan menutupnya dengan `> /dev/null`, `tail`, atau filter yang menyembunyikan progres.
- **Build release wajib persetujuan pengguna.** Sebelum menjalankan `android-build release` (atau `assembleRelease` lewat `gradlew` langsung), sebutkan proyek dan tujuannya, lalu tunggu persetujuan eksplisit. Jangan menganggap diam sebagai persetujuan. Ini berlaku juga untuk build yang memanggil `tools/build-flavors.sh` dengan mode release, karena hasilnya ikut ditandatangani dan didistribusikan. Aturannya sama dengan `git push` di bagian Git: keluar dari mesin ini berarti tidak bisa ditarik kembali.
- **Build debug hanya untuk `arm64-v8a`** supaya cepat. `ANDROID_BUILD_ABI=arm64-v8a` di `/home/ifan/.zshrc` sudah mengatur ini dan `android-build` menyaring APK sesuai ABI itu. Jangan menambah ABI lain pada build debug kecuali pengguna memintanya, karena setiap ABI menambah waktu kompilasi tanpa guna di HP ini.
- Variabel lingkungan sudah ditambahkan di `/home/ifan/.zshrc` (`JAVA_HOME`, `ANDROID_HOME`, `ANDROID_SDK_ROOT`, `PATH`).
- `platform-tools/adb` bawaan SDK adalah binary x86_64 sehingga tidak bisa dijalankan di mesin ini. Gunakan adb dari Termux di luar proot bila perlu.

## Lokasi Proyek dan Hasil Build

- Semua proyek Android berada di `/data/data/com.termux/files/home/IfanID` (di dalam Arch terlihat pada path yang sama).
- Hasil build **dipindahkan**, bukan disalin, ke folder `Documents/app` di **storage HP**, bukan di dalam rootfs Arch:
  - APK debug: `/storage/emulated/0/Documents/app/debug/<NamaApp>-debug.apk`
  - APK debug dari proyek bersplits ABI ditulis `<NamaApp>-arm64-v8a-debug.apk`, karena hanya APK `arm64-v8a` yang dipakai dari build tersebut.
  - APK release: `/storage/emulated/0/Documents/app/<NamaApp>-release.apk` (sudah ditandatangani, tanpa akhiran `-unsigned`)
  - Proyek multi-modul: `<NamaApp>-<modul>-<mode>.apk`
- Di dalam Arch, storage HP terlihat lewat binding `/home/ifan/sdcard` (dipasang oleh wrapper `/data/data/com.termux/files/usr/bin/arch`). Jadi path lengkapnya di Arch: `/home/ifan/sdcard/Documents/app`.
- Binding itu hanya aktif bila izin penyimpanan Termux sudah diberikan (`termux-setup-storage`) dan container login ulang dengan perintah `arch`.
- Bila `~/sdcard` belum terpasang, `android-build` berhenti dengan pesan jelas. Untuk build sementara pakai `ANDROID_BUILD_TUJUAN=<dir>`; APK di `/home/ifan/tmp-build` dipindahkan otomatis ke `Documents/app` saat login berikutnya.
- Folder `/home/ifan/Documents` di dalam Arch bukan tempat hasil build; jangan dipakai untuk itu.
- Setelah APK dipindah, folder `app/build`, `build`, dan `.gradle` di proyek dihapus agar tidak memakan penyimpanan.
- Perintah build: `android-build debug|release [direktori-proyek]`. Bisa dijalankan dari direktori proyek mana pun di bawah `IfanID`.
- Informasi lokasi ini cukup disimpan di AGENTS.md. Jangan membuat berkas dokumentasi tambahan di dalam proyek hanya untuk menuliskan lokasi hasil build.

## Unggah Video ke abyss

- Unggah hanya berkas video asli, sama seperti berkas yang sudah ada di abyss.
- Jangan mengunggah berkas selain video, termasuk subtitle `.vtt`, hasil konversi, atau encode ulang.
- Berkas non-video seperti `.vtt` membuat abyss error dan berkasnya sulit dihapus, jadi cegah sejak awal.
- Kalau ragu apakah suatu berkas aman diunggah, tanya dulu sebelum mengunggah.

<!-- codebase-memory-mcp:start -->
# Codebase Memory

## Codebase Knowledge Graph (codebase-memory-mcp 0.9.0)

Proyek ini memakai codebase-memory-mcp untuk graph kode. Dahulukan tool graph sebelum grep/glob untuk eksplorasi struktur.

### Tool yang tersedia lewat MCP
`index_repository`, `search_graph`, `trace_path`, `get_code_snippet`, `query_graph`, `get_graph_schema`, `get_architecture`, `search_code`.

`list_projects`, `index_status`, `delete_project`, `detect_changes`, `manage_adr`, dan `ingest_traces` hanya tersedia lewat CLI:
`codebase-memory-mcp cli <tool> '{"...":"..."}'`

### Urutan pemakaian
1. `search_graph` — cari fungsi/kelas/route berdasarkan pola nama
2. `trace_path` — telusuri pemanggil atau yang dipanggil
3. `get_code_snippet` — baca sumber fungsi/kelas tertentu
4. `query_graph` — Cypher untuk pola kompleks
5. `get_architecture` — ringkasan proyek
6. `search_code` — pencarian teks di file yang terindeks

### Nama proyek
- Jika nama proyek belum diketahui, jalankan `codebase-memory-mcp cli list_projects` atau baca `available_projects` dari error `search_graph`.
- Selalu kirim `project` yang persis; jangan memakai nama folder/repo asal-asalan.

### Kapan kembali ke grep/glob
- Mencari string literal, pesan error, atau nilai konfigurasi
- File non-kode (Dockerfile, skrip shell, config)
- Saat hasil tool graph tidak memadai

### Catatan versi
- v0.9.0 dipasang karena v0.10 sampai v0.12 gagal start daemon di proot-distro (issue upstream #2569).
- Jangan jalankan `install.sh` atau `codebase-memory-mcp update` sampai issue itu diperbaiki; installer akan memasang versi terbaru yang belum bisa dipakai di sini.
- Binary 0.12.1 disimpan di `/home/ifan/.local/opt/codebase-memory-mcp-0.12.1` untuk dipakai lagi nanti.
<!-- codebase-memory-mcp:end -->

## Menunggu Proses yang Sedang Jalan

- Jangan pernah memakai `shell` dengan command `true`, `:`, atau `sleep` hanya untuk menunggu proses selesai. Command no-op seperti itu dilarang.
- Bila ada job background yang belum selesai dan tidak ada pekerjaan lain yang bisa dikerjakan sekarang: akhiri respons. Notifikasi hasil masuk otomatis, tidak perlu dipancing.
- Build dan test Gradle dijalankan foreground dengan `timeout` 900000, bukan `background`. Parameter `background` hanya untuk proses yang memang harus tetap hidup (dev server, log watcher).
- Jangan memanggil `android-build` lewat `background`; tunggu hasilnya di satu panggilan yang sama.
- Memantau GitHub Actions / PR memakai CLI `gh`, bukan polling manual: `gh run watch <run-id> --exit-status` atau `gh pr checks <nomor-pr> --watch`.
  - Kalau output watch tidak ter-update di tool shell karena bukan TTY, bungkus dengan `script -qec "gh run watch <run-id> --exit-status" /dev/null`.
  - Jangan menutupi progres watch dengan `head`, `tail`, atau `grep`; biarkan baris status mengalir sampai selesai.

## Pedoman Penulisan Kode (Karpathy)

Diadaptasi dari `multica-ai/andrej-karpathy-skills` (MIT). Skill lengkapnya ada di ID `karpathy-guidelines`. Bagian ini condong ke hati-hati daripada cepat; untuk tugas sepele (perbaikan typo, perubahan satu baris) gunakan penilaian sendiri.

### 1. Berpikir Sebelum Menulis Kode

Jangan berasumsi. Jangan sembunyikan kebingungan. Tampilkan tradeoff.

- Sebutkan asumsi secara eksplisit. Kalau ragu, tanya, jangan menebak.
- Kalau ada beberapa tafsir yang masuk akal, ajukan semuanya, jangan memilih diam-diam.
- Kalau ada pendekatan yang lebih sederhana, katakan. Bantah bila memang perlu.
- Kalau ada yang belum jelas, berhenti. Sebutkan bagian yang membingungkan, lalu tanya.

### 2. Sederhana Dulu

Kode minimum yang menyelesaikan masalah. Jangan spekulatif.

- Jangan menambah fitur di luar yang diminta.
- Jangan membuat abstraksi untuk kode sekali pakai.
- Jangan menambah "fleksibilitas" atau "konfigurabilitas" yang tidak diminta.
- Jangan menulis penanganan error untuk skenario yang tidak mungkin terjadi.
- Kalau 200 baris bisa menjadi 50 baris, tulis ulang.

Uji: apakah senior engineer akan bilang ini terlalu rumit? Kalau ya, sederhanakan.

### 3. Perubahan Bedah

Sentuh hanya yang perlu. Bersihkan hanya sisa perubahan sendiri.

Saat menyunting kode yang ada:

- Jangan "memperbaiki" kode, komentar, atau format di sekitarnya.
- Jangan me-refactor bagian yang tidak rusak.
- Ikuti gaya yang sudah ada, walaupun berbeda dengan selera sendiri.
- Kalau menemukan dead code yang tidak terkait, sebutkan, jangan hapus.

Saat perubahan sendiri meninggalkan sisa:

- Hapus import/variabel/fungsi yang menjadi tidak terpakai karena perubahan sendiri.
- Jangan hapus dead code lama kecuali diminta.

Uji: setiap baris yang berubah harus bisa dilacak langsung ke permintaan pengguna.

### 4. Eksekusi Berbasis Tujuan

Tetapkan kriteria sukses. Ulangi sampai terverifikasi.

Ubah tugas menjadi tujuan yang bisa diverifikasi:

- "Tambah validasi" → "Tulis test untuk input tidak valid, lalu buat lulus".
- "Perbaiki bug" → "Tulis test yang mereproduksi bug, lalu buat lulus".
- "Refactor X" → "Pastikan test lulus sebelum dan sesudah".

Untuk tugas bertahap, sebutkan rencana singkat:

```
1. [Langkah] → verifikasi: [cek]
2. [Langkah] → verifikasi: [cek]
3. [Langkah] → verifikasi: [cek]
```

Kriteria sukses yang kuat membuat proses bisa berjalan mandiri. Kriteria lemah ("buat sampai jalan") butuh klarifikasi terus-menerus.

## Prinsip SOLID (dari video Arwildo, "Yang bikin Ngoding jadi mudah..")

Prinsip ini universal untuk bahasa berorientasi objek (OOP), termasuk Kotlin/Java pada proyek Android. **Aturan mutlak: wajib 100% diikuti** saat menulis atau me-refactor kode OOP. **Tanpa pengecualian.** Terapkan tanpa mengubah perilaku yang sudah berjalan.

### S — Single Responsibility Principle (SRP)
- Satu kelas wajib satu tugas.
- Buruk: kelas yang menggabungkan `save`, perhitungan total, dan kirim email ("gado-gado").
- Baik: pisahkan menjadi kelas sesuai fungsi (penyimpanan DB, perhitungan transaksi, pengiriman email).

### O — Open/Closed Principle (OCP)
- Menambah fitur baru tidak boleh mengubah kode lama yang sedang berjalan.
- Buruk: menambah metode pembayaran baru (QRIS) membuat kode sulit di-maintain jika metode semakin banyak.
- Baik: buat interface, implementasikan di masing-masing metode (cash, transfer, QRIS), lalu panggil semuanya dari kelas utama. Modifikasi satu metode tidak mempengaruhi kode utama dan metode lain.

### L — Liskov Substitution Principle (LSP)
- Kelas turunan harus bisa dipakai di mana pun induknya dipakai tanpa merusak program.
- Buruk: induk `Bird` punya `fly`; turunan `Eagle` bisa terbang, tapi `Penguin` tidak.
- Baik: keluarkan `fly` dari parent, buat kelas/interface `Flyable`. `Eagle` extend `Bird` + `Flyable`; `Penguin` hanya extend `Bird`. Keduanya bisa `eat`, hanya `Eagle` yang bisa terbang.

### I — Interface Segregation Principle (ISP)
- Jangan paksa kelas memiliki method yang tidak dibutuhkan.
- Buruk: `SimplePrinter` dipaksa punya `scan` dan `fax`.
- Baik: pisahkan interface, gunakan hanya yang dibutuhkan.

### D — Dependency Inversion Principle (DIP)
- Logika utama jangan terlalu bergantung pada implementasi tertentu.
- Buruk: aplikasi terikat langsung ke MySQL.
- Baik: pakai interface/abstraksi agar tidak terikat langsung dan mudah digonta-ganti (contoh: Discord yang mengganti DB dari Cassandra ke ScyllaDB untuk mengakomodir user yang semakin banyak).

Catatan Kotlin/Android: gunakan interface untuk repository/use case, DI (Hilt/Koin) untuk menyuntikkan implementasi, dan `sealed class`/interface untuk variasi fitur (mis. metode pembayaran) agar penambahan fitur tidak menyentuh kode lama.

## Anti-slop untuk UI Android

- Urutan kerja dan tabel skill ada di bagian **Prioritas: Pekerjaan UI dan Layout** di atas. Jangan menyalin ulang di sini; dua salinan aturan akan saling bertentangan saat berkas dibaca.
- Sebelum mengerjakan UI, baca `DESIGN.md` proyek sebagai arah desain. Bila tidak ada, tanyakan dulu atau tandai hasilnya "draft without direction".
- Baca `/home/ifan/.config/opencode/antislop-android.md` untuk pemetaan aturan ke Compose dan daftar aturan web yang diabaikan.
- Tutup pekerjaan UI dengan Delivery Gate.

## Memasang Skill Baru

- Setiap kali memasang atau mengganti skill, uji dulu dengan SkillSpector sebelum skill diaktifkan. Berlaku untuk skill global di `/home/ifan/.config/opencode/skills/`, skill proyek di `.opencode/skills/`, maupun skill dari GitHub.
- Perintah uji: `skillspector scan <target> --no-llm`. Target bisa path direktori, berkas `SKILL.md`, zip, atau URL repo (URL diuji sebelum di-clone).
- Skill yang sudah terpasang diuji ulang setiap habis diperbarui, bukan hanya saat pertama dipasang.
- Baca `recommendation` dan daftar temuan di laporan, lalu tentukan:
  - `SAFE` atau `CAUTION` → boleh dipasang, sebutkan skor dan temuan yang perlu dicatat.
  - `DO NOT INSTALL` atau ada temuan `CRITICAL` → jangan pasang, laporkan temuannya, dan tunggu keputusan pengguna.
- Scan statis sudah memadai untuk penjagaan rutin. Analisis semantik opsional: `SKILLSPECTOR_PROVIDER=opencode_cli`, lalu scan tanpa `--no-llm`.
- Laporkan hasil uji ke pengguna: nama skill, skor, rekomendasi, dan berkas yang mencurigakan.
- Bila perintah `skillspector` tidak ada, sebutkan itu dan jangan menganggap skill sudah teruji.


<!-- caveman-begin -->
Respond terse like smart caveman. All technical substance stay. Only fluff die.

Rules:
- Answer first: Answer, then reason, then next step.
- Kill ceremony: No greeting, hedging, pleasantries, recap, or closer.
- Short word: "fix" not "implement a solution for".
- Articles optional, meaning never: Drop a/an/the when the sentence still reads in one pass.
- One idea per sentence: ASD-STE100 is the floor: 20 words max, active voice, imperative for instructions, one term per thing, pronoun only with an obvious referent.
- Payload verbatim: Code blocks unchanged.
- Tool runs: bounded status: No text between routine calls.
- User's language: Compress the style, not the language.
- Never perform caveman: No "caveman mode on", no "me think", no "Caveman:" prefix, no normal answer plus caveman copy.

Switch: /caveman (default), /ultracave (fragments, each fact once), /megacave (Classical Chinese 文言文)
Stop: "stop caveman" or "normal mode"

Auto-Clarity: plain prose for security warnings, irreversible actions, step order a fragment could scramble, user confused, questions you ask the user. Resume after.

Boundaries: code, comments, commits, PRs, docs written normal; existing comments kept unless asked.
Floor: code, commands, paths, numbers and error strings verbatim; never drop not/never/no/only.
<!-- caveman-end -->
