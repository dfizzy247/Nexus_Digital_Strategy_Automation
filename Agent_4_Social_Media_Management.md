# Agent 4: Social Media Management Workflow

## Overview

The Social Media Management Agent automates the creation, scheduling, publishing, and monitoring of social media content across multiple platforms. This workflow transforms long-form content into platform-optimized posts, manages posting schedules, tracks engagement, and responds to audience interactions.

## Workflow Objectives

- **Primary Goal**: Automate social media content distribution and engagement
- **Secondary Goals**:
  - Repurpose blog content into social posts
  - Optimize content for each platform
  - Schedule posts at optimal times
  - Monitor and respond to engagement
  - Track social media performance
  - Identify trending topics and opportunities

## Trigger Mechanisms

### Scheduled Triggers
- **Daily Posting Queue**: Every day at 7:00 AM (process scheduled posts)
- **Engagement Monitoring**: Every 2 hours during business hours
- **Weekly Performance Review**: Every Sunday at 6:00 PM
- **Trend Monitoring**: Every 4 hours

### Event-Driven Triggers
- **New Content Published**: Triggered by Agent 3 when content goes live
- **High Engagement Alert**: Triggered when post exceeds engagement threshold
- **Mention/Reply Detected**: Real-time monitoring of brand mentions
- **Manual Post Request**: Webhook for on-demand social posting

### API Webhook
```
POST /webhook/social-media-management
Headers:
  - Content-Type: application/json
  - X-API-Key: [secure-token]
Body:
  {
    "client_id": "string",
    "action": "create_posts|schedule|publish|analyze",
    "content_url": "string",
    "platforms": ["twitter", "linkedin", "facebook", "instagram"],
    "schedule_time": "2026-01-15T14:00:00Z",
    "post_type": "promotional|educational|engagement|news"
  }
```

## Workflow Steps

### Step 1: Content Adaptation

#### 1.1 Extract Content Summary
**Node Type**: OpenAI

**Configuration**:
```json
{
  "model": "gpt-4",
  "messages": [
    {
      "role": "system",
      "content": "You are a social media content strategist. Extract the key points from the provided article that would work well as social media content. Identify: main message, key statistics, actionable tips, and engaging hooks."
    },
    {
      "role": "user",
      "content": "Article URL: {{$json.content_url}}\nTitle: {{$json.title}}\nContent: {{$json.content}}\n\nExtract social media worthy content."
    }
  ],
  "temperature": 0.5,
  "max_tokens": 1000
}
```

**Output Structure**:
```json
{
  "main_message": "Core message in one sentence",
  "key_points": ["Point 1", "Point 2", "Point 3"],
  "statistics": ["Stat 1", "Stat 2"],
  "quotes": ["Quote 1", "Quote 2"],
  "hooks": ["Hook 1", "Hook 2"],
  "hashtags": ["#hashtag1", "#hashtag2"]
}
```

#### 1.2 Generate Platform-Specific Posts
**Node Type**: OpenAI

**Twitter/X Configuration**:
```json
{
  "model": "gpt-4",
  "messages": [
    {
      "role": "system",
      "content": "You are a Twitter/X content expert. Create engaging tweets (max 280 characters) based on the content summary. Use hooks, emojis strategically, and include relevant hashtags. Create a thread of 3-5 tweets."
    },
    {
      "role": "user",
      "content": "Content summary: {{$json.summary}}\nBrand voice: {{$json.brand_voice}}\nTarget audience: {{$json.target_audience}}\n\nCreate Twitter thread."
    }
  ],
  "temperature": 0.7,
  "max_tokens": 800
}
```

**LinkedIn Configuration**:
```json
{
  "model": "gpt-4",
  "messages": [
    {
      "role": "system",
      "content": "You are a LinkedIn content strategist. Create professional, value-driven posts (1300-2000 characters) that spark discussion. Use storytelling, data, and insights. Format with line breaks for readability."
    },
    {
      "role": "user",
      "content": "Content summary: {{$json.summary}}\nIndustry: {{$json.industry}}\nKey insights: {{$json.key_points}}\n\nCreate LinkedIn post."
    }
  ],
  "temperature": 0.6,
  "max_tokens": 1000
}
```

**Facebook Configuration**:
```json
{
  "model": "gpt-4",
  "messages": [
    {
      "role": "system",
      "content": "You are a Facebook content creator. Create engaging posts (400-600 characters) that encourage interaction. Use questions, calls-to-action, and conversational tone."
    },
    {
      "role": "user",
      "content": "Content summary: {{$json.summary}}\nAudience: {{$json.target_audience}}\n\nCreate Facebook post with engagement hook."
    }
  ],
  "temperature": 0.7,
  "max_tokens": 600
}
```

**Instagram Configuration**:
```json
{
  "model": "gpt-4",
  "messages": [
    {
      "role": "system",
      "content": "You are an Instagram content creator. Create visually-focused captions (150-300 characters for feed, shorter for stories) with relevant hashtags (5-10). Include emoji and line breaks."
    },
    {
      "role": "user",
      "content": "Content summary: {{$json.summary}}\nVisual theme: {{$json.visual_theme}}\n\nCreate Instagram caption and hashtags."
    }
  ],
  "temperature": 0.7,
  "max_tokens": 500
}
```

#### 1.3 Visual Content Selection
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Select or generate visuals for each platform
async function selectVisuals(content, platforms) {
  const visuals = {};
  
  for (const platform of platforms) {
    switch(platform) {
      case 'twitter':
        // Twitter: 1200x675 image
        visuals.twitter = {
          image_url: content.featured_image || await generateSocialImage('twitter', content),
          dimensions: { width: 1200, height: 675 },
          alt_text: content.title
        };
        break;
        
      case 'linkedin':
        // LinkedIn: 1200x627 image
        visuals.linkedin = {
          image_url: content.featured_image || await generateSocialImage('linkedin', content),
          dimensions: { width: 1200, height: 627 },
          alt_text: content.title
        };
        break;
        
      case 'facebook':
        // Facebook: 1200x630 image
        visuals.facebook = {
          image_url: content.featured_image || await generateSocialImage('facebook', content),
          dimensions: { width: 1200, height: 630 },
          alt_text: content.title
        };
        break;
        
      case 'instagram':
        // Instagram: 1080x1080 square
        visuals.instagram = {
          image_url: await generateSocialImage('instagram', content),
          dimensions: { width: 1080, height: 1080 },
          alt_text: content.title,
          carousel: await generateCarouselImages(content)
        };
        break;
    }
  }
  
  return visuals;
}
```

#### 1.4 Hashtag Research & Optimization
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Research and select optimal hashtags
async function optimizeHashtags(content, platform, industry) {
  const hashtags = {
    branded: [`#${content.client_name.replace(/\s+/g, '')}`],
    industry: [],
    trending: [],
    content_specific: []
  };
  
  // Industry-specific hashtags
  const industryTags = await getIndustryHashtags(industry);
  hashtags.industry = industryTags.slice(0, 3);
  
  // Trending hashtags
  const trending = await getTrendingHashtags(platform);
  const relevant = trending.filter(tag => 
    isRelevantToContent(tag, content.keywords)
  );
  hashtags.trending = relevant.slice(0, 2);
  
  // Content-specific hashtags
  hashtags.content_specific = content.keywords
    .map(kw => `#${kw.replace(/\s+/g, '')}`)
    .slice(0, 3);
  
  // Platform-specific limits
  const limits = {
    twitter: 2,
    linkedin: 5,
    facebook: 3,
    instagram: 10
  };
  
  const allTags = [
    ...hashtags.branded,
    ...hashtags.industry,
    ...hashtags.trending,
    ...hashtags.content_specific
  ];
  
  return allTags.slice(0, limits[platform]);
}
```

### Step 2: Scheduling Optimization

#### 2.1 Determine Optimal Posting Times
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Calculate best posting times based on historical data
async function calculateOptimalTimes(clientId, platform) {
  // Fetch historical engagement data
  const historicalData = await getEngagementHistory(clientId, platform);
  
  // Analyze engagement by hour and day
  const engagementByTime = {};
  
  for (const post of historicalData) {
    const hour = new Date(post.posted_at).getHours();
    const day = new Date(post.posted_at).getDay();
    const key = `${day}-${hour}`;
    
    if (!engagementByTime[key]) {
      engagementByTime[key] = { total: 0, count: 0 };
    }
    
    engagementByTime[key].total += post.engagement_rate;
    engagementByTime[key].count += 1;
  }
  
  // Calculate average engagement for each time slot
  const avgEngagement = Object.entries(engagementByTime).map(([key, data]) => ({
    time: key,
    avg_engagement: data.total / data.count
  }));
  
  // Sort by engagement and get top 5 times
  avgEngagement.sort((a, b) => b.avg_engagement - a.avg_engagement);
  
  const optimalTimes = avgEngagement.slice(0, 5).map(slot => {
    const [day, hour] = slot.time.split('-');
    return {
      day_of_week: parseInt(day),
      hour: parseInt(hour),
      expected_engagement: slot.avg_engagement
    };
  });
  
  return optimalTimes;
}
```

#### 2.2 Create Posting Schedule
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Generate weekly posting schedule
function createPostingSchedule(posts, optimalTimes, startDate) {
  const schedule = [];
  let timeIndex = 0;
  
  for (const post of posts) {
    const optimalTime = optimalTimes[timeIndex % optimalTimes.length];
    
    // Calculate next occurrence of optimal day/hour
    const scheduledDate = new Date(startDate);
    const daysUntilOptimal = (optimalTime.day_of_week - scheduledDate.getDay() + 7) % 7;
    scheduledDate.setDate(scheduledDate.getDate() + daysUntilOptimal);
    scheduledDate.setHours(optimalTime.hour, 0, 0, 0);
    
    // Ensure we're scheduling in the future
    if (scheduledDate < new Date()) {
      scheduledDate.setDate(scheduledDate.getDate() + 7);
    }
    
    schedule.push({
      post_id: post.id,
      platform: post.platform,
      scheduled_time: scheduledDate.toISOString(),
      expected_engagement: optimalTime.expected_engagement
    });
    
    timeIndex++;
  }
  
  return schedule;
}
```

### Step 3: Publishing

#### 3.1 Twitter/X Publishing
**Node Type**: Twitter API v2

**Configuration**:
```json
{
  "operation": "tweet",
  "text": "={{$json.tweet_text}}",
  "media": {
    "media_ids": ["={{$json.media_id}}"]
  },
  "reply_settings": "everyone"
}
```

**Thread Publishing**:
```javascript
// Publish Twitter thread
async function publishTwitterThread(tweets, mediaId) {
  let previousTweetId = null;
  const publishedTweets = [];
  
  for (const tweet of tweets) {
    const tweetData = {
      text: tweet.text,
      media: mediaId ? { media_ids: [mediaId] } : undefined,
      reply: previousTweetId ? { in_reply_to_tweet_id: previousTweetId } : undefined
    };
    
    const result = await publishTweet(tweetData);
    publishedTweets.push(result);
    previousTweetId = result.data.id;
    
    // Wait 2 seconds between tweets
    await new Promise(resolve => setTimeout(resolve, 2000));
  }
  
  return publishedTweets;
}
```

#### 3.2 LinkedIn Publishing
**Node Type**: LinkedIn API

**Configuration**:
```json
{
  "method": "POST",
  "url": "https://api.linkedin.com/v2/ugcPosts",
  "headers": {
    "Authorization": "Bearer ={{$env.LINKEDIN_ACCESS_TOKEN}}",
    "Content-Type": "application/json"
  },
  "body": {
    "author": "urn:li:organization:{{$json.organization_id}}",
    "lifecycleState": "PUBLISHED",
    "specificContent": {
      "com.linkedin.ugc.ShareContent": {
        "shareCommentary": {
          "text": "={{$json.post_text}}"
        },
        "shareMediaCategory": "ARTICLE",
        "media": [
          {
            "status": "READY",
            "description": {
              "text": "={{$json.description}}"
            },
            "originalUrl": "={{$json.article_url}}",
            "title": {
              "text": "={{$json.title}}"
            }
          }
        ]
      }
    },
    "visibility": {
      "com.linkedin.ugc.MemberNetworkVisibility": "PUBLIC"
    }
  }
}
```

#### 3.3 Facebook Publishing
**Node Type**: Facebook Graph API

**Configuration**:
```json
{
  "method": "POST",
  "url": "https://graph.facebook.com/v18.0/{{$json.page_id}}/feed",
  "parameters": {
    "message": "={{$json.post_text}}",
    "link": "={{$json.article_url}}",
    "published": true,
    "access_token": "={{$env.FACEBOOK_PAGE_TOKEN}}"
  }
}
```

**With Image**:
```json
{
  "method": "POST",
  "url": "https://graph.facebook.com/v18.0/{{$json.page_id}}/photos",
  "parameters": {
    "url": "={{$json.image_url}}",
    "caption": "={{$json.post_text}}",
    "published": true,
    "access_token": "={{$env.FACEBOOK_PAGE_TOKEN}}"
  }
}
```

#### 3.4 Instagram Publishing
**Node Type**: Instagram Graph API

**Configuration** (Create Media Container):
```json
{
  "method": "POST",
  "url": "https://graph.facebook.com/v18.0/{{$json.instagram_account_id}}/media",
  "parameters": {
    "image_url": "={{$json.image_url}}",
    "caption": "={{$json.caption}}",
    "access_token": "={{$env.INSTAGRAM_ACCESS_TOKEN}}"
  }
}
```

**Publish Media**:
```json
{
  "method": "POST",
  "url": "https://graph.facebook.com/v18.0/{{$json.instagram_account_id}}/media_publish",
  "parameters": {
    "creation_id": "={{$json.creation_id}}",
    "access_token": "={{$env.INSTAGRAM_ACCESS_TOKEN}}"
  }
}
```

### Step 4: Engagement Monitoring

#### 4.1 Monitor Mentions & Replies
**Node Type**: Twitter API v2

**Configuration**:
```json
{
  "operation": "search",
  "query": "@{{$json.twitter_handle}} OR {{$json.brand_name}}",
  "tweet.fields": "created_at,author_id,conversation_id,public_metrics",
  "max_results": 100,
  "start_time": "={{$json.last_check_time}}"
}
```

**Process Mentions**:
```javascript
// Categorize and prioritize mentions
function processMentions(mentions) {
  const categorized = {
    questions: [],
    complaints: [],
    praise: [],
    general: []
  };
  
  for (const mention of mentions) {
    const text = mention.text.toLowerCase();
    
    if (text.includes('?')) {
      categorized.questions.push(mention);
    } else if (text.match(/problem|issue|bug|error|wrong/)) {
      categorized.complaints.push(mention);
    } else if (text.match(/thank|great|awesome|love|excellent/)) {
      categorized.praise.push(mention);
    } else {
      categorized.general.push(mention);
    }
  }
  
  return categorized;
}
```

#### 4.2 Sentiment Analysis
**Node Type**: OpenAI

**Configuration**:
```json
{
  "model": "gpt-4",
  "messages": [
    {
      "role": "system",
      "content": "You are a sentiment analysis expert. Analyze the sentiment of social media mentions. Classify as: positive, negative, or neutral. Provide sentiment score (-1 to 1) and key themes."
    },
    {
      "role": "user",
      "content": "Analyze these mentions:\n{{$json.mentions}}"
    }
  ],
  "temperature": 0.3,
  "max_tokens": 800
}
```

#### 4.3 Automated Response Generation
**Node Type**: OpenAI

**Configuration**:
```json
{
  "model": "gpt-4",
  "messages": [
    {
      "role": "system",
      "content": "You are a social media manager for {{$json.brand_name}}. Generate professional, helpful responses to social media interactions. Match the brand voice: {{$json.brand_voice}}. Keep responses concise and friendly."
    },
    {
      "role": "user",
      "content": "User mention: {{$json.mention_text}}\nContext: {{$json.context}}\nSentiment: {{$json.sentiment}}\n\nGenerate appropriate response."
    }
  ],
  "temperature": 0.6,
  "max_tokens": 300
}
```

**Response Approval Workflow**:
```javascript
// Determine if response needs human approval
function needsApproval(mention, response) {
  const autoApproveConditions = [
    mention.sentiment === 'positive',
    mention.category === 'praise',
    mention.author_followers < 1000,
    response.length < 100
  ];
  
  const requiresApproval = [
    mention.sentiment === 'negative',
    mention.category === 'complaint',
    mention.author_followers > 10000,
    mention.text.includes('legal') || mention.text.includes('lawsuit')
  ];
  
  if (requiresApproval.some(condition => condition)) {
    return true;
  }
  
  if (autoApproveConditions.every(condition => condition)) {
    return false;
  }
  
  return true; // Default to requiring approval
}
```

#### 4.4 Engagement Tracking
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Track engagement metrics for all posts
async function trackEngagement(posts) {
  const metrics = [];
  
  for (const post of posts) {
    let engagement = {};
    
    switch(post.platform) {
      case 'twitter':
        engagement = await getTwitterMetrics(post.id);
        break;
      case 'linkedin':
        engagement = await getLinkedInMetrics(post.id);
        break;
      case 'facebook':
        engagement = await getFacebookMetrics(post.id);
        break;
      case 'instagram':
        engagement = await getInstagramMetrics(post.id);
        break;
    }
    
    metrics.push({
      post_id: post.id,
      platform: post.platform,
      likes: engagement.likes || 0,
      comments: engagement.comments || 0,
      shares: engagement.shares || 0,
      clicks: engagement.clicks || 0,
      impressions: engagement.impressions || 0,
      engagement_rate: calculateEngagementRate(engagement),
      timestamp: new Date().toISOString()
    });
  }
  
  return metrics;
}

function calculateEngagementRate(metrics) {
  const totalEngagements = (metrics.likes || 0) + 
                          (metrics.comments || 0) + 
                          (metrics.shares || 0);
  const impressions = metrics.impressions || 1;
  
  return (totalEngagements / impressions) * 100;
}
```

### Step 5: Trend Monitoring

#### 5.1 Trending Topics Detection
**Node Type**: Twitter API v2

**Configuration**:
```json
{
  "operation": "getTrends",
  "woeid": 23424977,
  "exclude": "hashtags"
}
```

**Relevance Filtering**:
```javascript
// Filter trends relevant to client's industry
async function filterRelevantTrends(trends, clientIndustry, keywords) {
  const relevantTrends = [];
  
  for (const trend of trends) {
    const relevanceScore = calculateRelevance(
      trend.name,
      clientIndustry,
      keywords
    );
    
    if (relevanceScore > 0.6) {
      relevantTrends.push({
        trend: trend.name,
        tweet_volume: trend.tweet_volume,
        relevance_score: relevanceScore,
        opportunity: await assessOpportunity(trend, clientIndustry)
      });
    }
  }
  
  return relevantTrends.sort((a, b) => b.relevance_score - a.relevance_score);
}
```

#### 5.2 Trend Content Generation
**Node Type**: OpenAI

**Configuration**:
```json
{
  "model": "gpt-4",
  "messages": [
    {
      "role": "system",
      "content": "You are a social media strategist. Create timely, relevant posts that connect trending topics to the client's industry and expertise. Be authentic and add value."
    },
    {
      "role": "user",
      "content": "Trending topic: {{$json.trend}}\nClient industry: {{$json.industry}}\nClient expertise: {{$json.expertise}}\n\nCreate a relevant social post that adds value."
    }
  ],
  "temperature": 0.7,
  "max_tokens": 500
}
```

### Step 6: Performance Analytics

#### 6.1 Calculate Performance Metrics
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Aggregate and analyze social media performance
function analyzePerformance(posts, timeframe) {
  const analytics = {
    total_posts: posts.length,
    total_engagement: 0,
    avg_engagement_rate: 0,
    best_performing: null,
    worst_performing: null,
    by_platform: {},
    by_content_type: {},
    growth_metrics: {}
  };
  
  // Aggregate metrics
  for (const post of posts) {
    analytics.total_engagement += post.total_engagements;
    
    // By platform
    if (!analytics.by_platform[post.platform]) {
      analytics.by_platform[post.platform] = {
        posts: 0,
        engagement: 0,
        avg_rate: 0
      };
    }
    analytics.by_platform[post.platform].posts++;
    analytics.by_platform[post.platform].engagement += post.total_engagements;
    
    // By content type
    if (!analytics.by_content_type[post.type]) {
      analytics.by_content_type[post.type] = {
        posts: 0,
        engagement: 0,
        avg_rate: 0
      };
    }
    analytics.by_content_type[post.type].posts++;
    analytics.by_content_type[post.type].engagement += post.total_engagements;
  }
  
  // Calculate averages
  analytics.avg_engagement_rate = analytics.total_engagement / posts.length;
  
  // Find best and worst
  posts.sort((a, b) => b.engagement_rate - a.engagement_rate);
  analytics.best_performing = posts[0];
  analytics.worst_performing = posts[posts.length - 1];
  
  // Calculate platform averages
  for (const platform in analytics.by_platform) {
    const data = analytics.by_platform[platform];
    data.avg_rate = data.engagement / data.posts;
  }
  
  return analytics;
}
```

#### 6.2 Competitor Benchmarking
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Compare performance against competitors
async function benchmarkAgainstCompetitors(clientMetrics, competitors) {
  const benchmark = {
    client: clientMetrics,
    competitors: [],
    relative_performance: {}
  };
  
  for (const competitor of competitors) {
    const competitorMetrics = await getCompetitorSocialMetrics(competitor);
    benchmark.competitors.push(competitorMetrics);
  }
  
  // Calculate relative performance
  const avgCompetitorEngagement = benchmark.competitors.reduce(
    (sum, c) => sum + c.avg_engagement_rate, 0
  ) / benchmark.competitors.length;
  
  benchmark.relative_performance = {
    engagement_vs_avg: ((clientMetrics.avg_engagement_rate / avgCompetitorEngagement) - 1) * 100,
    follower_growth_vs_avg: calculateRelativeGrowth(clientMetrics, benchmark.competitors),
    content_volume_vs_avg: calculateRelativeVolume(clientMetrics, benchmark.competitors)
  };
  
  return benchmark;
}
```

### Step 7: Data Storage & Reporting

#### 7.1 Save to PostgreSQL
**Node Type**: PostgreSQL

**Table Schema**:
```sql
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
  post_id VARCHAR(100) REFERENCES social_media_posts(post_id),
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
  category VARCHAR(50),
  response_text TEXT,
  response_status VARCHAR(20),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

#### 7.2 Update Analytics Dashboard
**Node Type**: Google Sheets

**Configuration**:
```json
{
  "operation": "update",
  "sheetId": "={{$json.client_sheet_id}}",
  "range": "Social Media!A:P",
  "values": "={{$json.analytics_data}}"
}
```

### Step 8: Notifications & Alerts

#### 8.1 High Engagement Alert
**Node Type**: Slack

**Configuration**:
```json
{
  "channel": "#social-media-wins",
  "text": "🎉 High-Performing Post Alert!",
  "blocks": [
    {
      "type": "section",
      "text": {
        "type": "mrkdwn",
        "text": "*Platform:* {{$json.platform}}\n*Engagement Rate:* {{$json.engagement_rate}}%\n*Likes:* {{$json.likes}} | *Comments:* {{$json.comments}} | *Shares:* {{$json.shares}}"
      }
    },
    {
      "type": "section",
      "text": {
        "type": "mrkdwn",
        "text": "{{$json.post_text}}"
      }
    },
    {
      "type": "actions",
      "elements": [
        {
          "type": "button",
          "text": { "type": "plain_text", "text": "View Post" },
          "url": "{{$json.post_url}}"
        }
      ]
    }
  ]
}
```

#### 8.2 Negative Sentiment Alert
**Node Type**: Slack

**Configuration**:
```json
{
  "channel": "#social-media-alerts",
  "text": "⚠️ Negative Mention Detected",
  "blocks": [
    {
      "type": "section",
      "text": {
        "type": "mrkdwn",
        "text": "*Platform:* {{$json.platform}}\n*Author:* @{{$json.author}}\n*Followers:* {{$json.followers}}\n*Sentiment:* {{$json.sentiment}}"
      }
    },
    {
      "type": "section",
      "text": {
        "type": "mrkdwn",
        "text": "\"{{$json.mention_text}}\""
      }
    },
    {
      "type": "section",
      "text": {
        "type": "mrkdwn",
        "text": "*Suggested Response:*\n{{$json.suggested_response}}"
      }
    },
    {
      "type": "actions",
      "elements": [
        {
          "type": "button",
          "text": { "type": "plain_text", "text": "Approve Response" },
          "value": "approve"
        },
        {
          "type": "button",
          "text": { "type": "plain_text", "text": "Edit Response" },
          "value": "edit"
        }
      ]
    }
  ]
}
```

## Error Handling & Recovery

### API Rate Limiting
```javascript
// Handle platform-specific rate limits
const rateLimits = {
  twitter: { requests: 300, window: 900000 }, // 15 min
  linkedin: { requests: 100, window: 86400000 }, // 24 hours
  facebook: { requests: 200, window: 3600000 }, // 1 hour
  instagram: { requests: 200, window: 3600000 } // 1 hour
};

async function throttledPublish(platform, postData) {
  const limit = rateLimits[platform];
  
  // Check current usage
  const usage = await getRateLimitUsage(platform);
  
  if (usage.remaining < 10) {
    // Wait until window resets
    const waitTime = usage.reset_time - Date.now();
    await new Promise(resolve => setTimeout(resolve, waitTime));
  }
  
  return await publish(platform, postData);
}
```

### Publishing Failures
```javascript
// Retry logic for failed posts
async function publishWithRetry(post, maxRetries = 3) {
  for (let attempt = 1; attempt <= maxRetries; attempt++) {
    try {
      const result = await publishPost(post);
      return result;
    } catch (error) {
      if (attempt === maxRetries) {
        // Save to failed queue
        await saveToFailedQueue(post, error);
        await notifyTeam('Post publishing failed', post, error);
        throw error;
      }
      
      // Wait before retry (exponential backoff)
      await new Promise(resolve => setTimeout(resolve, 1000 * Math.pow(2, attempt)));
    }
  }
}
```

## Performance Optimization

### Batch Processing
- Process multiple posts in parallel (respecting rate limits)
- Batch engagement metric collection
- Cache frequently accessed data

### Smart Scheduling
- Avoid posting at same time across platforms
- Distribute posts throughout the day
- Respect platform-specific best practices

## Monitoring & Metrics

### Key Performance Indicators
- **Posts Published**: Total posts across all platforms
- **Engagement Rate**: Average engagement across all posts
- **Response Time**: Average time to respond to mentions
- **Sentiment Score**: Overall sentiment of mentions
- **Follower Growth**: Net new followers across platforms

### Success Metrics
- Engagement rate >3% (industry average)
- Response time <2 hours for mentions
- Positive sentiment >70%
- Follower growth >5% monthly

---

**Workflow Version**: 1.0  
**Last Updated**: January 2026  
**Estimated Execution Time**: 5-10 minutes per post batch  
**Resource Requirements**: 1GB RAM, 2 CPU cores
