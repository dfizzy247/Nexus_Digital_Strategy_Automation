# Nexus Digital Strategy Group - Implementation Guide

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Installation & Setup](#installation--setup)
3. [Database Configuration](#database-configuration)
4. [API Credentials Setup](#api-credentials-setup)
5. [n8n Workflow Import](#n8n-workflow-import)
6. [Testing & Validation](#testing--validation)
7. [Deployment](#deployment)
8. [Monitoring & Maintenance](#monitoring--maintenance)
9. [Troubleshooting](#troubleshooting)

---

## Prerequisites

### System Requirements

- **Server/VPS**: 4GB RAM minimum, 8GB recommended
- **CPU**: 2 cores minimum, 4 cores recommended
- **Storage**: 50GB minimum, 100GB recommended (SSD preferred)
- **OS**: Ubuntu 20.04 LTS or later, or Docker-compatible system
- **Network**: Static IP or domain name for webhooks

### Required Software

- **Node.js**: v18.x or later
- **PostgreSQL**: v14 or later
- **Redis**: v6.x or later (optional but recommended)
- **Docker & Docker Compose**: Latest stable version (recommended)
- **Git**: For version control

### Required Accounts & API Access

- [ ] SEMrush API account
- [ ] Ahrefs API account
- [ ] Google Cloud Platform (Analytics, Search Console, Sheets)
- [ ] OpenAI API account
- [ ] Social media platform developer accounts (Twitter, LinkedIn, Facebook, Instagram)
- [ ] WordPress site with REST API enabled
- [ ] Slack workspace with bot permissions
- [ ] Email service (Gmail API or SendGrid)

---

## Installation & Setup

### Option 1: Docker Installation (Recommended)

#### Step 1: Clone Repository

```bash
# Create project directory
mkdir -p ~/nexus-automation
cd ~/nexus-automation

# Copy workflow files
# (Copy the n8n_workflows folder and implementation files to this directory)
```

#### Step 2: Create Docker Compose File

Create `docker-compose.yml`:

```yaml
version: '3.8'

services:
  postgres:
    image: postgres:14-alpine
    restart: unless-stopped
    environment:
      POSTGRES_DB: nexus_automation
      POSTGRES_USER: nexus_user
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
    volumes:
      - postgres_data:/var/lib/postgresql/data
      - ./implementation/Database_Setup.sql:/docker-entrypoint-initdb.d/init.sql
    ports:
      - "5432:5432"
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U nexus_user"]
      interval: 10s
      timeout: 5s
      retries: 5

  redis:
    image: redis:6-alpine
    restart: unless-stopped
    command: redis-server --requirepass ${REDIS_PASSWORD}
    volumes:
      - redis_data:/data
    ports:
      - "6379:6379"

  n8n:
    image: n8nio/n8n:latest
    restart: unless-stopped
    ports:
      - "5678:5678"
    environment:
      - N8N_BASIC_AUTH_ACTIVE=true
      - N8N_BASIC_AUTH_USER=${N8N_BASIC_AUTH_USER}
      - N8N_BASIC_AUTH_PASSWORD=${N8N_BASIC_AUTH_PASSWORD}
      - N8N_HOST=${N8N_HOST}
      - N8N_PORT=5678
      - N8N_PROTOCOL=${N8N_PROTOCOL}
      - WEBHOOK_URL=${WEBHOOK_URL}
      - GENERIC_TIMEZONE=America/New_York
      - DB_TYPE=postgresdb
      - DB_POSTGRESDB_HOST=postgres
      - DB_POSTGRESDB_PORT=5432
      - DB_POSTGRESDB_DATABASE=nexus_automation
      - DB_POSTGRESDB_USER=nexus_user
      - DB_POSTGRESDB_PASSWORD=${POSTGRES_PASSWORD}
      - EXECUTIONS_DATA_SAVE_ON_ERROR=all
      - EXECUTIONS_DATA_SAVE_ON_SUCCESS=all
      - EXECUTIONS_DATA_SAVE_MANUAL_EXECUTIONS=true
    volumes:
      - n8n_data:/home/node/.n8n
      - ./n8n_workflows:/workflows
    depends_on:
      postgres:
        condition: service_healthy
      redis:
        condition: service_started
    env_file:
      - .env

volumes:
  postgres_data:
  redis_data:
  n8n_data:
```

#### Step 3: Configure Environment Variables

```bash
# Copy template
cp implementation/Environment_Variables_Template.env .env

# Edit with your credentials
nano .env
```

Fill in all required API keys and credentials.

#### Step 4: Start Services

```bash
# Start all services
docker-compose up -d

# Check logs
docker-compose logs -f n8n

# Verify services are running
docker-compose ps
```

#### Step 5: Access n8n

Open browser to: `http://localhost:5678`

Login with credentials from `.env` file.

---

### Option 2: Manual Installation

#### Step 1: Install PostgreSQL

```bash
# Ubuntu/Debian
sudo apt update
sudo apt install postgresql postgresql-contrib

# Start PostgreSQL
sudo systemctl start postgresql
sudo systemctl enable postgresql

# Create database and user
sudo -u postgres psql
```

```sql
CREATE DATABASE nexus_automation;
CREATE USER nexus_user WITH PASSWORD 'your_secure_password';
GRANT ALL PRIVILEGES ON DATABASE nexus_automation TO nexus_user;
\q
```

#### Step 2: Install Redis

```bash
sudo apt install redis-server
sudo systemctl start redis
sudo systemctl enable redis

# Set password
sudo nano /etc/redis/redis.conf
# Add: requirepass your_redis_password
sudo systemctl restart redis
```

#### Step 3: Install n8n

```bash
# Install n8n globally
npm install -g n8n

# Or use npx (no global install)
npx n8n
```

#### Step 4: Configure n8n

Create `~/.n8n/config` file:

```json
{
  "database": {
    "type": "postgresdb",
    "postgresdb": {
      "host": "localhost",
      "port": 5432,
      "database": "nexus_automation",
      "user": "nexus_user",
      "password": "your_secure_password"
    }
  },
  "executions": {
    "saveDataOnError": "all",
    "saveDataOnSuccess": "all",
    "saveDataManualExecutions": true
  }
}
```

#### Step 5: Start n8n

```bash
# Set environment variables
export N8N_BASIC_AUTH_ACTIVE=true
export N8N_BASIC_AUTH_USER=admin
export N8N_BASIC_AUTH_PASSWORD=your_password
export WEBHOOK_URL=https://your-domain.com

# Start n8n
n8n start

# Or with PM2 for production
npm install -g pm2
pm2 start n8n
pm2 save
pm2 startup
```

---

## Database Configuration

### Step 1: Initialize Database Schema

```bash
# If using Docker
docker-compose exec postgres psql -U nexus_user -d nexus_automation -f /docker-entrypoint-initdb.d/init.sql

# If manual installation
psql -U nexus_user -d nexus_automation -f implementation/Database_Setup.sql
```

### Step 2: Verify Tables Created

```bash
psql -U nexus_user -d nexus_automation
```

```sql
-- List all tables
\dt

-- Check specific table
SELECT * FROM clients LIMIT 1;

-- Verify indexes
\di

-- Exit
\q
```

### Step 3: Create Database Backups

```bash
# Create backup directory
mkdir -p ~/backups

# Create backup script
cat > ~/backup-database.sh << 'EOF'
#!/bin/bash
BACKUP_DIR=~/backups
DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_FILE="nexus_automation_${DATE}.sql"

pg_dump -U nexus_user -h localhost nexus_automation > ${BACKUP_DIR}/${BACKUP_FILE}
gzip ${BACKUP_DIR}/${BACKUP_FILE}

# Keep only last 30 days
find ${BACKUP_DIR} -name "nexus_automation_*.sql.gz" -mtime +30 -delete

echo "Backup completed: ${BACKUP_FILE}.gz"
EOF

chmod +x ~/backup-database.sh

# Add to crontab (daily at 2 AM)
(crontab -l 2>/dev/null; echo "0 2 * * * ~/backup-database.sh") | crontab -
```

---

## API Credentials Setup

### Google Cloud Platform Setup

#### Step 1: Create GCP Project

1. Go to [Google Cloud Console](https://console.cloud.google.com)
2. Create new project: "Nexus Automation"
3. Enable billing for the project

#### Step 2: Enable APIs

Enable the following APIs:
- Google Analytics Data API
- Google Search Console API
- Google Sheets API
- Gmail API

```bash
# Using gcloud CLI
gcloud services enable analyticsdata.googleapis.com
gcloud services enable searchconsole.googleapis.com
gcloud services enable sheets.googleapis.com
gcloud services enable gmail.googleapis.com
```

#### Step 3: Create Service Account

1. Navigate to "IAM & Admin" > "Service Accounts"
2. Click "Create Service Account"
3. Name: "n8n-automation"
4. Grant roles:
   - Analytics Viewer
   - Search Console Owner
   - Sheets Editor
5. Create and download JSON key
6. Save as `gcp-service-account.json`

#### Step 4: Configure OAuth 2.0

1. Go to "APIs & Services" > "Credentials"
2. Create "OAuth 2.0 Client ID"
3. Application type: "Web application"
4. Authorized redirect URIs:
   - `http://localhost:5678/rest/oauth2-credential/callback`
   - `https://your-domain.com/rest/oauth2-credential/callback`
5. Save Client ID and Client Secret to `.env`

### SEMrush API Setup

1. Log in to [SEMrush](https://www.semrush.com)
2. Go to Account Settings > API
3. Generate API key
4. Add to `.env`: `SEMRUSH_API_KEY=your_key`
5. Note your API units limit

### Ahrefs API Setup

1. Log in to [Ahrefs](https://ahrefs.com)
2. Go to Account > API
3. Generate API token
4. Add to `.env`: `AHREFS_API_KEY=your_token`
5. Review rate limits

### OpenAI API Setup

1. Go to [OpenAI Platform](https://platform.openai.com)
2. Create API key
3. Add to `.env`: `OPENAI_API_KEY=sk-...`
4. Set up billing and usage limits
5. Monitor usage at platform.openai.com/usage

### Social Media API Setup

#### Twitter/X API

1. Go to [Twitter Developer Portal](https://developer.twitter.com)
2. Create new app
3. Enable OAuth 2.0
4. Generate API keys and tokens
5. Add to `.env`:
   ```
   TWITTER_API_KEY=...
   TWITTER_API_SECRET=...
   TWITTER_ACCESS_TOKEN=...
   TWITTER_ACCESS_SECRET=...
   TWITTER_BEARER_TOKEN=...
   ```

#### LinkedIn API

1. Go to [LinkedIn Developers](https://www.linkedin.com/developers)
2. Create new app
3. Request API access
4. Add redirect URL: `https://your-domain.com/rest/oauth2-credential/callback`
5. Add to `.env`:
   ```
   LINKEDIN_CLIENT_ID=...
   LINKEDIN_CLIENT_SECRET=...
   ```

#### Facebook/Instagram API

1. Go to [Meta for Developers](https://developers.facebook.com)
2. Create new app
3. Add Facebook Login and Instagram Basic Display products
4. Get Page Access Token (long-lived)
5. Add to `.env`:
   ```
   FACEBOOK_APP_ID=...
   FACEBOOK_APP_SECRET=...
   FACEBOOK_PAGE_TOKEN=...
   INSTAGRAM_ACCESS_TOKEN=...
   ```

### WordPress REST API Setup

1. Install "Application Passwords" plugin (if WordPress < 5.6)
2. Go to Users > Your Profile
3. Scroll to "Application Passwords"
4. Create new application password: "n8n Automation"
5. Add to `.env`:
   ```
   WORDPRESS_URL=https://your-site.com
   WORDPRESS_USERNAME=your_username
   WORDPRESS_APP_PASSWORD=xxxx xxxx xxxx xxxx
   ```

### Slack API Setup

1. Go to [Slack API](https://api.slack.com/apps)
2. Create new app
3. Add Bot Token Scopes:
   - `chat:write`
   - `chat:write.public`
   - `channels:read`
   - `files:write`
4. Install app to workspace
5. Copy Bot User OAuth Token
6. Add to `.env`: `SLACK_BOT_TOKEN=xoxb-...`

---

## n8n Workflow Import

### Step 1: Access n8n Interface

Navigate to `http://localhost:5678` and login.

### Step 2: Import Workflows

For each workflow JSON file:

1. Click "Workflows" in sidebar
2. Click "Import from File" or "Import from URL"
3. Select workflow JSON file
4. Click "Import"

Import in this order:
1. `Agent_1_Keyword_Intelligence.json`
2. `Agent_2_Competitive_Intelligence.json`
3. `Agent_3_Content_Creation.json`
4. `Agent_4_Social_Media_Management.json`
5. `Agent_5_Performance_Analytics.json`
6. `Agent_6_Client_Reporting.json`

### Step 3: Configure Credentials

For each workflow, configure credentials:

#### PostgreSQL Credential

1. Click "Credentials" in sidebar
2. Click "Add Credential"
3. Select "Postgres"
4. Fill in:
   - Host: `postgres` (Docker) or `localhost`
   - Database: `nexus_automation`
   - User: `nexus_user`
   - Password: From `.env`
   - Port: `5432`
5. Test connection
6. Save as "PostgreSQL account"

#### Google Credentials

1. Add "Google OAuth2 API" credential
2. Upload service account JSON or use OAuth flow
3. Test connection
4. Save

#### OpenAI Credential

1. Add "OpenAI API" credential
2. Enter API key from `.env`
3. Save

#### Slack Credential

1. Add "Slack API" credential
2. Enter Bot Token from `.env`
3. Save

Repeat for all required services.

### Step 4: Update Workflow Variables

In each workflow, update:

1. Client IDs
2. Website URLs
3. Google Sheet IDs
4. Webhook URLs
5. Channel names

### Step 5: Activate Workflows

1. Open each workflow
2. Click "Active" toggle in top right
3. Verify "Active" status shows green

---

## Testing & Validation

### Step 1: Test Database Connection

```bash
# Test PostgreSQL
docker-compose exec postgres psql -U nexus_user -d nexus_automation -c "SELECT NOW();"

# Test from n8n
# Create test workflow with PostgreSQL node
# Query: SELECT * FROM clients LIMIT 1;
```

### Step 2: Test API Connections

Create a test workflow with these nodes:

```
Trigger (Manual) 
  → HTTP Request (SEMrush API test)
  → HTTP Request (Ahrefs API test)
  → OpenAI (Simple completion test)
  → Google Sheets (Read test)
```

Execute and verify all connections work.

### Step 3: Test Individual Agents

#### Test Agent 1: Keyword Intelligence

```bash
# Trigger via webhook
curl -X POST http://localhost:5678/webhook/keyword-intelligence \
  -H "Content-Type: application/json" \
  -H "X-API-Key: your_api_key" \
  -d '{
    "client_id": "client_001",
    "seed_keyword": "digital marketing",
    "analysis_type": "quick"
  }'
```

Verify:
- [ ] SEMrush data retrieved
- [ ] Ahrefs data retrieved
- [ ] Data normalized correctly
- [ ] Opportunity scores calculated
- [ ] Data saved to PostgreSQL
- [ ] Google Sheets updated
- [ ] Slack notification sent (if high priority)

#### Test Agent 3: Content Creation

```bash
curl -X POST http://localhost:5678/webhook/content-creation \
  -H "Content-Type: application/json" \
  -d '{
    "client_id": "client_001",
    "topic": "SEO Best Practices 2026",
    "target_keyword": "seo best practices",
    "word_count": 1500,
    "publish_immediately": false
  }'
```

Verify:
- [ ] Content brief generated
- [ ] Article written by AI
- [ ] SEO optimization applied
- [ ] Saved as draft in WordPress
- [ ] Metadata stored in database

### Step 4: End-to-End Test

1. Trigger Agent 1 (Keyword Intelligence)
2. Verify it triggers Agent 3 (Content Creation) for high-opportunity keywords
3. Verify Agent 3 triggers Agent 4 (Social Media) after publishing
4. Check Agent 5 (Analytics) collects data
5. Verify Agent 6 (Reporting) can generate report

### Step 5: Load Testing

```bash
# Install Apache Bench
sudo apt install apache2-utils

# Test webhook endpoint
ab -n 100 -c 10 -p test-payload.json -T application/json \
  http://localhost:5678/webhook/keyword-intelligence
```

Monitor:
- Response times
- Error rates
- Database connections
- Memory usage

---

## Deployment

### Production Deployment Checklist

- [ ] Use HTTPS with valid SSL certificate
- [ ] Set strong passwords for all services
- [ ] Enable firewall (UFW or similar)
- [ ] Configure reverse proxy (Nginx)
- [ ] Set up monitoring (Prometheus + Grafana)
- [ ] Configure log rotation
- [ ] Set up automated backups
- [ ] Enable rate limiting
- [ ] Configure CORS properly
- [ ] Set up health checks
- [ ] Document all credentials in secure vault
- [ ] Create disaster recovery plan

### Nginx Reverse Proxy Configuration

```nginx
server {
    listen 80;
    server_name your-domain.com;
    return 301 https://$server_name$request_uri;
}

server {
    listen 443 ssl http2;
    server_name your-domain.com;

    ssl_certificate /etc/letsencrypt/live/your-domain.com/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/your-domain.com/privkey.pem;

    location / {
        proxy_pass http://localhost:5678;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_cache_bypass $http_upgrade;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    # Rate limiting for webhooks
    location /webhook/ {
        limit_req zone=webhook_limit burst=20 nodelay;
        proxy_pass http://localhost:5678;
    }
}

# Rate limit zone
limit_req_zone $binary_remote_addr zone=webhook_limit:10m rate=10r/s;
```

### SSL Certificate Setup

```bash
# Install Certbot
sudo apt install certbot python3-certbot-nginx

# Get certificate
sudo certbot --nginx -d your-domain.com

# Auto-renewal
sudo certbot renew --dry-run
```

### Firewall Configuration

```bash
# Enable UFW
sudo ufw enable

# Allow SSH
sudo ufw allow 22/tcp

# Allow HTTP/HTTPS
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp

# Check status
sudo ufw status
```

---

## Monitoring & Maintenance

### Health Checks

Create `health-check.sh`:

```bash
#!/bin/bash

# Check n8n
if curl -f http://localhost:5678/healthz > /dev/null 2>&1; then
    echo "✓ n8n is running"
else
    echo "✗ n8n is down"
    # Send alert
fi

# Check PostgreSQL
if docker-compose exec -T postgres pg_isready -U nexus_user > /dev/null 2>&1; then
    echo "✓ PostgreSQL is running"
else
    echo "✗ PostgreSQL is down"
fi

# Check Redis
if docker-compose exec -T redis redis-cli ping > /dev/null 2>&1; then
    echo "✓ Redis is running"
else
    echo "✗ Redis is down"
fi
```

### Log Monitoring

```bash
# View n8n logs
docker-compose logs -f --tail=100 n8n

# View PostgreSQL logs
docker-compose logs -f --tail=100 postgres

# Check error logs in database
psql -U nexus_user -d nexus_automation -c "SELECT * FROM error_logs WHERE resolved = false ORDER BY created_at DESC LIMIT 10;"
```

### Performance Monitoring

Monitor these metrics:
- Workflow execution times
- API response times
- Database query performance
- Memory usage
- CPU usage
- Disk space

### Maintenance Tasks

#### Daily
- Check error logs
- Verify backups completed
- Monitor API usage/quotas

#### Weekly
- Review workflow performance
- Check for failed executions
- Update any outdated credentials

#### Monthly
- Rotate API keys
- Review and optimize slow queries
- Update dependencies
- Review and archive old data

---

## Troubleshooting

### Common Issues

#### Issue: Workflow not triggering

**Solution:**
1. Check workflow is active (green toggle)
2. Verify webhook URL is correct
3. Check firewall allows incoming connections
4. Review execution logs for errors

#### Issue: Database connection failed

**Solution:**
```bash
# Check PostgreSQL is running
docker-compose ps postgres

# Check credentials
docker-compose exec postgres psql -U nexus_user -d nexus_automation

# Check connection from n8n
docker-compose logs n8n | grep -i postgres
```

#### Issue: API rate limit exceeded

**Solution:**
1. Check API usage in respective dashboards
2. Implement exponential backoff in workflows
3. Reduce execution frequency
4. Upgrade API plan if needed

#### Issue: Out of memory

**Solution:**
```bash
# Check memory usage
docker stats

# Increase Docker memory limit
# Edit docker-compose.yml, add under n8n service:
deploy:
  resources:
    limits:
      memory: 4G

# Restart
docker-compose restart n8n
```

#### Issue: Webhook returns 404

**Solution:**
1. Verify webhook path matches workflow configuration
2. Check n8n is accessible at webhook URL
3. Verify WEBHOOK_URL environment variable is correct
4. Check reverse proxy configuration

### Debug Mode

Enable debug logging:

```bash
# Add to .env
N8N_LOG_LEVEL=debug
N8N_LOG_OUTPUT=console,file

# Restart n8n
docker-compose restart n8n

# View logs
docker-compose logs -f n8n
```

### Getting Help

- **n8n Community**: https://community.n8n.io
- **Documentation**: https://docs.n8n.io
- **GitHub Issues**: https://github.com/n8n-io/n8n/issues

---

## Next Steps

After successful implementation:

1. **Customize Workflows**: Adapt workflows to specific client needs
2. **Add More Clients**: Duplicate and configure for multiple clients
3. **Optimize Performance**: Fine-tune based on usage patterns
4. **Expand Features**: Add new agents or capabilities
5. **Train Team**: Ensure team understands system operation
6. **Document Processes**: Create client-specific documentation

---

**Implementation Guide Version**: 1.0  
**Last Updated**: January 2026  
**Maintained By**: Nexus Digital Strategy Group Technical Team
