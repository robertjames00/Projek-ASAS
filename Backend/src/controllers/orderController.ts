import { Response } from 'express';
import { ResultSetHeader, RowDataPacket } from 'mysql2';
import db from '../config/db';
import { AuthRequest } from '../middleware/auth';

// Error khusus untuk kesalahan dari pelanggan (bukan kesalahan server)
class OrderError extends Error {}

// Aturan perpindahan status: dari status apa boleh ke status apa
const statusFlow: Record<string, string[]> = {
  pending: ['diproses', 'dibatalkan'],
  diproses: ['siap', 'dibatalkan'],
  siap: ['selesai'],
  selesai: [],
  dibatalkan: [],
};

// Fungsi bantu: ambil isi pesanan (menu apa saja) untuk beberapa pesanan sekaligus
const getItemsByOrderIds = async (orderIds: number[]) => {
  if (orderIds.length === 0) return [];
  const [details] = await db.query<RowDataPacket[]>(
    `SELECT d.transaction_id, d.product_id, p.name, d.quantity, d.price, d.spice_level
     FROM transaction_details d
     JOIN products p ON p.id = d.product_id
     WHERE d.transaction_id IN (?)`,
    [orderIds]
  );
  return details;
};

// BUAT PESANAN (customer)
export const createOrder = async (req: AuthRequest, res: Response) => {
  const conn = await db.getConnection();
  try {
    const { table_number, notes, items } = req.body;

    await conn.beginTransaction();

    // 1. Hitung total, harga diambil dari database
    let total = 0;
    const details: { product_id: number; quantity: number; price: number; spice_level: number }[] = [];

    for (const item of items) {
      const [rows] = await conn.query<RowDataPacket[]>(
        'SELECT name, price, is_available FROM products WHERE id = ?',
        [item.product_id]
      );

      if (rows.length === 0) {
        throw new OrderError(`Menu dengan id ${item.product_id} tidak ditemukan`);
      }
      if (!rows[0].is_available) {
        throw new OrderError(`Menu ${rows[0].name} sedang habis`);
      }

      const price = Number(rows[0].price);
      total += price * item.quantity;

      details.push({
        product_id: item.product_id,
        quantity: item.quantity,
        price,
        spice_level: item.spice_level ?? 0,
      });
    }

    // 2. Simpan data pesanan
    const [order] = await conn.query<ResultSetHeader>(
      'INSERT INTO transactions (user_id, table_number, total_price, notes) VALUES (?, ?, ?, ?)',
      [req.user!.id, table_number, total, notes || null]
    );

    // 3. Simpan isi pesanan
    for (const d of details) {
      await conn.query(
        'INSERT INTO transaction_details (transaction_id, product_id, quantity, price, spice_level) VALUES (?, ?, ?, ?, ?)',
        [order.insertId, d.product_id, d.quantity, d.price, d.spice_level]
      );
    }

    // 4. Semua berhasil, simpan permanen
    await conn.commit();

    res.status(201).json({
      success: true,
      message: 'Pesanan berhasil dibuat',
      data: {
        id: order.insertId,
        table_number,
        total_price: total,
        status: 'pending',
      },
    });
  } catch (error) {
    await conn.rollback();

    if (error instanceof OrderError) {
      return res.status(400).json({ success: false, message: error.message });
    }
    console.error(error);
    res.status(500).json({ success: false, message: 'Gagal membuat pesanan' });
  } finally {
    conn.release();
  }
};

// LIHAT RIWAYAT PESANAN SENDIRI (customer)
export const getMyOrders = async (req: AuthRequest, res: Response) => {
  try {
    const [orders] = await db.query<RowDataPacket[]>(
      'SELECT id, table_number, total_price, notes, status, created_at FROM transactions WHERE user_id = ? ORDER BY created_at DESC, id DESC',
      [req.user!.id]
    );

    const details = await getItemsByOrderIds(orders.map((o) => o.id));

    const data = orders.map((o) => ({
      ...o,
      items: details.filter((d) => d.transaction_id === o.id),
    }));

    res.json({ success: true, message: 'Riwayat pesanan', data });
  } catch (error) {
    console.error(error);
    res.status(500).json({ success: false, message: 'Gagal mengambil riwayat pesanan' });
  }
};

// LIHAT SEMUA PESANAN (admin), bisa disaring ?status=pending
export const getAllOrders = async (req: AuthRequest, res: Response) => {
  try {
    const { status } = req.query;
    let sql = `SELECT t.id, t.user_id, u.name AS customer_name, t.table_number,
                      t.total_price, t.notes, t.status, t.created_at
               FROM transactions t
               JOIN users u ON u.id = t.user_id
               WHERE 1=1`;
    const params: string[] = [];

    if (status) {
      sql += ' AND t.status = ?';
      params.push(String(status));
    }
    sql += ' ORDER BY t.created_at DESC, t.id DESC';

    const [orders] = await db.query<RowDataPacket[]>(sql, params);
    const details = await getItemsByOrderIds(orders.map((o) => o.id));

    const data = orders.map((o) => ({
      ...o,
      items: details.filter((d) => d.transaction_id === o.id),
    }));

    res.json({ success: true, message: 'Daftar semua pesanan', data });
  } catch (error) {
    console.error(error);
    res.status(500).json({ success: false, message: 'Gagal mengambil data pesanan' });
  }
};

// LIHAT SATU PESANAN (pemilik atau admin)
export const getOrderById = async (req: AuthRequest, res: Response) => {
  try {
    const [rows] = await db.query<RowDataPacket[]>(
      `SELECT t.id, t.user_id, u.name AS customer_name, t.table_number,
              t.total_price, t.notes, t.status, t.created_at
       FROM transactions t
       JOIN users u ON u.id = t.user_id
       WHERE t.id = ?`,
      [req.params.id]
    );
    if (rows.length === 0) {
      return res.status(404).json({ success: false, message: 'Pesanan tidak ditemukan' });
    }

    const order = rows[0];

    // Customer hanya boleh melihat pesanan miliknya sendiri
    if (req.user!.role !== 'admin' && order.user_id !== req.user!.id) {
      return res.status(403).json({ success: false, message: 'Akses ditolak' });
    }

    const details = await getItemsByOrderIds([order.id]);
    res.json({ success: true, message: 'Detail pesanan', data: { ...order, items: details } });
  } catch (error) {
    console.error(error);
    res.status(500).json({ success: false, message: 'Gagal mengambil data pesanan' });
  }
};

// UBAH STATUS PESANAN (admin)
export const updateOrderStatus = async (req: AuthRequest, res: Response) => {
  try {
    const { status } = req.body;

    const [rows] = await db.query<RowDataPacket[]>(
      'SELECT status FROM transactions WHERE id = ?',
      [req.params.id]
    );
    if (rows.length === 0) {
      return res.status(404).json({ success: false, message: 'Pesanan tidak ditemukan' });
    }

    const currentStatus: string = rows[0].status;
    if (!statusFlow[currentStatus].includes(status)) {
      return res.status(400).json({
        success: false,
        message: `Status tidak bisa diubah dari ${currentStatus} ke ${status}`,
      });
    }

    await db.query('UPDATE transactions SET status = ? WHERE id = ?', [status, req.params.id]);

    res.json({ success: true, message: `Status pesanan diubah menjadi ${status}` });
  } catch (error) {
    console.error(error);
    res.status(500).json({ success: false, message: 'Gagal mengubah status pesanan' });
  }
};

// BATALKAN PESANAN (customer, hanya pesanan miliknya yang masih pending)
export const cancelOrder = async (req: AuthRequest, res: Response) => {
  try {
    const [rows] = await db.query<RowDataPacket[]>(
      'SELECT user_id, status FROM transactions WHERE id = ?',
      [req.params.id]
    );
    if (rows.length === 0) {
      return res.status(404).json({ success: false, message: 'Pesanan tidak ditemukan' });
    }

    if (rows[0].user_id !== req.user!.id) {
      return res.status(403).json({ success: false, message: 'Akses ditolak' });
    }
    if (rows[0].status !== 'pending') {
      return res.status(400).json({
        success: false,
        message: 'Pesanan sudah diproses, tidak bisa dibatalkan',
      });
    }

    await db.query("UPDATE transactions SET status = 'dibatalkan' WHERE id = ?", [req.params.id]);

    res.json({ success: true, message: 'Pesanan berhasil dibatalkan' });
  } catch (error) {
    console.error(error);
    res.status(500).json({ success: false, message: 'Gagal membatalkan pesanan' });
  }
};