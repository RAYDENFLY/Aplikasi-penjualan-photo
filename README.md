# Photo Marketplace API

Simple Backend REST API built with Node.js, Express, TypeScript, and PostgreSQL.

## Architecture
- **Language**: TypeScript (Node.js)
- **Framework**: Express.js
- **Database**: PostgreSQL (Raw SQL queries via `pg`)
- **Deployment**: Docker & Vercel ready

## Setup

### Prerequisites
- Node.js
- PostgreSQL running locally or in cloud

### Installation
1. Install dependencies:
   ```bash
   npm install
   ```
2. Setup Environment Variables:
   - Copy `.env.example` to `.env`
   - Update `DATABASE_URL` with your Postgres connection string.

3. Database Setup:
   - Run the SQL commands in `schema.sql` in your PostgreSQL database to create tables.

### Running Locally
```bash
npm run dev
```

### Docker
1. Build image:
   ```bash
   docker build -t photo-api .
   ```
2. Run container:
   ```bash
   docker run -p 3000:3000 --env-file .env photo-api
   ```

### Vercel Deployment
1. Install Vercel CLI or connect GitHub repo to Vercel.
2. `vercel.json` is configured.
3. Add `DATABASE_URL` to Vercel Environment Variables.
4. Deploy!

## API Endpoints

- `GET /photos`: List all photos
- `GET /photos/:id`: Detail photo
- `POST /photos`: Upload photo (Body: title, price, preview_url, original_url, photographer_id)
- `POST /orders`: Buy photo (Body: user_id, photo_id)
- `GET /users/:id/orders`: List user orders


Cara Pakai: Cukup double-click file run_docker.bat di folder project. Itu akan otomatis melakukan build image dan menjalankan container.

Catatan: Jika Anda sudah pernah menjalankan container postgres sebelumnya (volumenya sudah ada), schema mungkin tidak otomatis berjalan. Anda mungkin perlu menghapus volume lama dulu: docker-compose down -v Lalu jalankan run_docker.bat lagi.

Cara running ngrok:
`ngrok http 3000`