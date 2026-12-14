CREATE CONSTRAINT fp2_penyakit_kode IF NOT EXISTS
FOR (n:Penyakit) REQUIRE n.kode IS UNIQUE;
CREATE CONSTRAINT fp2_pola_id IF NOT EXISTS
FOR (n:PolaGejala) REQUIRE n.id IS UNIQUE;
CREATE CONSTRAINT fp2_gejala_kode IF NOT EXISTS
FOR (n:Gejala) REQUIRE n.kode IS UNIQUE;
CREATE CONSTRAINT fp2_spesialisasi_kode IF NOT EXISTS
FOR (n:Spesialisasi) REQUIRE n.kode IS UNIQUE;
CREATE CONSTRAINT fp2_layanan_kode IF NOT EXISTS
FOR (n:LayananMedis) REQUIRE n.kode IS UNIQUE;

LOAD CSV WITH HEADERS FROM 'file:///fp2_pola.csv' AS row
MERGE (d:Penyakit {kode: row.penyakit})
SET d.nama = row.nama_penyakit
MERGE (q:PolaGejala {id: row.id})
SET q.frekuensi = toInteger(row.frekuensi)
MERGE (q)-[:POLA_PENYAKIT]->(d)
RETURN count(q) AS pola_dimuat;

LOAD CSV WITH HEADERS FROM 'file:///fp2_pola_gejala.csv' AS row
MATCH (q:PolaGejala {id: row.pola})
MERGE (g:Gejala {kode: row.kode})
SET g.nama = row.nama
MERGE (q)-[:MEMILIKI_GEJALA]->(g)
RETURN count(*) AS asosiasi_pola_gejala;

LOAD CSV WITH HEADERS FROM 'file:///fp2_pemetaan_penyakit.csv' AS row
WITH row
WHERE row.status = 'rujukan_pustaka'
MATCH (d:Penyakit {kode: row.penyakit})
MERGE (s:Spesialisasi {kode: row.spesialisasi})
SET s.nama = row.nama_spesialisasi
MERGE (d)-[a:PEMETAAN_SPESIALISASI]->(s)
SET a.status = row.status, a.sumber = row.sumber_csv,
    a.referensi = CASE WHEN row.referensi <> '' THEN row.referensi END
RETURN count(a) AS pemetaan_penyakit;

LOAD CSV WITH HEADERS FROM 'file:///fp2_layanan.csv' AS row
MERGE (l:LayananMedis {kode: row.kode})
SET l.nama = row.nama
RETURN count(l) AS layanan;

LOAD CSV WITH HEADERS FROM 'file:///fp2_pemetaan_layanan.csv' AS row
MATCH (s:Spesialisasi {kode: row.spesialisasi}), (l:LayananMedis {kode: row.layanan})
MERGE (s)-[a:TERKAIT_LAYANAN]->(l)
SET a.status = 'padanan_sirs', a.dasar = row.dasar_pemetaan, a.sumber = row.sumber
RETURN count(a) AS pemetaan_layanan;

LOAD CSV WITH HEADERS FROM 'file:///fp2_rumah_sakit_layanan.csv' AS row
MATCH (r:RumahSakit {id: row.id}), (l:LayananMedis {kode: row.kode})
MERGE (r)-[e:MENYEDIAKAN]->(l)
SET e.sumber = 'SIRS data_ml_features.csv', e.tercatat = true
RETURN count(e) AS fakta_layanan;
