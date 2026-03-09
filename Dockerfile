FROM node:18-alpine

# Install git for clone/push operations
RUN apk add --no-cache git

WORKDIR /app

# Copy package files
COPY package*.json ./
RUN npm ci --only=production

# Copy agent definitions, config, docs, and scripts
COPY .opencode/ ./.opencode/
COPY docs/ ./docs/
COPY opencode.json ./
COPY scripts/ ./scripts/
COPY src/ ./src/

# Make scripts executable
RUN chmod +x scripts/*.sh

# Expose port for Railway (health check / webhook)
ENV PORT=3000
EXPOSE 3000

CMD ["npm", "start"]
