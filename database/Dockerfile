# Use specific PostgreSQL version with commit hash for reproducibility
# postgres:16.6-bookworm as of December 2024
# To find the digest: docker pull postgres:16.6-bookworm && docker images --digests postgres
FROM postgres:16.6-bookworm@sha256:d0f363f8366fbc3f52d172c6e76bc27151c3d643b870e1062b4e8bfe65baf609

# Metadata
LABEL maintainer="C3-UNAM Research Project"
LABEL description="PostgreSQL 16.6 with Lego dataset for analytics demo"
LABEL version="1.0"

# Install curl for healthchecks (not included in postgres slim images)
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
    curl \
    ca-certificates && \
    rm -rf /var/lib/apt/lists/*

# Create application user (non-root)
# PostgreSQL container already runs as 'postgres' user (UID 999), but we'll be explicit
# The postgres user is created by the base image, so we just ensure proper ownership
RUN mkdir -p /docker-entrypoint-initdb.d && \
    chown -R postgres:postgres /docker-entrypoint-initdb.d

# Copy initialization scripts
# PostgreSQL runs scripts in /docker-entrypoint-initdb.d/ in alphabetical order
# 01- runs first (downloads and loads lego.sql with tables+data)
# 02- runs second (adds indexes and optimizations)
# 03- runs third (creates read-only user)
COPY --chown=postgres:postgres download-data.sh /docker-entrypoint-initdb.d/01-load-lego-data.sh
COPY --chown=postgres:postgres init.sql /docker-entrypoint-initdb.d/02-add-indexes.sql
COPY --chown=postgres:postgres create-readonly-user.sql /docker-entrypoint-initdb.d/03-create-readonly-user.sql

# Make download script executable
RUN chmod +x /docker-entrypoint-initdb.d/01-load-lego-data.sh

# Health check - verify PostgreSQL is accepting connections
# Runs as postgres user (same as the server process)
HEALTHCHECK --interval=10s --timeout=5s --start-period=30s --retries=5 \
    CMD pg_isready -U ${POSTGRES_USER:-postgres} -d ${POSTGRES_DB:-postgres} || exit 1

# PostgreSQL specific configurations for better performance and security
# These are recommendations, can be tuned based on workload
ENV POSTGRES_INITDB_ARGS="--encoding=UTF8 --locale=en_US.utf8"

# Explicitly switch to postgres user for Podman compatibility
# Docker does this implicitly via the base image's entrypoint,
# but Podman requires explicit USER directive
USER postgres

# The base postgres image handles running the server
# No need to override CMD