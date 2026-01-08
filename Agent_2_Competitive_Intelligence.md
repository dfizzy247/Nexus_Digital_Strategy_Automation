# Agent 2: Competitive Intelligence Workflow

## Overview

The Competitive Intelligence Agent monitors competitor activities across multiple channels, analyzes their strategies, and identifies opportunities for competitive advantage. This workflow tracks competitor content, SEO performance, social media presence, and advertising strategies to provide actionable insights.

## Workflow Objectives

- **Primary Goal**: Automate competitor monitoring and analysis
- **Secondary Goals**:
  - Track competitor content publishing patterns
  - Monitor competitor keyword rankings
  - Analyze competitor backlink profiles
  - Track competitor social media activity
  - Identify competitor advertising strategies
  - Generate competitive advantage recommendations

## Trigger Mechanisms

### Scheduled Triggers
- **Daily Competitor Scan**: Every day at 8:00 AM
- **Weekly Deep Analysis**: Every Wednesday at 6:00 AM
- **Monthly Comprehensive Report**: First Wednesday of each month at 9:00 AM

### Event-Driven Triggers
- **Competitor Content Alert**: RSS feed or web scraping detects new content
- **Ranking Change Alert**: Significant SERP position changes detected
- **New Competitor Detected**: Automated discovery of new competitors
- **Manual Analysis Request**: Webhook for on-demand competitor analysis

### API Webhook
```
POST /webhook/competitive-intelligence
Headers:
  - Content-Type: application/json
  - X-API-Key: [secure-token]
Body:
  {
    "client_id": "string",
    "competitor_domains": ["competitor1.com", "competitor2.com"],
    "analysis_type": "content|seo|social|advertising|comprehensive",
    "comparison_period": "7d|30d|90d"
  }
```

## Workflow Steps

### Step 1: Competitor Discovery & Tracking

#### 1.1 SEMrush Competitor Identification
**Node Type**: HTTP Request  
**API Endpoint**: `https://api.semrush.com/analytics/v1/`

**Configuration**:
```json
{
  "method": "GET",
  "url": "https://api.semrush.com/analytics/v1/",
  "parameters": {
    "type": "domain_organic_organic",
    "key": "={{$env.SEMRUSH_API_KEY}}",
    "domain": "={{$json.client_domain}}",
    "database": "us",
    "display_limit": 20,
    "export_columns": "Dn,Cr,Np,Or,Ot,Oc,Ad"
  }
}
```

**Output Fields**:
- `Dn`: Competitor domain
- `Cr`: Competition relevance
- `Np`: Number of common keywords
- `Or`: Organic keywords count
- `Ot`: Organic traffic estimate
- `Oc`: Organic cost estimate
- `Ad`: AdWords keywords count

#### 1.2 Ahrefs Competitor Analysis
**Node Type**: HTTP Request  
**API Endpoint**: `https://api.ahrefs.com/v3/site-explorer/competing-domains`

**Configuration**:
```json
{
  "method": "POST",
  "url": "https://api.ahrefs.com/v3/site-explorer/competing-domains",
  "headers": {
    "Authorization": "Bearer ={{$env.AHREFS_API_KEY}}",
    "Content-Type": "application/json"
  },
  "body": {
    "target": "={{$json.client_domain}}",
    "mode": "domain",
    "limit": 50
  }
}
```

**Output Fields**:
- `domain`: Competitor domain
- `domain_rating`: DR score
- `organic_traffic`: Estimated organic traffic
- `referring_domains`: Number of referring domains
- `common_keywords`: Keywords in common

### Step 2: Content Monitoring

#### 2.1 RSS Feed Monitoring
**Node Type**: RSS Feed Read

**Configuration**:
```json
{
  "url": "={{$json.competitor_rss_feed}}",
  "options": {
    "headers": {
      "User-Agent": "Mozilla/5.0 (compatible; NexusBot/1.0)"
    }
  }
}
```

**Processing**:
- Extract new articles published since last check
- Store article metadata (title, URL, publish date, author)
- Queue for content analysis

#### 2.2 Web Scraping (for sites without RSS)
**Node Type**: HTTP Request + HTML Extract

**Configuration**:
```json
{
  "method": "GET",
  "url": "={{$json.competitor_blog_url}}",
  "headers": {
    "User-Agent": "Mozilla/5.0 (compatible; NexusBot/1.0)"
  }
}
```

**HTML Extraction Rules**:
```json
{
  "values": {
    "articles": {
      "selector": "article.post",
      "multiple": true,
      "extract": {
        "title": "h2.post-title",
        "url": "a.post-link@href",
        "date": "time.post-date@datetime",
        "excerpt": "p.post-excerpt"
      }
    }
  }
}
```

#### 2.3 Content Analysis with AI
**Node Type**: OpenAI

**Configuration**:
```json
{
  "model": "gpt-4",
  "messages": [
    {
      "role": "system",
      "content": "You are a content strategist analyzing competitor content. Identify: 1) Main topic/theme, 2) Target keywords, 3) Content type, 4) Unique angles, 5) Engagement potential."
    },
    {
      "role": "user",
      "content": "Analyze this competitor article:\nTitle: {{$json.title}}\nURL: {{$json.url}}\nExcerpt: {{$json.excerpt}}"
    }
  ],
  "temperature": 0.3,
  "max_tokens": 800
}
```

**Output Processing**:
- Extract structured insights from AI response
- Categorize content type (blog, guide, case study, etc.)
- Identify target keywords and topics
- Rate content quality and comprehensiveness

### Step 3: SEO Performance Tracking

#### 3.1 Keyword Ranking Comparison
**Node Type**: SEMrush API

**Configuration**:
```json
{
  "method": "GET",
  "url": "https://api.semrush.com/analytics/v1/",
  "parameters": {
    "type": "domain_ranks",
    "key": "={{$env.SEMRUSH_API_KEY}}",
    "domains": "={{$json.client_domain}};{{$json.competitor_domains.join(';')}}",
    "database": "us",
    "export_columns": "Dn,Rk,Or,Ot,Oc,Ad,At,Ac"
  }
}
```

**Comparison Logic**:
```javascript
// Compare rankings for shared keywords
const clientData = items.find(i => i.domain === clientDomain);
const competitorData = items.filter(i => i.domain !== clientDomain);

const comparison = {
  client_rank: clientData.rank,
  competitors: competitorData.map(c => ({
    domain: c.domain,
    rank: c.rank,
    rank_difference: clientData.rank - c.rank,
    traffic_difference: clientData.traffic - c.traffic
  }))
};

return comparison;
```

#### 3.2 Backlink Profile Analysis
**Node Type**: Ahrefs API

**Configuration**:
```json
{
  "method": "POST",
  "url": "https://api.ahrefs.com/v3/site-explorer/backlinks",
  "body": {
    "target": "={{$json.competitor_domain}}",
    "mode": "domain",
    "limit": 100,
    "order_by": "domain_rating:desc"
  }
}
```

**Analysis**:
```javascript
// Identify high-value backlink opportunities
const backlinks = $input.all();
const opportunities = [];

for (const link of backlinks) {
  // Filter for high DR, dofollow links
  if (link.domain_rating >= 50 && link.is_dofollow) {
    opportunities.push({
      source_domain: link.url_from_domain,
      domain_rating: link.domain_rating,
      anchor_text: link.anchor,
      link_type: link.link_type,
      opportunity_type: 'backlink_gap'
    });
  }
}

return opportunities;
```

#### 3.3 Content Gap Identification
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Find keywords competitors rank for that client doesn't
const clientKeywords = $('client_keywords').all().map(k => k.json.keyword);
const competitorKeywords = $('competitor_keywords').all();

const contentGaps = [];

for (const kw of competitorKeywords) {
  if (!clientKeywords.includes(kw.json.keyword)) {
    // Competitor ranks, client doesn't
    contentGaps.push({
      keyword: kw.json.keyword,
      competitor_position: kw.json.position,
      search_volume: kw.json.search_volume,
      difficulty: kw.json.difficulty,
      competitor_url: kw.json.url,
      gap_type: 'missing_keyword',
      priority: kw.json.search_volume > 1000 ? 'high' : 'medium'
    });
  }
}

// Sort by search volume
contentGaps.sort((a, b) => b.search_volume - a.search_volume);

return contentGaps.slice(0, 50); // Top 50 gaps
```

### Step 4: Social Media Monitoring

#### 4.1 Twitter/X Monitoring
**Node Type**: Twitter API v2

**Configuration**:
```json
{
  "operation": "search",
  "query": "from:{{$json.competitor_twitter_handle}}",
  "tweet.fields": "created_at,public_metrics,entities",
  "max_results": 100
}
```

**Metrics Extraction**:
```javascript
const tweets = $input.all();
const metrics = {
  total_tweets: tweets.length,
  avg_likes: 0,
  avg_retweets: 0,
  avg_replies: 0,
  top_performing: [],
  posting_frequency: 0,
  engagement_rate: 0
};

let totalLikes = 0, totalRetweets = 0, totalReplies = 0;

for (const tweet of tweets) {
  const m = tweet.json.public_metrics;
  totalLikes += m.like_count;
  totalRetweets += m.retweet_count;
  totalReplies += m.reply_count;
  
  if (m.like_count > 100) {
    metrics.top_performing.push({
      text: tweet.json.text,
      likes: m.like_count,
      retweets: m.retweet_count,
      url: `https://twitter.com/user/status/${tweet.json.id}`
    });
  }
}

metrics.avg_likes = totalLikes / tweets.length;
metrics.avg_retweets = totalRetweets / tweets.length;
metrics.avg_replies = totalReplies / tweets.length;
metrics.engagement_rate = (totalLikes + totalRetweets + totalReplies) / tweets.length;

return metrics;
```

#### 4.2 LinkedIn Monitoring
**Node Type**: LinkedIn API

**Configuration**:
```json
{
  "operation": "getOrganizationPosts",
  "organizationId": "={{$json.competitor_linkedin_id}}",
  "count": 50
}
```

**Content Analysis**:
- Track posting frequency
- Analyze content types (text, image, video, article)
- Monitor engagement metrics
- Identify trending topics

#### 4.3 Instagram Monitoring
**Node Type**: Instagram Graph API

**Configuration**:
```json
{
  "method": "GET",
  "url": "https://graph.instagram.com/{{$json.competitor_ig_id}}/media",
  "parameters": {
    "fields": "id,caption,media_type,media_url,permalink,timestamp,like_count,comments_count",
    "access_token": "={{$env.INSTAGRAM_ACCESS_TOKEN}}"
  }
}
```

### Step 5: Advertising Intelligence

#### 5.1 Google Ads Monitoring
**Node Type**: SEMrush Advertising Research

**Configuration**:
```json
{
  "method": "GET",
  "url": "https://api.semrush.com/analytics/v1/",
  "parameters": {
    "type": "domain_adwords",
    "key": "={{$env.SEMRUSH_API_KEY}}",
    "domain": "={{$json.competitor_domain}}",
    "database": "us",
    "export_columns": "Dn,Dt,Ac,At,Ad,Tr,Tc,Co,Ur"
  }
}
```

**Output Fields**:
- `Ac`: AdWords cost estimate
- `At`: AdWords traffic estimate
- `Ad`: Number of AdWords keywords
- `Tr`: Traffic trend
- `Tc`: Traffic cost

#### 5.2 Ad Copy Analysis
**Node Type**: SEMrush Ad Copies

**Configuration**:
```json
{
  "method": "GET",
  "url": "https://api.semrush.com/analytics/v1/",
  "parameters": {
    "type": "domain_adwords_adcopies",
    "key": "={{$env.SEMRUSH_API_KEY}}",
    "domain": "={{$json.competitor_domain}}",
    "database": "us",
    "display_limit": 50
  }
}
```

**AI Analysis**:
```json
{
  "model": "gpt-4",
  "messages": [
    {
      "role": "system",
      "content": "Analyze these competitor ad copies. Identify: 1) Key messaging themes, 2) Value propositions, 3) CTAs used, 4) Emotional triggers, 5) Unique selling points."
    },
    {
      "role": "user",
      "content": "Competitor ads: {{$json.ad_copies}}"
    }
  ]
}
```

### Step 6: Competitive Analysis & Insights

#### 6.1 SWOT Analysis Generation
**Node Type**: OpenAI

**Configuration**:
```json
{
  "model": "gpt-4",
  "messages": [
    {
      "role": "system",
      "content": "You are a competitive intelligence analyst. Generate a SWOT analysis comparing the client to their competitors based on the provided data."
    },
    {
      "role": "user",
      "content": "Client: {{$json.client_domain}}\nCompetitor data: {{$json.competitor_analysis}}\nSEO metrics: {{$json.seo_comparison}}\nContent analysis: {{$json.content_analysis}}\nGenerate detailed SWOT analysis."
    }
  ],
  "temperature": 0.4,
  "max_tokens": 2000
}
```

**Output Structure**:
- **Strengths**: Client advantages over competitors
- **Weaknesses**: Areas where competitors outperform
- **Opportunities**: Market gaps and untapped potential
- **Threats**: Competitive risks and market challenges

#### 6.2 Strategic Recommendations
**Node Type**: OpenAI

**Configuration**:
```json
{
  "model": "gpt-4",
  "messages": [
    {
      "role": "system",
      "content": "You are a senior digital marketing strategist. Based on competitive intelligence data, provide actionable recommendations to gain competitive advantage."
    },
    {
      "role": "user",
      "content": "SWOT: {{$json.swot}}\nContent gaps: {{$json.content_gaps}}\nBacklink opportunities: {{$json.backlink_gaps}}\nProvide top 10 strategic recommendations with priority levels."
    }
  ],
  "temperature": 0.5,
  "max_tokens": 2000
}
```

#### 6.3 Competitive Scoring
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Calculate competitive strength score
function calculateCompetitiveScore(client, competitor) {
  const weights = {
    domain_authority: 0.25,
    organic_traffic: 0.20,
    content_quality: 0.15,
    backlink_profile: 0.15,
    social_engagement: 0.10,
    ad_presence: 0.10,
    content_frequency: 0.05
  };
  
  let clientScore = 0;
  let competitorScore = 0;
  
  // Normalize and weight each metric
  for (const [metric, weight] of Object.entries(weights)) {
    const clientValue = normalizeMetric(client[metric], metric);
    const competitorValue = normalizeMetric(competitor[metric], metric);
    
    clientScore += clientValue * weight;
    competitorScore += competitorValue * weight;
  }
  
  return {
    client_score: Math.round(clientScore * 100),
    competitor_score: Math.round(competitorScore * 100),
    competitive_gap: Math.round((clientScore - competitorScore) * 100),
    status: clientScore > competitorScore ? 'leading' : 'trailing'
  };
}

function normalizeMetric(value, metric) {
  // Normalize to 0-1 scale based on metric type
  const ranges = {
    domain_authority: { min: 0, max: 100 },
    organic_traffic: { min: 0, max: 1000000 },
    content_quality: { min: 0, max: 10 },
    backlink_profile: { min: 0, max: 100000 },
    social_engagement: { min: 0, max: 10000 },
    ad_presence: { min: 0, max: 100 },
    content_frequency: { min: 0, max: 30 }
  };
  
  const range = ranges[metric];
  return Math.min((value - range.min) / (range.max - range.min), 1);
}

const scores = calculateCompetitiveScore($json.client_data, $json.competitor_data);
return scores;
```

### Step 7: Data Storage & Reporting

#### 7.1 Save to PostgreSQL
**Node Type**: PostgreSQL

**Table Schema**:
```sql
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
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

#### 7.2 Update Google Sheets Dashboard
**Node Type**: Google Sheets

**Configuration**:
```json
{
  "operation": "update",
  "sheetId": "={{$json.client_sheet_id}}",
  "range": "Competitive Analysis!A2:N",
  "values": "={{$json.competitor_data_array}}"
}
```

**Dashboard Sections**:
- Competitor Overview (rankings, traffic, authority)
- Content Gap Analysis (top opportunities)
- Backlink Opportunities (high-value targets)
- Social Media Comparison (engagement metrics)
- Advertising Intelligence (ad spend, keywords)
- SWOT Analysis (strategic insights)

#### 7.3 Generate Visual Reports
**Node Type**: Code (JavaScript) + HTTP Request

**Chart Generation**:
```javascript
// Generate chart data for visualization
const chartData = {
  type: 'bar',
  data: {
    labels: competitors.map(c => c.domain),
    datasets: [
      {
        label: 'Organic Traffic',
        data: competitors.map(c => c.organic_traffic),
        backgroundColor: 'rgba(54, 162, 235, 0.5)'
      },
      {
        label: 'Domain Authority',
        data: competitors.map(c => c.domain_authority),
        backgroundColor: 'rgba(255, 99, 132, 0.5)'
      }
    ]
  },
  options: {
    responsive: true,
    scales: {
      y: { beginAtZero: true }
    }
  }
};

// Send to chart rendering service (QuickChart, Chart.js, etc.)
return chartData;
```

### Step 8: Alerts & Notifications

#### 8.1 Significant Change Detection
**Node Type**: IF (Conditional)

**Conditions**:
- Competitor publishes 3+ articles in 24 hours
- Competitor gains 100+ new backlinks
- Competitor launches new ad campaign
- Competitor enters top 3 for target keyword
- Competitor's traffic increases >20% week-over-week

**Alert Configuration**:
```json
{
  "channel": "#competitive-alerts",
  "text": "⚠️ Significant Competitor Activity Detected",
  "blocks": [
    {
      "type": "section",
      "text": {
        "type": "mrkdwn",
        "text": "*Competitor:* {{$json.competitor_domain}}\n*Activity:* {{$json.alert_type}}\n*Impact:* {{$json.impact_assessment}}"
      }
    },
    {
      "type": "actions",
      "elements": [
        {
          "type": "button",
          "text": { "type": "plain_text", "text": "View Full Analysis" },
          "url": "{{$json.analysis_url}}"
        }
      ]
    }
  ]
}
```

#### 8.2 Weekly Summary Email
**Node Type**: Gmail

**Configuration**:
```json
{
  "operation": "send",
  "to": "={{$json.client_email}}",
  "subject": "Weekly Competitive Intelligence Report - {{$now.toFormat('MMM dd, yyyy')}}",
  "htmlBody": "={{$json.email_template}}",
  "attachments": [
    {
      "name": "competitive_analysis.pdf",
      "data": "={{$json.pdf_report_base64}}"
    }
  ]
}
```

**Email Template**:
```html
<h2>Competitive Intelligence Summary</h2>
<h3>Key Findings This Week</h3>
<ul>
  <li>{{$json.key_findings}}</li>
</ul>
<h3>Competitor Activity</h3>
<table>
  <tr>
    <th>Competitor</th>
    <th>New Content</th>
    <th>Ranking Changes</th>
    <th>New Backlinks</th>
  </tr>
  {{$json.competitor_rows}}
</table>
<h3>Recommended Actions</h3>
<ol>
  {{$json.recommendations}}
</ol>
```

#### 8.3 Trigger Dependent Workflows
**Node Type**: Webhook

**Trigger Content Creation** (when content gap identified):
```json
{
  "method": "POST",
  "url": "http://localhost:5678/webhook/content-creation",
  "body": {
    "trigger_source": "competitive_intelligence",
    "client_id": "={{$json.client_id}}",
    "content_gap": "={{$json.content_gap}}",
    "competitor_url": "={{$json.competitor_url}}",
    "priority": "high"
  }
}
```

**Trigger Keyword Intelligence** (when competitor ranks for new keyword):
```json
{
  "method": "POST",
  "url": "http://localhost:5678/webhook/keyword-intelligence",
  "body": {
    "trigger_source": "competitive_intelligence",
    "client_id": "={{$json.client_id}}",
    "keywords": "={{$json.new_competitor_keywords}}",
    "analysis_type": "quick"
  }
}
```

## Error Handling & Recovery

### API Rate Limiting
```javascript
// Intelligent rate limiting across multiple APIs
const rateLimiters = {
  semrush: { maxRequests: 10, perSeconds: 1, queue: [] },
  ahrefs: { maxRequests: 5, perSeconds: 1, queue: [] },
  twitter: { maxRequests: 15, perMinutes: 15, queue: [] }
};

async function throttledRequest(api, requestFn) {
  const limiter = rateLimiters[api];
  
  // Wait if queue is full
  while (limiter.queue.length >= limiter.maxRequests) {
    await new Promise(resolve => setTimeout(resolve, 100));
  }
  
  limiter.queue.push(Date.now());
  
  // Clean old requests from queue
  const cutoff = Date.now() - (limiter.perSeconds || limiter.perMinutes * 60) * 1000;
  limiter.queue = limiter.queue.filter(t => t > cutoff);
  
  return await requestFn();
}
```

### Competitor Website Unavailable
```javascript
// Fallback when competitor website is down
if (response.statusCode >= 500) {
  // Use cached data from last successful scrape
  const cachedData = await getCachedCompetitorData(competitorDomain);
  
  if (cachedData && cachedData.age < 24 * 60 * 60 * 1000) {
    return cachedData.data;
  }
  
  // Skip this competitor for now, log for manual review
  logError('Competitor website unavailable', { domain: competitorDomain });
  return null;
}
```

## Performance Optimization

### Parallel Processing
```javascript
// Process multiple competitors in parallel
const competitors = $json.competitor_domains;
const batchSize = 3; // Process 3 at a time to avoid overwhelming APIs

for (let i = 0; i < competitors.length; i += batchSize) {
  const batch = competitors.slice(i, i + batchSize);
  
  await Promise.all(batch.map(async (competitor) => {
    return analyzeCompetitor(competitor);
  }));
}
```

### Incremental Updates
- Only fetch new content since last check
- Cache competitor metrics for 24 hours
- Use delta updates for ranking changes
- Store historical data for trend analysis

## Monitoring & Metrics

### Key Performance Indicators
- **Competitors Monitored**: Number of active competitors tracked
- **Content Items Analyzed**: New competitor content analyzed
- **Gaps Identified**: Content and keyword gaps found
- **Alerts Sent**: Critical competitive alerts triggered
- **Analysis Accuracy**: Percentage of actionable insights

### Success Metrics
- Time to detect competitor activity: <1 hour
- Content gap identification rate: 90%+
- False positive alert rate: <5%
- Recommendation implementation rate: 70%+

---

**Workflow Version**: 1.0  
**Last Updated**: January 2026  
**Estimated Execution Time**: 10-20 minutes (comprehensive analysis)  
**Resource Requirements**: 1GB RAM, 2 CPU cores
