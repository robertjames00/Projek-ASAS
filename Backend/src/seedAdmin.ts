import bcrypt from 'bcryptjs';
import dotenv from 'dotenv';
import { RowDataPacket } from 'mysql2';
import db from './config/db';

dotenv.config();

const ADMIN_NAME = 'admin wanto';
const ADMIN_EMAIL = 'ADMIN_EMAIL';
const ADMIN_PASSWORD = 'ADMIN_PASSWORD';

const seedAdmin = async () => {
  try {
    // 1. Cek apakah admin sudah ada
    const [existing] = await db.query<RowDataPacket[]>(
      'SELECT id FROM users WHERE email = ?',
      [ADMIN_EMAIL]
    );
    if (existing.length > 0) {
      console.log('Akun admin sudah ada, tidak dibuat lagi.');
      process.exit(0);
    }

    // 2. Acak password
    const hashedPassword = await bcrypt.hash(ADMIN_PASSWORD, 10);

    // 3. Simpan ke database dengan role admin
    await db.query(
      'INSERT INTO users (name, email, password, role) VALUES (?, ?, ?, ?)',
      [ADMIN_NAME, ADMIN_EMAIL, hashedPassword, 'admin']
    );

    console.log('Akun admin berhasil dibuat.');
    console.log('Email   :', ADMIN_EMAIL);
    console.log('Password:', ADMIN_PASSWORD);
    process.exit(0);
  } catch (error) {
    console.error('Gagal membuat admin:', error);
    process.exit(1);
  }
};

seedAdmin();