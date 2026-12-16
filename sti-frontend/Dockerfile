# Build stage
FROM node:22-alpine AS builder

WORKDIR /app

COPY package.json package-lock.json ./
RUN npm ci

ARG VITE_API_URL=
ENV VITE_API_URL=${VITE_API_URL}

COPY . .
RUN npm run build

# Runtime stage
FROM nginx:alpine

ENV PORT=80 \
    BACKEND_URL=http://backend:8000

COPY --from=builder /app/dist /usr/share/nginx/html
COPY 25-set-resolver.sh /docker-entrypoint.d/25-set-resolver.sh
COPY nginx.conf.template /etc/nginx/templates/default.conf.template
RUN sed -i 's/\r$//' /docker-entrypoint.d/25-set-resolver.sh \
    && chmod +x /docker-entrypoint.d/25-set-resolver.sh \
    && chmod -R 777 /etc/nginx/conf.d /var/cache/nginx /var/run /var/log/nginx

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
