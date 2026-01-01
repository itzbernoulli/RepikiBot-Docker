# RepikiBot-Docker

Docker tutorials and sample applications from the RepikiBot YouTube channel.

## Episodes

### Episode 1.10 - Multi-Container Todo Application
**Topics Covered:**
- Multi-container architecture (Node.js + MySQL)
- User-defined Docker networks
- Named volumes for data persistence
- Environment variable configuration
- Dockerfile optimization (layer caching, security)

**[View Tutorial →](https://www.youtube.com/watch?v=JWTWPX34uTA&list=PLTVMsrr-pKRdZpW4-qBohAz5HOHHCxvCv&index=10)**

---

### Episode 2.10 - Dockerfile Patterns and Anti-Patterns
**Topics Covered:**
- Base image versioning and pinning strategies
- Multi-stage builds for production optimization
- Layer caching and instruction ordering
- BuildKit cache mounts and secret management
- Non-root user security patterns
- Signal handling and graceful shutdown (PID 1, tini)
- Package manager optimization and cleanup
- .dockerignore for build context optimization
- Health checks and container orchestration
- Dockerfile linting and security scanning

**To build and run:**
```bash
cd episode_2.10
docker build -f Dockerfile.pattern-antipattern-comparison -t episode-2.10 .
```

**[View Tutorial →](https://www.youtube.com/watch?v=JVbk0-IkbEU&list=PLTVMsrr-pKRdZpW4-qBohAz5HOHHCxvCv&index=20)**

---

## About This Repository

This repository contains all Docker-related code samples and projects from the RepikiBot YouTube channel. Each episode folder is self-contained with its own README and instructions.

## Prerequisites

- Docker installed (version 20.10 or later)
- Basic command line knowledge

## License

All code samples are provided for educational purposes.
