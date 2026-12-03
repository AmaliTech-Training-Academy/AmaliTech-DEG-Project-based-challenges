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

CMD ["node", "index.js"]
