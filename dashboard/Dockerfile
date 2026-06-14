FROM node:24-alpine

RUN apk add --no-cache docker-cli curl jq

WORKDIR /app

# Use patched local sources (multi-agent + real-time refresh)
COPY server.js index.html /app/
COPY scripts /app/scripts/

# Fail build if inline dashboard JS has syntax errors
RUN node -e "const fs=require('fs');const h=fs.readFileSync('/app/index.html','utf8');const s=[...h.matchAll(/<script>([\\s\\S]*?)<\\/script>/g)].map(m=>m[1]);for(const [i,x] of s.entries()){try{new Function(x);}catch(e){console.error('index.html script',i,e.message);process.exit(1);}}"

RUN chown -R node:node /app

USER node

ENV NODE_ENV=production
ENV DASHBOARD_PORT=3001
ENV DASHBOARD_ALLOW_HTTP=true

EXPOSE 3001

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD curl -sf http://127.0.0.1:${DASHBOARD_PORT:-3001}/ || exit 1

CMD ["node", "server.js"]
