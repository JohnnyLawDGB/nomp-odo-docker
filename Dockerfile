# NOMP Odocrypt Pool - Docker Build
# Uses Node 10 for legacy bignum/V8 API compatibility

FROM node:10-buster

# Switch to archived Debian repos (Buster is EOL)
RUN sed -i 's|http://deb.debian.org/debian|http://archive.debian.org/debian|g' /etc/apt/sources.list && \
    sed -i 's|http://security.debian.org/debian-security|http://archive.debian.org/debian-security|g' /etc/apt/sources.list && \
    sed -i '/buster-updates/d' /etc/apt/sources.list

# Install Python 2.7 and build dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    python2.7 \
    python2.7-dev \
    build-essential \
    libssl-dev \
    libgmp-dev \
    && rm -rf /var/lib/apt/lists/* \
    && ln -sf /usr/bin/python2.7 /usr/bin/python

# Verify installations
RUN node --version && npm --version && python --version

# Set working directory
WORKDIR /app

# Copy package files first for better caching
COPY package.json ./

# Install dependencies
RUN npm install

# Copy the rest of the application
COPY . .

# Expose ports
# 3334 - Stratum port for miners
# 8080 - Web interface
# 17117 - CLI port
EXPOSE 3334 8080 17117

# Start the pool
CMD ["node", "init.js"]
