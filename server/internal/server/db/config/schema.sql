PRAGMA foreign_keys = off;
BEGIN TRANSACTION;

DROP TABLE IF EXISTS NguoiDung;
CREATE TABLE NguoiDung (
  nd_id INTEGER PRIMARY KEY,
  email TEXT NOT NULL UNIQUE,
  ten_dang_nhap TEXT NOT NULL UNIQUE,
  mat_khau_hash TEXT NOT NULL,
  trang_thai TEXT NOT NULL DEFAULT 'active',
  tao_luc TEXT NOT NULL DEFAULT (datetime('now')),
  cap_nhat_luc TEXT NOT NULL DEFAULT (datetime('now'))
);

DROP TABLE IF EXISTS VaiTro;
CREATE TABLE VaiTro (
  vt_id INTEGER PRIMARY KEY,
  ma TEXT NOT NULL UNIQUE,
  mo_ta TEXT
);

DROP TABLE IF EXISTS NguoiDung_VaiTro;
CREATE TABLE NguoiDung_VaiTro (
  nd_id INTEGER NOT NULL,
  vt_id INTEGER NOT NULL,
  PRIMARY KEY (nd_id, vt_id),
  FOREIGN KEY (nd_id) REFERENCES NguoiDung(nd_id) ON UPDATE CASCADE ON DELETE CASCADE,
  FOREIGN KEY (vt_id) REFERENCES VaiTro(vt_id) ON UPDATE CASCADE ON DELETE CASCADE
);

DROP TABLE IF EXISTS KhoaHoc;
CREATE TABLE KhoaHoc (
  kh_id INTEGER PRIMARY KEY,
  chu_so_huu INTEGER NOT NULL,
  tieu_de TEXT NOT NULL,
  mo_ta TEXT,
  gia_vnd INTEGER NOT NULL DEFAULT 0,
  da_cong_khai INTEGER NOT NULL DEFAULT 0,
  tao_luc TEXT NOT NULL DEFAULT (datetime('now')),
  cap_nhat_luc TEXT NOT NULL DEFAULT (datetime('now')),
  FOREIGN KEY (chu_so_huu) REFERENCES NguoiDung(nd_id) ON UPDATE CASCADE ON DELETE RESTRICT
);

DROP TABLE IF EXISTS BaiHoc;
CREATE TABLE BaiHoc (
  bh_id INTEGER PRIMARY KEY,
  kh_id INTEGER,
  tac_gia_id INTEGER NOT NULL,
  tieu_de TEXT NOT NULL,
  noi_dung_url TEXT,
  mo_ta_ngan TEXT,
  tao_luc TEXT NOT NULL DEFAULT (datetime('now')),
  cap_nhat_luc TEXT NOT NULL DEFAULT (datetime('now')),
  FOREIGN KEY (kh_id) REFERENCES KhoaHoc(kh_id) ON UPDATE CASCADE ON DELETE SET NULL,
  FOREIGN KEY (tac_gia_id) REFERENCES NguoiDung(nd_id) ON UPDATE CASCADE ON DELETE CASCADE
);

DROP TABLE IF EXISTS TaiLieu;
CREATE TABLE TaiLieu (
  tl_id INTEGER PRIMARY KEY,
  kh_id INTEGER,
  bh_id INTEGER,
  nguoi_tai_id INTEGER NOT NULL,
  tieu_de TEXT NOT NULL,
  loai TEXT,
  duong_dan TEXT NOT NULL,
  tao_luc TEXT NOT NULL DEFAULT (datetime('now')),
  CHECK (kh_id IS NOT NULL OR bh_id IS NOT NULL),
  FOREIGN KEY (kh_id) REFERENCES KhoaHoc(kh_id) ON UPDATE CASCADE ON DELETE CASCADE,
  FOREIGN KEY (bh_id) REFERENCES BaiHoc(bh_id) ON UPDATE CASCADE ON DELETE CASCADE,
  FOREIGN KEY (nguoi_tai_id) REFERENCES NguoiDung(nd_id) ON UPDATE CASCADE ON DELETE CASCADE
);

DROP TABLE IF EXISTS MuaNoiDung;
CREATE TABLE MuaNoiDung (
  mua_id INTEGER PRIMARY KEY,
  hoc_sinh_id INTEGER NOT NULL,
  kh_id INTEGER,
  bh_id INTEGER,
  so_tien_vnd INTEGER NOT NULL,
  trang_thai TEXT NOT NULL DEFAULT 'paid',
  ma_thanh_toan TEXT,
  mua_luc TEXT NOT NULL DEFAULT (datetime('now')),
  CHECK( (kh_id IS NOT NULL AND bh_id IS NULL) OR (kh_id IS NULL AND bh_id IS NOT NULL) ),
  UNIQUE (hoc_sinh_id, kh_id),
  UNIQUE (hoc_sinh_id, bh_id),
  FOREIGN KEY (hoc_sinh_id) REFERENCES NguoiDung(nd_id) ON UPDATE CASCADE ON DELETE CASCADE,
  FOREIGN KEY (kh_id) REFERENCES KhoaHoc(kh_id) ON UPDATE CASCADE ON DELETE CASCADE,
  FOREIGN KEY (bh_id) REFERENCES BaiHoc(bh_id) ON UPDATE CASCADE ON DELETE CASCADE
);

DROP TABLE IF EXISTS QuyenTruyCap;
CREATE TABLE QuyenTruyCap (
  qtc_id INTEGER PRIMARY KEY,
  hoc_sinh_id INTEGER NOT NULL,
  kh_id INTEGER,
  bh_id INTEGER,
  cap_luc TEXT NOT NULL DEFAULT (datetime('now')),
  CHECK( (kh_id IS NOT NULL AND bh_id IS NULL) OR (kh_id IS NULL AND bh_id IS NOT NULL) ),
  UNIQUE (hoc_sinh_id, kh_id),
  UNIQUE (hoc_sinh_id, bh_id),
  FOREIGN KEY (hoc_sinh_id) REFERENCES NguoiDung(nd_id) ON UPDATE CASCADE ON DELETE CASCADE,
  FOREIGN KEY (kh_id) REFERENCES KhoaHoc(kh_id) ON UPDATE CASCADE ON DELETE CASCADE,
  FOREIGN KEY (bh_id) REFERENCES BaiHoc(bh_id) ON UPDATE CASCADE ON DELETE CASCADE
);

DROP INDEX IF EXISTS idx_nd_username;
CREATE INDEX idx_nd_username ON NguoiDung(ten_dang_nhap);

DROP INDEX IF EXISTS idx_kh_chusohuu;
CREATE INDEX idx_kh_chusohuu ON KhoaHoc(chu_so_huu);

DROP INDEX IF EXISTS idx_bh_kh;
CREATE INDEX idx_bh_kh ON BaiHoc(kh_id);

DROP INDEX IF EXISTS idx_tl_kh;
CREATE INDEX idx_tl_kh ON TaiLieu(kh_id);

DROP INDEX IF EXISTS idx_tl_bh;
CREATE INDEX idx_tl_bh ON TaiLieu(bh_id);

DROP INDEX IF EXISTS idx_mua_hs;
CREATE INDEX idx_mua_hs ON MuaNoiDung(hoc_sinh_id);

DROP INDEX IF EXISTS idx_quyen_hs;
CREATE INDEX idx_quyen_hs ON QuyenTruyCap(hoc_sinh_id);

COMMIT TRANSACTION;
PRAGMA foreign_keys = on;
