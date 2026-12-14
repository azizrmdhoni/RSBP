CREATE CONSTRAINT rs_id IF NOT EXISTS
FOR (r:RumahSakit) REQUIRE r.id IS UNIQUE;

CREATE CONSTRAINT kota_id IF NOT EXISTS
FOR (k:Kota) REQUIRE k.id IS UNIQUE;

CREATE CONSTRAINT provinsi_name IF NOT EXISTS
FOR (p:Provinsi) REQUIRE p.name IS UNIQUE;

CREATE CONSTRAINT kelas_name IF NOT EXISTS
FOR (c:KelasRS) REQUIRE c.name IS UNIQUE;

CREATE CONSTRAINT pemilik_name IF NOT EXISTS
FOR (o:Kepemilikan) REQUIRE o.name IS UNIQUE;

LOAD CSV WITH HEADERS FROM 'file:///rs_bersih.csv' AS baris
RETURN count(baris) AS jumlah_baris;

LOAD CSV WITH HEADERS FROM 'file:///rs_bersih.csv' AS b
MERGE (r:RumahSakit {id: b.id})
SET r.nama = b.nama, r.jenis = b.jenis, r.kelas_asli = b.kelas_asli,
    r.tempat_tidur = toInteger(b.total_tempat_tidur),
    r.layanan = toInteger(b.total_layanan),
    r.tenaga_kerja = toInteger(b.total_tenaga_kerja),
    r.pratama = b.pratama = '1'
MERGE (c:KelasRS {name: b.kelas})
MERGE (o:Kepemilikan {name: b.kepemilikan})
MERGE (k:Kota {id: b.kota_id})
SET k.name = b.kab, k.tipe = b.tipe_wilayah
MERGE (p:Provinsi {name: b.propinsi})
MERGE (r)-[:BERKELAS]->(c)
MERGE (r)-[:DIMILIKI_OLEH]->(o)
MERGE (r)-[:BERLOKASI_DI]->(k)
MERGE (k)-[:BAGIAN_DARI]->(p)
RETURN count(r) AS dimuat;

UNWIND [['D',1,50], ['C',2,100], ['B',3,200], ['A',4,250],
        ['Belum Ditetapkan',0,null]] AS x
MERGE (c:KelasRS {name: x[0]})
SET c.tingkat = x[1], c.minimum_tt = x[2];

UNWIND [
  ['PUBLIK','PEMERINTAH DAERAH',['PEMKAB','PEMKOT','PEMPROP']],
  ['PUBLIK','PEMERINTAH PUSAT',['KEMKES','KEMENTERIAN LAIN']],
  ['PUBLIK','TNI/POLRI',['TNI AD','TNI AL','TNI AU','POLRI']],
  ['PUBLIK','BADAN USAHA MILIK NEGARA',['BUMN']],
  ['PRIVAT','KEAGAMAAN DAN SOSIAL',[
    'ORGANISASI SOSIAL','ORGANISASI ISLAM','ORGANISASI KATHOLIK',
    'ORGANISASI PROTESTAN','ORGANISASI HINDU','ORGANISASI BUDHA']],
  ['PRIVAT','BADAN USAHA SWASTA',['PERUSAHAAN']],
  ['PRIVAT','KEPEMILIKAN PERORANGAN',['PERORANGAN']],
  ['PRIVAT','SWASTA UMUM',['SWASTA/LAINNYA']]
] AS x
MERGE (induk:Kepemilikan {name: x[0]})
MERGE (sub:Kepemilikan {name: x[1]})
MERGE (sub)-[:ISA]->(induk)
WITH sub, x[2] AS nama_asli
UNWIND nama_asli AS nama
MATCH (o:Kepemilikan {name: nama})
MERGE (o)-[:ISA]->(sub);

MATCH (:RumahSakit)-[:DIMILIKI_OLEH]->(o:Kepemilikan)
WITH DISTINCT o
OPTIONAL MATCH (o)-[:ISA*1..2]->(i:Kepemilikan)
WHERE i.name IN ['PUBLIK','PRIVAT']
WITH o, count(DISTINCT i) AS kategori
WHERE kategori <> 1
RETURN o.name AS pemilik, kategori;
