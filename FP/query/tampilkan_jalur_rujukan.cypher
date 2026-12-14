MATCH jalur =
  (g:Gejala)<-[:MEMILIKI_GEJALA]-(q:PolaGejala)-[:POLA_PENYAKIT]->
  (d:Penyakit {kode:'acne'})-[:PEMETAAN_SPESIALISASI {status:'rujukan_pustaka'}]->
  (s:Spesialisasi)-[:TERKAIT_LAYANAN {status:'padanan_sirs'}]->(l:LayananMedis)
WHERE g.kode IN ['skin rash','pus filled pimples','blackheads','scurring']
WITH jalur, q, g, l
ORDER BY q.frekuensi DESC, q.id, g.kode
LIMIT 4
MATCH wilayah =
  (l)<-[:MENYEDIAKAN {tercatat:true}]-(r:RumahSakit)-[:BERLOKASI_DI]->
  (:Kota {id:'JAWA TIMUR|KOTA SURABAYA'})-[:BAGIAN_DARI]->(:Provinsi)
RETURN jalur, wilayah
ORDER BY r.nama, r.id
LIMIT 24;
