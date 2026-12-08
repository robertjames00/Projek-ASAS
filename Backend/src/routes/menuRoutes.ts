import { Router } from 'express';
import { body, param } from 'express-validator';
import {
  getAllMenus,
  getMenuById,
  createMenu,
  updateMenu,
  uploadMenuImage,
  deleteMenu,
} from '../controllers/menuController';
import { validate } from '../middleware/validate';
import { auth, onlyRole } from '../middleware/auth';
import upload from '../middleware/upload';

const router = Router();

const idRule = param('id').isInt({ min: 1 }).withMessage('Id menu harus berupa angka');

const menuRules = [
  body('category_id').isInt({ min: 1 }).withMessage('Kategori wajib diisi'),
  body('name').trim().notEmpty().withMessage('Nama menu wajib diisi'),
  body('price').isFloat({ gt: 0 }).withMessage('Harga harus lebih dari 0'),
];

// Semua yang sudah login boleh lihat
router.get('/', auth, getAllMenus);
router.get('/:id', auth, idRule, validate, getMenuById);

// Hanya admin
router.post('/', auth, onlyRole('admin'), menuRules, validate, createMenu);
router.put('/:id', auth, onlyRole('admin'), idRule, menuRules, validate, updateMenu);
router.post('/:id/image', auth, onlyRole('admin'), idRule, validate, upload.single('image'), uploadMenuImage);
router.delete('/:id', auth, onlyRole('admin'), idRule, validate, deleteMenu);

export default router;