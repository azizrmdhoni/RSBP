CALL () {
  MATCH (r:RumahSakit)
  RETURN count(r) AS rumah_sakit
}
CALL () {
  MATCH (k:Kota)
  RETURN count(k) AS kota_kabupaten
}
CALL () {
  MATCH (p:Provinsi)
  RETURN count(p) AS provinsi
}
CALL () {
  MATCH ()-[e:DAPAT_DIRUJUK_KE]->()
  RETURN count(e) AS relasi_rujukan_lama
}
CALL () {
  MATCH (d:Penyakit)
  RETURN count(d) AS penyakit
}
CALL () {
  MATCH (q:PolaGejala)
  RETURN count(q) AS pola, sum(q.frekuensi) AS observasi
}
CALL () {
  MATCH (g:Gejala)
  RETURN count(g) AS gejala
}
CALL () {
  MATCH (l:LayananMedis)
  RETURN count(l) AS layanan
}
CALL () { MATCH (:RumahSakit)-[m:MENYEDIAKAN {tercatat:true}]->(:LayananMedis)
          RETURN count(m) AS fakta_layanan }
CALL () { MATCH ()-[m:PEMETAAN_SPESIALISASI]->()
          RETURN count(m) AS pemetaan_graf,
                 count(CASE WHEN m.status='rujukan_pustaka' THEN 1 END) AS pemetaan_aktif }
RETURN rumah_sakit, kota_kabupaten, provinsi, relasi_rujukan_lama, penyakit, pola,
       observasi, gejala, layanan, fakta_layanan, pemetaan_graf, pemetaan_aktif;

MATCH (r:RumahSakit)
WHERE COUNT { (r)-[:BERLOKASI_DI]->(:Kota)-[:BAGIAN_DARI]->(:Provinsi) } <> 1
RETURN count(r) AS anomali_lokasi;

MATCH (d:Penyakit)-[m:PEMETAAN_SPESIALISASI]->(s:Spesialisasi)
WHERE m.status <> 'rujukan_pustaka'
RETURN d.nama AS penyakit, s.nama AS padanan_csv, m.status AS status
ORDER BY penyakit;
