import { Router } from 'express';
import { getAllCategories } from '../controllers/categoryController';
import { auth } from '../middleware/auth';

const router = Router();

router.get('/', auth, getAllCategories);

export default router;