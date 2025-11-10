# OpenCode Web - Coolify Deployment

Production-ready Docker setup for deploying OpenCode Web on Coolify with minimal, secure configuration.

## Features

- Multi-stage Docker build optimized for production
- Minimal Alpine-based image (~200MB)
- Security-hardened configuration
- Persistent data storage with Docker volumes
- Health checks for reliable deployments
- Resource limits and security policies
- Non-root user execution

## Quick Start

### Prerequisites

- Docker 20.10+ and Docker Compose 2.0+
- OpenCode Server running (or configure external URL)
- Coolify instance (optional, can run standalone)

### 1. Clone with Submodules

```bash
# Clone this repository
git clone --recurse-submodules https://github.com/kcrommett/opencode-web-deployment.git
cd opencode-web-deployment

# Or if already cloned, initialize submodules
git submodule update --init --recursive
```

### 2. Configure Environment

```bash
# Copy example environment file
cp .env.example .env

# Edit .env with your configuration
nano .env
```

Required configuration:
```env
OPENCODE_SERVER_URL=http://your-opencode-server:4096
OPENCODE_WEB_PORT=3000
NODE_ENV=production
```

### 3. Create Data Directories

```bash
# Create directories for persistent data
mkdir -p data/{sessions,logs,cache}
chmod -R 755 data
```

### 4. Build and Run

```bash
# Build the Docker image
docker-compose build

# Start the service
docker-compose up -d

# Check logs
docker-compose logs -f
```

The application will be available at `http://localhost:3000` (or your configured port).

## Coolify Deployment

### Method 1: Using Coolify's Git Integration

1. Add this repository to Coolify
2. Set build pack to `Dockerfile`
3. Configure environment variables:
   - `OPENCODE_SERVER_URL`: Your OpenCode server URL
   - `OPENCODE_WEB_PORT`: Port (default: 3000)
4. Deploy

### Method 2: Using Coolify's Docker Compose

1. Upload `docker-compose.yml` to Coolify
2. Configure environment variables in Coolify UI
3. Deploy

## Configuration

### Environment Variables

| Variable | Description | Default | Required |
|----------|-------------|---------|----------|
| `OPENCODE_SERVER_URL` | OpenCode server endpoint | `http://localhost:4096` | Yes |
| `OPENCODE_WEB_PORT` | Web UI port | `3000` | No |
| `OPENCODE_WEB_HOST` | Bind interface | `0.0.0.0` | No |
| `NODE_ENV` | Environment mode | `production` | No |
| `VITE_BASE_PATH` | Base path for reverse proxy | `` | No |

See `.env.example` for complete configuration options.

### Persistent Volumes

Three volumes are configured for data persistence:

1. `opencode-sessions`: Session data storage
2. `opencode-logs`: Application logs
3. `opencode-cache`: Build and runtime cache

Data is stored in `./data/` directory by default.

### Resource Limits

Default resource configuration (adjust in `docker-compose.yml`):

- CPU Limit: 2.0 cores
- Memory Limit: 2GB
- CPU Reservation: 0.5 cores
- Memory Reservation: 512MB

## Architecture

### Multi-Stage Build

The Dockerfile uses a 3-stage build process:

1. **deps**: Install dependencies with frozen lockfile
2. **builder**: Build application with production optimizations
3. **runtime**: Minimal production image with only required files

### Security Features

- Non-root user execution (bun user)
- Security policies: `no-new-privileges`
- Minimal Alpine Linux base (~50MB)
- Production-only dependencies
- Health checks for reliability

### Network Configuration

- Bridge network: `opencode-network`
- Subnet: `172.28.0.0/16`
- Host network access: `host.docker.internal` for OpenCode server

## Maintenance

### Update Submodule

```bash
# Update opencode-web to latest version
git submodule update --remote opencode-web

# Rebuild and redeploy
docker-compose build
docker-compose up -d
```

### View Logs

```bash
# Follow all logs
docker-compose logs -f

# View specific logs
docker-compose logs -f opencode-web

# View last 100 lines
docker-compose logs --tail=100
```

### Restart Service

```bash
# Restart service
docker-compose restart

# Recreate containers
docker-compose up -d --force-recreate
```

### Backup Data

```bash
# Backup all persistent data
tar -czf opencode-web-backup-$(date +%Y%m%d).tar.gz data/

# Restore from backup
tar -xzf opencode-web-backup-YYYYMMDD.tar.gz
```

## Security Considerations

This application runs without authentication by default. For production:

1. Use reverse proxy with authentication (Nginx, Caddy, Traefik)
2. Enable Cloudflare Access for secure remote access
3. Use VPN for internal network access
4. Never expose directly to internet without authentication
5. Keep Docker and dependencies updated

### Example: Nginx with Authentication

```nginx
server {
    listen 443 ssl http2;
    server_name opencode.example.com;

    ssl_certificate /path/to/cert.pem;
    ssl_certificate_key /path/to/key.pem;

    auth_basic "OpenCode Web";
    auth_basic_user_file /etc/nginx/.htpasswd;

    location / {
        proxy_pass http://localhost:3000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_cache_bypass $http_upgrade;
    }
}
```

## Troubleshooting

### Container Won't Start

Check logs:
```bash
docker-compose logs opencode-web
```

Common issues:
- OpenCode server not accessible
- Port already in use
- Data directories missing or wrong permissions

### Connection Refused

Verify OpenCode server:
```bash
curl -f http://your-opencode-server:4096/
```

Check environment variables:
```bash
docker-compose config
```

### Health Check Failing

Increase health check timeout in `docker-compose.yml`:
```yaml
healthcheck:
  start_period: 60s  # Increase from 40s
  timeout: 15s       # Increase from 10s
```

## Development

For local development with hot reload:

```bash
cd opencode-web
bun install
bun run dev --external-server http://localhost:4096
```

See `opencode-web/README.md` for detailed development instructions.

## Best Practices

1. Always use version tags for production (`oven/bun:1.3.0-alpine`)
2. Keep submodules updated for security patches
3. Monitor resource usage and adjust limits
4. Regular backups of persistent data
5. Use Dependabot for dependency updates
6. Review logs regularly for errors
7. Test updates in staging before production

## License

This deployment configuration is provided as-is. See the OpenCode Web project for licensing details.

## Links

- [OpenCode Web Repository](https://github.com/kcrommett/opencode-web)
- [Coolify Documentation](https://coolify.io/docs)
- [Docker Best Practices](https://docs.docker.com/develop/dev-best-practices/)
- [Bun Documentation](https://bun.sh/docs)

## Support

For issues with:
- This deployment setup: Open an issue in this repository
- OpenCode Web: See [opencode-web issues](https://github.com/kcrommett/opencode-web/issues)
- Coolify: See [Coolify documentation](https://coolify.io/docs)
