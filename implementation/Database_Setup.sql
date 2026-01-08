-- ============================================================================
-- Nexus Digital Strategy Group - Database Setup Script
-- PostgreSQL Database Schema for n8n Automation Platform
-- ============================================================================

-- Create database (run as superuser)
-- CREATE DATABASE nexus_automation;
-- \c nexus_automation;

-- Create extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm"; -- For text search optimization

-- ============================================================================
-- AGENT 1: KEYWORD INTELLIGENCE TABLES
-- ============================================================================

CREATE TABLE keyword_intelligence (
  id SERIAL PRIMARY KEY,
  client_id VARCHAR(50) NOT NULL,
  keyword VARCHAR(255) NOT NULL,
  search_volume INTEGER DEFAULT 0,
  keyword_difficulty DECIMAL(5,2) DEFAULT 0,
  cpc DECIMAL(10,2) DEFAULT 0,
  trend VARCHAR(20) DEFAULT 'stable',
  opportunity_score DECIMAL(5,2) DEFAULT 0,
  opportunity_level VARCHAR(20),
  search_intent VARCHAR(50),
  content_gap BOOLEAN DEFAULT false,
  cluster_id VARCHAR(100),
  current_position DECIMAL(5,2),
  clicks INTEGER DEFAULT 0,
  impressions INTEGER DEFAULT 0,
  ctr DECIMAL(5,2),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(client_id, keyword)
);

CREATE INDEX idx_keyword_client ON keyword_intelligence(client_id);
CREATE INDEX idx_keyword_opportunity ON keyword_intelligence(opportunity_level, opportunity_score DESC);
CREATE INDEX idx_keyword_cluster ON keyword_intelligence(cluster_id);
CREATE INDEX idx_keyword_search ON keyword_intelligence USING gin(keyword gin_trgm_ops);

-- ============================================================================
-- AGENT 2: COMPETITIVE INTELLIGENCE TABLES
-- ============================================================================

CREATE TABLE competitive_intelligence (
  id SERIAL PRIMARY KEY,
  client_id VARCHAR(50) NOT NULL,
  competitor_domain VARCHAR(255) NOT NULL,
  analysis_date DATE NOT NULL,
  domain_authority INTEGER,
  organic_traffic INTEGER,
  organic_keywords INTEGER,
  referring_domains INTEGER,
  content_published_30d INTEGER,
  social_engagement_score DECIMAL(10,2),
  ad_spend_estimate DECIMAL(10,2),
  competitive_score INTEGER,
  competitive_gap INTEGER,
  status VARCHAR(20),
  swot_analysis TEXT,
  recommendations TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(client_id, competitor_domain, analysis_date)
);

CREATE TABLE competitor_content (
  id SERIAL PRIMARY KEY,
  competitor_domain VARCHAR(255) NOT NULL,
  content_url VARCHAR(500) NOT NULL,
  title VARCHAR(500),
  publish_date TIMESTAMP,
  content_type VARCHAR(50),
  target_keywords TEXT[],
  word_count INTEGER,
  engagement_score DECIMAL(10,2),
  analyzed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(competitor_domain, content_url)
);

CREATE TABLE content_gaps (
  id SERIAL PRIMARY KEY,
  client_id VARCHAR(50) NOT NULL,
  keyword VARCHAR(255) NOT NULL,
  competitor_domain VARCHAR(255),
  competitor_position INTEGER,
  search_volume INTEGER,
  difficulty DECIMAL(5,2),
  gap_type VARCHAR(50),
  priority VARCHAR(20),
  status VARCHAR(20) DEFAULT 'identified',
  assigned_to VARCHAR(100),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  resolved_at TIMESTAMP
);

CREATE INDEX idx_competitive_client ON competitive_intelligence(client_id, analysis_date DESC);
CREATE INDEX idx_content_gaps_priority ON content_gaps(client_id, priority, status);

-- ============================================================================
-- AGENT 3: CONTENT CREATION TABLES
-- ============================================================================

CREATE TABLE content_library (
  id SERIAL PRIMARY KEY,
  client_id VARCHAR(50) NOT NULL,
  content_id VARCHAR(100) UNIQUE NOT NULL,
  title VARCHAR(500) NOT NULL,
  url VARCHAR(500),
  content_type VARCHAR(50),
  target_keyword VARCHAR(255),
  secondary_keywords TEXT[],
  word_count INTEGER,
  seo_score INTEGER,
  readability_score DECIMAL(5,2),
  publish_date TIMESTAMP,
  status VARCHAR(20),
  performance_score DECIMAL(5,2),
  featured_image_url VARCHAR(500),
  meta_title VARCHAR(255),
  meta_description VARCHAR(500),
  created_by VARCHAR(50) DEFAULT 'ai_agent',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE content_keywords (
  id SERIAL PRIMARY KEY,
  content_id VARCHAR(100) REFERENCES content_library(content_id) ON DELETE CASCADE,
  keyword VARCHAR(255),
  keyword_type VARCHAR(20), -- primary, secondary, lsi
  density DECIMAL(5,2),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE content_performance (
  id SERIAL PRIMARY KEY,
  content_id VARCHAR(100) REFERENCES content_library(content_id) ON DELETE CASCADE,
  date DATE NOT NULL,
  pageviews INTEGER DEFAULT 0,
  unique_visitors INTEGER DEFAULT 0,
  avg_time_on_page INTEGER DEFAULT 0,
  bounce_rate DECIMAL(5,2),
  conversions INTEGER DEFAULT 0,
  organic_traffic INTEGER DEFAULT 0,
  keyword_rankings JSONB,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(content_id, date)
);

CREATE INDEX idx_content_client ON content_library(client_id, publish_date DESC);
CREATE INDEX idx_content_status ON content_library(status);
CREATE INDEX idx_content_performance_date ON content_performance(content_id, date DESC);

-- ============================================================================
-- AGENT 4: SOCIAL MEDIA MANAGEMENT TABLES
-- ============================================================================

CREATE TABLE social_media_posts (
  id SERIAL PRIMARY KEY,
  client_id VARCHAR(50) NOT NULL,
  platform VARCHAR(20) NOT NULL,
  post_id VARCHAR(100) UNIQUE NOT NULL,
  content_text TEXT,
  content_url VARCHAR(500),
  media_urls TEXT[],
  hashtags TEXT[],
  post_type VARCHAR(50),
  scheduled_time TIMESTAMP,
  published_time TIMESTAMP,
  status VARCHAR(20),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE social_media_engagement (
  id SERIAL PRIMARY KEY,
  post_id VARCHAR(100) REFERENCES social_media_posts(post_id) ON DELETE CASCADE,
  timestamp TIMESTAMP NOT NULL,
  likes INTEGER DEFAULT 0,
  comments INTEGER DEFAULT 0,
  shares INTEGER DEFAULT 0,
  clicks INTEGER DEFAULT 0,
  impressions INTEGER DEFAULT 0,
  engagement_rate DECIMAL(5,2),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(post_id, timestamp)
);

CREATE TABLE social_media_mentions (
  id SERIAL PRIMARY KEY,
  client_id VARCHAR(50) NOT NULL,
  platform VARCHAR(20) NOT NULL,
  mention_id VARCHAR(100) UNIQUE NOT NULL,
  author_username VARCHAR(100),
  author_followers INTEGER,
  mention_text TEXT,
  sentiment VARCHAR(20),
  sentiment_score DECIMAL(5,2),
  category VARCHAR(50),
  response_text TEXT,
  response_status VARCHAR(20),
  responded_at TIMESTAMP,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_social_posts_client ON social_media_posts(client_id, published_time DESC);
CREATE INDEX idx_social_mentions_status ON social_media_mentions(client_id, response_status);
CREATE INDEX idx_social_mentions_sentiment ON social_media_mentions(sentiment, created_at DESC);

-- ============================================================================
-- AGENT 5: PERFORMANCE ANALYTICS TABLES
-- ============================================================================

CREATE TABLE performance_analytics (
  id SERIAL PRIMARY KEY,
  client_id VARCHAR(50) NOT NULL,
  date DATE NOT NULL,
  metric_name VARCHAR(100) NOT NULL,
  metric_value DECIMAL(15,2),
  metric_type VARCHAR(50),
  channel VARCHAR(50),
  device VARCHAR(20),
  source VARCHAR(100),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(client_id, date, metric_name, channel, device, source)
);

CREATE TABLE performance_insights (
  id SERIAL PRIMARY KEY,
  client_id VARCHAR(50) NOT NULL,
  analysis_date DATE NOT NULL,
  insight_type VARCHAR(50),
  insight_text TEXT,
  priority VARCHAR(20),
  status VARCHAR(20) DEFAULT 'active',
  actionable BOOLEAN DEFAULT true,
  impact_score DECIMAL(5,2),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE performance_goals (
  id SERIAL PRIMARY KEY,
  client_id VARCHAR(50) NOT NULL,
  goal_name VARCHAR(255) NOT NULL,
  metric VARCHAR(100) NOT NULL,
  baseline_value DECIMAL(15,2),
  target_value DECIMAL(15,2),
  current_value DECIMAL(15,2),
  start_date DATE,
  end_date DATE,
  status VARCHAR(20),
  progress_percent DECIMAL(5,2),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE performance_anomalies (
  id SERIAL PRIMARY KEY,
  client_id VARCHAR(50) NOT NULL,
  detected_at TIMESTAMP NOT NULL,
  metric VARCHAR(100),
  expected_value DECIMAL(15,2),
  actual_value DECIMAL(15,2),
  deviation_percent DECIMAL(5,2),
  z_score DECIMAL(5,2),
  severity VARCHAR(20),
  status VARCHAR(20) DEFAULT 'new',
  resolution_notes TEXT,
  resolved_at TIMESTAMP,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_performance_client_date ON performance_analytics(client_id, date DESC);
CREATE INDEX idx_performance_metric ON performance_analytics(metric_name, date DESC);
CREATE INDEX idx_insights_priority ON performance_insights(client_id, priority, status);
CREATE INDEX idx_anomalies_severity ON performance_anomalies(client_id, severity, status);

-- ============================================================================
-- AGENT 6: CLIENT REPORTING TABLES
-- ============================================================================

CREATE TABLE client_reports (
  id SERIAL PRIMARY KEY,
  client_id VARCHAR(50) NOT NULL,
  report_id VARCHAR(100) UNIQUE NOT NULL,
  report_type VARCHAR(20) NOT NULL,
  report_period VARCHAR(50),
  start_date DATE,
  end_date DATE,
  pdf_url VARCHAR(500),
  html_url VARCHAR(500),
  generated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  delivered_at TIMESTAMP,
  opened_at TIMESTAMP,
  download_count INTEGER DEFAULT 0,
  status VARCHAR(20) DEFAULT 'generated'
);

CREATE TABLE report_metrics_snapshot (
  id SERIAL PRIMARY KEY,
  report_id VARCHAR(100) REFERENCES client_reports(report_id) ON DELETE CASCADE,
  metric_category VARCHAR(50),
  metric_name VARCHAR(100),
  current_value DECIMAL(15,2),
  previous_value DECIMAL(15,2),
  change_value DECIMAL(15,2),
  change_percent DECIMAL(5,2),
  trend VARCHAR(20),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_reports_client ON client_reports(client_id, generated_at DESC);
CREATE INDEX idx_reports_type ON client_reports(report_type, status);

-- ============================================================================
-- SUPPORTING TABLES
-- ============================================================================

CREATE TABLE clients (
  id SERIAL PRIMARY KEY,
  client_id VARCHAR(50) UNIQUE NOT NULL,
  client_name VARCHAR(255) NOT NULL,
  website_url VARCHAR(500),
  industry VARCHAR(100),
  contact_email VARCHAR(255),
  contact_name VARCHAR(255),
  logo_url VARCHAR(500),
  brand_color VARCHAR(20),
  brand_voice VARCHAR(50),
  status VARCHAR(20) DEFAULT 'active',
  onboarded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE workflow_executions (
  id SERIAL PRIMARY KEY,
  workflow_name VARCHAR(100) NOT NULL,
  execution_id VARCHAR(100) UNIQUE NOT NULL,
  client_id VARCHAR(50),
  status VARCHAR(20),
  started_at TIMESTAMP,
  finished_at TIMESTAMP,
  duration_ms INTEGER,
  error_message TEXT,
  input_data JSONB,
  output_data JSONB,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE api_usage_logs (
  id SERIAL PRIMARY KEY,
  service_name VARCHAR(50) NOT NULL,
  endpoint VARCHAR(255),
  method VARCHAR(10),
  status_code INTEGER,
  response_time_ms INTEGER,
  client_id VARCHAR(50),
  workflow_name VARCHAR(100),
  timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE error_logs (
  id SERIAL PRIMARY KEY,
  error_type VARCHAR(50),
  error_message TEXT,
  stack_trace TEXT,
  workflow_name VARCHAR(100),
  node_name VARCHAR(100),
  client_id VARCHAR(50),
  severity VARCHAR(20),
  resolved BOOLEAN DEFAULT false,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_clients_status ON clients(status);
CREATE INDEX idx_workflow_executions ON workflow_executions(workflow_name, started_at DESC);
CREATE INDEX idx_api_logs_service ON api_usage_logs(service_name, timestamp DESC);
CREATE INDEX idx_error_logs_unresolved ON error_logs(resolved, severity, created_at DESC);

-- ============================================================================
-- VIEWS FOR REPORTING
-- ============================================================================

CREATE OR REPLACE VIEW v_client_performance_summary AS
SELECT 
  c.client_id,
  c.client_name,
  COUNT(DISTINCT cl.content_id) as total_content,
  COUNT(DISTINCT smp.post_id) as total_social_posts,
  AVG(pa.metric_value) FILTER (WHERE pa.metric_name = 'sessions') as avg_sessions,
  AVG(pa.metric_value) FILTER (WHERE pa.metric_name = 'conversions') as avg_conversions,
  COUNT(DISTINCT ki.keyword) as total_keywords_tracked
FROM clients c
LEFT JOIN content_library cl ON c.client_id = cl.client_id
LEFT JOIN social_media_posts smp ON c.client_id = smp.client_id
LEFT JOIN performance_analytics pa ON c.client_id = pa.client_id
LEFT JOIN keyword_intelligence ki ON c.client_id = ki.client_id
WHERE c.status = 'active'
GROUP BY c.client_id, c.client_name;

CREATE OR REPLACE VIEW v_content_performance_summary AS
SELECT 
  cl.content_id,
  cl.client_id,
  cl.title,
  cl.url,
  cl.publish_date,
  cl.target_keyword,
  cl.seo_score,
  SUM(cp.pageviews) as total_pageviews,
  SUM(cp.conversions) as total_conversions,
  AVG(cp.avg_time_on_page) as avg_time_on_page,
  AVG(cp.bounce_rate) as avg_bounce_rate
FROM content_library cl
LEFT JOIN content_performance cp ON cl.content_id = cp.content_id
GROUP BY cl.content_id, cl.client_id, cl.title, cl.url, cl.publish_date, cl.target_keyword, cl.seo_score;

CREATE OR REPLACE VIEW v_keyword_opportunities AS
SELECT 
  ki.client_id,
  ki.keyword,
  ki.search_volume,
  ki.keyword_difficulty,
  ki.opportunity_score,
  ki.opportunity_level,
  ki.search_intent,
  ki.content_gap,
  COUNT(ck.content_id) as content_count,
  ki.current_position
FROM keyword_intelligence ki
LEFT JOIN content_keywords ck ON ki.keyword = ck.keyword
WHERE ki.opportunity_level IN ('high', 'medium')
GROUP BY ki.client_id, ki.keyword, ki.search_volume, ki.keyword_difficulty, 
         ki.opportunity_score, ki.opportunity_level, ki.search_intent, 
         ki.content_gap, ki.current_position
ORDER BY ki.opportunity_score DESC;

-- ============================================================================
-- FUNCTIONS & TRIGGERS
-- ============================================================================

-- Auto-update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Apply to relevant tables
CREATE TRIGGER update_keyword_intelligence_updated_at BEFORE UPDATE ON keyword_intelligence
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_content_library_updated_at BEFORE UPDATE ON content_library
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_clients_updated_at BEFORE UPDATE ON clients
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_performance_goals_updated_at BEFORE UPDATE ON performance_goals
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Calculate engagement rate for social media
CREATE OR REPLACE FUNCTION calculate_engagement_rate()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.impressions > 0 THEN
        NEW.engagement_rate = ((NEW.likes + NEW.comments + NEW.shares)::DECIMAL / NEW.impressions) * 100;
    ELSE
        NEW.engagement_rate = 0;
    END IF;
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER calculate_social_engagement_rate BEFORE INSERT OR UPDATE ON social_media_engagement
    FOR EACH ROW EXECUTE FUNCTION calculate_engagement_rate();

-- ============================================================================
-- INITIAL DATA
-- ============================================================================

-- Insert default client (example)
INSERT INTO clients (client_id, client_name, website_url, industry, contact_email, brand_voice)
VALUES ('client_001', 'Example Client', 'https://www.example.com', 'digital_marketing', 'client@example.com', 'professional')
ON CONFLICT (client_id) DO NOTHING;

-- ============================================================================
-- MAINTENANCE QUERIES
-- ============================================================================

-- Clean up old execution logs (run periodically)
-- DELETE FROM workflow_executions WHERE created_at < NOW() - INTERVAL '90 days';
-- DELETE FROM api_usage_logs WHERE timestamp < NOW() - INTERVAL '90 days';
-- DELETE FROM error_logs WHERE resolved = true AND created_at < NOW() - INTERVAL '30 days';

-- Vacuum and analyze (run weekly)
-- VACUUM ANALYZE;

-- ============================================================================
-- BACKUP RECOMMENDATIONS
-- ============================================================================

-- Daily backup command (run via cron):
-- pg_dump -U nexus_user -h localhost nexus_automation > backup_$(date +%Y%m%d).sql

-- Point-in-time recovery setup:
-- Enable WAL archiving in postgresql.conf:
-- wal_level = replica
-- archive_mode = on
-- archive_command = 'cp %p /path/to/archive/%f'

-- ============================================================================
-- PERFORMANCE OPTIMIZATION
-- ============================================================================

-- Partitioning for large tables (implement if data grows significantly)
-- Example for performance_analytics:
-- CREATE TABLE performance_analytics_2026_01 PARTITION OF performance_analytics
--     FOR VALUES FROM ('2026-01-01') TO ('2026-02-01');

-- ============================================================================
-- SECURITY
-- ============================================================================

-- Create read-only user for reporting
-- CREATE USER nexus_readonly WITH PASSWORD 'secure_password';
-- GRANT CONNECT ON DATABASE nexus_automation TO nexus_readonly;
-- GRANT USAGE ON SCHEMA public TO nexus_readonly;
-- GRANT SELECT ON ALL TABLES IN SCHEMA public TO nexus_readonly;
-- ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT ON TABLES TO nexus_readonly;

-- ============================================================================
-- END OF SETUP SCRIPT
-- ============================================================================
