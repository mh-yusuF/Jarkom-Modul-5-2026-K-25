# Jarkom-Modul-5-2026-K-25

## Anggota
| Nama | NRP | 
|---|---|
| Muhammad Yusuf | 5027251067 |
| Azhari Rahma Putri | 5027251114 |

## Laporan



### Babak 3: Mengamankan MAGI dan Zona Sensitif

13. Brankas Balthasar: Balthasar menyimpan seluruh data Geofront, tapi terlalu banyak yang bisa mengetuk pintunya, termasuk tetangga satu switch. Hanya Casper dan semua Pilot yang boleh menyambung ke TCP 5000 dan 5001. Node lain, termasuk yang satu switch, harus langsung ditolak di kedua port itu, bukan dibiarkan menggantung sampai timeout. Lalu lintas lain tidak boleh terganggu. Balthasar tetap harus bisa ping 8.8.8.8 dan menerima balasannya. Buktikan nc ke port 5000 dan 5001: Unit-01 berhasil, Lilith dan Melchior ditolak seketika.

#### 1. Tujuan
Menerapkan aturan firewall pada perangkat Magi-Balthasar agar hanya Magi-Casper dan seluruh Pilot yang dapat mengakses layanan TCP port 5000 dan 5001. Perangkat lain harus langsung ditolak ketika mencoba mengakses kedua port tersebut, tanpa mengganggu komunikasi jaringan lainnya.

#### 2. Implementasi
Konfigurasi dilakukan pada perangkat Magi-Balthasar menggunakan `iptables`. Dibuat chain khusus bernama `BALTHASAR13` untuk mengatur akses menuju TCP port 5000 dan 5001.

Aturan yang diterapkan:
1. Mengizinkan koneksi dari Magi-Casper (`10.80.4.58`).
2. Mengizinkan koneksi dari perangkat Pilot, yaitu Unit-01 (`10.80.4.66`), Unit-02 (`10.80.4.67`), dan Unit-00 (`10.80.4.68`).
3. Menolak koneksi dari sumber lain menuju port 5000 dan 5001 menggunakan `REJECT --reject-with tcp-reset`.
4. Mengizinkan lalu lintas lainnya agar tidak ikut terpengaruh oleh aturan tersebut.

Perintah untuk membuat aturan firewall:

```bash
iptables -N BALTHASAR13 2>/dev/null || true
iptables -F BALTHASAR13

for IP in 10.80.4.58 10.80.4.66 10.80.4.67 10.80.4.68; do
    iptables -A BALTHASAR13 -p tcp -s "$IP" \
    -m multiport --dports 5000,5001 -j ACCEPT
done

iptables -A BALTHASAR13 -p tcp \
-m multiport --dports 5000,5001 \
-j REJECT --reject-with tcp-reset

iptables -A BALTHASAR13 -j RETURN

iptables -C INPUT -j BALTHASAR13 2>/dev/null || \
iptables -I INPUT 1 -j BALTHASAR13
```

![alt text](assets/konfigurasi-13.png)

#### 3. Pengujian
Pengujian dilakukan menggunakan perintah `nc` untuk memeriksa apakah koneksi TCP ke port 5000 dan 5001 dapat diterima atau ditolak.

**Dari Unit-01 (diizinkan):**

```bash
nc -vz -w 3 10.80.4.59 5000
nc -vz -w 3 10.80.4.59 5001
```

Hasilnya adalah kedua koneksi berhasil.

![alt text](assets/uji-nc-13.png)

**Dari Lilith dan Magi-Melchior (ditolak):**

```bash
nc -vz -w 3 10.80.4.59 5000
nc -vz -w 3 10.80.4.59 5001
```

Hasilnya adalah koneksi langsung ditolak karena alamat sumber tidak termasuk daftar yang diizinkan.

![alt text](assets/lilith-uji-13.png)

![alt text](assets/mailchelor-uji-13.png)


Untuk melihat aturan dan jumlah paket yang melewati setiap aturan, digunakan:

```bash
iptables -L BALTHASAR13 -n -v --line-numbers
```

![alt text](assets/baithasar-hasil-13.png)

#### 4. Kesimpulan
Firewall pada Magi-Balthasar digunakan untuk membatasi akses TCP port 5000 dan 5001 berdasarkan alamat IP sumber. Hanya Magi-Casper dan perangkat Pilot yang diizinkan mengakses kedua port tersebut, sedangkan perangkat lain ditolak menggunakan mekanisme TCP reset. Aturan ini dibuat khusus untuk kedua port sehingga lalu lintas jaringan lainnya tidak ikut dibatasi.

14. Jam kunjungan sang pinguin: Pen-Pen, pinguin Misato, menyimpan sesuatu yang bikin banyak orang penasaran. Ia hanya boleh dihubungi sesuai jadwal di bawah. Jadwal berlaku untuk ping dan TCP 80 ke Pen-Pen, dari mana pun asalnya. Jam komputer tidak boleh diubah.
Simpan jadwal sebagai variabel di awal script Pen-Pen, bernama PILOT_START, PILOT_STOP, PILOT_DAYS, STAF_START, dan STAF_STOP. Untuk uji, ubah variabel itu sampai jadwalnya cocok dengan jam sekarang, lalu sampai tidak cocok. Ingat, iptables membaca jam UTC, 7 jam lebih lambat dari WIB. Tunjukkan hasil ping dari Unit-01, Lilith, dan Spy pada kedua kondisi.

#### 1. Tujuan
Menerapkan pembatasan akses menuju Pen-Pen berdasarkan kelompok perangkat dan jadwal waktu tertentu. Pembatasan berlaku untuk permintaan ping (ICMP echo-request) dan koneksi TCP port 80. Jadwal diterapkan menggunakan waktu UTC tanpa mengubah jam sistem.

#### 2. Implementasi
Konfigurasi firewall dilakukan pada perangkat Pen-Pen dengan menggunakan `iptables` dan modul `time`.

Kelompok perangkat dibagi menjadi beberapa kategori:

| Kelompok | Ketentuan akses |
|---|---|
| Pilot | Senin–Jumat, pukul 08.00–16.00 WIB |
| Staf Geofront | Setiap hari, pukul 17.00–23.00 WIB |
| Dummy System | Selalu ditolak |
| Perangkat lainnya | Akses bebas |

Alamat IP yang digunakan dalam konfigurasi:
- Pen-Pen: `10.80.3.194`
- Dummy-Plug: `10.80.4.51`
- Entry-Plug: `10.80.4.50`
- Spy: `10.80.4.102`
- Sachiel: `10.80.3.130`

Karena modul `time` menggunakan waktu UTC, jadwal WIB dikurangi tujuh jam. Variabel jadwal Pilot dan Staf ditentukan sebagai berikut:

```bash
PILOT_START="01:00:00"
PILOT_STOP="09:00:00"
PILOT_DAYS="Mon,Tue,Wed,Thu,Fri"

STAF_START="10:00:00"
STAF_STOP="16:00:00"
```

![alt text](assets/konfigurasi-penpen-14.png)

Dengan demikian, jadwal Pilot tetap setara dengan pukul 08.00–16.00 WIB, sedangkan jadwal Staf setara dengan pukul 17.00–23.00 WIB.

Aturan firewall dibuat dalam chain khusus `PENPEN14`. Dummy-Plug dan Entry-Plug ditolak terlebih dahulu. Selanjutnya, akses Pilot dan Staf diperiksa berdasarkan jadwal. Perangkat di luar kelompok tersebut mendapatkan akses bebas.

Chain diterapkan pada dua jenis lalu lintas:
- ICMP echo-request untuk pengujian ping.
- TCP destination port 80 untuk pengujian layanan web.

#### 3. Pengujian
Pengujian dilakukan dari beberapa perangkat dengan menggunakan perintah:

```bash
ping -c 3 10.80.3.194
```

![alt text](assets/uji-pilot-001-21-11.png)

Untuk menguji akses TCP port 80:

```bash
nc -vz -w 3 10.80.3.194 80
```

![alt text](assets/14-pilot-port80-gagal.png)

Pengujian dilakukan dalam dua kondisi.

**A. Ketika jadwal mengizinkan akses**

Jadwal sementara disesuaikan agar kelompok Pilot dan Staf dapat mengakses Pen-Pen pada waktu pengujian. Unit-01 dan Lilith diharapkan berhasil melakukan ping dan mengakses TCP port 80.

![alt text](assets/uji-lilith-berhasil-21-11.png)

![alt text](assets/uji-spy-berhasil-21-11.png)

Spy dan Sachiel juga diharapkan dapat mengakses Pen-Pen karena termasuk kelompok perangkat lainnya.

**B. Ketika jadwal tidak mengizinkan akses**

Jadwal sementara diubah agar waktu pengujian berada di luar jam kunjungan. Unit-01 atau Lilith yang berada di luar jadwalnya diharapkan mendapatkan penolakan akses.

Dummy-Plug dan Entry-Plug harus tetap ditolak dalam kedua kondisi karena termasuk kelompok yang tidak pernah mendapatkan izin akses.

![alt text](assets/uji-dummy-gagal-21-11.png)

![alt text](assets/14-uji-pilot-berhasil.png)

Setelah pengujian selesai, variabel jadwal dikembalikan ke nilai asli agar aturan sesuai dengan ketentuan soal.

Untuk memeriksa aturan dan jumlah paket yang diproses, digunakan perintah:

```bash
iptables -L PENPEN14 -n -v --line-numbers
iptables -L INPUT -n -v --line-numbers
```

#### 4. Kesimpulan
Firewall pada Pen-Pen berhasil dirancang untuk mengatur akses berdasarkan kelompok perangkat dan waktu kunjungan. Pembatasan diterapkan pada ICMP echo-request dan TCP port 80 menggunakan modul `time` pada iptables. Konversi jadwal dari WIB ke UTC memungkinkan penerapan jadwal tanpa mengubah waktu sistem perangkat.

15. Banjir ping di pusat komando: Instrumentality makin dekat, dan semua orang berebut mem-ping Tokyo3-Core. Banjir ping bisa melumpuhkannya. Batasi Tokyo3-Core agar hanya menjawab maksimal 5 ping per detik, dan buang kelebihannya. Aturan ini tidak boleh mengganggu ping di bawah batas. Aturan ini juga tidak boleh membatasi ping yang dikirim Tokyo3-Core sendiri. Pastikan rule benar-benar mengenai paket yang dituju. Periksa urutan rule dan jenis paketnya. Buktikan ping rapat dari Lilith, misalnya ping -i 0.1 -c50, sebagian hilang, dan tunjukkan counter rule pembuangan naik. Buktikan ping biasa semuanya berhasil, dengan jeda minimal 3 detik di antaranya.

#### 1. Tujuan
Menerapkan pembatasan jumlah paket ICMP yang masuk ke Tokyo3-Core maksimal 5 paket per detik. Pembatasan ini bertujuan untuk mencegah pengiriman ping secara berlebihan tanpa mengganggu ping normal maupun ping yang berasal dari Tokyo3-Core sendiri.

#### 2. Implementasi
Konfigurasi firewall dilakukan pada perangkat Tokyo3-Core dengan alamat IP `10.80.4.106`. Aturan diterapkan pada chain `INPUT`, sehingga hanya memengaruhi paket ICMP echo-request yang masuk ke perangkat.

Dibuat chain khusus bernama `TOKYO15` dengan ketentuan:
1. Menerima maksimal 5 paket ICMP per detik.
2. Memberikan toleransi awal sebanyak 5 paket menggunakan `--limit-burst`.
3. Membuang paket yang melebihi batas menggunakan target `DROP`.
4. Tidak membatasi paket selain ICMP echo-request yang masuk.

Konfigurasi yang digunakan:

```bash
iptables -N TOKYO15 2>/dev/null || true
iptables -F TOKYO15

iptables -A TOKYO15 -m limit \
  --limit 5/second --limit-burst 5 -j ACCEPT

iptables -A TOKYO15 -j DROP

iptables -C INPUT -p icmp --icmp-type echo-request \
  -j TOKYO15 2>/dev/null || \
iptables -I INPUT 1 -p icmp --icmp-type echo-request \
  -j TOKYO15
```

![alt text](assets/15-konfigurasi-tokyo3.png)

#### 3. Pengujian
Pengujian dilakukan dari perangkat Lilith dengan tujuan Tokyo3-Core (`10.80.4.106`).

**A. Ping dengan frekuensi tinggi**

```bash
ping -i 0.1 -c 50 10.80.4.106
```

Pengujian ini mengirimkan 50 paket dengan interval 0,1 detik. Hasil yang diharapkan adalah sebagian paket mengalami packet loss karena jumlah paket melebihi batas yang ditentukan.

![alt text](assets/15-uji-lilith-50.png)

**B. Ping normal**

```bash
ping -i 3 -c 5 10.80.4.106
```

Pengujian ini dilakukan dengan interval 3 detik agar jumlah paket berada di bawah batas rate limiting. Hasil yang diharapkan adalah seluruh paket berhasil diterima.

![alt text](assets/15-uji-lilith-normal.png)

**C. Pemeriksaan counter firewall**

```bash
iptables -L TOKYO15 -n -v --line-numbers
```

Perintah tersebut digunakan untuk melihat jumlah paket yang diterima dan dibuang oleh aturan firewall. Counter pada aturan DROP diharapkan bertambah setelah pengujian ping berfrekuensi tinggi.

#### 4. Kesimpulan
Pembatasan ICMP rate limiting diterapkan pada Tokyo3-Core menggunakan modul `limit` dari iptables. Dengan batas 5 paket per detik dan burst awal sebanyak 5 paket, pengiriman ping berlebihan dapat dibatasi, sedangkan ping normal tetap dapat berjalan. Aturan hanya diterapkan pada ICMP echo-request yang masuk sehingga tidak membatasi ping yang dibuat oleh Tokyo3-Core sendiri.


16. Pencuri yang mencoba setiap pintu: dari Switch-Lab, Dummy-Plug mengetuk port sensitif Tokyo3-Core satu per satu seperti pencuri. Ritsuko ingin tahu setiap percobaannya, dan pintunya harus dibanting. Setiap koneksi TCP dari Dummy-Plug ke port 22, 23, dan 3306 di Tokyo3-Core harus dicatat di log dengan prefix huruf besar SCAN-NERV:, lalu ditolak seketika. Port 80 dan 8080 tetap bisa diakses, dan klien lain tidak boleh terganggu. Buktikan nc -w dari Dummy-Plug ke port 22, 23, dan 3306 langsung ditolak, dan ke port 80 dan 8080 berhasil. Tunjukkan counter rule pencatatan, karena log kernel sering tidak terlihat di container.


#### 1. Tujuan
Menerapkan aturan firewall untuk mendeteksi dan menolak percobaan koneksi TCP dari Dummy-Plug menuju port 22, 23, dan 3306 pada Tokyo3-Core. Setiap percobaan koneksi ke port tersebut harus dicatat ke log dengan prefix `SCAN-NERV:`, sedangkan akses ke port 80 dan 8080 tetap diperbolehkan.

#### 2. Implementasi
Konfigurasi dilakukan pada Tokyo3-Core (`10.80.4.106`). Alamat IP Dummy-Plug yang menjadi sumber pengujian adalah `10.80.4.51`.

Dibuat chain khusus bernama `TOKYO16` dengan beberapa aturan:
1. Mencatat percobaan koneksi TCP menuju port 22, 23, dan 3306 menggunakan target `LOG`.
2. Menggunakan prefix `SCAN-NERV:` agar log mudah dikenali.
3. Menolak koneksi menggunakan `REJECT --reject-with tcp-reset` agar penolakan dapat diketahui secara langsung oleh pengirim.
4. Mengembalikan pemrosesan paket lainnya menggunakan `RETURN`, sehingga port lain tidak ikut dibatasi oleh chain ini.
5. Aturan hanya diterapkan pada paket yang berasal dari Dummy-Plug.

Konfigurasi yang digunakan:

```bash
iptables -N TOKYO16 2>/dev/null || true
iptables -F TOKYO16

iptables -A TOKYO16 -p tcp \
  -m multiport --dports 22,23,3306 \
  -j LOG --log-prefix "SCAN-NERV: " --log-level 4

iptables -A TOKYO16 -p tcp \
  -m multiport --dports 22,23,3306 \
  -j REJECT --reject-with tcp-reset

iptables -A TOKYO16 -j RETURN

iptables -C INPUT -s 10.80.4.51 -j TOKYO16 2>/dev/null || \
iptables -I INPUT 1 -s 10.80.4.51 -j TOKYO16
```

![alt text](assets/16-konfigurasi-tokyo3.png)

#### 3. Pengujian
Pengujian dilakukan dari Dummy-Plug menuju Tokyo3-Core (`10.80.4.106`) menggunakan perintah `nc`.

**A. Pengujian port yang diblokir**

```bash
nc -vz -w 3 10.80.4.106 22
nc -vz -w 3 10.80.4.106 23
nc -vz -w 3 10.80.4.106 3306
```

Ketiga port tersebut seharusnya langsung ditolak oleh firewall. Setiap percobaan juga akan menghasilkan catatan log dengan prefix `SCAN-NERV:`.

![alt text](assets/16-dummy-ditolak.png)

**B. Pengujian port yang tetap diperbolehkan**

```bash
nc -vz -w 3 10.80.4.106 80
nc -vz -w 3 10.80.4.106 8080
```

Port 80 dan 8080 tidak termasuk dalam daftar port yang diblokir. Koneksi seharusnya dapat dilakukan apabila layanan pada port tersebut sedang aktif dan menerima koneksi.

![alt text](assets/16-dummy-berhasil.png)

**C. Pemeriksaan counter firewall**

```bash
iptables -L TOKYO16 -n -v --line-numbers
```

Perintah ini digunakan untuk melihat jumlah paket yang melewati aturan LOG dan REJECT.

![alt text](assets/16-counter-tokyo.png)

**D. Pemeriksaan log**

```bash
dmesg | grep "SCAN-NERV:"
```

Perintah tersebut digunakan untuk melihat catatan percobaan koneksi yang ditangkap oleh firewall. Log yang muncul memiliki prefix `SCAN-NERV:` sehingga aktivitas akses ke port yang dibatasi lebih mudah diidentifikasi.

![alt text](assets/16-log.png)

#### 4. Kesimpulan
Firewall pada Tokyo3-Core berhasil dirancang untuk mendeteksi dan menolak percobaan koneksi dari Dummy-Plug menuju TCP port 22, 23, dan 3306. Percobaan tersebut dicatat menggunakan target LOG dengan prefix `SCAN-NERV:` sebelum koneksi ditolak menggunakan TCP reset. Sementara itu, port 80 dan 8080 tidak termasuk dalam aturan penolakan sehingga tetap dapat diakses apabila layanan terkait tersedia.

17. Sihir hitam di jalur paket: Ritsuko meninggalkan memo di meja Gendo. Paket dari Casper ke Zeruel tidak pernah sampai ke Zeruel, karena ada router yang diam-diam mengalihkannya ke tempat lain. "Cari saja router yang menjadi gateway Switch-Terminal." Gendo menyuruhmu meniru router yang diam-diam itu untuk menjebak siapa pun. Di Fuyutsuki, alihkan setiap koneksi TCP dari Magi-Casper ke Zeruel supaya sampai di Pen-Pen. Casper tidak boleh sadar. Balasan yang ia terima harus tetap terlihat datang dari Zeruel. Ping tidak dialihkan. Nyalakan listener port 9000 di Pen-Pen dan Zeruel. Dari Casper, kirim pesan ke IP Zeruel port 9000. Buktikan pesan itu muncul di Pen-Pen, bukan di Zeruel. Tunjukkan juga tabel conntrack di Fuyutsuki.

#### 1. Tujuan
Menerapkan teknik NAT berupa DNAT dan SNAT pada router Fuyutsuki. Setiap koneksi TCP yang berasal dari Casper dan ditujukan ke Zeruel harus dialihkan ke Pen-Pen tanpa diketahui oleh Casper. Koneksi ICMP atau ping tidak ikut dialihkan.

#### 2. Konfigurasi

Konfigurasi dilakukan pada router Fuyutsuki. Interface `eth1` terhubung ke jaringan Terminal, sedangkan `eth2` mengarah ke jaringan Pen-Pen.

Alamat IP yang digunakan:
- Fuyutsuki eth1: `10.80.4.57`
- Casper: `10.80.4.58`
- Zeruel: `10.80.4.82`
- Fuyutsuki eth2: `10.80.4.125`
- Pen-Pen: `10.80.3.194`

Script konfigurasi:

```bash
#!/bin/bash

sysctl -w net.ipv4.ip_forward=1

iptables -t nat -C PREROUTING -i eth1 -s 10.80.4.58 -d 10.80.4.82 -p tcp -j DNAT --to-destination 10.80.3.194 2>/dev/null || \
iptables -t nat -A PREROUTING -i eth1 -s 10.80.4.58 -d 10.80.4.82 -p tcp -j DNAT --to-destination 10.80.3.194

iptables -t nat -C POSTROUTING -o eth2 -s 10.80.4.58 -d 10.80.3.194 -p tcp -j SNAT --to-source 10.80.4.125 2>/dev/null || \
iptables -t nat -A POSTROUTING -o eth2 -s 10.80.4.58 -d 10.80.3.194 -p tcp -j SNAT --to-source 10.80.4.125
```

![alt text](assets/17-fuyutsuki-konfigurasi.png)

#### 3. Penjelasan Konfigurasi

- `net.ipv4.ip_forward=1` mengaktifkan kemampuan router untuk meneruskan paket antar-interface.
- Rule DNAT pada chain PREROUTING mengubah alamat tujuan koneksi TCP dari Zeruel (`10.80.4.82`) menjadi alamat Pen-Pen (`10.80.3.194`).
- Rule SNAT pada chain POSTROUTING mengubah alamat sumber Casper menjadi alamat interface Fuyutsuki (`10.80.4.125`).
- Pembatasan `-p tcp` memastikan hanya koneksi TCP yang dialihkan. Paket ICMP seperti ping tidak terkena aturan tersebut.
- SNAT digunakan agar Pen-Pen mengirimkan balasan kembali melalui Fuyutsuki sehingga proses translasi alamat dapat berjalan dengan benar.

#### 4. Pengujian

Pengujian dilakukan dengan menjalankan listener TCP pada Pen-Pen dan Zeruel menggunakan port 9000.

Pada Pen-Pen:

```bash
nc -lvnp 9000
```

![alt text](assets/17-penpen-port-9000.png)

Pada Zeruel:

```bash
nc -lvnp 9000
```

Kemudian dari Casper dilakukan koneksi menuju alamat Zeruel:

```bash
nc -v 10.80.4.82 9000
```

![alt text](assets/17-casper-kirim-pesan.png)

![alt text](assets/17-penpen-berhasil-dapat-pesan.png)

Setelah koneksi terbentuk, dikirimkan pesan pengujian dari Casper.

**Hasil pengujian:**
- Casper melakukan koneksi ke alamat Zeruel pada port 9000.
- Pesan yang dikirim dari Casper berhasil diterima oleh Pen-Pen.
- Koneksi tersebut tidak diterima oleh listener Zeruel.
- Counter rule DNAT dan SNAT pada Fuyutsuki bertambah setelah pengujian.

#### 5. Kendala

Pada awalnya, pemeriksaan koneksi menggunakan perintah berikut tidak dapat dilakukan:

```bash
conntrack -L -p tcp
```

Sistem menampilkan pesan `conntrack: command not found`. Pemeriksaan alternatif melalui `/proc/net/nf_conntrack` juga tidak berhasil karena file tersebut tidak tersedia. Selain itu, perintah `lsmod` dan `modprobe` tidak tersedia pada container Debian yang digunakan.

Kondisi tersebut menunjukkan bahwa utilitas dan antarmuka kernel untuk menampilkan tabel conntrack tidak tersedia pada lingkungan container GNS3. Oleh karena itu, pemeriksaan koneksi dilakukan menggunakan counter pada rule NAT:

```bash
iptables -t nat -L -n -v --line-numbers
```

![alt text](assets/17-counter-nat-fuyutsuki.png)

Counter menunjukkan bahwa rule DNAT dan SNAT masing-masing telah memproses paket. Keberhasilan pengalihan juga dibuktikan melalui pesan yang diterima Pen-Pen, bukan hanya berdasarkan counter firewall.

#### 6. Kesimpulan

Konfigurasi DNAT dan SNAT pada Fuyutsuki berhasil mengalihkan koneksi TCP dari Casper yang ditujukan ke Zeruel menuju Pen-Pen. Hal ini dibuktikan dengan pesan yang berhasil diterima Pen-Pen, sementara Zeruel tidak menerima pesan tersebut. Pemeriksaan tabel conntrack tidak dapat dilakukan karena keterbatasan utilitas pada container GNS3, tetapi pengujian langsung dan counter NAT dapat digunakan sebagai bukti keberhasilan pengalihan.

18. Gerbang Monolith dan Radar: Monolith dan Radar menyimpan rahasia terbesar NERV, dan Shigeru menjaganya tanpa kompromi. Pasang aturan di Shigeru. Node di dalam zona boleh memulai koneksi ke mana saja, dan balasannya tetap sampai. Node di luar zona tidak boleh memulai koneksi ke dalam zona. Satu pengecualian: ping dari subnet Terminal boleh masuk. Tolak berdasarkan arah datangnya, yaitu semua yang datang dari sisi Shigeru yang menghadap Gendo. Jangan menulis subnet luar satu per satu, supaya subnet baru langsung ikut terblokir. Buktikan ping Casper ke Zeruel berhasil, sedangkan ping Lilith ke Zeruel gagal.

#### 1. Tujuan

Mengatur firewall pada router Shigeru agar perangkat yang berada di jaringan Monolith dan Radar dapat memulai koneksi ke jaringan luar dan menerima balasannya. Sebaliknya, koneksi baru dari luar menuju jaringan internal harus ditolak, kecuali paket ping yang berasal dari jaringan Terminal.

Pembatasan dilakukan berdasarkan arah masuk interface yang menghadap Gendo, tanpa harus mendaftarkan satu per satu alamat jaringan luar.

#### 2. Konfigurasi

Konfigurasi dilakukan pada router Shigeru dengan informasi interface berikut:

| Interface | Alamat IP | Koneksi |
|---|---|---|
| eth0 | 10.80.4.158/30 | Mengarah ke Gendo |
| eth1 | 10.80.4.81/29 | Jaringan Monolith |
| eth2 | 10.80.4.161/30 | Mengarah ke Radar |

Script konfigurasi:

```bash
#!/bin/bash

# Aktifkan IP forwarding
sysctl -w net.ipv4.ip_forward=1

# Buat chain khusus
iptables -N SHIGERU18 2>/dev/null || true
iptables -F SHIGERU18

# Izinkan paket balasan dari koneksi yang sudah terbentuk
iptables -A SHIGERU18 -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT

# Izinkan ping dari jaringan Terminal
iptables -A SHIGERU18 -s 10.80.4.56/29 -p icmp --icmp-type echo-request -j ACCEPT

# Tolak koneksi baru dari arah luar
iptables -A SHIGERU18 -j REJECT

# Izinkan Monolith memulai koneksi keluar
iptables -C FORWARD -i eth1 -o eth0 -j ACCEPT 2>/dev/null || \
iptables -A FORWARD -i eth1 -o eth0 -j ACCEPT

# Izinkan Radar memulai koneksi keluar
iptables -C FORWARD -i eth2 -o eth0 -j ACCEPT 2>/dev/null || \
iptables -A FORWARD -i eth2 -o eth0 -j ACCEPT

# Terapkan firewall pada paket yang masuk dari arah Gendo
iptables -C FORWARD -i eth0 -j SHIGERU18 2>/dev/null || \
iptables -I FORWARD 1 -i eth0 -j SHIGERU18
```

![alt text](assets/18-konfigurasi-shigeru.png)

#### 3. Penjelasan Konfigurasi

- `net.ipv4.ip_forward=1` mengaktifkan fungsi routing pada Shigeru.
- Chain `SHIGERU18` digunakan untuk mengelola aturan firewall nomor 18.
- Aturan `ESTABLISHED,RELATED` mengizinkan paket balasan dari koneksi yang sebelumnya dimulai oleh jaringan internal.
- Aturan ICMP mengizinkan paket ping yang berasal dari jaringan Terminal (`10.80.4.56/29`).
- Aturan `REJECT` menolak koneksi baru lainnya yang datang dari arah luar.
- Rule FORWARD dari `eth1` menuju `eth0` mengizinkan perangkat Monolith memulai koneksi keluar.
- Rule FORWARD dari `eth2` menuju `eth0` mengizinkan perangkat di belakang Radar memulai koneksi keluar.
- Chain `SHIGERU18` dipasang pada FORWARD dengan kondisi `-i eth0`, sehingga pembatasan diterapkan berdasarkan interface masuk dari arah Gendo.

Dengan konfigurasi ini, koneksi yang dimulai dari jaringan internal tetap dapat menerima balasan, sedangkan koneksi baru dari luar ditolak, kecuali ping dari jaringan Terminal.

#### 4. Pengujian

Pengujian dilakukan menggunakan dua perangkat dengan sumber jaringan yang berbeda.

**A. Pengujian dari Casper**

Casper berada pada jaringan Terminal. Pengujian dilakukan dengan perintah:

```bash
ping -c 4 10.80.4.82
```

![alt text](assets/18-casper-berhasil.png)

Hasilnya adalah ping berhasil karena jaringan Terminal termasuk sumber yang diizinkan oleh aturan firewall.

**B. Pengujian dari Lilith**

Lilith berada pada jaringan Staff. Pengujian dilakukan dengan perintah:

```bash
ping -c 4 10.80.4.82
```

![alt text](assets/18-lilith-gagal.png)

Hasilnya adalah ping gagal karena jaringan Staff tidak termasuk pengecualian yang diizinkan untuk melakukan ping dari luar.

**C. Pemeriksaan aturan firewall**

Untuk memeriksa aturan dan jumlah paket yang diproses, digunakan perintah:

```bash
iptables -L SHIGERU18 -n -v --line-numbers
iptables -L FORWARD -n -v --line-numbers
```

![alt text](assets/18-counter-shigeru-naik.png)

#### 5. Kesimpulan

Firewall pada Shigeru dikonfigurasi berdasarkan arah masuk paket melalui interface `eth0` yang mengarah ke Gendo. Jaringan Monolith dan Radar diberikan izin untuk memulai koneksi keluar, sedangkan paket balasan tetap diizinkan melalui status koneksi `ESTABLISHED,RELATED`. Koneksi baru dari luar ditolak, dengan pengecualian ping dari jaringan Terminal. Dengan demikian, konfigurasi ini menerapkan pembatasan akses berdasarkan arah koneksi tanpa perlu mendaftarkan seluruh jaringan luar satu per satu.

19. Hukuman untuk sang pengkhianat: hitung mundur tinggal beberapa menit. Armisael tidak boleh lagi bicara dengan siapa pun, tapi Zeruel di sebelahnya tidak boleh ikut terhukum. Blokir semua lalu lintas masuk dan keluar Armisael, termasuk ke gateway dan tetangga satu switch. Isolasi tidak boleh dikerjakan di dalam Armisael, karena pengkhianat tidak bisa dipercaya. Untuk uji nc, nyalakan listener TCP 9000 di Armisael, Zeruel, dan Lilith. Ke Seele pakai TCP 53. Buktikan ping dan nc dari Armisael ke Seele, Zeruel, dan Lilith gagal. Buktikan ping dan nc dari Zeruel ke Seele dan Lilith berhasil.

#### 1. Tujuan

Melakukan isolasi jaringan terhadap perangkat Armisael agar tidak dapat berkomunikasi dengan perangkat lain, baik melalui koneksi masuk maupun keluar. Isolasi harus mencakup komunikasi dengan gateway, perangkat dalam satu switch, dan jaringan luar.

Proses isolasi tidak boleh dilakukan langsung pada perangkat Armisael. Selain itu, perangkat Zeruel yang berada pada switch yang sama harus tetap dapat berkomunikasi seperti biasa.

#### 2. Kondisi Topologi

Perangkat yang terlibat dalam pengujian:

| Perangkat | IP Address | Keterangan |
|---|---|---|
| Shigeru | 10.80.4.81 | Gateway jaringan Monolith |
| Armisael | 10.80.4.83/29 | Perangkat yang diisolasi |
| Zeruel | 10.80.4.82/29 | Perangkat yang tetap diizinkan berkomunikasi |
| Lilith | 10.80.4.74/29 | Perangkat pengujian jaringan Staff |
| Seele | 8.8.8.8 | Tujuan pengujian jaringan luar |

Armisael dan Zeruel terhubung ke perangkat Ethernet Switch bawaan GNS3 dengan nama `switch-monolith`.

#### 3. Konfigurasi Isolasi

Isolasi dilakukan melalui pengaturan VLAN pada Ethernet Switch GNS3, bukan dengan memasang aturan firewall pada Armisael.

Konfigurasi awal switch:

| Port Switch | Perangkat yang Terhubung | VLAN ID |
|---|---|---|
| Port 0 | Shigeru | 1 |
| Port 1 | Armisael | 1 |
| Port 2 | Zeruel | 1 |

Kemudian VLAN pada Port 1 yang terhubung ke Armisael diubah menjadi VLAN 19.

Konfigurasi akhir:

| Port Switch | Perangkat yang Terhubung | VLAN ID |
|---|---|---|
| Port 0 | Shigeru | 1 |
| Port 1 | Armisael | 19 |
| Port 2 | Zeruel | 1 |

Langkah konfigurasi:
1. Membuka pengaturan `switch-monolith` di GNS3.
2. Memilih Port 1 yang terhubung ke Armisael.
3. Mengubah VLAN ID dari 1 menjadi 19.
4. Menambahkan konfigurasi melalui tombol Add.
5. Menekan Apply dan OK untuk menerapkan perubahan.

Dengan konfigurasi tersebut, Armisael dipisahkan ke VLAN tersendiri, sedangkan Shigeru dan Zeruel tetap berada pada VLAN 1.

![alt text](assets/19-ubah-vlan-monolith.png)

#### 4. Pengujian TCP

Untuk memastikan isolasi bekerja, listener TCP port 9000 dijalankan pada Armisael, Zeruel, dan Lilith.

Perintah yang digunakan pada masing-masing perangkat:

```bash
nohup nc -lvnp 9000 > /tmp/armisael.log 2>&1 &
```

![alt text](assets/19-conection-amriseal.png)

Pada Zeruel:

```bash
nohup nc -lvnp 9000 > /tmp/zeruel.log 2>&1 &
```

Pada Lilith:

```bash
nohup nc -lvnp 9000 > /tmp/lilith.log 2>&1 &
```

![alt text](assets/19-connection-diterima-lilith.png)

Perintah `nohup` dan tanda `&` digunakan agar listener tetap berjalan di background sehingga terminal masih dapat digunakan untuk menjalankan perintah pengujian lainnya.

**A. Pengujian dari Armisael**

Pengujian dilakukan menuju Zeruel, Lilith, dan Seele menggunakan perintah:

```bash
nc -vz -w 3 10.80.4.82 9000
nc -vz -w 3 10.80.4.74 9000
nc -vz -w 3 8.8.8.8 53
```

![alt text](assets/19-tcp-amriseal-gagal.png)

Hasil pengujian:
- Koneksi TCP menuju Zeruel port 9000 mengalami timeout.
- Koneksi TCP menuju Lilith port 9000 mengalami timeout.
- Koneksi TCP menuju Seele port 53 gagal dengan pesan `No route to host`.

Ketiga koneksi gagal, sesuai dengan tujuan isolasi Armisael.

**B. Pengujian dari Zeruel**

Pengujian dilakukan untuk memastikan Zeruel tidak ikut terisolasi.

```bash
nc -vz -w 3 8.8.8.8 53
nc -vz -w 3 10.80.4.74 9000
```

![alt text](assets/19-tcp-zureal-berhasil.png)

Hasil pengujian:
- Koneksi ke Seele port 53 berhasil.
- Koneksi ke Lilith port 9000 berhasil.

**C. Pengujian Koneksi Masuk ke Armisael**

Dari Zeruel dilakukan pengujian menuju listener Armisael:

```bash
nc -vz -w 3 10.80.4.83 9000
```

Hasilnya mengalami timeout. Hal ini menunjukkan bahwa Zeruel juga tidak dapat membuka koneksi TCP menuju Armisael.

#### 5. Pengujian ICMP (Ping)

Pengujian ICMP dilakukan untuk memastikan seluruh lalu lintas Armisael benar-benar terisolasi.

Dari Armisael dilakukan pengujian menuju:
- Gateway Shigeru (`10.80.4.81`).
- Zeruel (`10.80.4.82`).
- Lilith (`10.80.4.74`).
- Seele (`8.8.8.8`).

Perintah yang digunakan:

```bash
ping -c 4 10.80.4.81
ping -c 4 10.80.4.82
ping -c 4 10.80.4.74
ping -c 4 8.8.8.8
```

![alt text](assets/19-gagal-uji-amraisel.png)

Hasil pengujian menunjukkan seluruh koneksi ping dari Armisael gagal.

Selanjutnya, pengujian dilakukan dari Zeruel:

```bash
ping -c 4 8.8.8.8
ping -c 4 10.80.4.74
```

![alt text](assets/19-zeruel-berhasil-ping.png)

Kedua pengujian berhasil. Hal ini menunjukkan bahwa pemisahan VLAN pada Armisael tidak mengganggu konektivitas Zeruel.

#### 6. Analisis

Isolasi dilakukan menggunakan VLAN karena Armisael dan Zeruel sebelumnya berada pada switch yang sama. Komunikasi langsung di antara keduanya berlangsung pada Layer 2 sehingga tidak melewati router Shigeru. Oleh karena itu, aturan firewall pada Shigeru saja tidak cukup untuk mengisolasi Armisael.

Dengan memindahkan Port 1 ke VLAN 19, Armisael dipisahkan dari perangkat lain yang masih berada pada VLAN 1. Akibatnya, komunikasi Armisael dengan gateway maupun perangkat lain tidak dapat berlangsung melalui switch tersebut.

Sementara itu, Zeruel tetap menggunakan VLAN 1 sehingga konektivitasnya tidak terganggu. Hal ini dibuktikan dengan keberhasilan koneksi TCP ke Lilith dan Seele serta keberhasilan pengujian ping.

#### 7. Kesimpulan

Isolasi Armisael berhasil dilakukan menggunakan konfigurasi VLAN pada Ethernet Switch bawaan GNS3 tanpa mengubah konfigurasi di dalam perangkat Armisael.

Seluruh pengujian koneksi keluar dari Armisael gagal, begitu juga dengan pengujian koneksi masuk dari Zeruel menuju Armisael. Sebaliknya, Zeruel tetap dapat berkomunikasi dengan Seele dan Lilith.

Dengan demikian, tujuan praktikum nomor 19 telah tercapai, yaitu mengisolasi seluruh komunikasi Armisael tanpa mengganggu perangkat Zeruel yang berada pada switch yang sama.

### Babak Final: Siap Dihancurkan, Siap Dibangun Lagi

20. Uji kebakaran Geofront: NERV harus bisa dibangun ulang dengan cepat. Pilih tiga node sendiri, minimal satu router. Di tiap node, simpan dulu rule dengan iptables-save ke /root/<nama>.rules. Lalu hapus semua rule iptables termasuk tabel nat, dan hapus rute yang kamu tambahkan sendiri. Pulihkan rule dengan iptables-restore, dan pulihkan rute dengan /root/<nama>.sh. Lakukan pemulihan itu dua kali berturut-turut. Hasilnya harus sama: rule dan rute tidak dobel, dan node berfungsi seperti semula. Buktikan jumlah baris iptables -S dan iptables -t nat -S sama setelah pemulihan pertama dan kedua. Buktikan juga node itu berfungsi lagi.

#### 1. Tujuan
Pengujian ini bertujuan untuk memastikan bahwa konfigurasi firewall menggunakan `iptables` dan routing pada perangkat jaringan dapat disimpan, dihapus, kemudian dipulihkan kembali tanpa menyebabkan duplikasi aturan maupun rute.

Pengujian dilakukan pada tiga perangkat, yaitu:
1. **Fuyutsuki** — router yang memiliki konfigurasi NAT dan static routing.
2. **Shigeru** — router yang memiliki konfigurasi firewall dan static routing.
3. **Pen-Pen** — perangkat yang memiliki konfigurasi firewall untuk pembatasan akses berdasarkan jadwal.

#### 2. Penyimpanan Konfigurasi

Sebelum penghapusan konfigurasi, seluruh aturan firewall disimpan menggunakan perintah `iptables-save`.

Perintah yang digunakan pada masing-masing perangkat:

```bash
iptables-save > /root/fuyutsuki.rules
iptables-save > /root/shigeru.rules
iptables-save > /root/penpen.rules
```

![alt text](assets/20-backup-iptable-fuyutsuki.png)

![alt text](assets/20-backup-iptables-shigeru.png)

Selain konfigurasi firewall, dibuat pula script pemulihan untuk mengembalikan static routing dan konfigurasi IP forwarding.

File yang digunakan:
- `/root/fuyutsuki.rules` dan `/root/fuyutsuki.sh`
- `/root/shigeru.rules` dan `/root/shigeru.sh`
- `/root/penpen.rules` dan `/root/penpen.sh`

Script pemulihan menggunakan `ip route replace` agar rute yang sudah ada diperbarui, bukan ditambahkan sebagai entri duplikat.

#### 3. Penghapusan Konfigurasi

Setelah konfigurasi berhasil disimpan, seluruh aturan firewall pada masing-masing perangkat dihapus, termasuk aturan pada tabel `filter`, `nat`, `mangle`, dan `raw`.

Perintah yang digunakan:

```bash
iptables -F
iptables -X

iptables -t nat -F
iptables -t nat -X

iptables -t mangle -F
iptables -t mangle -X

iptables -t raw -F
iptables -t raw -X

iptables -t security -F 2>/dev/null || true
iptables -t security -X 2>/dev/null || true
```

![alt text](assets/20-hapus-iptable-fuyutsuki.png)

![alt text](assets/20-hapus-iptable-shigeru.png)

Selanjutnya, static routing yang ditambahkan secara manual juga dihapus menggunakan `ip route del` sesuai konfigurasi masing-masing perangkat.

![alt text](assets/20-hapus-route-shigeru.png)

![alt text](assets/20-hapus-route-penpen.png)

Penghapusan dilakukan agar proses pemulihan benar-benar menguji kemampuan mengembalikan konfigurasi dari file backup, bukan sekadar mempertahankan aturan yang sebelumnya sudah aktif.

#### 4. Proses Pemulihan

Pemulihan dilakukan menggunakan dua perintah berikut pada masing-masing perangkat:

```bash
iptables-restore < /root/nama-perangkat.rules
bash /root/nama-perangkat.sh
```

![alt text](assets/20-hasil-pemulihan1-fuyutsuki.png)

![alt text](assets/20-hasil-pemulihan1-shigeru.png)

![alt text](assets/20-hasil-pemulihan1-penpen.png)

Perintah `iptables-restore` digunakan untuk mengembalikan aturan firewall, termasuk aturan NAT. Sementara itu, script `.sh` digunakan untuk mengembalikan static routing dan mengaktifkan kembali IP forwarding pada perangkat yang berfungsi sebagai router.

Pemulihan dilakukan sebanyak dua kali berturut-turut untuk memastikan aturan firewall dan routing tidak mengalami duplikasi.

#### 5. Hasil Pengujian Pemulihan Kedua

Setelah pemulihan kedua dilakukan, jumlah aturan firewall diperiksa menggunakan:

```bash
iptables -S | wc -l
iptables -t nat -S | wc -l
ip route
```

**A. Fuyutsuki**

![alt text](assets/20-hasil-pemulihan2-fuyutsuki.png)

Hasil pemeriksaan:

| Parameter | Hasil |
|---|---:|
| Jumlah aturan filter | 3 |
| Jumlah aturan NAT | 6 |
| IP Forwarding | Aktif (1) |

Rute yang berhasil dipulihkan:

```text
default via 10.80.4.145 dev eth0
10.80.3.192/27 via 10.80.4.126 dev eth2
10.80.4.56/29 dev eth1 proto kernel scope link src 10.80.4.57
10.80.4.72/29 via 10.80.4.154 dev eth3
10.80.4.124/30 dev eth2 proto kernel scope link src 10.80.4.125
10.80.4.144/30 dev eth0 proto kernel scope link src 10.80.4.146
10.80.4.152/30 dev eth3 proto kernel scope link src 10.80.4.153
```


Aturan NAT dan routing Fuyutsuki berhasil dikembalikan, termasuk konfigurasi DNAT dan SNAT yang digunakan pada pengujian nomor 17.

**B. Shigeru**

![alt text](assets/20-hasil-pemulihan2-shigeru.png)

Hasil pemeriksaan:

| Parameter | Hasil |
|---|---:|
| Jumlah aturan filter | 10 |
| Jumlah aturan NAT | 4 |
| IP Forwarding | Aktif (1) |

Rute yang berhasil dipulihkan:

```text
default via 10.80.4.157 dev eth0
10.80.4.80/29 dev eth1 proto kernel scope link src 10.80.4.81
10.80.4.88/29 via 10.80.4.162 dev eth2
10.80.4.156/30 dev eth0 proto kernel scope link src 10.80.4.158
10.80.4.160/30 dev eth2 proto kernel scope link src 10.80.4.161
```

Konfigurasi firewall `SHIGERU18` berhasil dipulihkan. Aturan tersebut mencakup penerimaan koneksi yang sudah terbentuk, izin ICMP dari jaringan Terminal, serta penolakan koneksi masuk lainnya sesuai ketentuan nomor 18.

**C. Pen-Pen**

![alt text](assets/20-hasil-pemulihan2-penpen.png)

Hasil pemeriksaan:

| Parameter | Hasil |
|---|---:|
| Jumlah aturan filter | 13 |
| Jumlah aturan NAT | 4 |

Rute yang berhasil dipulihkan:

```text
default via 10.80.3.193 dev eth0
10.80.3.192/27 dev eth0 proto kernel scope link src 10.80.3.194
```

Konfigurasi firewall `PENPEN14` berhasil dikembalikan, termasuk aturan pembatasan akses berdasarkan jadwal untuk Pilot dan Staff Geofront.

#### 6. Perbandingan Hasil Pemulihan

Jumlah aturan firewall setelah pemulihan pertama dan kedua menunjukkan hasil yang konsisten.

| Perangkat | Filter Pemulihan 1 | Filter Pemulihan 2 | NAT Pemulihan 1 | NAT Pemulihan 2 |
|---|---:|---:|---:|---:|
| Fuyutsuki | 3 | 3 | 6 | 6 |
| Shigeru | 10 | 10 | 4 | 4 |
| Pen-Pen | 13 | 13 | 4 | 4 |

Hasil tersebut menunjukkan bahwa pemulihan kedua tidak menambahkan aturan firewall baru atau menggandakan aturan yang sudah ada. Static routing juga berhasil dikembalikan dengan menggunakan `ip route replace`, sehingga rute tidak dibuat sebagai entri duplikat.

#### 7. Analisis

Berdasarkan hasil pengujian, mekanisme backup dan restore konfigurasi berhasil diterapkan pada ketiga perangkat.

Fuyutsuki berhasil mengembalikan konfigurasi NAT dan static routing yang dibutuhkan untuk meneruskan komunikasi antara jaringan Casper dan Pen-Pen. Shigeru berhasil mengembalikan aturan firewall yang membatasi koneksi masuk dari arah jaringan luar. Sementara itu, Pen-Pen berhasil mengembalikan aturan pembatasan akses berdasarkan waktu.

![alt text](assets/20-uji-setelah-pemulihan-casper.png)

![alt text](assets/20-uji-terima-pesan-dari-casper.png)

Pengujian pemulihan kedua menjadi bagian penting karena membuktikan bahwa proses restore dapat dijalankan kembali tanpa menumpuk aturan firewall. Hal ini terlihat dari jumlah aturan pada tabel `filter` dan `nat` yang tetap sama antara pemulihan pertama dan kedua.

Selain itu, seluruh rute manual yang diperlukan kembali muncul setelah script pemulihan dijalankan. Penggunaan `ip route replace` membantu menjaga agar proses pemulihan dapat dilakukan berulang kali tanpa menghasilkan rute duplikat.

#### 8. Kesimpulan

Pengujian nomor 20 berhasil dilakukan pada Fuyutsuki, Shigeru, dan Pen-Pen. Ketiga perangkat berhasil melewati tahapan backup, penghapusan konfigurasi firewall dan static routing manual, serta pemulihan konfigurasi sebanyak dua kali berturut-turut.

Jumlah aturan firewall pada pemulihan pertama dan kedua tetap konsisten, sedangkan rute yang diperlukan berhasil dikembalikan. Dengan demikian, mekanisme backup dan restore yang diterapkan dapat digunakan untuk memulihkan konfigurasi firewall dan routing tanpa menyebabkan duplikasi aturan maupun rute.
