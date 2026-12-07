# Multiplayer server: the game rules (src/sim) plus the room server, bundled into one file.
# The build runs the multiplayer tests; the image itself has no node_modules at all.
FROM node:26-alpine AS build
WORKDIR /src
COPY package.json package-lock.json ./
RUN npm ci --no-audit --no-fund
COPY . .
RUN npx vitest run tests/mp.test.ts tests/game.test.ts && npm run build:mp

FROM node:26-alpine
# The server only needs node. npm, npx and corepack come with the base image and bring their
# own copies of tar and friends; a critical CVE in npm's tar (CVE-2026-59873) showed up in the
# daily scan while the server never runs npm. Removing them removes that whole class of finding.
RUN apk upgrade --no-cache \
 && rm -rf /usr/local/lib/node_modules/npm /usr/local/lib/node_modules/corepack \
           /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/corepack
WORKDIR /app
COPY --from=build /src/dist-server/mp.cjs ./mp.cjs
USER node
ENV MP_PORT=8001
EXPOSE 8001
CMD ["node", "mp.cjs"]
