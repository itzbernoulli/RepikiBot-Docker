# Stage 1: Base image with pinned version for reproducibility
FROM node:18-alpine

# Set working directory
WORKDIR /app

# Copy package files first for better layer caching
COPY package.json ./

# Install production dependencies only
RUN npm install --production

# Copy application source code
COPY . .

# Create a non-root user for security
RUN adduser -D todouser && chown -R todouser:todouser /app

# Switch to non-root user
USER todouser

# Expose the application port
EXPOSE 3000

# Start the application
CMD ["node", "src/index.js"]
