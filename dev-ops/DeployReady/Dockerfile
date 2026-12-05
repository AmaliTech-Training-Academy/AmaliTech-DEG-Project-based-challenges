FROM node:22-alpine

# Set the working directory for the container
WORKDIR /app

# Set production environment and default port
ENV NODE_ENV=production
ENV PORT=3000

# Cache the dependency layer until the package files change.
COPY app/package.json app/package-lock.json ./
RUN npm ci --omit=dev && npm cache clean --force

COPY app/index.js ./

# Run the API as the non-root user
USER node

EXPOSE 3000

# Simple monitoring
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD ["node", "-e", "fetch('http://127.0.0.1:' + process.env.PORT + '/health').then(async response => { const body = await response.json(); if (response.status !== 200 || body.status !== 'ok') process.exitCode = 1; }).catch(error => { console.error(error.message); process.exitCode = 1; })"]


CMD ["node", "index.js"]
