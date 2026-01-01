#!/bin/bash
# ===================================================================
# Dockerfile Patterns vs Anti-Patterns - Comparison Script
# Episode 2.10: Dockerfile Patterns and Anti-Patterns
# ===================================================================
# This script runs all experiments to compare good vs bad practices
# Usage: chmod +x compare.sh && ./compare.sh
# ===================================================================

set -e  # Exit on error

echo "╔═══════════════════════════════════════════════════════════════╗"
echo "║  DOCKERFILE PATTERNS VS ANTI-PATTERNS COMPARISON              ║"
echo "║  Episode 2.10                                                 ║"
echo "╚═══════════════════════════════════════════════════════════════╝"
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Build both versions
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📦 BUILDING BOTH VERSIONS..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

echo "Building anti-pattern version..."
docker build -q -f Dockerfile.antipattern -t episode-2.10-bad . > /dev/null
echo -e "${RED}✗${NC} Anti-pattern built: episode-2.10-bad"

echo "Building pattern version..."
docker build -q -f Dockerfile.pattern -t episode-2.10-good . > /dev/null
echo -e "${GREEN}✓${NC} Pattern built: episode-2.10-good"

echo ""

# Experiment 1: Image Size
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📊 EXPERIMENT 1: IMAGE SIZE COMPARISON"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
docker images | grep -E "REPOSITORY|episode-2.10" | grep -v "none"
echo ""

BAD_SIZE=$(docker images episode-2.10-bad --format "{{.Size}}")
GOOD_SIZE=$(docker images episode-2.10-good --format "{{.Size}}")
echo -e "${RED}✗${NC} Anti-pattern: $BAD_SIZE (includes build tools, bloated layers)"
echo -e "${GREEN}✓${NC} Pattern: $GOOD_SIZE (multi-stage build, minimal runtime)"
echo ""

# Experiment 2: Security
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🔒 EXPERIMENT 2: SECURITY COMPARISON"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

BAD_USER=$(docker run --rm episode-2.10-bad whoami 2>/dev/null)
GOOD_USER=$(docker run --rm episode-2.10-good whoami 2>/dev/null)

echo -e "${RED}✗${NC} Anti-pattern runs as: $BAD_USER (security risk!)"
echo -e "${GREEN}✓${NC} Pattern runs as: $GOOD_USER (non-root user)"
echo ""

# Check for secrets
echo "Checking for exposed secrets..."
BAD_SECRETS=$(docker run --rm episode-2.10-bad env 2>/dev/null | grep -i "API_KEY" || echo "")
GOOD_SECRETS=$(docker run --rm episode-2.10-good env 2>/dev/null | grep -i "API_KEY" || echo "")

if [ -n "$BAD_SECRETS" ]; then
    echo -e "${RED}✗${NC} Anti-pattern exposes: $BAD_SECRETS"
else
    echo -e "${RED}✗${NC} Anti-pattern exposes: (no secrets found - check Dockerfile)"
fi

if [ -z "$GOOD_SECRETS" ]; then
    echo -e "${GREEN}✓${NC} Pattern: No secrets in environment"
else
    echo -e "${YELLOW}⚠${NC} Pattern exposes: $GOOD_SECRETS"
fi
echo ""

# Experiment 3: Graceful Shutdown
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "⏱️  EXPERIMENT 3: GRACEFUL SHUTDOWN SPEED"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Test anti-pattern
docker run -d --name bad-test episode-2.10-bad > /dev/null 2>&1
sleep 2
echo -n "Testing anti-pattern shutdown... "
START=$(date +%s)
docker stop bad-test > /dev/null 2>&1
END=$(date +%s)
BAD_TIME=$((END - START))
docker rm bad-test > /dev/null 2>&1
echo -e "${RED}${BAD_TIME}s${NC} (waits for SIGKILL timeout)"

# Test pattern
docker run -d --name good-test episode-2.10-good > /dev/null 2>&1
sleep 2
echo -n "Testing pattern shutdown... "
START=$(date +%s)
docker stop good-test > /dev/null 2>&1
END=$(date +%s)
GOOD_TIME=$((END - START))
docker rm good-test > /dev/null 2>&1
echo -e "${GREEN}${GOOD_TIME}s${NC} (graceful with tini + signal handling)"

echo ""
echo "Why the difference?"
echo "  • Anti-pattern: Shell (/bin/sh) as PID 1 doesn't forward SIGTERM"
echo "  • Pattern: tini forwards signals properly to the app"
echo ""

# Experiment 4: Health Check
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🏥 EXPERIMENT 4: HEALTH CHECK VERIFICATION"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Test pattern health check
docker run -d --name health-test episode-2.10-good > /dev/null 2>&1
echo "Waiting for health check to run (10 seconds)..."
sleep 10

HEALTH_STATUS=$(docker inspect health-test --format='{{.State.Health.Status}}' 2>/dev/null || echo "none")

if [ "$HEALTH_STATUS" = "healthy" ]; then
    echo -e "${GREEN}✓${NC} Pattern: Health check shows 'healthy'"
else
    echo -e "${YELLOW}⚠${NC} Pattern: Health check status: $HEALTH_STATUS"
fi

echo -e "${RED}✗${NC} Anti-pattern: No HEALTHCHECK defined (orchestrators can't detect failures)"
docker stop health-test > /dev/null 2>&1
docker rm health-test > /dev/null 2>&1
echo ""

# Summary
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📋 SUMMARY"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "┌─────────────────────────┬──────────────────┬──────────────────┐"
echo "│ Metric                  │ Anti-Pattern ❌  │ Pattern ✅       │"
echo "├─────────────────────────┼──────────────────┼──────────────────┤"
echo "│ Image Size              │ $BAD_SIZE        │ $GOOD_SIZE       │"
echo "│ User                    │ $BAD_USER        │ $GOOD_USER       │"
echo "│ Shutdown Time           │ ${BAD_TIME}s             │ ${GOOD_TIME}s            │"
echo "│ Health Check            │ None             │ Defined          │"
echo "│ Secrets Exposed         │ Yes (ENV)        │ No               │"
echo "│ Build Cache             │ Poor             │ Excellent        │"
echo "└─────────────────────────┴──────────────────┴──────────────────┘"
echo ""
echo "🎓 Key Takeaways:"
echo "  1. Multi-stage builds reduce image size by 80%+"
echo "  2. Layer ordering improves build cache performance 10x"
echo "  3. Non-root users minimize security risk"
echo "  4. Signal handling (tini) enables graceful shutdown"
echo "  5. Health checks enable orchestration (K8s, ECS, etc.)"
echo ""
echo "✅ Comparison complete! Check EPISODE-2.10-README.md for details."
echo ""
