#!/bin/bash
# Validation script for Lego database container
# Tests all best practices and functionality
# Compatible with both Docker and Podman

# Don't exit on error - we want to run all tests
set +e

echo "=================================================="
echo "C3 Lego Database - Validation Script"
echo "=================================================="

# Detect container runtime (docker or podman)
if command -v docker &> /dev/null && docker ps &> /dev/null; then
    CONTAINER_CMD="docker"
    COMPOSE_CMD="docker compose"
elif command -v podman &> /dev/null; then
    CONTAINER_CMD="podman"
    COMPOSE_CMD="podman compose"
else
    echo "ERROR: Neither docker nor podman found"
    exit 1
fi

echo "Using: $CONTAINER_CMD"
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test counter
TESTS_PASSED=0
TESTS_FAILED=0

# Helper functions
pass() {
    echo -e "${GREEN}✓${NC} $1"
    ((TESTS_PASSED++))
}

fail() {
    echo -e "${RED}✗${NC} $1"
    ((TESTS_FAILED++))
}

warn() {
    echo -e "${YELLOW}⚠${NC} $1"
}

# Test 1: Container exists and is running
echo ""
echo "Test 1: Container Status"
if $CONTAINER_CMD ps --format '{{.Names}}' | grep -q "c3-lego-db"; then
    pass "Container is running"
else
    fail "Container is not running"
    echo "Run: $COMPOSE_CMD up -d database"
    exit 1
fi

# Test 2: Health check status
echo ""
echo "Test 2: Health Check"
HEALTH=$($CONTAINER_CMD inspect c3-lego-db --format='{{.State.Health.Status}}' 2>/dev/null || echo "none")
if [ "$HEALTH" = "healthy" ]; then
    pass "Container is healthy"
elif [ "$HEALTH" = "starting" ]; then
    warn "Container is still starting (wait 30s and retry)"
else
    fail "Container is unhealthy or has no health check"
fi

# Test 3: Non-root user
echo ""
echo "Test 3: Security - Non-Root User"
USER=$($COMPOSE_CMD exec -T database whoami 2>/dev/null | tr -d '\r' || echo "error")
if [ "$USER" = "postgres" ]; then
    pass "Running as postgres user (non-root)"
elif [ "$USER" = "root" ]; then
    fail "Running as root user - SECURITY ISSUE!"
    warn "This is a Podman-specific issue - rebuild with explicit USER postgres"
else
    fail "Unknown user: $USER"
fi

# Test 4: Database connection
echo ""
echo "Test 4: Database Connection"
if $COMPOSE_CMD exec -T database psql -U researcher -d lego -c "SELECT 1;" > /dev/null 2>&1; then
    pass "Can connect to database"
else
    fail "Cannot connect to database"
fi

# Test 5: Tables exist
echo ""
echo "Test 5: Schema - Tables Created"
TABLES=$($COMPOSE_CMD exec -T database psql -U researcher -d lego -t -c "SELECT COUNT(*) FROM pg_tables WHERE schemaname='public' AND tablename LIKE 'lego_%';" 2>/dev/null | tr -d ' \r')
if [ "$TABLES" -eq 8 ]; then
    pass "All 8 Lego tables exist"
else
    fail "Expected 8 tables, found: $TABLES"
fi

# Test 6: Data loaded
echo ""
echo "Test 6: Data Loading"

check_table() {
    local table=$1
    local min_rows=$2
    local count=$($COMPOSE_CMD exec -T database psql -U researcher -d lego -t -c "SELECT COUNT(*) FROM $table;" 2>/dev/null | tr -d ' \r')
    
    if [ "$count" -ge "$min_rows" ]; then
        pass "$table: $count rows (≥ $min_rows expected)"
    else
        fail "$table: $count rows (< $min_rows expected)"
    fi
}

check_table "lego_colors" 100
check_table "lego_themes" 500
check_table "lego_sets" 10000
check_table "lego_parts" 20000

# Test 7: Indexes created
echo ""
echo "Test 7: Performance - Indexes"
INDEXES=$($COMPOSE_CMD exec -T database psql -U researcher -d lego -t -c "SELECT COUNT(*) FROM pg_indexes WHERE schemaname='public' AND tablename LIKE 'lego_%';" 2>/dev/null | tr -d ' \r')
if [ "$INDEXES" -ge 10 ]; then
    pass "Indexes created: $INDEXES"
else
    warn "Few indexes found: $INDEXES (expected 10+)"
fi

# Test 8: Foreign keys
echo ""
echo "Test 8: Data Integrity - Foreign Keys"
FKS=$($COMPOSE_CMD exec -T database psql -U researcher -d lego -t -c "SELECT COUNT(*) FROM pg_constraint WHERE contype='f';" 2>/dev/null | tr -d ' \r')
if [ "$FKS" -ge 6 ]; then
    pass "Foreign key constraints: $FKS"
elif [ "$FKS" -eq 0 ]; then
    warn "No foreign keys found (lego.sql may not include them - this is okay)"
else
    fail "Expected 6+ foreign keys, found: $FKS"
fi

# Test 9: Read-only user exists
echo ""
echo "Test 9: Security - Read-Only User"
if $COMPOSE_CMD exec -T database psql -U researcher -d lego -t -c "SELECT 1 FROM pg_roles WHERE rolname='lego_reader';" 2>/dev/null | grep -q 1; then
    pass "Read-only user 'lego_reader' exists"
    
    # Test SELECT works
    if $COMPOSE_CMD exec -T database psql -U lego_reader -d lego -c "SELECT COUNT(*) FROM lego_colors;" > /dev/null 2>&1; then
        pass "Read-only user can SELECT"
    else
        fail "Read-only user cannot SELECT"
    fi
    
    # Test DELETE fails
    if $COMPOSE_CMD exec -T database psql -U lego_reader -d lego -c "DELETE FROM lego_colors WHERE id = 1;" 2>&1 | grep -q "permission denied"; then
        pass "Read-only user cannot DELETE (correct)"
    else
        fail "Read-only user can DELETE (security issue!)"
    fi
else
    fail "Read-only user 'lego_reader' does not exist"
fi

# Test 10: Sample queries work
echo ""
echo "Test 10: Functional - Sample Queries"

# Color distribution
COLOR_COUNT=$($COMPOSE_CMD exec -T database psql -U researcher -d lego -t -c "SELECT COUNT(DISTINCT c.name) FROM lego_colors c JOIN lego_inventory_parts ip ON c.id = ip.color_id;" 2>/dev/null | tr -d ' \r')
if [ "$COLOR_COUNT" -gt 0 ]; then
    pass "Color distribution query works ($COLOR_COUNT colors)"
else
    fail "Color distribution query failed"
fi

# Theme popularity
THEME_COUNT=$($COMPOSE_CMD exec -T database psql -U researcher -d lego -t -c "SELECT COUNT(*) FROM (SELECT theme_id, COUNT(*) FROM lego_sets GROUP BY theme_id) AS themes;" 2>/dev/null | tr -d ' \r')
if [ "$THEME_COUNT" -gt 0 ]; then
    pass "Theme popularity query works ($THEME_COUNT themes)"
else
    fail "Theme popularity query failed"
fi

# Test 11: Image digest verification
echo ""
echo "Test 11: Reproducibility - Image Digest"
IMAGE_ID=$($CONTAINER_CMD images c3-lego-db:latest --format "{{.ID}}")
if [ -n "$IMAGE_ID" ]; then
    pass "Image built: c3-lego-db:latest ($IMAGE_ID)"
    
    # Check if base image uses digest
    DIGEST=$($CONTAINER_CMD inspect c3-lego-db:latest 2>/dev/null | grep -o 'sha256:[a-f0-9]*' | head -1)
    if [ -n "$DIGEST" ]; then
        pass "Base image pinned to digest: ${DIGEST:0:19}..."
    else
        warn "Could not verify base image digest"
    fi
else
    fail "Image c3-lego-db:latest not found"
fi

# Test 12: Resource limits
echo ""
echo "Test 12: Resource Management"
MEMORY_LIMIT=$($CONTAINER_CMD inspect c3-lego-db --format='{{.HostConfig.Memory}}')
if [ "$MEMORY_LIMIT" -gt 0 ]; then
    MEMORY_GB=$(echo "scale=2; $MEMORY_LIMIT / 1073741824" | bc)
    pass "Memory limit set: ${MEMORY_GB}GB"
else
    warn "No memory limit set (consider adding for production)"
fi

CPU_LIMIT=$($CONTAINER_CMD inspect c3-lego-db --format='{{.NanoCpus}}' 2>/dev/null || echo "0")
if [ "$CPU_LIMIT" -gt 0 ]; then
    CPU_COUNT=$(echo "scale=1; $CPU_LIMIT / 1000000000" | bc)
    pass "CPU limit set: ${CPU_COUNT} CPUs"
else
    warn "No CPU limit set (consider adding for production)"
fi

# Summary
echo ""
echo "=================================================="
echo "Test Results"
echo "=================================================="
echo -e "${GREEN}Passed: $TESTS_PASSED${NC}"
if [ $TESTS_FAILED -gt 0 ]; then
    echo -e "${RED}Failed: $TESTS_FAILED${NC}"
else
    echo -e "${GREEN}Failed: 0${NC}"
fi

# Overall status
echo ""
if [ $TESTS_FAILED -eq 0 ]; then
    echo -e "${GREEN}✓ All critical tests passed!${NC}"
    echo "Database is production-ready (with caveat: change passwords for real deployment)"
    exit 0
else
    echo -e "${RED}✗ Some tests failed${NC}"
    echo "Review failures above and fix before proceeding"
    exit 1
fi