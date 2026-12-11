import path from "path";
import dotenv from "dotenv";
import mysql from "mysql2/promise";

dotenv.config({ path: path.resolve(__dirname, "../../.env") });

const required = ["DB_HOST", "DB_PORT", "DB_USER", "DB_PASS", "DB_NAME", "DB_SSL_CA_BASE64"];
const missing = required.filter((k) => !process.env[k]);
if (missing.length) {
  throw new Error(`Variabel environment belum diisi: ${missing.join(", ")}`);
}

const db = mysql.createPool({
  host: process.env.DB_HOST,
  port: Number(process.env.DB_PORT),
  user: process.env.DB_USER,
  password: process.env.DB_PASS,
  database: process.env.DB_NAME,
  ssl: {
    ca: Buffer.from(process.env.DB_SSL_CA_BASE64!, "base64").toString("utf-8"),
  },
});

export default db;
