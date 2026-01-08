# Agent 1: Keyword Intelligence Workflow

## Overview

The Keyword Intelligence Agent automates the process of discovering, analyzing, and tracking high-value keywords for clients. This workflow combines data from multiple SEO tools with AI-powered analysis to identify content opportunities and track keyword performance over time.

## Workflow Objectives

- **Primary Goal**: Automate keyword research and opportunity identification
- **Secondary Goals**: 
  - Track keyword rankings and trends
  - Identify content gaps and opportunities
  - Monitor search intent evolution
  - Generate keyword strategy recommendations

## Trigger Mechanisms

### Scheduled Triggers
- **Weekly Deep Analysis**: Every Monday at 6:00 AM
- **Daily Quick Check**: Every day at 7:00 AM
- **Monthly Comprehensive Report**: First day of each month at 8:00 AM

### Event-Driven Triggers
- **New Client Onboarding**: Webhook triggered when new client added
- **Competitor Activity**: Triggered by Agent 2 when competitor publishes new content
- **Manual Request**: Webhook endpoint for on-demand analysis

### API Webhook
```
POST /webhook/keyword-intelligence
Headers:
  - Content-Type: application/json
  - X-API-Key: [secure-token]
Body:
  {
    "client_id": "string",
    "analysis_type": "quick|deep|comprehensive",
    "focus_keywords": ["keyword1", "keyword2"],
    "competitor_domains": ["domain1.com", "domain2.com"]
  }
```

## Workflow Steps

### Step 1: Data Collection

#### 1.1 SEMrush Keyword Research
**Node Type**: HTTP Request  
**API Endpoint**: `https://api.semrush.com/analytics/v1/`

**Configuration**:
```json
{
  "method": "GET",
  "url": "https://api.semrush.com/analytics/v1/",
  "authentication": "headerAuth",
  "parameters": {
    "type": "phrase_all",
    "key": "={{$env.SEMRUSH_API_KEY}}",
    "phrase": "={{$json.seed_keyword}}",
    "database": "us",
    "export_columns": "Ph,Nq,Cp,Co,Nr,Td"
  }
}
```

**Output Fields**:
- `Ph`: Keyword phrase
- `Nq`: Search volume
- `Cp`: CPC (Cost per click)
- `Co`: Competition level
- `Nr`: Number of results
- `Td`: Trend data

**Error Handling**:
- Retry on 429 (rate limit): 3 attempts with exponential backoff
- Log and skip on 404: Keyword not found
- Alert on 401/403: Authentication issue

#### 1.2 Ahrefs Keyword Metrics
**Node Type**: HTTP Request  
**API Endpoint**: `https://api.ahrefs.com/v3/keywords-explorer/overview`

**Configuration**:
```json
{
  "method": "POST",
  "url": "https://api.ahrefs.com/v3/keywords-explorer/overview",
  "authentication": "headerAuth",
  "headers": {
    "Authorization": "Bearer ={{$env.AHREFS_API_KEY}}",
    "Content-Type": "application/json"
  },
  "body": {
    "keywords": "={{$json.keywords}}",
    "country": "us"
  }
}
```

**Output Fields**:
- `keyword_difficulty`: KD score (0-100)
- `global_volume`: Global search volume
- `traffic_potential`: Estimated traffic
- `parent_topic`: Topic cluster information
- `clicks`: Estimated clicks

#### 1.3 Google Search Console Data
**Node Type**: Google Search Console  
**Operation**: Query Analytics

**Configuration**:
```json
{
  "siteUrl": "={{$json.client_website}}",
  "startDate": "={{$now.minus({days: 30}).toFormat('yyyy-MM-dd')}}",
  "endDate": "={{$now.toFormat('yyyy-MM-dd')}}",
  "dimensions": ["query", "page"],
  "rowLimit": 1000,
  "dataState": "final"
}
```

**Output Fields**:
- `query`: Search query
- `clicks`: Number of clicks
- `impressions`: Number of impressions
- `ctr`: Click-through rate
- `position`: Average position

#### 1.4 Google Trends Analysis
**Node Type**: HTTP Request  
**Custom Integration**: Google Trends Unofficial API

**Configuration**:
```json
{
  "method": "GET",
  "url": "https://trends.google.com/trends/api/explore",
  "parameters": {
    "hl": "en-US",
    "tz": "-300",
    "req": {
      "comparisonItem": [
        {
          "keyword": "={{$json.keyword}}",
          "geo": "US",
          "time": "today 3-m"
        }
      ]
    }
  }
}
```

**Output Fields**:
- `interest_over_time`: Trend data points
- `related_queries`: Rising and top related queries
- `related_topics`: Related topic clusters

### Step 2: Data Processing & Enrichment

#### 2.1 Data Normalization
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Normalize data from multiple sources
const items = $input.all();
const normalizedData = [];

for (const item of items) {
  const source = item.json.source;
  let normalized = {
    keyword: '',
    search_volume: 0,
    difficulty: 0,
    cpc: 0,
    trend: 'stable',
    opportunity_score: 0
  };
  
  if (source === 'semrush') {
    normalized.keyword = item.json.Ph;
    normalized.search_volume = parseInt(item.json.Nq);
    normalized.cpc = parseFloat(item.json.Cp);
    normalized.difficulty = parseFloat(item.json.Co) * 100;
  } else if (source === 'ahrefs') {
    normalized.keyword = item.json.keyword;
    normalized.search_volume = item.json.global_volume;
    normalized.difficulty = item.json.keyword_difficulty;
  }
  
  normalizedData.push(normalized);
}

return normalizedData;
```

#### 2.2 Keyword Clustering
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Group keywords by topic/intent using similarity
const keywords = $input.all();
const clusters = {};

// Simple clustering based on word overlap
for (const kw of keywords) {
  const words = kw.json.keyword.toLowerCase().split(' ');
  const mainTopic = words[0]; // Simplified - use NLP in production
  
  if (!clusters[mainTopic]) {
    clusters[mainTopic] = {
      topic: mainTopic,
      keywords: [],
      total_volume: 0,
      avg_difficulty: 0
    };
  }
  
  clusters[mainTopic].keywords.push(kw.json);
  clusters[mainTopic].total_volume += kw.json.search_volume;
}

// Calculate averages
for (const cluster in clusters) {
  const kwCount = clusters[cluster].keywords.length;
  clusters[cluster].avg_difficulty = 
    clusters[cluster].keywords.reduce((sum, kw) => sum + kw.difficulty, 0) / kwCount;
}

return Object.values(clusters);
```

#### 2.3 Opportunity Scoring
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Calculate opportunity score based on multiple factors
const keywords = $input.all();

for (const kw of keywords) {
  const data = kw.json;
  
  // Scoring algorithm
  const volumeScore = Math.min(data.search_volume / 1000, 100);
  const difficultyScore = 100 - data.difficulty;
  const cpcScore = Math.min(data.cpc * 10, 100);
  const trendScore = data.trend === 'rising' ? 100 : 
                     data.trend === 'stable' ? 50 : 0;
  
  // Weighted average
  data.opportunity_score = (
    volumeScore * 0.3 +
    difficultyScore * 0.4 +
    cpcScore * 0.2 +
    trendScore * 0.1
  );
  
  // Classify opportunity
  if (data.opportunity_score >= 75) {
    data.opportunity_level = 'high';
  } else if (data.opportunity_score >= 50) {
    data.opportunity_level = 'medium';
  } else {
    data.opportunity_level = 'low';
  }
}

return keywords;
```

### Step 3: AI Analysis & Insights

#### 3.1 Search Intent Analysis
**Node Type**: OpenAI

**Configuration**:
```json
{
  "model": "gpt-4",
  "messages": [
    {
      "role": "system",
      "content": "You are an SEO expert analyzing search intent. Classify keywords into: informational, navigational, commercial, or transactional. Provide reasoning."
    },
    {
      "role": "user",
      "content": "Analyze search intent for these keywords: {{$json.keywords.join(', ')}}"
    }
  ],
  "temperature": 0.3,
  "max_tokens": 500
}
```

**Output Processing**:
- Parse AI response to extract intent classification
- Add confidence score
- Store reasoning for reporting

#### 3.2 Content Gap Analysis
**Node Type**: OpenAI

**Configuration**:
```json
{
  "model": "gpt-4",
  "messages": [
    {
      "role": "system",
      "content": "You are an SEO strategist. Analyze keyword data and identify content gaps - topics with high search volume but low competition where the client should create content."
    },
    {
      "role": "user",
      "content": "Current rankings: {{$json.current_rankings}}\nKeyword opportunities: {{$json.opportunities}}\nIdentify top 5 content gaps."
    }
  ],
  "temperature": 0.4,
  "max_tokens": 1000
}
```

**Output Fields**:
- `content_gaps`: Array of identified gaps
- `priority`: High/Medium/Low
- `estimated_impact`: Traffic potential
- `recommended_content_type`: Blog, guide, video, etc.

#### 3.3 Keyword Strategy Recommendations
**Node Type**: OpenAI

**Configuration**:
```json
{
  "model": "gpt-4",
  "messages": [
    {
      "role": "system",
      "content": "You are a senior SEO strategist. Based on keyword data, provide actionable recommendations for keyword targeting strategy."
    },
    {
      "role": "user",
      "content": "Keyword clusters: {{$json.clusters}}\nClient industry: {{$json.client_industry}}\nCurrent performance: {{$json.performance}}\nProvide strategic recommendations."
    }
  ],
  "temperature": 0.5,
  "max_tokens": 1500
}
```

### Step 4: Data Storage

#### 4.1 Save to PostgreSQL
**Node Type**: PostgreSQL

**Table Schema**:
```sql
CREATE TABLE keyword_intelligence (
  id SERIAL PRIMARY KEY,
  client_id VARCHAR(50) NOT NULL,
  keyword VARCHAR(255) NOT NULL,
  search_volume INTEGER,
  keyword_difficulty DECIMAL(5,2),
  cpc DECIMAL(10,2),
  trend VARCHAR(20),
  opportunity_score DECIMAL(5,2),
  opportunity_level VARCHAR(20),
  search_intent VARCHAR(50),
  content_gap BOOLEAN,
  cluster_id VARCHAR(100),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_client_keyword ON keyword_intelligence(client_id, keyword);
CREATE INDEX idx_opportunity ON keyword_intelligence(opportunity_level, opportunity_score DESC);
```

**Insert Query**:
```sql
INSERT INTO keyword_intelligence 
  (client_id, keyword, search_volume, keyword_difficulty, cpc, trend, 
   opportunity_score, opportunity_level, search_intent, content_gap, cluster_id)
VALUES 
  ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)
ON CONFLICT (client_id, keyword) 
DO UPDATE SET
  search_volume = EXCLUDED.search_volume,
  keyword_difficulty = EXCLUDED.keyword_difficulty,
  opportunity_score = EXCLUDED.opportunity_score,
  updated_at = CURRENT_TIMESTAMP;
```

#### 4.2 Update Google Sheets Dashboard
**Node Type**: Google Sheets

**Configuration**:
```json
{
  "operation": "append",
  "sheetId": "={{$json.client_sheet_id}}",
  "range": "Keyword Intelligence!A:M",
  "values": [
    [
      "={{$json.keyword}}",
      "={{$json.search_volume}}",
      "={{$json.keyword_difficulty}}",
      "={{$json.cpc}}",
      "={{$json.opportunity_score}}",
      "={{$json.opportunity_level}}",
      "={{$json.search_intent}}",
      "={{$json.trend}}",
      "={{$json.cluster_id}}",
      "={{$json.content_gap}}",
      "={{$now.toFormat('yyyy-MM-dd HH:mm:ss')}}"
    ]
  ]
}
```

### Step 5: Notifications & Handoffs

#### 5.1 High-Priority Alerts
**Node Type**: IF (Conditional)

**Condition**: `={{$json.opportunity_level === 'high' && $json.content_gap === true}}`

**True Branch**: Send Slack notification

**Slack Configuration**:
```json
{
  "channel": "#keyword-opportunities",
  "text": "🎯 High-Priority Keyword Opportunity Detected!",
  "blocks": [
    {
      "type": "section",
      "text": {
        "type": "mrkdwn",
        "text": "*Keyword:* {{$json.keyword}}\n*Search Volume:* {{$json.search_volume}}\n*Difficulty:* {{$json.keyword_difficulty}}\n*Opportunity Score:* {{$json.opportunity_score}}"
      }
    },
    {
      "type": "section",
      "text": {
        "type": "mrkdwn",
        "text": "*Recommendation:* Create content targeting this keyword immediately"
      }
    }
  ]
}
```

#### 5.2 Trigger Content Creation Agent
**Node Type**: Webhook

**Configuration**:
```json
{
  "method": "POST",
  "url": "http://localhost:5678/webhook/content-creation",
  "body": {
    "trigger_source": "keyword_intelligence",
    "client_id": "={{$json.client_id}}",
    "target_keyword": "={{$json.keyword}}",
    "search_intent": "={{$json.search_intent}}",
    "priority": "={{$json.opportunity_level}}",
    "cluster_keywords": "={{$json.cluster_keywords}}"
  }
}
```

**Trigger Condition**: Only for high-opportunity keywords with content gaps

#### 5.3 Update Airtable CRM
**Node Type**: Airtable

**Configuration**:
```json
{
  "operation": "create",
  "application": "={{$env.AIRTABLE_BASE_ID}}",
  "table": "Keyword Opportunities",
  "fields": {
    "Client": ["={{$json.client_id}}"],
    "Keyword": "={{$json.keyword}}",
    "Search Volume": "={{$json.search_volume}}",
    "Difficulty": "={{$json.keyword_difficulty}}",
    "Opportunity Score": "={{$json.opportunity_score}}",
    "Status": "Identified",
    "Date Identified": "={{$now.toISODate()}}",
    "Assigned To": "Content Team"
  }
}
```

## Error Handling & Recovery

### API Failures
```javascript
// Retry logic with exponential backoff
const maxRetries = 3;
let retryCount = 0;
let delay = 1000;

while (retryCount < maxRetries) {
  try {
    // API call
    break;
  } catch (error) {
    if (error.statusCode === 429) {
      retryCount++;
      await new Promise(resolve => setTimeout(resolve, delay));
      delay *= 2;
    } else {
      throw error;
    }
  }
}
```

### Data Validation
```javascript
// Validate keyword data before processing
function validateKeywordData(data) {
  const errors = [];
  
  if (!data.keyword || data.keyword.trim() === '') {
    errors.push('Keyword is required');
  }
  
  if (data.search_volume < 0) {
    errors.push('Search volume must be positive');
  }
  
  if (data.keyword_difficulty < 0 || data.keyword_difficulty > 100) {
    errors.push('Difficulty must be between 0 and 100');
  }
  
  if (errors.length > 0) {
    throw new Error(`Validation failed: ${errors.join(', ')}`);
  }
  
  return true;
}
```

### Fallback Mechanisms
- If SEMrush fails, use Ahrefs data exclusively
- If both fail, use Google Search Console historical data
- If AI analysis fails, use rule-based classification
- Store failed requests in error queue for manual review

## Performance Optimization

### Batch Processing
- Process keywords in batches of 50 to optimize API calls
- Use parallel processing for independent API requests
- Implement caching for frequently accessed data

### Rate Limiting
```javascript
// Rate limiter configuration
const rateLimiter = {
  semrush: { requests: 10, per: 'second' },
  ahrefs: { requests: 5, per: 'second' },
  openai: { requests: 60, per: 'minute' }
};
```

### Caching Strategy
- Cache keyword metrics for 24 hours
- Cache trend data for 7 days
- Invalidate cache on manual refresh request

## Monitoring & Metrics

### Key Performance Indicators
- **Keywords Analyzed**: Total keywords processed per run
- **Opportunities Identified**: High-value keywords found
- **API Success Rate**: Percentage of successful API calls
- **Processing Time**: Average time per keyword analysis
- **Content Gaps Found**: Number of actionable content gaps

### Logging
```javascript
// Structured logging
console.log(JSON.stringify({
  timestamp: new Date().toISOString(),
  workflow: 'keyword_intelligence',
  client_id: clientId,
  keywords_processed: count,
  opportunities_found: opportunities.length,
  execution_time_ms: executionTime,
  status: 'success'
}));
```

## Testing & Validation

### Unit Tests
- Test data normalization with sample data from each API
- Validate opportunity scoring algorithm
- Test clustering logic with known keyword sets

### Integration Tests
- End-to-end test with test client account
- Verify data storage in PostgreSQL
- Confirm notifications are sent correctly

### Sample Test Data
```json
{
  "test_keywords": [
    "digital marketing strategy",
    "seo optimization tips",
    "content marketing guide"
  ],
  "expected_clusters": 3,
  "expected_opportunities": 1
}
```

---

**Workflow Version**: 1.0  
**Last Updated**: January 2026  
**Estimated Execution Time**: 5-15 minutes (depending on keyword count)  
**Resource Requirements**: 512MB RAM, 2 CPU cores
