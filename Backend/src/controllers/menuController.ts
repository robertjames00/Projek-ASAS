import { Request, Response } from 'express';
import { ResultSetHeader, RowDataPacket } from 'mysql2';
import { UploadApiResponse } from 'cloudinary';
import db from '../config/db';
import cloudinary from '../config/cloudinary';

// Fungsi bantu: kirim foto ke Cloudinary, hasilnya berisi alamat foto
const uploadToCloudinary = (buffer: Buffer): Promise<UploadApiResponse> =>
  new Promise((resolve, reject) => {
    const stream = cloudinary.uploader.upload_stream(
      { folder: 'mie-nusantara' },
      (error, result) => {
        if (error || !result) return reject(error);
        resolve(result);
      }
    );
    stream.end(buffer);
  });

// Fungsi bantu: hapus foto lama di Cloudinary (kalau alamatnya dari Cloudinary)
const deleteFromCloudinary = async (imageUrl: string | null) => {
  if (!imageUrl || !imageUrl.startsWith('http')) return;
  const match = imageUrl.match(/upload\/(?:v\d+\/)?(.+)\.[a-zA-Z]+$/);
  if (!match) return;
  try {
    await cloudinary.uploader.destroy(match[1]);
  } catch (error) {
    console.error('Gagal menghapus foto lama:', error);
  }
};

// LIHAT SEMUA MENU (bisa filter ?category_id=1 dan cari ?search=aceh)
export const getAllMenus = async (req: Request, res: Response) => {
  try {
    const { category_id, search } = req.query;
    let sql = 'SELECT * FROM products WHERE 1=1';
    const params: (string | number)[] = [];

    if (category_id) {
      sql += ' AND category_id = ?';
      params.push(Number(category_id));
    }
    if (search) {
      sql += ' AND name LIKE ?';
      params.push(`%${search}%`);
    }

    const [rows] = await db.query<RowDataPacket[]>(sql, params);
    res.json({ success: true, message: 'Daftar menu', data: rows });
  } catch (error) {
    console.error(error);
    res.status(500).json({ success: false, message: 'Gagal mengambil data menu' });
  }
};

// LIHAT SATU MENU
export const getMenuById = async (req: Request, res: Response) => {
  try {
    const [rows] = await db.query<RowDataPacket[]>(
      'SELECT * FROM products WHERE id = ?',
      [req.params.id]
    );
    if (rows.length === 0) {
      return res.status(404).json({ success: false, message: 'Menu tidak ditemukan' });
    }
    res.json({ success: true, message: 'Detail menu', data: rows[0] });
  } catch (error) {
    console.error(error);
    res.status(500).json({ success: false, message: 'Gagal mengambil data menu' });
  }
};

// TAMBAH MENU
export const createMenu = async (req: Request, res: Response) => {
  try {
    const { category_id, name, description, price, is_available } = req.body;

    const [cat] = await db.query<RowDataPacket[]>(
      'SELECT id FROM categories WHERE id = ?',
      [category_id]
    );
    if (cat.length === 0) {
      return res.status(400).json({ success: false, message: 'Kategori tidak ditemukan' });
    }

    const [result] = await db.query<ResultSetHeader>(
      'INSERT INTO products (category_id, name, description, price, is_available) VALUES (?, ?, ?, ?, ?)',
      [category_id, name, description || null, price, is_available ?? 1]
    );

    res.status(201).json({
      success: true,
      message: 'Menu berhasil ditambahkan',
      data: { id: result.insertId, category_id, name, description, price },
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ success: false, message: 'Gagal menambah menu' });
  }
};

// UBAH MENU (foto tidak ikut berubah, foto lewat endpoint upload)
export const updateMenu = async (req: Request, res: Response) => {
  try {
    const { category_id, name, description, price, is_available } = req.body;

    const [cat] = await db.query<RowDataPacket[]>(
      'SELECT id FROM categories WHERE id = ?',
      [category_id]
    );
    if (cat.length === 0) {
      return res.status(400).json({ success: false, message: 'Kategori tidak ditemukan' });
    }

    const [result] = await db.query<ResultSetHeader>(
      'UPDATE products SET category_id = ?, name = ?, description = ?, price = ?, is_available = ? WHERE id = ?',
      [category_id, name, description || null, price, is_available ?? 1, req.params.id]
    );
    if (result.affectedRows === 0) {
      return res.status(404).json({ success: false, message: 'Menu tidak ditemukan' });
    }

    res.json({ success: true, message: 'Menu berhasil diubah' });
  } catch (error) {
    console.error(error);
    res.status(500).json({ success: false, message: 'Gagal mengubah menu' });
  }
};

// UPLOAD FOTO MENU (ke Cloudinary)
// UPLOAD FOTO MENU (ke Cloudinary)
export const uploadMenuImage = async (req: Request, res: Response) => {
  try {
    if (!req.file) {
      return res.status(400).json({ success: false, message: 'File foto wajib dikirim' });
    }

    // 1. Pastikan menunya ada
    const [rows] = await db.query<RowDataPacket[]>(
      'SELECT image FROM products WHERE id = ?',
      [req.params.id]
    );
    if (rows.length === 0) {
      return res.status(404).json({ success: false, message: 'Menu tidak ditemukan' });
    }

    // Catat dulu: menu ini sudah punya foto atau belum
    const hadImage = Boolean(rows[0].image);

    // 2. Kirim foto ke Cloudinary
    const uploaded = await uploadToCloudinary(req.file.buffer);

    // 3. Hapus foto lama (kalau ada)
    await deleteFromCloudinary(rows[0].image);

    // 4. Simpan alamat foto ke database
    await db.query('UPDATE products SET image = ? WHERE id = ?', [
      uploaded.secure_url,
      req.params.id,
    ]);

    res.json({
      success: true,
      message: hadImage
        ? 'Foto lama berhasil diganti dengan foto baru'
        : 'Foto berhasil diunggah',
      data: {
        image: uploaded.secure_url,
        replaced: hadImage,
      },
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ success: false, message: 'Gagal mengunggah foto' });
  }
};

// HAPUS MENU
export const deleteMenu = async (req: Request, res: Response) => {
  try {
    const [rows] = await db.query<RowDataPacket[]>(
      'SELECT image FROM products WHERE id = ?',
      [req.params.id]
    );

    const [result] = await db.query<ResultSetHeader>(
      'DELETE FROM products WHERE id = ?',
      [req.params.id]
    );
    if (result.affectedRows === 0) {
      return res.status(404).json({ success: false, message: 'Menu tidak ditemukan' });
    }

    // Hapus fotonya di Cloudinary juga
    if (rows.length > 0) {
      await deleteFromCloudinary(rows[0].image);
    }

    res.json({ success: true, message: 'Menu berhasil dihapus' });
  } catch (error: any) {
    if (error.code === 'ER_ROW_IS_REFERENCED_2') {
      return res.status(409).json({
        success: false,
        message: 'Menu tidak bisa dihapus karena sudah pernah dipesan. Ubah menjadi tidak tersedia saja.',
      });
    }
    console.error(error);
    res.status(500).json({ success: false, message: 'Gagal menghapus menu' });
  }
};