# Agent 5: Performance Analytics Workflow

## Overview

The Performance Analytics Agent aggregates data from multiple sources to provide comprehensive performance insights across all marketing channels. This workflow collects, processes, and analyzes data from SEO, content, social media, and advertising platforms to deliver actionable intelligence and predictive insights.

## Workflow Objectives

- **Primary Goal**: Automate performance data collection and analysis
- **Secondary Goals**:
  - Aggregate multi-channel marketing data
  - Identify performance trends and anomalies
  - Generate predictive insights
  - Track KPIs and goal progress
  - Provide data-driven recommendations
  - Enable real-time performance monitoring

## Trigger Mechanisms

### Scheduled Triggers
- **Hourly Quick Check**: Every hour (real-time metrics)
- **Daily Performance Summary**: Every day at 11:00 PM
- **Weekly Deep Analysis**: Every Monday at 6:00 AM
- **Monthly Comprehensive Report**: First day of each month at 7:00 AM

### Event-Driven Triggers
- **Anomaly Detected**: Triggered when metrics deviate significantly
- **Goal Achievement**: Triggered when KPI threshold reached
- **Performance Alert**: Triggered by significant metric changes
- **Manual Analysis Request**: Webhook for on-demand analysis

### API Webhook
```
POST /webhook/performance-analytics
Headers:
  - Content-Type: application/json
  - X-API-Key: [secure-token]
Body:
  {
    "client_id": "string",
    "analysis_type": "realtime|daily|weekly|monthly|custom",
    "date_range": {
      "start": "2026-01-01",
      "end": "2026-01-31"
    },
    "metrics": ["traffic", "rankings", "conversions", "engagement"],
    "channels": ["organic", "social", "paid", "email"]
  }
```

## Workflow Steps

### Step 1: Data Collection

#### 1.1 Google Analytics 4 Data
**Node Type**: Google Analytics

**Configuration**:
```json
{
  "operation": "runReport",
  "property": "properties/{{$json.ga4_property_id}}",
  "dateRanges": [
    {
      "startDate": "={{$json.start_date}}",
      "endDate": "={{$json.end_date}}"
    }
  ],
  "dimensions": [
    { "name": "date" },
    { "name": "sessionSource" },
    { "name": "sessionMedium" },
    { "name": "deviceCategory" },
    { "name": "landingPage" }
  ],
  "metrics": [
    { "name": "sessions" },
    { "name": "totalUsers" },
    { "name": "newUsers" },
    { "name": "screenPageViews" },
    { "name": "averageSessionDuration" },
    { "name": "bounceRate" },
    { "name": "conversions" },
    { "name": "eventCount" }
  ]
}
```

**Data Processing**:
```javascript
// Process GA4 data
function processGA4Data(rawData) {
  const processed = {
    overview: {
      total_sessions: 0,
      total_users: 0,
      total_pageviews: 0,
      avg_session_duration: 0,
      bounce_rate: 0,
      conversion_rate: 0
    },
    by_source: {},
    by_device: {},
    by_page: {},
    daily_trends: []
  };
  
  for (const row of rawData.rows) {
    const date = row.dimensionValues[0].value;
    const source = row.dimensionValues[1].value;
    const medium = row.dimensionValues[2].value;
    const device = row.dimensionValues[3].value;
    const page = row.dimensionValues[4].value;
    
    const sessions = parseInt(row.metricValues[0].value);
    const users = parseInt(row.metricValues[1].value);
    const pageviews = parseInt(row.metricValues[3].value);
    
    // Aggregate totals
    processed.overview.total_sessions += sessions;
    processed.overview.total_users += users;
    processed.overview.total_pageviews += pageviews;
    
    // By source
    if (!processed.by_source[source]) {
      processed.by_source[source] = { sessions: 0, users: 0, conversions: 0 };
    }
    processed.by_source[source].sessions += sessions;
    processed.by_source[source].users += users;
    
    // By device
    if (!processed.by_device[device]) {
      processed.by_device[device] = { sessions: 0, users: 0 };
    }
    processed.by_device[device].sessions += sessions;
    processed.by_device[device].users += users;
  }
  
  return processed;
}
```

#### 1.2 Google Search Console Data
**Node Type**: Google Search Console

**Configuration**:
```json
{
  "operation": "searchAnalytics.query",
  "siteUrl": "={{$json.client_website}}",
  "startDate": "={{$json.start_date}}",
  "endDate": "={{$json.end_date}}",
  "dimensions": ["query", "page", "device", "country"],
  "rowLimit": 5000,
  "dataState": "final"
}
```

**Ranking Analysis**:
```javascript
// Analyze ranking changes
async function analyzeRankingChanges(currentData, previousData) {
  const changes = {
    improved: [],
    declined: [],
    new_rankings: [],
    lost_rankings: []
  };
  
  const currentQueries = new Map(currentData.map(q => [q.query, q]));
  const previousQueries = new Map(previousData.map(q => [q.query, q]));
  
  // Check for improvements and declines
  for (const [query, current] of currentQueries) {
    const previous = previousQueries.get(query);
    
    if (!previous) {
      changes.new_rankings.push({
        query: query,
        position: current.position,
        clicks: current.clicks,
        impressions: current.impressions
      });
    } else {
      const positionChange = previous.position - current.position;
      
      if (positionChange > 2) {
        changes.improved.push({
          query: query,
          old_position: previous.position,
          new_position: current.position,
          change: positionChange,
          clicks_change: current.clicks - previous.clicks
        });
      } else if (positionChange < -2) {
        changes.declined.push({
          query: query,
          old_position: previous.position,
          new_position: current.position,
          change: positionChange,
          clicks_change: current.clicks - previous.clicks
        });
      }
    }
  }
  
  // Check for lost rankings
  for (const [query, previous] of previousQueries) {
    if (!currentQueries.has(query)) {
      changes.lost_rankings.push({
        query: query,
        previous_position: previous.position,
        previous_clicks: previous.clicks
      });
    }
  }
  
  return changes;
}
```

#### 1.3 Social Media Metrics
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Aggregate social media data from Agent 4
async function collectSocialMetrics(clientId, dateRange) {
  const platforms = ['twitter', 'linkedin', 'facebook', 'instagram'];
  const metrics = {
    total_posts: 0,
    total_engagement: 0,
    total_reach: 0,
    avg_engagement_rate: 0,
    by_platform: {}
  };
  
  for (const platform of platforms) {
    const platformData = await getSocialMetrics(clientId, platform, dateRange);
    
    metrics.by_platform[platform] = {
      posts: platformData.posts.length,
      likes: platformData.total_likes,
      comments: platformData.total_comments,
      shares: platformData.total_shares,
      reach: platformData.total_reach,
      engagement_rate: platformData.avg_engagement_rate
    };
    
    metrics.total_posts += platformData.posts.length;
    metrics.total_engagement += platformData.total_likes + 
                                platformData.total_comments + 
                                platformData.total_shares;
    metrics.total_reach += platformData.total_reach;
  }
  
  metrics.avg_engagement_rate = metrics.total_engagement / metrics.total_reach * 100;
  
  return metrics;
}
```

#### 1.4 Content Performance Data
**Node Type**: PostgreSQL

**Query**:
```sql
SELECT 
  c.content_id,
  c.title,
  c.url,
  c.publish_date,
  c.target_keyword,
  c.word_count,
  AVG(p.pageviews) as avg_daily_pageviews,
  AVG(p.unique_visitors) as avg_daily_visitors,
  AVG(p.avg_time_on_page) as avg_time_on_page,
  AVG(p.bounce_rate) as avg_bounce_rate,
  SUM(p.conversions) as total_conversions,
  AVG(p.organic_traffic) as avg_organic_traffic
FROM content_library c
LEFT JOIN content_performance p ON c.content_id = p.content_id
WHERE c.client_id = $1
  AND p.date BETWEEN $2 AND $3
GROUP BY c.content_id, c.title, c.url, c.publish_date, c.target_keyword, c.word_count
ORDER BY avg_daily_pageviews DESC;
```

#### 1.5 Keyword Performance Data
**Node Type**: PostgreSQL

**Query**:
```sql
SELECT 
  k.keyword,
  k.search_volume,
  k.keyword_difficulty,
  k.opportunity_score,
  k.cluster_id,
  COUNT(DISTINCT c.content_id) as content_pieces,
  AVG(gsc.position) as avg_position,
  SUM(gsc.clicks) as total_clicks,
  SUM(gsc.impressions) as total_impressions,
  AVG(gsc.ctr) as avg_ctr
FROM keyword_intelligence k
LEFT JOIN content_keywords ck ON k.keyword = ck.keyword
LEFT JOIN content_library c ON ck.content_id = c.content_id
LEFT JOIN google_search_console gsc ON k.keyword = gsc.query
WHERE k.client_id = $1
  AND gsc.date BETWEEN $2 AND $3
GROUP BY k.keyword, k.search_volume, k.keyword_difficulty, k.opportunity_score, k.cluster_id
ORDER BY total_clicks DESC;
```

### Step 2: Data Processing & Analysis

#### 2.1 Trend Analysis
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Identify trends in time-series data
function analyzeTrends(timeSeriesData, metric) {
  const trends = {
    direction: 'stable',
    change_percent: 0,
    velocity: 0,
    forecast: [],
    anomalies: []
  };
  
  if (timeSeriesData.length < 7) {
    return trends; // Not enough data
  }
  
  // Calculate moving average
  const movingAvg = calculateMovingAverage(timeSeriesData, 7);
  
  // Determine trend direction
  const recentAvg = movingAvg.slice(-7).reduce((a, b) => a + b, 0) / 7;
  const previousAvg = movingAvg.slice(-14, -7).reduce((a, b) => a + b, 0) / 7;
  
  trends.change_percent = ((recentAvg - previousAvg) / previousAvg) * 100;
  
  if (trends.change_percent > 5) {
    trends.direction = 'increasing';
  } else if (trends.change_percent < -5) {
    trends.direction = 'decreasing';
  }
  
  // Calculate velocity (rate of change)
  trends.velocity = (movingAvg[movingAvg.length - 1] - movingAvg[movingAvg.length - 2]) / 
                    movingAvg[movingAvg.length - 2];
  
  // Simple forecast (linear regression)
  trends.forecast = forecastLinear(timeSeriesData, 7);
  
  // Detect anomalies
  trends.anomalies = detectAnomalies(timeSeriesData, movingAvg);
  
  return trends;
}

function calculateMovingAverage(data, window) {
  const result = [];
  for (let i = window - 1; i < data.length; i++) {
    const slice = data.slice(i - window + 1, i + 1);
    const avg = slice.reduce((a, b) => a + b, 0) / window;
    result.push(avg);
  }
  return result;
}

function detectAnomalies(data, movingAvg) {
  const anomalies = [];
  const stdDev = calculateStdDev(data);
  
  for (let i = 0; i < data.length; i++) {
    const deviation = Math.abs(data[i] - movingAvg[i]) / stdDev;
    
    if (deviation > 2) { // More than 2 standard deviations
      anomalies.push({
        index: i,
        value: data[i],
        expected: movingAvg[i],
        deviation: deviation,
        severity: deviation > 3 ? 'high' : 'medium'
      });
    }
  }
  
  return anomalies;
}
```

#### 2.2 Channel Attribution Analysis
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Analyze contribution of each marketing channel
function analyzeChannelAttribution(conversions, touchpoints) {
  const attribution = {
    first_touch: {},
    last_touch: {},
    linear: {},
    time_decay: {},
    position_based: {}
  };
  
  for (const conversion of conversions) {
    const journey = touchpoints.filter(t => t.user_id === conversion.user_id);
    
    if (journey.length === 0) continue;
    
    // First touch attribution
    const firstChannel = journey[0].channel;
    attribution.first_touch[firstChannel] = 
      (attribution.first_touch[firstChannel] || 0) + 1;
    
    // Last touch attribution
    const lastChannel = journey[journey.length - 1].channel;
    attribution.last_touch[lastChannel] = 
      (attribution.last_touch[lastChannel] || 0) + 1;
    
    // Linear attribution
    const linearCredit = 1 / journey.length;
    for (const touch of journey) {
      attribution.linear[touch.channel] = 
        (attribution.linear[touch.channel] || 0) + linearCredit;
    }
    
    // Time decay attribution (more recent = more credit)
    const totalWeight = journey.reduce((sum, _, i) => sum + Math.pow(2, i), 0);
    journey.forEach((touch, i) => {
      const credit = Math.pow(2, i) / totalWeight;
      attribution.time_decay[touch.channel] = 
        (attribution.time_decay[touch.channel] || 0) + credit;
    });
    
    // Position-based (40% first, 40% last, 20% middle)
    if (journey.length === 1) {
      attribution.position_based[journey[0].channel] = 
        (attribution.position_based[journey[0].channel] || 0) + 1;
    } else {
      attribution.position_based[firstChannel] = 
        (attribution.position_based[firstChannel] || 0) + 0.4;
      attribution.position_based[lastChannel] = 
        (attribution.position_based[lastChannel] || 0) + 0.4;
      
      const middleCredit = 0.2 / (journey.length - 2);
      for (let i = 1; i < journey.length - 1; i++) {
        attribution.position_based[journey[i].channel] = 
          (attribution.position_based[journey[i].channel] || 0) + middleCredit;
      }
    }
  }
  
  return attribution;
}
```

#### 2.3 ROI Calculation
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Calculate ROI for different marketing activities
function calculateROI(revenue, costs, metrics) {
  const roi = {
    overall: {},
    by_channel: {},
    by_campaign: {},
    by_content: {}
  };
  
  // Overall ROI
  roi.overall = {
    total_revenue: revenue.total,
    total_cost: costs.total,
    profit: revenue.total - costs.total,
    roi_percent: ((revenue.total - costs.total) / costs.total) * 100,
    roas: revenue.total / costs.total
  };
  
  // By channel
  for (const channel in revenue.by_channel) {
    const channelRevenue = revenue.by_channel[channel];
    const channelCost = costs.by_channel[channel] || 0;
    
    roi.by_channel[channel] = {
      revenue: channelRevenue,
      cost: channelCost,
      profit: channelRevenue - channelCost,
      roi_percent: channelCost > 0 ? ((channelRevenue - channelCost) / channelCost) * 100 : 0,
      cpa: channelCost / (metrics.conversions[channel] || 1),
      ltv_cac_ratio: metrics.ltv / (channelCost / (metrics.customers[channel] || 1))
    };
  }
  
  // By content
  for (const contentId in revenue.by_content) {
    const contentRevenue = revenue.by_content[contentId];
    const contentCost = costs.content_creation || 0; // Amortized cost
    
    roi.by_content[contentId] = {
      revenue: contentRevenue,
      cost: contentCost,
      roi_percent: ((contentRevenue - contentCost) / contentCost) * 100,
      revenue_per_view: contentRevenue / (metrics.pageviews[contentId] || 1)
    };
  }
  
  return roi;
}
```

#### 2.4 Competitive Performance Comparison
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Compare client performance against competitors
async function comparePerformance(clientMetrics, competitorData) {
  const comparison = {
    market_share: {},
    relative_performance: {},
    competitive_gaps: [],
    strengths: []
  };
  
  // Calculate market share (based on organic visibility)
  const totalVisibility = clientMetrics.organic_traffic + 
    competitorData.reduce((sum, c) => sum + c.organic_traffic, 0);
  
  comparison.market_share = {
    client: (clientMetrics.organic_traffic / totalVisibility) * 100,
    competitors: competitorData.map(c => ({
      domain: c.domain,
      share: (c.organic_traffic / totalVisibility) * 100
    }))
  };
  
  // Relative performance metrics
  const avgCompetitorTraffic = competitorData.reduce((sum, c) => 
    sum + c.organic_traffic, 0) / competitorData.length;
  
  comparison.relative_performance = {
    traffic_vs_avg: ((clientMetrics.organic_traffic / avgCompetitorTraffic) - 1) * 100,
    content_volume_vs_avg: calculateRelativeMetric(
      clientMetrics.content_published,
      competitorData.map(c => c.content_published)
    ),
    social_engagement_vs_avg: calculateRelativeMetric(
      clientMetrics.social_engagement,
      competitorData.map(c => c.social_engagement)
    )
  };
  
  // Identify gaps and strengths
  for (const metric in clientMetrics) {
    const avgCompetitor = competitorData.reduce((sum, c) => 
      sum + (c[metric] || 0), 0) / competitorData.length;
    
    const difference = ((clientMetrics[metric] / avgCompetitor) - 1) * 100;
    
    if (difference < -20) {
      comparison.competitive_gaps.push({
        metric: metric,
        client_value: clientMetrics[metric],
        competitor_avg: avgCompetitor,
        gap_percent: difference
      });
    } else if (difference > 20) {
      comparison.strengths.push({
        metric: metric,
        client_value: clientMetrics[metric],
        competitor_avg: avgCompetitor,
        advantage_percent: difference
      });
    }
  }
  
  return comparison;
}
```

### Step 3: AI-Powered Insights

#### 3.1 Performance Insights Generation
**Node Type**: OpenAI

**Configuration**:
```json
{
  "model": "gpt-4",
  "messages": [
    {
      "role": "system",
      "content": "You are a senior data analyst specializing in digital marketing analytics. Analyze the performance data and provide actionable insights. Focus on: 1) Key trends, 2) Anomalies and their likely causes, 3) Opportunities for improvement, 4) Risks to watch."
    },
    {
      "role": "user",
      "content": "Performance Data:\n- Traffic: {{$json.traffic_data}}\n- Rankings: {{$json.ranking_changes}}\n- Conversions: {{$json.conversion_data}}\n- Social: {{$json.social_metrics}}\n- Trends: {{$json.trend_analysis}}\n\nProvide detailed insights and recommendations."
    }
  ],
  "temperature": 0.4,
  "max_tokens": 2000
}
```

#### 3.2 Predictive Analytics
**Node Type**: OpenAI

**Configuration**:
```json
{
  "model": "gpt-4",
  "messages": [
    {
      "role": "system",
      "content": "You are a predictive analytics expert. Based on historical trends and current data, forecast future performance and identify potential issues before they occur."
    },
    {
      "role": "user",
      "content": "Historical Data: {{$json.historical_metrics}}\nCurrent Trends: {{$json.current_trends}}\nSeasonal Patterns: {{$json.seasonality}}\n\nProvide 30-day forecast and early warning indicators."
    }
  ],
  "temperature": 0.3,
  "max_tokens": 1500
}
```

#### 3.3 Optimization Recommendations
**Node Type**: OpenAI

**Configuration**:
```json
{
  "model": "gpt-4",
  "messages": [
    {
      "role": "system",
      "content": "You are a digital marketing optimization expert. Based on performance data, provide specific, actionable recommendations to improve results. Prioritize recommendations by potential impact."
    },
    {
      "role": "user",
      "content": "Performance Analysis: {{$json.analysis}}\nROI Data: {{$json.roi}}\nCompetitive Comparison: {{$json.competitive_analysis}}\n\nProvide top 10 optimization recommendations with expected impact."
    }
  ],
  "temperature": 0.5,
  "max_tokens": 2000
}
```

### Step 4: Anomaly Detection & Alerts

#### 4.1 Statistical Anomaly Detection
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Detect statistical anomalies in metrics
function detectMetricAnomalies(currentMetrics, historicalMetrics) {
  const anomalies = [];
  
  for (const metric in currentMetrics) {
    const current = currentMetrics[metric];
    const historical = historicalMetrics[metric] || [];
    
    if (historical.length < 7) continue;
    
    // Calculate statistics
    const mean = historical.reduce((a, b) => a + b, 0) / historical.length;
    const stdDev = calculateStdDev(historical);
    const zScore = (current - mean) / stdDev;
    
    // Detect significant deviations
    if (Math.abs(zScore) > 2) {
      anomalies.push({
        metric: metric,
        current_value: current,
        expected_value: mean,
        deviation: ((current - mean) / mean) * 100,
        z_score: zScore,
        severity: Math.abs(zScore) > 3 ? 'critical' : 'warning',
        direction: current > mean ? 'increase' : 'decrease'
      });
    }
  }
  
  return anomalies.sort((a, b) => Math.abs(b.z_score) - Math.abs(a.z_score));
}

function calculateStdDev(values) {
  const mean = values.reduce((a, b) => a + b, 0) / values.length;
  const squaredDiffs = values.map(v => Math.pow(v - mean, 2));
  const variance = squaredDiffs.reduce((a, b) => a + b, 0) / values.length;
  return Math.sqrt(variance);
}
```

#### 4.2 Goal Progress Tracking
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Track progress toward goals
function trackGoalProgress(currentMetrics, goals, timeframe) {
  const progress = [];
  
  for (const goal of goals) {
    const current = currentMetrics[goal.metric];
    const target = goal.target_value;
    const baseline = goal.baseline_value;
    
    const totalChange = target - baseline;
    const currentChange = current - baseline;
    const progressPercent = (currentChange / totalChange) * 100;
    
    // Calculate if on track
    const daysElapsed = Math.floor((new Date() - new Date(goal.start_date)) / (1000 * 60 * 60 * 24));
    const totalDays = Math.floor((new Date(goal.end_date) - new Date(goal.start_date)) / (1000 * 60 * 60 * 24));
    const expectedProgress = (daysElapsed / totalDays) * 100;
    
    const status = progressPercent >= expectedProgress ? 'on_track' : 
                   progressPercent >= expectedProgress * 0.8 ? 'at_risk' : 'off_track';
    
    progress.push({
      goal_name: goal.name,
      metric: goal.metric,
      current_value: current,
      target_value: target,
      progress_percent: Math.round(progressPercent),
      expected_progress: Math.round(expectedProgress),
      status: status,
      days_remaining: totalDays - daysElapsed,
      projected_final: projectFinalValue(current, baseline, daysElapsed, totalDays)
    });
  }
  
  return progress;
}

function projectFinalValue(current, baseline, daysElapsed, totalDays) {
  const currentRate = (current - baseline) / daysElapsed;
  const projectedChange = currentRate * totalDays;
  return baseline + projectedChange;
}
```

### Step 5: Data Visualization

#### 5.1 Generate Chart Data
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Prepare data for visualization
function generateChartData(metrics, type) {
  const charts = {};
  
  // Traffic trend chart
  charts.traffic_trend = {
    type: 'line',
    labels: metrics.dates,
    datasets: [
      {
        label: 'Organic Traffic',
        data: metrics.organic_traffic,
        borderColor: 'rgb(75, 192, 192)'
      },
      {
        label: 'Total Traffic',
        data: metrics.total_traffic,
        borderColor: 'rgb(54, 162, 235)'
      }
    ]
  };
  
  // Channel distribution
  charts.channel_distribution = {
    type: 'pie',
    labels: Object.keys(metrics.by_channel),
    datasets: [{
      data: Object.values(metrics.by_channel).map(c => c.sessions),
      backgroundColor: [
        'rgb(255, 99, 132)',
        'rgb(54, 162, 235)',
        'rgb(255, 205, 86)',
        'rgb(75, 192, 192)',
        'rgb(153, 102, 255)'
      ]
    }]
  };
  
  // Conversion funnel
  charts.conversion_funnel = {
    type: 'funnel',
    labels: ['Visitors', 'Engaged', 'Leads', 'Customers'],
    data: [
      metrics.total_visitors,
      metrics.engaged_visitors,
      metrics.leads,
      metrics.customers
    ]
  };
  
  // Keyword rankings
  charts.keyword_rankings = {
    type: 'bar',
    labels: metrics.top_keywords.map(k => k.keyword),
    datasets: [{
      label: 'Average Position',
      data: metrics.top_keywords.map(k => k.position),
      backgroundColor: 'rgba(54, 162, 235, 0.5)'
    }]
  };
  
  return charts;
}
```

#### 5.2 Create Looker Studio Report
**Node Type**: HTTP Request (Looker Studio API)

**Configuration**:
```json
{
  "method": "POST",
  "url": "https://datastudio.googleapis.com/v1/reports",
  "headers": {
    "Authorization": "Bearer ={{$env.GOOGLE_ACCESS_TOKEN}}",
    "Content-Type": "application/json"
  },
  "body": {
    "displayName": "{{$json.client_name}} - Performance Dashboard",
    "dataSource": "={{$json.data_source_id}}",
    "pages": [
      {
        "displayName": "Overview",
        "elements": "={{$json.dashboard_elements}}"
      }
    ]
  }
}
```

### Step 6: Data Storage

#### 6.1 Save to PostgreSQL
**Node Type**: PostgreSQL

**Table Schema**:
```sql
CREATE TABLE performance_analytics (
  id SERIAL PRIMARY KEY,
  client_id VARCHAR(50) NOT NULL,
  date DATE NOT NULL,
  metric_name VARCHAR(100) NOT NULL,
  metric_value DECIMAL(15,2),
  metric_type VARCHAR(50),
  channel VARCHAR(50),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(client_id, date, metric_name, channel)
);

CREATE TABLE performance_insights (
  id SERIAL PRIMARY KEY,
  client_id VARCHAR(50) NOT NULL,
  analysis_date DATE NOT NULL,
  insight_type VARCHAR(50),
  insight_text TEXT,
  priority VARCHAR(20),
  status VARCHAR(20) DEFAULT 'active',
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
  severity VARCHAR(20),
  status VARCHAR(20) DEFAULT 'new',
  resolution_notes TEXT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

#### 6.2 Update BigQuery Data Warehouse
**Node Type**: Google BigQuery

**Configuration**:
```json
{
  "operation": "insert",
  "projectId": "={{$env.GCP_PROJECT_ID}}",
  "datasetId": "marketing_analytics",
  "tableId": "daily_performance",
  "rows": "={{$json.performance_data}}"
}
```

### Step 7: Notifications & Reporting

#### 7.1 Critical Anomaly Alert
**Node Type**: Slack

**Configuration**:
```json
{
  "channel": "#performance-alerts",
  "text": "🚨 Critical Performance Anomaly Detected",
  "blocks": [
    {
      "type": "header",
      "text": {
        "type": "plain_text",
        "text": "Performance Alert: {{$json.metric}}"
      }
    },
    {
      "type": "section",
      "fields": [
        {
          "type": "mrkdwn",
          "text": "*Metric:* {{$json.metric}}"
        },
        {
          "type": "mrkdwn",
          "text": "*Severity:* {{$json.severity}}"
        },
        {
          "type": "mrkdwn",
          "text": "*Expected:* {{$json.expected_value}}"
        },
        {
          "type": "mrkdwn",
          "text": "*Actual:* {{$json.actual_value}}"
        },
        {
          "type": "mrkdwn",
          "text": "*Deviation:* {{$json.deviation}}%"
        }
      ]
    },
    {
      "type": "section",
      "text": {
        "type": "mrkdwn",
        "text": "*Possible Causes:*\n{{$json.possible_causes}}"
      }
    },
    {
      "type": "actions",
      "elements": [
        {
          "type": "button",
          "text": { "type": "plain_text", "text": "View Dashboard" },
          "url": "{{$json.dashboard_url}}"
        }
      ]
    }
  ]
}
```

#### 7.2 Daily Performance Summary Email
**Node Type**: Gmail

**Configuration**:
```json
{
  "operation": "send",
  "to": "={{$json.client_email}}",
  "subject": "Daily Performance Summary - {{$now.toFormat('MMM dd, yyyy')}}",
  "htmlBody": "={{$json.email_template}}",
  "attachments": [
    {
      "name": "performance_report.pdf",
      "data": "={{$json.pdf_report_base64}}"
    }
  ]
}
```

#### 7.3 Update Google Sheets Dashboard
**Node Type**: Google Sheets

**Configuration**:
```json
{
  "operation": "update",
  "sheetId": "={{$json.client_sheet_id}}",
  "ranges": [
    {
      "range": "Performance!A2:Z",
      "values": "={{$json.performance_data}}"
    },
    {
      "range": "Insights!A2:E",
      "values": "={{$json.insights_data}}"
    },
    {
      "range": "Goals!A2:H",
      "values": "={{$json.goals_data}}"
    }
  ]
}
```

### Step 8: Trigger Dependent Actions

#### 8.1 Trigger Optimization Actions
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Automatically trigger optimization workflows based on insights
async function triggerOptimizations(insights, anomalies) {
  const actions = [];
  
  for (const insight of insights) {
    if (insight.priority === 'high' && insight.actionable) {
      switch(insight.type) {
        case 'keyword_opportunity':
          // Trigger keyword intelligence agent
          await triggerWorkflow('keyword-intelligence', {
            keywords: insight.keywords,
            priority: 'high'
          });
          actions.push('Triggered keyword analysis');
          break;
          
        case 'content_gap':
          // Trigger content creation agent
          await triggerWorkflow('content-creation', {
            topic: insight.topic,
            priority: 'high'
          });
          actions.push('Triggered content creation');
          break;
          
        case 'social_underperformance':
          // Trigger social media optimization
          await triggerWorkflow('social-media-management', {
            action: 'optimize_schedule',
            platform: insight.platform
          });
          actions.push('Triggered social optimization');
          break;
      }
    }
  }
  
  return actions;
}
```

## Error Handling & Recovery

### Data Collection Failures
```javascript
// Handle API failures gracefully
async function collectDataWithFallback(source, params) {
  try {
    return await collectData(source, params);
  } catch (error) {
    // Use cached data if available
    const cached = await getCachedData(source, params);
    if (cached && cached.age < 24 * 60 * 60 * 1000) {
      console.log(`Using cached data for ${source}`);
      return cached.data;
    }
    
    // Log error and continue with partial data
    logError(`Data collection failed for ${source}`, error);
    return null;
  }
}
```

### Missing Data Handling
```javascript
// Handle missing or incomplete data
function handleMissingData(metrics, required) {
  for (const field of required) {
    if (!metrics[field]) {
      // Use previous value or estimate
      metrics[field] = estimateValue(field) || 0;
      metrics[`${field}_estimated`] = true;
    }
  }
  return metrics;
}
```

## Performance Optimization

### Data Aggregation
- Pre-aggregate common queries
- Use materialized views for complex calculations
- Cache frequently accessed metrics

### Parallel Processing
```javascript
// Collect data from multiple sources in parallel
const [ga4Data, gscData, socialData, contentData] = await Promise.all([
  collectGA4Data(clientId, dateRange),
  collectGSCData(clientId, dateRange),
  collectSocialData(clientId, dateRange),
  collectContentData(clientId, dateRange)
]);
```

## Monitoring & Metrics

### Key Performance Indicators
- **Data Freshness**: Age of most recent data
- **Analysis Accuracy**: Prediction vs actual variance
- **Alert Precision**: True positive rate for anomalies
- **Processing Time**: Time to complete full analysis
- **Data Completeness**: Percentage of expected data collected

### Success Metrics
- Data collection success rate: >99%
- Anomaly detection accuracy: >90%
- Forecast accuracy: Within 10% of actual
- Processing time: <5 minutes for daily analysis

---

**Workflow Version**: 1.0  
**Last Updated**: January 2026  
**Estimated Execution Time**: 5-15 minutes (depending on data volume)  
**Resource Requirements**: 2GB RAM, 2 CPU cores
