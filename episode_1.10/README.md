# Docker Todo Application - Episode 1.10

A multi-container Docker application demonstrating best practices for containerization, networking, and data persistence. This application consists of a Node.js/Express backend with a MySQL database.

## Architecture Overview

This application demonstrates key Docker concepts:

- **Multi-container architecture**: Separate containers for application and database
- **User-defined networks**: Custom bridge network with automatic DNS resolution
- **Data persistence**: Named volumes for MySQL data
- **Security best practices**: Non-root user, version pinning, minimal base images
- **Build optimization**: Layer caching, .dockerignore, optimized Dockerfile

## Application Components

### 1. Web Application (Node.js)
- **Framework**: Express.js
- **Port**: 3000
- **Features**: RESTful API for todo management, static file serving
- **Database**: MySQL 8.0 connection with automatic retry logic

### 2. Database (MySQL)
- **Version**: 8.0
- **Port**: 3306 (internal only, not exposed to host)
- **Data persistence**: Named volume `todo-mysql-data`
- **Initialization**: Automatic table creation on first run

## Getting Started

Follow these Docker commands in order to run the application.

### Step 1: Create a User-Defined Network

Create a custom bridge network so containers can communicate by name:

```bash
docker network create todo-app
```

**Why?** User-defined networks provide automatic DNS resolution, allowing the web app to connect to the database using the container name `todo-mysql` instead of an IP address.

### Step 2: Start the MySQL Database Container

Launch MySQL with a named volume for data persistence:

```bash
docker run -d \
  --network todo-app \
  --name todo-mysql \
  -v todo-mysql-data:/var/lib/mysql \
  -e MYSQL_ROOT_PASSWORD=secret \
  -e MYSQL_DATABASE=todos \
  mysql:8.0
```

**Breaking down the flags:**
- `-d`: Run in detached mode (background)
- `--network todo-app`: Connect to our custom network
- `--name todo-mysql`: Name the container (becomes the DNS hostname)
- `-v todo-mysql-data:/var/lib/mysql`: Mount a named volume for data persistence
- `-e MYSQL_ROOT_PASSWORD=secret`: Set root password via environment variable
- `-e MYSQL_DATABASE=todos`: Create database named "todos" on startup
- `mysql:8.0`: Use MySQL version 8.0 (pinned, not `latest`)

**Wait for MySQL to be ready** (about 20-30 seconds):

```bash
docker logs todo-mysql
```

Look for the message: `ready for connections`

### Step 3: Build the Application Image

Build the Docker image for the Node.js application:

```bash
docker build -t todo-app .
```

**What happens?**
- Docker reads the `Dockerfile`
- Installs dependencies (layer cached for efficiency)
- Copies application code
- Creates non-root user for security

### Step 4: Run the Application Container

Start the web application and connect it to MySQL:

```bash
docker run -d \
  --network todo-app \
  --name todo-web \
  -p 3000:3000 \
  -e DB_HOST=todo-mysql \
  -e DB_USER=root \
  -e DB_PASS=secret \
  -e DB_NAME=todos \
  todo-app
```

**Breaking down the flags:**
- `-d`: Run in detached mode
- `--network todo-app`: Connect to the same network as MySQL
- `--name todo-web`: Name the container
- `-p 3000:3000`: Publish port 3000 to the host (left=host, right=container)
- `-e DB_HOST=todo-mysql`: Point to MySQL using its container name
- `-e DB_USER=root`: Database username
- `-e DB_PASS=secret`: Database password
- `-e DB_NAME=todos`: Database name

### Step 5: Access the Application

Open your browser and navigate to:
```
http://localhost:3000
```

You should see the Todo application interface!

## Essential Docker Commands

### View Running Containers
```bash
docker ps
```

### View All Containers (including stopped)
```bash
docker ps -a
```

### View Application Logs
```bash
docker logs todo-web

# Follow logs in real-time
docker logs -f todo-web
```

### View Database Logs
```bash
docker logs todo-mysql

# Follow logs in real-time
docker logs -f todo-mysql
```

### Inspect the Network
```bash
docker network inspect todo-app
```

This shows which containers are connected and their IP addresses.

### List Docker Volumes
```bash
docker volume ls
```

### Inspect a Volume
```bash
docker volume inspect todo-mysql-data
```

### Execute Commands Inside a Container
```bash
# Open a shell in the web container
docker exec -it todo-web sh

# Run a MySQL command in the database container
docker exec -it todo-mysql mysql -p
```

### Stop Containers
```bash
docker stop todo-web
docker stop todo-mysql
```

### Start Stopped Containers
```bash
docker start todo-mysql
docker start todo-web
```

### Restart Containers
```bash
docker restart todo-web
```

### Remove Containers
```bash
docker rm todo-web
docker rm todo-mysql

# Force remove running containers
docker rm -f todo-web
docker rm -f todo-mysql
```

### Complete Cleanup

Remove everything (containers, network):

```bash
# Stop and remove containers
docker rm -f todo-web todo-mysql

# Remove the network
docker network rm todo-app

# Remove the volume (WARNING: deletes all todo data!)
docker volume rm todo-mysql-data
```

## Testing Data Persistence

To verify that the volume persists data:

1. Add some todos via the web interface
2. Stop and remove the database container:
   ```bash
   docker rm -f todo-mysql
   ```
3. Recreate the database container (same command as Step 2):
   ```bash
   docker run -d \
     --network todo-app \
     --name todo-mysql \
     -v todo-mysql-data:/var/lib/mysql \
     -e MYSQL_ROOT_PASSWORD=secret \
     -e MYSQL_DATABASE=todos \
     mysql:8.0
   ```
4. Wait for MySQL to start, then restart the web app:
   ```bash
   docker restart todo-web
   ```
5. Refresh the browser - your todos should still be there!

## Project Structure

```
episode_1.10/
├── Dockerfile              # Application container definition
├── .dockerignore          # Files to exclude from build context
├── package.json           # Node.js dependencies
├── README.md             # This file
├── src/
│   └── index.js          # Express application with MySQL integration
└── public/
    ├── index.html        # Todo app frontend
    ├── style.css         # Application styling
    └── app.js            # Frontend JavaScript
```

## Key Technical Concepts

### 1. User-Defined Networks

The application uses a custom bridge network (`todo-app`) instead of the default bridge. This provides:
- **Automatic DNS resolution**: Containers can reference each other by name
- **Isolation**: Better security through network segmentation
- **No need for --link**: Modern approach replacing deprecated linking

**Why not use `--link`?** The `--link` flag is deprecated. User-defined networks are the modern, recommended approach.

### 2. Data Persistence with Volumes

The MySQL container uses a named volume to persist data:
```bash
-v todo-mysql-data:/var/lib/mysql
```

Benefits:
- Data survives container removal
- Better I/O performance than bind mounts
- Managed by Docker (platform-independent)
- Easy backup and migration

**Volume vs Bind Mount:**
- **Volume**: Managed by Docker, stored in `/var/lib/docker/volumes/`
- **Bind Mount**: Maps to specific host path like `-v /path/on/host:/path/in/container`

### 3. Dockerfile Best Practices

**Version Pinning**:
```dockerfile
FROM node:18-alpine
```
- Ensures reproducible builds
- Prevents breaking changes from `:latest` tag

**Layer Caching**:
```dockerfile
COPY package.json ./
RUN npm install --production
COPY . .
```
- Dependencies installed before copying source code
- Rebuilds faster when only code changes

**Security**:
```dockerfile
RUN adduser -D todouser
USER todouser
```
- Runs application as non-root user
- Follows principle of least privilege

### 4. Environment-Based Configuration

Database connection configured via environment variables:
- `DB_HOST`: Database hostname (container name)
- `DB_USER`: Database user
- `DB_PASS`: Database password
- `DB_NAME`: Database name

This follows the [Twelve-Factor App](https://12factor.net/) methodology.

### 5. Connection Retry Logic

The application includes automatic retry logic for database connections:
- Attempts to connect up to 10 times
- 3-second delay between attempts
- Handles race condition where app starts before database is ready

## Troubleshooting

### Application Can't Connect to Database

**Symptoms**: `ECONNREFUSED` errors in application logs

```bash
docker logs todo-web
```

**Solutions**:

1. **Verify both containers are on the same network:**
   ```bash
   docker network inspect todo-app
   ```
   Both `todo-web` and `todo-mysql` should appear in the "Containers" section.

2. **Check database is ready:**
   ```bash
   docker logs todo-mysql | grep "ready for connections"
   ```
   MySQL takes 20-30 seconds to start. Wait until you see this message.

3. **Verify environment variables:**
   ```bash
   docker exec todo-web env | grep DB_
   ```
   Make sure `DB_HOST=todo-mysql` (not `localhost`!)

4. **Test network connectivity:**
   ```bash
   docker exec -it todo-web ping todo-mysql
   ```

### Port Already in Use

**Symptoms**: `Error: bind: address already in use`

**Solution**: Either stop the conflicting service or change the port mapping:
```bash
docker run -d ... -p 8080:3000 ... todo-app
```

Then access via `http://localhost:8080`

### Data Not Persisting

**Symptoms**: Todos disappear after container restart

**Solutions**:

1. **Verify volume is mounted:**
   ```bash
   docker inspect todo-mysql | grep -A 10 Mounts
   ```

2. **Check volume exists:**
   ```bash
   docker volume ls | grep todo-mysql-data
   ```

3. **Make sure you're using the same volume name** when recreating containers

### Container Exits Immediately

**Check logs for errors:**
```bash
docker logs todo-web
docker logs todo-mysql
```

**Common causes:**
- MySQL container: Invalid environment variables
- Web container: Can't connect to database (check network)

## API Endpoints

The application exposes the following REST API endpoints:

- `GET /api/todos` - Retrieve all todos
- `POST /api/todos` - Create a new todo (body: `{"task": "description"}`)
- `PUT /api/todos/:id` - Update a todo (body: `{"task": "...", "completed": true/false}`)
- `DELETE /api/todos/:id` - Delete a todo
- `GET /health` - Health check endpoint

### Testing with curl

```bash
# Get all todos
curl http://localhost:3000/api/todos

# Create a todo
curl -X POST http://localhost:3000/api/todos \
  -H "Content-Type: application/json" \
  -d '{"task": "Learn Docker networking"}'

# Health check
curl http://localhost:3000/health
```

## Development Workflow

For development with live code updates, use bind mounts:

```bash
docker run -d \
  --network todo-app \
  --name todo-web-dev \
  -p 3000:3000 \
  -v $(pwd)/src:/app/src \
  -v $(pwd)/public:/app/public \
  -e DB_HOST=todo-mysql \
  -e DB_USER=root \
  -e DB_PASS=secret \
  -e DB_NAME=todos \
  todo-app
```

Now changes to `src/` or `public/` files will be reflected immediately (the app has auto-restart logic built in).

## Learning Objectives

After completing this tutorial, you should understand:

✅ How to create and use user-defined Docker networks
✅ How to connect multiple containers together
✅ How to persist data using Docker volumes
✅ How to pass configuration via environment variables
✅ How to expose ports for external access
✅ How to troubleshoot multi-container applications
✅ Best practices for Dockerfile optimization
✅ Security basics (non-root users, version pinning)

## Next Steps

To further enhance this application, consider:

1. **Docker Compose**: Simplify multi-container management with `docker-compose.yml`
2. **Environment files**: Use `.env` files for cleaner secret management
3. **Health checks**: Add Docker `HEALTHCHECK` directive to the Dockerfile
4. **Production deployment**: Add reverse proxy (nginx), SSL certificates
5. **Container orchestration**: Explore Kubernetes for production-scale deployment

## Resources

- [Docker Official Documentation](https://docs.docker.com/)
- [Docker Networking Overview](https://docs.docker.com/network/)
- [Dockerfile Best Practices](https://docs.docker.com/develop/develop-images/dockerfile_best-practices/)
- [Managing Data in Docker](https://docs.docker.com/storage/)

## License

This is a demonstration application for educational purposes.
