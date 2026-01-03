# Episode 2.10: Dockerfile Patterns and Anti-Patterns

**Comprehensive demonstration of Docker best practices and common pitfalls**

---

## 📁 Project Structure

```
.
├── Dockerfile.antipattern                     # ❌ Bad practices (for comparison)
├── Dockerfile.pattern                         # ✅ Good practices (production-ready)
├── Dockerfile.pattern-antipattern-comparison  # 📚 Side-by-side educational reference
├── .dockerignore                              # 🛡️ Build context optimization
├── app.py                                     # 🐍 Sample Python app with signal handling
├── requirements.txt                           # 📦 Dependency manifest
└── EPISODE-2.10-README.md                     # 📖 This file
```

---

## 🎯 Learning Objectives

This episode demonstrates **11 critical Dockerfile patterns** with hands-on comparison:

1. ✅ **Base Image Versioning** - Pin versions vs `latest` (see build failure!)
2. ✅ **Dependency Caching** - Optimize layer order
3. ✅ **Package Manager Cleanup** - Minimize image size
4. ✅ **BuildKit Cache Mounts** - Speed up builds 10x
5. ✅ **Multi-Stage Builds** - Separate build from runtime
6. ✅ **Non-Root User** - Security best practice
7. ✅ **Secrets Management** - BuildKit secret mounts
8. ✅ **Layer Ordering** - Most volatile last
9. ✅ **Health Checks** - Container orchestration support
10. ✅ **Signal Handling** - Graceful shutdown with tini
11. ✅ **Build Context** - .dockerignore optimization

**Note:** The anti-pattern Dockerfile intentionally fails to build, demonstrating real-world consequences of poor practices.

---

## 🚀 Quick Start

### Build the Images

```bash
# Build the ANTI-PATTERN version (demonstrates bad practices)
# NOTE: This may fail! That's intentional - it shows why :latest is dangerous
docker build -f Dockerfile.antipattern -t episode-2.10-bad .

# Build the PATTERN version (production-ready best practices)
# This should always succeed due to pinned versions
docker build -f Dockerfile.pattern -t episode-2.10-good .

# Optional: Build the educational comparison Dockerfile (shows ✅ right vs ❌ wrong)
docker build -f Dockerfile.pattern-antipattern-comparison -t episode-2.10 .
```

**Understanding the :latest problem:**

The anti-pattern Dockerfile uses `python:latest`, which demonstrates several real issues:

1. **Non-deterministic builds** - :latest changes over time
2. **Version drift** - Different developers/environments get different Python versions
3. **Possible build failures** - Currently :latest = Python 3.14, which breaks old packages
4. **"Works on my machine"** - What worked 6 months ago fails today

**Outcomes you might see:**
- ✅ **Build succeeds** (if you have an older cached `python:latest` = 3.9/3.10)
- ❌ **Build fails** (if you pull fresh `python:latest` = 3.14, incompatible with numpy 1.24.3)

Both outcomes teach the lesson: `:latest` is unpredictable!

The pattern version **always succeeds** because it pins `python:3.9.18-slim-bullseye`

### Run the Container

```bash
# Run the production-ready version
docker run -p 8080:8080 --name demo episode-2.10-good

# Test the health endpoint
curl http://localhost:8080/health

# Test graceful shutdown (sends SIGTERM)
docker stop demo

# Cleanup
docker rm demo
```

---

## 🔬 Hands-On Experiments

### Experiment 1: The :latest Problem (Non-Deterministic Builds)

**Objective:** Demonstrate why using :latest causes unpredictable builds

```bash
# Force pull fresh :latest to see current behavior
docker pull python:latest

# Try to build the anti-pattern version
docker build -f Dockerfile.antipattern -t episode-2.10-bad .

# Build the pattern version
docker build -f Dockerfile.pattern -t episode-2.10-good .
```

**Possible Outcomes:**

**Scenario A - Build Fails (most likely):**
- ❌ Anti-pattern: Fails because `python:latest` (3.14) is incompatible with numpy 1.24.3
- ✅ Pattern: Succeeds with pinned `python:3.9.18-slim-bullseye`

**Scenario B - Build Succeeds (cached older :latest):**
- ❌ Anti-pattern: Succeeds but uses different Python version than teammate/CI
- ✅ Pattern: Succeeds with same version as everyone else

**Lesson Learned:**
- Using `:latest` creates **non-reproducible builds**
- Today's success = tomorrow's failure
- Different developers/CI systems get different results
- "Works on my machine" syndrome in production
- **Failure is actually a feature here** - it teaches the lesson immediately!
- Pinned versions guarantee reproducibility across time/teams/environments

---

### Experiment 2: Image Size Comparison

**Objective:** See the dramatic impact of multi-stage builds and best practices

```bash
# For this experiment, we need to make anti-pattern buildable
# Temporarily use a compatible Python version
sed -i.bak 's/FROM python:latest/FROM python:3.9/' Dockerfile.antipattern

# Build both versions
docker build -f Dockerfile.antipattern -t episode-2.10-bad .
docker build -f Dockerfile.pattern -t episode-2.10-good .

# Compare sizes
docker images | grep episode-2.10

# Inspect layers in detail
docker history episode-2.10-bad
docker history episode-2.10-good

# Restore original
mv Dockerfile.antipattern.bak Dockerfile.antipattern
```

**Expected Result:**
- ❌ Anti-pattern: ~800MB (includes build tools, bloated layers)
- ✅ Pattern: ~150MB (81% smaller! Minimal runtime)

---

### Experiment 3: Build Cache Performance

**Objective:** Understand how instruction order affects rebuild speed

```bash
# Clean slate
docker builder prune -af

# Initial build - both are slow
echo "=== Anti-pattern first build ==="
time docker build -f Dockerfile.antipattern -t episode-2.10-bad .

echo "=== Pattern first build ==="
time docker build -f Dockerfile.pattern -t episode-2.10-good .

# Change app.py (simulate code change)
echo "# Code change" >> app.py

# Rebuild - see the difference!
echo "=== Anti-pattern rebuild (invalidates everything) ==="
time docker build -f Dockerfile.antipattern -t episode-2.10-bad .

echo "=== Pattern rebuild (cached dependencies) ==="
time docker build -f Dockerfile.pattern -t episode-2.10-good .

# Cleanup
git checkout app.py
```

**Expected Result:**
- ❌ Anti-pattern rebuild: ~60s (re-installs everything)
- ✅ Pattern rebuild: ~5s (12x faster! Cached pip install)

---

### Experiment 4: Signal Handling & Graceful Shutdown

**Objective:** Compare shutdown behavior

```bash
# Test anti-pattern (no tini, shell form CMD)
docker run -d --name bad-shutdown episode-2.10-bad
echo "=== Stopping anti-pattern container ==="
time docker stop bad-shutdown
docker rm bad-shutdown

# Test pattern (tini + exec form)
docker run -d --name good-shutdown episode-2.10-good
echo "=== Stopping pattern container ==="
time docker stop good-shutdown
docker rm good-shutdown
```

**Expected Result:**
- ❌ Anti-pattern: ~10 seconds (waits for SIGKILL timeout)
- ✅ Pattern: <1 second (handles SIGTERM gracefully)

**Why the difference?**
- Anti-pattern: Shell (`/bin/sh`) becomes PID 1, ignores SIGTERM
- Pattern: `tini` forwards signals properly to the app

---

### Experiment 5: Security Comparison

**Objective:** Verify user context and security posture

```bash
# Check who runs the anti-pattern container
echo "=== Anti-pattern user ==="
docker run --rm episode-2.10-bad whoami
docker run --rm episode-2.10-bad id

# Check who runs the pattern container
echo "=== Pattern user ==="
docker run --rm episode-2.10-good whoami
docker run --rm episode-2.10-good id

# Check for secrets in environment
echo "=== Anti-pattern secrets exposure ==="
docker run --rm episode-2.10-bad env | grep -i key

echo "=== Pattern secrets exposure ==="
docker run --rm episode-2.10-good env | grep -i key
```

**Expected Result:**
- ❌ Anti-pattern: Runs as `root` (uid=0), exposes API_KEY in env
- ✅ Pattern: Runs as `appuser` (uid=1000), no secrets in env

---

### Experiment 6: Build Context Optimization

**Objective:** Measure .dockerignore impact

```bash
# Rename .dockerignore temporarily
mv .dockerignore .dockerignore.backup

# Build without .dockerignore
docker build -f Dockerfile.pattern -t test-no-ignore . 2>&1 | grep "transferring context"

# Restore .dockerignore
mv .dockerignore.backup .dockerignore

# Build with .dockerignore
docker build -f Dockerfile.pattern -t test-with-ignore . 2>&1 | grep "transferring context"

# Cleanup
docker rmi test-no-ignore test-with-ignore
```

**Expected Result:**
- Without .dockerignore: Sends 500MB+ (includes .git, node_modules, etc.)
- With .dockerignore: Sends <5MB (only necessary files)

---

### Experiment 7: Health Check Verification

**Objective:** Test orchestration-ready health monitoring

```bash
# Run pattern container (has HEALTHCHECK)
docker run -d --name health-test episode-2.10-good

# Wait for health check to run
sleep 10

# Check health status
docker ps --format "table {{.Names}}\t{{.Status}}"
docker inspect health-test --format='{{.State.Health.Status}}'

# View health check logs
docker inspect health-test --format='{{json .State.Health}}' | jq

# Cleanup
docker stop health-test && docker rm health-test
```

**Expected Result:**
- ✅ Pattern: Shows "healthy" status
- ❌ Anti-pattern: No health check defined (can't detect failures)

---

### Experiment 8: Full Comparison Script

**Objective:** Run all comparisons at once

```bash
#!/bin/bash
echo "=== DOCKERFILE PATTERNS VS ANTI-PATTERNS COMPARISON ==="
echo ""

# Build both
echo "Building both versions..."
docker build -q -f Dockerfile.antipattern -t episode-2.10-bad .
docker build -q -f Dockerfile.pattern -t episode-2.10-good .

# Size comparison
echo ""
echo "=== IMAGE SIZE COMPARISON ==="
docker images | grep -E "REPOSITORY|episode-2.10"

# Security comparison
echo ""
echo "=== SECURITY COMPARISON ==="
echo "Anti-pattern runs as:"
docker run --rm episode-2.10-bad whoami
echo "Pattern runs as:"
docker run --rm episode-2.10-good whoami

# Shutdown speed
echo ""
echo "=== SHUTDOWN SPEED COMPARISON ==="
docker run -d --name bad episode-2.10-bad > /dev/null
echo -n "Anti-pattern shutdown time: "
time docker stop bad > /dev/null 2>&1
docker rm bad > /dev/null

docker run -d --name good episode-2.10-good > /dev/null
echo -n "Pattern shutdown time: "
time docker stop good > /dev/null 2>&1
docker rm good > /dev/null

echo ""
echo "=== COMPARISON COMPLETE ==="
```

Save as `compare.sh`, run with: `chmod +x compare.sh && ./compare.sh`

---

## 🔍 Pattern Deep Dive

### Pattern 1: Version Pinning

```dockerfile
# ❌ WRONG
FROM python:latest

# ✅ RIGHT
FROM python:3.9.18-slim-bullseye
```

**Why?**
- `latest` changes over time → non-reproducible builds
- Different environments run different versions
- CVE analysis requires knowing exact version

---

### Pattern 2: Layer Optimization

```dockerfile
# ❌ WRONG - Creates 3 layers, cache persists
RUN apt-get update
RUN apt-get install -y gcc
RUN rm -rf /var/lib/apt/lists/*

# ✅ RIGHT - Single layer, cache removed
RUN apt-get update && apt-get install -y --no-install-recommends gcc \
    && rm -rf /var/lib/apt/lists/*
```

**Why?**
- Union filesystem is immutable
- Deletion in Layer 3 doesn't remove data from Layer 1
- Single RUN = cleanup happens before layer commit

---

### Pattern 3: Dependency Separation

```dockerfile
# ❌ WRONG - Every code change invalidates pip install
COPY . .
RUN pip install -r requirements.txt

# ✅ RIGHT - Code changes don't affect dependencies
COPY requirements.txt .
RUN pip install -r requirements.txt
COPY . .
```

**Cache Hit Rate:**
- Wrong: ~20% (changes constantly)
- Right: ~95% (only when dependencies change)

---

### Pattern 4: BuildKit Cache Mounts

```dockerfile
# Traditional (slow)
RUN pip install -r requirements.txt

# BuildKit (10x faster)
RUN --mount=type=cache,target=/root/.cache/pip \
    pip install -r requirements.txt
```

**Benchmark:**
- First build: Same (~60s)
- Subsequent builds: 60s → 6s

---

### Pattern 5: Multi-Stage Build

```dockerfile
# Stage 1: Builder (heavy)
FROM python:3.9.18-slim-bullseye AS builder
RUN apt-get install -y build-essential  # 200MB+
RUN pip install --prefix=/install -r requirements.txt

# Stage 2: Runtime (minimal)
FROM python:3.9.18-slim-bullseye AS runner
COPY --from=builder /install /usr/local  # Only copy result
COPY . .
```

**Size Reduction:**
- Single stage: 800MB
- Multi-stage: 150MB (81% smaller!)

---

### Pattern 6: Non-Root User

```dockerfile
RUN groupadd -r appuser --gid=1000 && \
    useradd -r -g appuser --uid=1000 appuser
USER appuser
```

**Security Impact:**
- Root container + kernel exploit = host compromise
- Non-root + kernel exploit = contained damage

---

### Pattern 7: Signal Handling

```python
# In app.py
import signal
import sys

def signal_handler(signum, frame):
    print("Shutting down gracefully...")
    # Close DB connections, finish requests
    sys.exit(0)

signal.signal(signal.SIGTERM, signal_handler)
```

```dockerfile
# In Dockerfile
ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["python", "app.py"]
```

**Without tini:**
- Shell becomes PID 1
- Doesn't forward signals
- `docker stop` waits 10s then SIGKILL

**With tini:**
- tini is PID 1
- Forwards SIGTERM to app
- Clean shutdown in <1s

---

## 🛠️ Advanced: BuildKit Features

### Enable BuildKit

```bash
export DOCKER_BUILDKIT=1
# Or in /etc/docker/daemon.json: {"features": {"buildkit": true}}
```

### Using Secrets

```dockerfile
# In Dockerfile
RUN --mount=type=secret,id=npmrc,target=/root/.npmrc \
    npm install @private/package
```

```bash
# Build command
docker build --secret id=npmrc,src=$HOME/.npmrc .
```

**Security:**
- Secret never written to layer
- Not visible in `docker history`
- Mounted only during RUN execution

---

### Using SSH Keys

```dockerfile
RUN --mount=type=ssh \
    git clone git@github.com:private/repo.git
```

```bash
docker build --ssh default .
```

**Advantage:**
- No need to copy private keys
- Uses local SSH agent
- Keys never touch the image

---

## 📊 Linting & Validation

### Hadolint (Dockerfile Linter)

```bash
# Install
brew install hadolint  # macOS
# or
docker pull hadolint/hadolint

# Run
hadolint Dockerfile.pattern-antipattern-comparison
```

**Key Rules:**
- `DL3006`: Pin versions in FROM
- `DL3008`: Pin versions in apt-get install
- `DL3009`: Delete apt cache
- `DL3013`: Pin versions in pip install
- `DL3020`: Use COPY instead of ADD
- `DL3025`: Use JSON form for CMD/ENTRYPOINT

---

### Dockle (Image Linter)

```bash
# Install
brew install goodwithtech/r/dockle

# Scan
dockle episode-2.10
```

**Checks:**
- CIS Docker Benchmark compliance
- Non-root user
- No secrets in ENV
- File permissions

---

### Trivy (Vulnerability Scanner)

```bash
# Install
brew install aquasecurity/trivy/trivy

# Scan
trivy image episode-2.10
```

**Detects:**
- CVEs in base image
- Vulnerable dependencies
- Misconfigurations
- Exposed secrets

---

## 🎓 Key Takeaways

1. **Reproducibility** - Pin all versions (base image, packages)
2. **Speed** - Order instructions from least to most volatile
3. **Size** - Multi-stage builds, cleanup in same layer
4. **Security** - Non-root user, secret mounts, minimal base
5. **Reliability** - Signal handling, health checks
6. **Automation** - Lint with Hadolint, scan with Trivy

---

## 📚 Further Reading

- [Official Docker Best Practices](https://docs.docker.com/build/building/best-practices/)
- [BuildKit Documentation](https://docs.docker.com/build/buildkit/)
- [Dockerfile Reference](https://docs.docker.com/reference/dockerfile/)
- [CIS Docker Benchmark](https://www.cisecurity.org/benchmark/docker)

---

## 🐛 Troubleshooting

### Build fails with "unknown flag: --mount"

**Solution:** Enable BuildKit
```bash
export DOCKER_BUILDKIT=1
```

### Permission denied when running

**Solution:** Ensure files are owned by appuser
```dockerfile
COPY --chown=appuser:appuser . .
```

### Health check fails

**Solution:** Check app is listening on correct port
```bash
docker exec -it <container> curl localhost:8080/health
```

---

## 📝 Checklist for Production Dockerfiles

- [ ] Pinned base image version (no `latest`)
- [ ] Multi-stage build (if applicable)
- [ ] Non-root user created and used
- [ ] Dependencies copied before source code
- [ ] Package manager cache cleaned in same layer
- [ ] BuildKit cache mounts for package managers
- [ ] No secrets in ENV or layers
- [ ] .dockerignore configured
- [ ] HEALTHCHECK defined
- [ ] Signal handler (tini/dumb-init)
- [ ] CMD/ENTRYPOINT in exec form
- [ ] Hadolint passes
- [ ] Trivy scan passes

---

**Built with ❤️ for Episode 2.10**
