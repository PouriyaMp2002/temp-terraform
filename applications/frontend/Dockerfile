FROM node:22-alpine AS builder

WORKDIR /app

COPY package*.json ./

RUN if [ -f package-lock.json ]; then \
      npm ci; \
    else \
      npm install; \
    fi

COPY . .

RUN npm run build


FROM nginx:1.30.8-alpine-slim
RUN apk upgrade --no-cache && nginx -v

COPY --from=builder /app/dist /usr/share/nginx/html

COPY nginx.conf /etc/nginx/nginx.conf
RUN nginx -t

EXPOSE 80
CMD ["nginx", "-g", "daemon off"]