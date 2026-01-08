# Agent 6: Client Reporting Workflow

## Overview

The Client Reporting Agent automates the creation, customization, and delivery of comprehensive client reports. This workflow aggregates data from all other agents, generates insights, creates visually appealing reports, and delivers them to clients on schedule.

## Workflow Objectives

- **Primary Goal**: Automate end-to-end client report generation and delivery
- **Secondary Goals**:
  - Aggregate multi-channel marketing data
  - Generate executive summaries and insights
  - Create branded, professional reports
  - Automate scheduling and delivery
  - Track report engagement

## Trigger Mechanisms

### Scheduled Triggers
- **Weekly Reports**: Every Monday at 9:00 AM
- **Monthly Reports**: First day of each month at 8:00 AM
- **Quarterly Reports**: First day of quarter at 8:00 AM

### Event-Driven Triggers
- **Campaign Completion**: When marketing campaign ends
- **Goal Achievement**: When client reaches milestone
- **On-Demand Request**: Webhook for manual generation

### API Webhook
```
POST /webhook/client-reporting
Body: {
  "client_id": "string",
  "report_type": "weekly|monthly|quarterly",
  "date_range": {"start": "2026-01-01", "end": "2026-01-31"},
  "format": "pdf|email",
  "delivery_method": "email|portal"
}
```

## Workflow Steps

### Step 1: Data Aggregation

**PostgreSQL Query** - Collect all performance metrics:
```sql
SELECT 
  SUM(CASE WHEN metric_name = 'sessions' THEN metric_value END) as sessions,
  SUM(CASE WHEN metric_name = 'conversions' THEN metric_value END) as conversions,
  AVG(CASE WHEN metric_name = 'bounce_rate' THEN metric_value END) as bounce_rate
FROM performance_analytics
WHERE client_id = $1 AND date BETWEEN $2 AND $3;
```

### Step 2: Executive Summary Generation

**OpenAI Configuration**:
```json
{
  "model": "gpt-4",
  "messages": [{
    "role": "system",
    "content": "Write executive summary for marketing report highlighting key achievements and metrics."
  }, {
    "role": "user",
    "content": "Data: {{$json.metrics}}\nPeriod: {{$json.period}}"
  }],
  "temperature": 0.5,
  "max_tokens": 800
}
```

### Step 3: Report Sections

#### SEO Section
- Total keywords tracked
- Average position changes
- Organic traffic metrics
- Top ranking keywords

#### Content Section
- Articles published
- Total pageviews
- Average SEO score
- Top performing content

#### Social Media Section
- Total posts by platform
- Engagement rates
- Reach and impressions
- Top performing posts

#### Analytics Section
- Traffic sources
- Conversion metrics
- User behavior
- Goal progress

### Step 4: PDF Generation

**HTML Template Structure**:
```html
<div class="header">
  <h1>Marketing Performance Report</h1>
  <p>{{report_period}}</p>
</div>
<div class="executive-summary">{{summary}}</div>
<div class="metrics">{{key_metrics}}</div>
<div class="sections">{{detailed_sections}}</div>
<div class="recommendations">{{ai_recommendations}}</div>
```

**PDF API Call**:
```json
{
  "method": "POST",
  "url": "https://api.pdfshift.io/v3/convert/pdf",
  "body": {
    "source": "={{$json.html_content}}",
    "format": "Letter"
  }
}
```

### Step 5: Report Delivery

#### Email Delivery
**Gmail Configuration**:
```json
{
  "operation": "send",
  "to": "={{$json.client_email}}",
  "subject": "Your {{$json.report_type}} Marketing Report",
  "htmlBody": "={{$json.email_template}}",
  "attachments": [{
    "name": "report.pdf",
    "data": "={{$json.pdf_base64}}"
  }]
}
```

#### Slack Notification
```json
{
  "channel": "#client-reports",
  "text": "✅ Report generated for {{$json.client_name}}",
  "blocks": [{
    "type": "section",
    "text": {"type": "mrkdwn", "text": "Report Period: {{$json.period}}"}
  }]
}
```

### Step 6: Data Storage

**PostgreSQL Schema**:
```sql
CREATE TABLE client_reports (
  id SERIAL PRIMARY KEY,
  client_id VARCHAR(50),
  report_type VARCHAR(20),
  report_period VARCHAR(50),
  pdf_url VARCHAR(500),
  generated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  delivered_at TIMESTAMP,
  opened_at TIMESTAMP
);
```

## Error Handling

### Report Generation Failures
```javascript
try {
  const report = await generateReport(data);
} catch (error) {
  await saveToFailedQueue(reportRequest);
  await notifyTeam('Report generation failed', error);
}
```

### Delivery Failures
- Retry with exponential backoff (3 attempts)
- Save to portal as fallback
- Alert team for manual intervention

## Performance Optimization

- Cache frequently used data
- Generate charts asynchronously
- Compress PDF files
- Use CDN for asset delivery

## Monitoring & Metrics

### KPIs
- **Reports Generated**: Total reports created
- **Delivery Success Rate**: Percentage delivered successfully
- **Generation Time**: Average time to create report
- **Client Engagement**: Report open and view rates

### Success Metrics
- Generation time: <5 minutes
- Delivery success rate: >99%
- Client satisfaction: >90%

---

**Workflow Version**: 1.0  
**Last Updated**: January 2026  
**Estimated Execution Time**: 3-8 minutes per report  
**Resource Requirements**: 1GB RAM, 2 CPU cores
