-- name: GetNguoiDungByTendangnhap :one
SELECT * FROM NguoiDung
WHERE ten_dang_nhap = ? LIMIT 1;

-- name: CreateNguoiDung :one
INSERT INTO NguoiDung (email, ten_dang_nhap, mat_khau_hash)
VALUES (?, ?, ?)

RETURNING *;