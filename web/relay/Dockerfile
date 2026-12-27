FROM node:24-alpine
WORKDIR /opt/peekpal
COPY package*.json ./
RUN npm ci --ignore-scripts --omit=dev && mkdir /data && chown node:node /data
COPY server.mjs store.mjs schema.mjs worker.mjs pair.html plane.html LICENSE ./
COPY drizzle/0000_flight.sql ./drizzle/
ENV HOST=0.0.0.0 PORT=8787 PEEKPAL_DB=/data/peekpal.sqlite
USER node
EXPOSE 8787
CMD ["node", "server.mjs"]
