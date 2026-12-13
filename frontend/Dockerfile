FROM node:20-bookworm-slim AS build
WORKDIR /code
COPY package.json ./
RUN npm install
COPY . .
RUN npm run build

FROM node:20-bookworm-slim
WORKDIR /code
ENV NODE_ENV=production NITRO_PORT=3000 NITRO_HOST=0.0.0.0
COPY --from=build /code/.output ./.output
EXPOSE 3000
CMD ["node", ".output/server/index.mjs"]
