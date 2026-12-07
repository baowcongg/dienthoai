# Chatbot tìm kiếm điện thoại (bán buôn)

Backend FastAPI (Python) + frontend React/Vite (TypeScript). Kế hoạch: `plans/261026-2030-phone-wholesale-chatbot/plan.md`.

## Chạy dev

```bash
# Backend (cổng 8100)
cd backend
python -m venv .venv
.venv\Scripts\python.exe -m pip install -r requirements.txt   # Windows; Linux/macOS: .venv/bin/python
cp .env.example .env            # điền GEMINI_API_KEY, LEADS_ADMIN_PASSWORD
.venv\Scripts\python.exe -m app.db.seed                       # nạp 36 điện thoại mẫu
.venv\Scripts\python.exe -m uvicorn app.main:app --port 8100 --reload

# Frontend (cổng 5173, proxy /api -> 8100)
cd frontend && npm install && npm run dev
```

## Cấu trúc

Sơ đồ gốc: `docs/stucture-repo.doc` (dự án mẫu dùng Vue + RAG + Docker; repo này giữ React, mới có pipeline nạp dữ liệu, chưa có phần truy xuất RAG).

```
backend/
  app/
    main.py
    api/v1/        chat.py, products.py, health.py   (route)
    core/          config.py, logging.py
    schemas/       chat.py, product.py               (pydantic)
    services/      chat_service.py, chat_tool_*.py, price_tier_calculator.py, ...
    repositories/  chat_repository.py, product_repository.py   (SQL)
    db/            session.py, models.py, seed.py, seed_data.py
  tests/
  pyproject.toml
frontend/src/
  components/      chat/ (chat-widget, chat-message, chat-input, chat-history), product-*.tsx, ...
  pages/           home-page.tsx
  services/        chat-api.ts
  stores/          chat-store.ts, use-products.ts
  types/           chat.ts, product.ts
ai_pipeline/       pipeline nạp dữ liệu chạy riêng (không import backend)
  ingestion/       loader.py, chunker.py, indexer.py, run.py
  embeddings/      embedding_model.py
  data/documents/  đặt file .md / .txt / .pdf vào đây
  tests/
docker-compose.yml Postgres + pgvector cho pipeline (cổng 5433, chỉ localhost)
```

## Pipeline nạp dữ liệu (chạy riêng)

Documents → Loader → Chunking → Embedding (OpenAI `text-embedding-3-small`) → pgvector.
Chạy lại an toàn: file không đổi (cùng hash) bị bỏ qua, không tốn lượt embedding; file đổi thì chunk cũ được thay trong một transaction.

```bash
docker compose up -d                                   # Postgres + pgvector (cần bật Docker Desktop)
cd ai_pipeline
python -m venv .venv && .venv\Scripts\python.exe -m pip install -r requirements.txt
cp .env.example .env                                   # điền OPENAI_API_KEY
cd ..                                                  # các lệnh dưới chạy từ thư mục gốc repo
# đặt tài liệu vào ai_pipeline/data/documents/ (dùng python của ai_pipeline/.venv)
python -m ai_pipeline.ingestion.run --dry-run          # chỉ đọc + chia đoạn, không gọi API, không cần DB
python -m ai_pipeline.ingestion.run                    # nạp thật
```

Đổi `EMBEDDING_DIMENSIONS` sau khi đã nạp thì phải xóa bảng `document_chunks` (pipeline từ chối chạy khi cột vector lệch chiều).

## Test

```bash
cd backend && .venv\Scripts\python.exe -m pytest
cd ai_pipeline && .venv\Scripts\python.exe -m pytest   # test ghi pgvector tự bỏ qua nếu Postgres chưa chạy
cd frontend && npm run build
```

Dữ liệu cá nhân (SĐT khách) nằm trong `backend/data/phones.db` — không commit, bảo vệ file khi deploy.
