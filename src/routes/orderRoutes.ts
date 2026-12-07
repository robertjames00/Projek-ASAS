import { Router } from 'express';
import { body, param } from 'express-validator';
import {
  createOrder,
  getMyOrders,
  getAllOrders,
  getOrderById,
  updateOrderStatus,
  cancelOrder,
} from '../controllers/orderController';
import { validate } from '../middleware/validate';
import { auth, onlyRole } from '../middleware/auth';

const router = Router();

const idRule = param('id').isInt({ min: 1 }).withMessage('Id pesanan harus berupa angka');

const orderRules = [
  body('table_number').isInt({ min: 1 }).withMessage('Nomor meja wajib diisi dan berupa angka'),
  body('notes').optional({ nullable: true }).isLength({ max: 255 }).withMessage('Catatan maksimal 255 karakter'),
  body('items').isArray({ min: 1 }).withMessage('Pesanan minimal berisi 1 menu'),
  body('items.*.product_id').isInt({ min: 1 }).withMessage('Id menu tidak valid'),
  body('items.*.quantity').isInt({ min: 1, max: 99 }).withMessage('Jumlah harus antara 1 sampai 99'),
  body('items.*.spice_level').optional().isInt({ min: 0, max: 5 }).withMessage('Level pedas harus antara 0 sampai 5'),
];

const statusRules = [
  body('status')
    .isIn(['diproses', 'siap', 'selesai', 'dibatalkan'])
    .withMessage('Status harus salah satu dari: diproses, siap, selesai, dibatalkan'),
];

// Customer
router.post('/', auth, onlyRole('customer'), orderRules, validate, createOrder);
router.get('/my', auth, onlyRole('customer'), getMyOrders);
router.patch('/:id/cancel', auth, onlyRole('customer'), idRule, validate, cancelOrder);

// Admin
router.get('/', auth, onlyRole('admin'), getAllOrders);
router.patch('/:id/status', auth, onlyRole('admin'), idRule, statusRules, validate, updateOrderStatus);

// Pemilik pesanan atau admin (dicek di controller)
// PENTING: harus di bawah '/my', kalau di atas, kata "my" dianggap sebagai id
router.get('/:id', auth, idRule, validate, getOrderById);

export default router;