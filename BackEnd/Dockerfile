# API Node chạy trong container; deploy/docker-compose.yml dựng và chạy ảnh này.
# Media (uploads/ ~2,6 GB, data/audio/ ~640 MB) không nằm trong ảnh mà gắn vào
# bằng volume, nên cập nhật mã không phải chép lại media và ngược lại.
FROM node:22-alpine

ENV NODE_ENV=production
WORKDIR /app

# Cài thư viện trước khi chép mã: sửa mã mà không đổi package-lock.json thì
# lần dựng sau dùng lại lớp này. bcrypt có sẵn bản dựng cho musl nên không cần trình biên dịch.
COPY package.json package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force

# Mã thuộc root để tiến trình không tự sửa được mã; chỉ hai thư mục media thuộc user node.
COPY . .
RUN mkdir -p uploads data/audio && chown node:node uploads data/audio

USER node
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 \
  CMD node -e "fetch('http://127.0.0.1:3000/').then((r) => process.exit(r.ok ? 0 : 1), () => process.exit(1))"
CMD ["node", "src/server.js"]
