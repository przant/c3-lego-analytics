# Stage 1: Builder
FROM golang:1.23.4-bookworm AS builder

# Allow Go to automatically download the required toolchain version
ENV GOTOOLCHAIN=auto

WORKDIR /build

# Copy go mod files
COPY go.mod go.sum ./

# Download dependencies
RUN go mod download

# Copy source code
COPY . .

# Build static binary
RUN CGO_ENABLED=0 GOOS=linux go build -ldflags=' -w -s' -o api main.go

# Stage 2: Runtime
FROM alpine:3.21

# Install wget for health checks
RUN apk add --no-cache wget

# Create non-root user
RUN adduser -D -u 1000 gouser

# Copy binary from builder
COPY --from=builder --chown=gouser:gouser /build/api /app/api

# Switch to non-root user
USER gouser

# Set working directory
WORKDIR /app

# Expose port
EXPOSE 8080

# Run the application
CMD [ "./api" ]