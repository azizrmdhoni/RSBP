WITH ['skin rash', 'pus filled pimples', 'blackheads', 'scurring'] AS gejala_input,
     'JAWA TIMUR' AS provinsi_input,
     'KOTA SURABAYA' AS kota_input,
     0.20 AS ambang

WITH reduce(daftar = [], item IN gejala_input |
       CASE
         WHEN trim(item) = '' OR toLower(trim(replace(item, '_', ' '))) IN daftar
         THEN daftar
         ELSE daftar + toLower(trim(replace(item, '_', ' ')))
       END
     ) AS input,
     toUpper(trim(provinsi_input)) AS provinsi_pilihan,
     toUpper(trim(kota_input)) AS kota_pilihan, ambang

OPTIONAL MATCH (k:Kota {name:kota_pilihan})-[:BAGIAN_DARI]->
               (p:Provinsi {name:provinsi_pilihan})

CALL (input, ambang) {
  MATCH (q:PolaGejala)-[:MEMILIKI_GEJALA]->(g:Gejala)
  WITH q, g.kode AS kode
  ORDER BY kode
  WITH q, collect(DISTINCT kode) AS pola
  WITH q, pola, [item IN input WHERE item IN pola] AS gejala_cocok
  WHERE size(gejala_cocok) > 0
  WITH q, pola, gejala_cocok,
       toFloat(size(gejala_cocok)) /
       (size(input) + size(pola) - size(gejala_cocok)) AS skor
  WHERE skor >= ambang
  MATCH (q)-[:POLA_PENYAKIT]->(d:Penyakit)
  WITH d, q, pola, gejala_cocok, skor
  ORDER BY d.kode, skor DESC, q.frekuensi DESC, q.id
  WITH d, head(collect({id_pola:q.id, pola:pola, cocok:gejala_cocok, skor:skor})) AS terbaik
  ORDER BY terbaik.skor DESC, d.kode
 
LIMIT 5
  RETURN collect(terbaik{.*, penyakit:d}) AS kandidat
}

UNWIND CASE WHEN size(kandidat) = 0 THEN [null] ELSE kandidat END AS hasil
WITH provinsi_pilihan, kota_pilihan, k, p, input, hasil, hasil.penyakit AS penyakit
OPTIONAL MATCH (penyakit)-[:PEMETAAN_SPESIALISASI {status:'rujukan_pustaka'}]->(s:Spesialisasi)
OPTIONAL MATCH (s)-[:TERKAIT_LAYANAN {status:'padanan_sirs'}]->(l:LayananMedis)

CALL (p, k, l) {
  OPTIONAL MATCH (p)<-[:BAGIAN_DARI]-(wilayah:Kota)
                   <-[:BERLOKASI_DI]-(r:RumahSakit)-[:MENYEDIAKAN {tercatat:true}]->(l)
  WITH DISTINCT wilayah, r
  WITH collect(CASE WHEN r IS NOT NULL THEN
         {id:r.id, nama:r.nama, kota:wilayah.name, lokal:wilayah = k}
       END) AS seluruh
  WITH seluruh, [rs IN seluruh WHERE rs.lokal] AS lokal
  RETURN CASE WHEN size(lokal) > 0 THEN lokal ELSE seluruh END AS fasilitas
}

UNWIND CASE WHEN size(fasilitas) = 0 THEN [null] ELSE fasilitas END AS rs
RETURN input AS gejala_masukan,
       hasil.id_pola AS id_pola, hasil.pola AS pola_gejala, hasil.cocok AS gejala_cocok,
       penyakit.nama AS kandidat_penyakit, round(hasil.skor, 3) AS skor_jaccard,
       s.nama AS spesialisasi, l.nama AS layanan,
       provinsi_pilihan AS provinsi, kota_pilihan AS kota_kabupaten_pilihan,
       rs.kota AS kota_kabupaten_tujuan, rs.nama AS rumah_sakit,
       CASE WHEN k IS NULL THEN 'Wilayah tidak valid'
            WHEN hasil IS NULL THEN 'Tidak ada pola yang memenuhi ambang'
            WHEN s IS NULL OR l IS NULL THEN 'Pemetaan layanan belum tersedia'
            WHEN rs IS NULL THEN 'Penyedia layanan tidak tercatat di provinsi ini'
            WHEN rs.lokal THEN 'Pilihan lokal'
            ELSE 'Alternatif dalam provinsi yang sama' END AS status
ORDER BY skor_jaccard DESC, kandidat_penyakit, layanan, kota_kabupaten_tujuan, rumah_sakit, rs.id;
