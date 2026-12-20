# Một container cho cả web lẫn API, dùng trên Render Free (render.yaml).
# Media không nằm trong ảnh: server lấy từ kho Hugging Face riêng tư qua HF_MEDIA_REPO.
FROM ghcr.io/cirruslabs/flutter:3.29.3 AS web
WORKDIR /src
COPY FrontEnd/pubspec.yaml FrontEnd/pubspec.lock ./
RUN flutter pub get
COPY FrontEnd/ ./
# Chỉ nhận giá trị công khai. Đừng khai thêm ARG cho secret: giá trị ARG nằm lại trong lịch sử ảnh.
ARG API_BASE_URL
# OAuth client ID của Google; bỏ trống thì bản web không có nút đăng nhập Google.
ARG GOOGLE_CLIENT_ID
RUN test -n "$API_BASE_URL" && flutter build web --release --dart-define=API_BASE_URL="$API_BASE_URL" --dart-define=GOOGLE_CLIENT_ID="$GOOGLE_CLIENT_ID"

FROM node:22-alpine
ENV NODE_ENV=production WEB_ROOT=/app/web
WORKDIR /app
COPY BackEnd/package.json BackEnd/package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force
COPY BackEnd/ ./
COPY --from=web /src/build/web ./web
RUN mkdir -p uploads data/audio && chown node:node uploads data/audio
USER node
EXPOSE 3000
CMD ["node", "src/server.js"]
