import multer from 'multer';

// Foto ditampung sebentar di memori, lalu dikirim ke Cloudinary (tidak disimpan di folder)
const upload = multer({
  storage: multer.memoryStorage(),
  limits: { fileSize: 2 * 1024 * 1024 }, // maksimal 2 MB
  fileFilter: (req, file, cb) => {
    if (file.mimetype === 'image/jpeg' || file.mimetype === 'image/png') {
      cb(null, true);
    } else {
      cb(new Error('Hanya file JPG atau PNG yang diperbolehkan'));
    }
  },
});

export default upload;