import { Request, Response } from 'express';
import { RowDataPacket } from 'mysql2';
import db from '../config/db';

export const getAllCategories = async (req: Request, res: Response) => {
  try {
    const [rows] = await db.query<RowDataPacket[]>(
      'SELECT id, name FROM categories ORDER BY id'
    );
    res.json({ success: true, message: 'Daftar kategori', data: rows });
  } catch (error) {
    console.error(error);
    res.status(500).json({ success: false, message: 'Gagal mengambil data kategori' });
  }
};