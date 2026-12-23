FROM node:22-alpine AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
# The gateway URL is baked into the bundle at build time.
ARG VITE_OTLP_GATEWAY_URL=http://localhost:4318
ENV VITE_OTLP_GATEWAY_URL=${VITE_OTLP_GATEWAY_URL}
RUN npm run build

FROM nginx:1.29-alpine
COPY --from=build /app/dist /usr/share/nginx/html
