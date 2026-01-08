# API Integration Guide

## Table of Contents

1. [SEMrush API Integration](#semrush-api-integration)
2. [Ahrefs API Integration](#ahrefs-api-integration)
3. [Google APIs Integration](#google-apis-integration)
4. [OpenAI API Integration](#openai-api-integration)
5. [Social Media APIs](#social-media-apis)
6. [WordPress REST API](#wordpress-rest-api)
7. [Rate Limiting & Error Handling](#rate-limiting--error-handling)
8. [Best Practices](#best-practices)

---

## SEMrush API Integration

### Authentication

SEMrush uses API key authentication passed as a query parameter.

```javascript
// Example request
const response = await fetch(
  `https://api.semrush.com/analytics/v1/?` +
  `type=phrase_all&` +
  `key=${SEMRUSH_API_KEY}&` +
  `phrase=digital+marketing&` +
  `database=us&` +
  `export_columns=Ph,Nq,Cp,Co,Nr,Td`
);
```

### Available Endpoints

#### 1. Keyword Research
```
GET https://api.semrush.com/analytics/v1/
Parameters:
  - type: phrase_all, phrase_organic, phrase_related
  - key: API key
  - phrase: keyword to research
  - database: us, uk, ca, etc.
  - export_columns: Ph,Nq,Cp,Co,Nr,Td
```

**Response Fields:**
- `Ph`: Keyword phrase
- `Nq`: Search volume
- `Cp`: Cost per click
- `Co`: Competition (0-1)
- `Nr`: Number of results
- `Td`: Trend data

#### 2. Domain Overview
```
GET https://api.semrush.com/analytics/v1/
Parameters:
  - type: domain_ranks
  - key: API key
  - domain: example.com
  - database: us
  - export_columns: Dn,Rk,Or,Ot,Oc,Ad,At,Ac
```

#### 3. Competitor Analysis
```
GET https://api.semrush.com/analytics/v1/
Parameters:
  - type: domain_organic_organic
  - key: API key
  - domain: example.com
  - display_limit: 20
```

### Rate Limits

- **Free Plan**: 10 API units/day
- **Pro Plan**: 3,000 API units/day
- **Guru Plan**: 5,000 API units/day
- **Business Plan**: 10,000 API units/day

### Error Codes

| Code | Meaning | Solution |
|------|---------|----------|
| 400 | Bad Request | Check parameters |
| 403 | Forbidden | Invalid API key |
| 429 | Rate Limit | Implement backoff |
| 500 | Server Error | Retry request |

### n8n Configuration

```json
{
  "parameters": {
    "authentication": "headerAuth",
    "requestMethod": "GET",
    "url": "https://api.semrush.com/analytics/v1/",
    "queryParameters": {
      "parameters": [
        {"name": "type", "value": "phrase_all"},
        {"name": "key", "value": "={{$env.SEMRUSH_API_KEY}}"},
        {"name": "phrase", "value": "={{$json.keyword}}"},
        {"name": "database", "value": "us"}
      ]
    },
    "options": {
      "retry": {
        "maxRetries": 3,
        "retryOnHttpStatusCodes": "429,500,502,503,504"
      }
    }
  }
}
```

---

## Ahrefs API Integration

### Authentication

Ahrefs uses Bearer token authentication in the Authorization header.

```javascript
const response = await fetch(
  'https://api.ahrefs.com/v3/keywords-explorer/overview',
  {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${AHREFS_API_KEY}`,
      'Content-Type': 'application/json'
    },
    body: JSON.stringify({
      keywords: ['digital marketing'],
      country: 'us'
    })
  }
);
```

### Available Endpoints

#### 1. Keywords Explorer
```
POST https://api.ahrefs.com/v3/keywords-explorer/overview
Body:
{
  "keywords": ["keyword1", "keyword2"],
  "country": "us"
}
```

**Response:**
```json
{
  "keywords": [
    {
      "keyword": "digital marketing",
      "keyword_difficulty": 75,
      "global_volume": 110000,
      "traffic_potential": 89000,
      "parent_topic": "marketing",
      "clicks": 45000
    }
  ]
}
```

#### 2. Site Explorer - Backlinks
```
POST https://api.ahrefs.com/v3/site-explorer/backlinks
Body:
{
  "target": "example.com",
  "mode": "domain",
  "limit": 100,
  "order_by": "domain_rating:desc"
}
```

#### 3. Competing Domains
```
POST https://api.ahrefs.com/v3/site-explorer/competing-domains
Body:
{
  "target": "example.com",
  "mode": "domain",
  "limit": 50
}
```

### Rate Limits

- **Lite Plan**: 500 rows/month
- **Standard Plan**: 5,000 rows/month
- **Advanced Plan**: 15,000 rows/month
- **Enterprise Plan**: Custom limits

**Request Limits:**
- 5 requests per second
- 300 requests per minute

### Error Handling

```javascript
// Retry with exponential backoff
async function ahrefsRequestWithRetry(endpoint, data, maxRetries = 3) {
  for (let i = 0; i < maxRetries; i++) {
    try {
      const response = await fetch(endpoint, {
        method: 'POST',
        headers: {
          'Authorization': `Bearer ${AHREFS_API_KEY}`,
          'Content-Type': 'application/json'
        },
        body: JSON.stringify(data)
      });
      
      if (response.status === 429) {
        const waitTime = Math.pow(2, i) * 1000;
        await new Promise(resolve => setTimeout(resolve, waitTime));
        continue;
      }
      
      if (!response.ok) {
        throw new Error(`HTTP ${response.status}: ${response.statusText}`);
      }
      
      return await response.json();
    } catch (error) {
      if (i === maxRetries - 1) throw error;
    }
  }
}
```

---

## Google APIs Integration

### Setup OAuth 2.0

#### 1. Create Credentials

1. Go to [Google Cloud Console](https://console.cloud.google.com)
2. Select project
3. Navigate to "APIs & Services" > "Credentials"
4. Create OAuth 2.0 Client ID
5. Add authorized redirect URI: `https://your-domain.com/rest/oauth2-credential/callback`

#### 2. Enable Required APIs

```bash
gcloud services enable analyticsdata.googleapis.com
gcloud services enable searchconsole.googleapis.com
gcloud services enable sheets.googleapis.com
gcloud services enable gmail.googleapis.com
```

### Google Analytics 4 API

#### Authentication in n8n

```json
{
  "name": "Google Analytics 4",
  "type": "googleAnalyticsOAuth2Api",
  "data": {
    "clientId": "{{$env.GOOGLE_CLIENT_ID}}",
    "clientSecret": "{{$env.GOOGLE_CLIENT_SECRET}}"
  }
}
```

#### Run Report

```javascript
// n8n HTTP Request node
{
  "method": "POST",
  "url": "https://analyticsdata.googleapis.com/v1beta/properties/{{GA4_PROPERTY_ID}}:runReport",
  "authentication": "oAuth2",
  "body": {
    "dateRanges": [
      {
        "startDate": "30daysAgo",
        "endDate": "today"
      }
    ],
    "dimensions": [
      {"name": "date"},
      {"name": "sessionSource"},
      {"name": "deviceCategory"}
    ],
    "metrics": [
      {"name": "sessions"},
      {"name": "totalUsers"},
      {"name": "conversions"}
    ]
  }
}
```

### Google Search Console API

#### Query Analytics Data

```javascript
{
  "method": "POST",
  "url": "https://www.googleapis.com/webmasters/v3/sites/{{SITE_URL}}/searchAnalytics/query",
  "authentication": "oAuth2",
  "body": {
    "startDate": "2026-01-01",
    "endDate": "2026-01-31",
    "dimensions": ["query", "page", "device"],
    "rowLimit": 5000,
    "dataState": "final"
  }
}
```

**Response:**
```json
{
  "rows": [
    {
      "keys": ["keyword", "https://example.com/page", "MOBILE"],
      "clicks": 150,
      "impressions": 2500,
      "ctr": 0.06,
      "position": 8.5
    }
  ]
}
```

#### Request Indexing

```javascript
{
  "method": "POST",
  "url": "https://indexing.googleapis.com/v3/urlNotifications:publish",
  "authentication": "oAuth2",
  "body": {
    "url": "https://example.com/new-article",
    "type": "URL_UPDATED"
  }
}
```

### Google Sheets API

#### Read Data

```javascript
{
  "method": "GET",
  "url": "https://sheets.googleapis.com/v4/spreadsheets/{{SHEET_ID}}/values/Sheet1!A1:Z1000",
  "authentication": "oAuth2"
}
```

#### Write Data

```javascript
{
  "method": "PUT",
  "url": "https://sheets.googleapis.com/v4/spreadsheets/{{SHEET_ID}}/values/Sheet1!A1:Z1",
  "authentication": "oAuth2",
  "body": {
    "values": [
      ["Keyword", "Volume", "Difficulty", "Score"]
    ]
  },
  "queryParameters": {
    "valueInputOption": "USER_ENTERED"
  }
}
```

#### Append Data

```javascript
{
  "method": "POST",
  "url": "https://sheets.googleapis.com/v4/spreadsheets/{{SHEET_ID}}/values/Sheet1!A:Z:append",
  "authentication": "oAuth2",
  "body": {
    "values": [
      ["digital marketing", 110000, 75, 82.5]
    ]
  },
  "queryParameters": {
    "valueInputOption": "USER_ENTERED"
  }
}
```

### Rate Limits

- **Read requests**: 300 per minute per user
- **Write requests**: 60 per minute per user
- **Analytics API**: 25,000 requests per day

---

## OpenAI API Integration

### Authentication

```javascript
const response = await fetch('https://api.openai.com/v1/chat/completions', {
  method: 'POST',
  headers: {
    'Authorization': `Bearer ${OPENAI_API_KEY}`,
    'Content-Type': 'application/json'
  },
  body: JSON.stringify({
    model: 'gpt-4',
    messages: [
      {role: 'system', content: 'You are a helpful assistant.'},
      {role: 'user', content: 'Hello!'}
    ]
  })
});
```

### Chat Completions

#### n8n Configuration

```json
{
  "parameters": {
    "resource": "chat",
    "operation": "create",
    "modelId": "gpt-4",
    "messages": {
      "values": [
        {
          "role": "system",
          "content": "You are an SEO expert."
        },
        {
          "role": "user",
          "content": "Analyze this keyword: {{$json.keyword}}"
        }
      ]
    },
    "options": {
      "temperature": 0.7,
      "maxTokens": 1000,
      "topP": 1,
      "frequencyPenalty": 0,
      "presencePenalty": 0
    }
  }
}
```

### Available Models

| Model | Context | Cost (per 1K tokens) |
|-------|---------|---------------------|
| gpt-4-turbo | 128K | $0.01 / $0.03 |
| gpt-4 | 8K | $0.03 / $0.06 |
| gpt-3.5-turbo | 16K | $0.0005 / $0.0015 |

### Image Generation (DALL-E)

```json
{
  "method": "POST",
  "url": "https://api.openai.com/v1/images/generations",
  "headers": {
    "Authorization": "Bearer {{$env.OPENAI_API_KEY}}",
    "Content-Type": "application/json"
  },
  "body": {
    "model": "dall-e-3",
    "prompt": "Professional blog header image about digital marketing",
    "n": 1,
    "size": "1792x1024",
    "quality": "hd"
  }
}
```

### Rate Limits

- **Free Tier**: 3 requests per minute
- **Pay-as-you-go**: 3,500 requests per minute (GPT-4)
- **Pay-as-you-go**: 10,000 requests per minute (GPT-3.5)

### Error Handling

```javascript
// Handle OpenAI errors
try {
  const response = await openai.chat.completions.create({...});
} catch (error) {
  if (error.status === 429) {
    // Rate limit - wait and retry
    await sleep(60000);
    return retry();
  } else if (error.status === 500) {
    // Server error - retry with exponential backoff
    return retryWithBackoff();
  } else if (error.status === 400) {
    // Invalid request - log and skip
    console.error('Invalid request:', error.message);
    return null;
  }
  throw error;
}
```

### Token Management

```javascript
// Estimate tokens before request
function estimateTokens(text) {
  // Rough estimate: 1 token ≈ 4 characters
  return Math.ceil(text.length / 4);
}

// Truncate if needed
function truncateToTokenLimit(text, maxTokens = 4000) {
  const estimatedTokens = estimateTokens(text);
  if (estimatedTokens <= maxTokens) return text;
  
  const ratio = maxTokens / estimatedTokens;
  const maxChars = Math.floor(text.length * ratio);
  return text.substring(0, maxChars);
}
```

---

## Social Media APIs

### Twitter/X API v2

#### Authentication

```javascript
// OAuth 2.0 Bearer Token
const response = await fetch('https://api.twitter.com/2/tweets', {
  method: 'POST',
  headers: {
    'Authorization': `Bearer ${TWITTER_BEARER_TOKEN}`,
    'Content-Type': 'application/json'
  },
  body: JSON.stringify({
    text: 'Hello Twitter!'
  })
});
```

#### Create Tweet

```json
{
  "method": "POST",
  "url": "https://api.twitter.com/2/tweets",
  "headers": {
    "Authorization": "Bearer {{$env.TWITTER_BEARER_TOKEN}}",
    "Content-Type": "application/json"
  },
  "body": {
    "text": "{{$json.tweet_text}}"
  }
}
```

#### Create Tweet with Media

```javascript
// Step 1: Upload media
const mediaUpload = await fetch('https://upload.twitter.com/1.1/media/upload.json', {
  method: 'POST',
  headers: {
    'Authorization': `Bearer ${TWITTER_BEARER_TOKEN}`
  },
  body: formData // Contains image file
});

const mediaId = mediaUpload.media_id_string;

// Step 2: Create tweet with media
const tweet = await fetch('https://api.twitter.com/2/tweets', {
  method: 'POST',
  headers: {
    'Authorization': `Bearer ${TWITTER_BEARER_TOKEN}`,
    'Content-Type': 'application/json'
  },
  body: JSON.stringify({
    text: 'Check out this image!',
    media: {
      media_ids: [mediaId]
    }
  })
});
```

#### Search Recent Tweets

```json
{
  "method": "GET",
  "url": "https://api.twitter.com/2/tweets/search/recent",
  "headers": {
    "Authorization": "Bearer {{$env.TWITTER_BEARER_TOKEN}}"
  },
  "queryParameters": {
    "query": "@YourBrand OR #YourHashtag",
    "max_results": 100,
    "tweet.fields": "created_at,public_metrics"
  }
}
```

#### Rate Limits

- **Tweet creation**: 300 per 3 hours
- **Search**: 180 requests per 15 minutes
- **User lookup**: 900 requests per 15 minutes

### LinkedIn API

#### Create Post

```json
{
  "method": "POST",
  "url": "https://api.linkedin.com/v2/ugcPosts",
  "headers": {
    "Authorization": "Bearer {{$env.LINKEDIN_ACCESS_TOKEN}}",
    "Content-Type": "application/json",
    "X-Restli-Protocol-Version": "2.0.0"
  },
  "body": {
    "author": "urn:li:organization:{{ORGANIZATION_ID}}",
    "lifecycleState": "PUBLISHED",
    "specificContent": {
      "com.linkedin.ugc.ShareContent": {
        "shareCommentary": {
          "text": "{{$json.post_text}}"
        },
        "shareMediaCategory": "NONE"
      }
    },
    "visibility": {
      "com.linkedin.ugc.MemberNetworkVisibility": "PUBLIC"
    }
  }
}
```

#### Share Article

```json
{
  "specificContent": {
    "com.linkedin.ugc.ShareContent": {
      "shareCommentary": {
        "text": "Check out our latest article!"
      },
      "shareMediaCategory": "ARTICLE",
      "media": [
        {
          "status": "READY",
          "description": {
            "text": "Article description"
          },
          "originalUrl": "https://example.com/article",
          "title": {
            "text": "Article Title"
          }
        }
      ]
    }
  }
}
```

### Facebook/Instagram Graph API

#### Post to Facebook Page

```json
{
  "method": "POST",
  "url": "https://graph.facebook.com/v18.0/{{PAGE_ID}}/feed",
  "queryParameters": {
    "message": "{{$json.post_text}}",
    "link": "{{$json.article_url}}",
    "access_token": "{{$env.FACEBOOK_PAGE_TOKEN}}"
  }
}
```

#### Post Photo to Instagram

```javascript
// Step 1: Create media container
const container = await fetch(
  `https://graph.facebook.com/v18.0/${INSTAGRAM_ACCOUNT_ID}/media`,
  {
    method: 'POST',
    body: new URLSearchParams({
      image_url: imageUrl,
      caption: caption,
      access_token: INSTAGRAM_ACCESS_TOKEN
    })
  }
);

const creationId = container.id;

// Step 2: Publish media
const publish = await fetch(
  `https://graph.facebook.com/v18.0/${INSTAGRAM_ACCOUNT_ID}/media_publish`,
  {
    method: 'POST',
    body: new URLSearchParams({
      creation_id: creationId,
      access_token: INSTAGRAM_ACCESS_TOKEN
    })
  }
);
```

---

## WordPress REST API

### Authentication

WordPress uses Application Passwords (WordPress 5.6+).

```javascript
const auth = Buffer.from(`${username}:${applicationPassword}`).toString('base64');

const response = await fetch('https://example.com/wp-json/wp/v2/posts', {
  method: 'POST',
  headers: {
    'Authorization': `Basic ${auth}`,
    'Content-Type': 'application/json'
  },
  body: JSON.stringify({
    title: 'New Post',
    content: 'Post content',
    status: 'publish'
  })
});
```

### Create Post

```json
{
  "method": "POST",
  "url": "{{$env.WORDPRESS_URL}}/wp-json/wp/v2/posts",
  "headers": {
    "Authorization": "Basic {{base64(username:password)}}",
    "Content-Type": "application/json"
  },
  "body": {
    "title": "{{$json.title}}",
    "content": "{{$json.content}}",
    "status": "draft",
    "excerpt": "{{$json.excerpt}}",
    "categories": [1, 5],
    "tags": [10, 15, 20],
    "featured_media": 123,
    "meta": {
      "_yoast_wpseo_title": "{{$json.seo_title}}",
      "_yoast_wpseo_metadesc": "{{$json.meta_description}}"
    }
  }
}
```

### Update Post

```json
{
  "method": "POST",
  "url": "{{$env.WORDPRESS_URL}}/wp-json/wp/v2/posts/{{POST_ID}}",
  "headers": {
    "Authorization": "Basic {{base64(username:password)}}",
    "Content-Type": "application/json"
  },
  "body": {
    "status": "publish"
  }
}
```

### Upload Media

```javascript
// Upload image
const formData = new FormData();
formData.append('file', imageBlob, 'image.jpg');

const media = await fetch(
  `${WORDPRESS_URL}/wp-json/wp/v2/media`,
  {
    method: 'POST',
    headers: {
      'Authorization': `Basic ${auth}`
    },
    body: formData
  }
);

const mediaId = media.id;
```

---

## Rate Limiting & Error Handling

### Implementing Rate Limiting

```javascript
// Rate limiter class
class RateLimiter {
  constructor(maxRequests, windowMs) {
    this.maxRequests = maxRequests;
    this.windowMs = windowMs;
    this.requests = [];
  }
  
  async waitForSlot() {
    const now = Date.now();
    
    // Remove old requests outside window
    this.requests = this.requests.filter(
      time => now - time < this.windowMs
    );
    
    if (this.requests.length >= this.maxRequests) {
      const oldestRequest = this.requests[0];
      const waitTime = this.windowMs - (now - oldestRequest);
      await new Promise(resolve => setTimeout(resolve, waitTime));
      return this.waitForSlot();
    }
    
    this.requests.push(now);
  }
}

// Usage
const semrushLimiter = new RateLimiter(10, 1000); // 10 req/sec

async function callSEMrush(params) {
  await semrushLimiter.waitForSlot();
  return await fetch(semrushUrl, params);
}
```

### Exponential Backoff

```javascript
async function fetchWithRetry(url, options, maxRetries = 5) {
  for (let attempt = 0; attempt < maxRetries; attempt++) {
    try {
      const response = await fetch(url, options);
      
      if (response.status === 429) {
        // Rate limited - exponential backoff
        const waitTime = Math.min(1000 * Math.pow(2, attempt), 32000);
        console.log(`Rate limited. Waiting ${waitTime}ms before retry ${attempt + 1}/${maxRetries}`);
        await new Promise(resolve => setTimeout(resolve, waitTime));
        continue;
      }
      
      if (response.status >= 500) {
        // Server error - retry
        const waitTime = 1000 * Math.pow(2, attempt);
        await new Promise(resolve => setTimeout(resolve, waitTime));
        continue;
      }
      
      if (!response.ok) {
        throw new Error(`HTTP ${response.status}: ${response.statusText}`);
      }
      
      return response;
    } catch (error) {
      if (attempt === maxRetries - 1) {
        throw error;
      }
      
      const waitTime = 1000 * Math.pow(2, attempt);
      await new Promise(resolve => setTimeout(resolve, waitTime));
    }
  }
}
```

### Circuit Breaker Pattern

```javascript
class CircuitBreaker {
  constructor(threshold = 5, timeout = 60000) {
    this.failureThreshold = threshold;
    this.timeout = timeout;
    this.failures = 0;
    this.state = 'CLOSED'; // CLOSED, OPEN, HALF_OPEN
    this.nextAttempt = Date.now();
  }
  
  async call(fn) {
    if (this.state === 'OPEN') {
      if (Date.now() < this.nextAttempt) {
        throw new Error('Circuit breaker is OPEN');
      }
      this.state = 'HALF_OPEN';
    }
    
    try {
      const result = await fn();
      this.onSuccess();
      return result;
    } catch (error) {
      this.onFailure();
      throw error;
    }
  }
  
  onSuccess() {
    this.failures = 0;
    this.state = 'CLOSED';
  }
  
  onFailure() {
    this.failures++;
    if (this.failures >= this.failureThreshold) {
      this.state = 'OPEN';
      this.nextAttempt = Date.now() + this.timeout;
    }
  }
}

// Usage
const semrushBreaker = new CircuitBreaker(5, 60000);

async function callSEMrushWithBreaker(params) {
  return await semrushBreaker.call(() => fetch(semrushUrl, params));
}
```

---

## Best Practices

### 1. Secure API Key Storage

```javascript
// ✅ Good - Use environment variables
const apiKey = process.env.SEMRUSH_API_KEY;

// ❌ Bad - Hardcoded keys
const apiKey = 'abc123def456';

// ✅ Good - Encrypt sensitive data
const encrypted = encrypt(apiKey, encryptionKey);

// ✅ Good - Use secrets management
const apiKey = await secretsManager.getSecret('semrush-api-key');
```

### 2. Request Validation

```javascript
function validateKeywordRequest(data) {
  const schema = {
    keyword: { type: 'string', required: true, minLength: 1 },
    database: { type: 'string', enum: ['us', 'uk', 'ca'] },
    limit: { type: 'number', min: 1, max: 1000 }
  };
  
  // Validate against schema
  const errors = validate(data, schema);
  if (errors.length > 0) {
    throw new ValidationError(errors);
  }
}
```

### 3. Response Caching

```javascript
const cache = new Map();

async function getCachedOrFetch(cacheKey, fetchFn, ttl = 3600000) {
  const cached = cache.get(cacheKey);
  
  if (cached && Date.now() - cached.timestamp < ttl) {
    return cached.data;
  }
  
  const data = await fetchFn();
  cache.set(cacheKey, {
    data: data,
    timestamp: Date.now()
  });
  
  return data;
}

// Usage
const keywords = await getCachedOrFetch(
  `semrush:${keyword}`,
  () => fetchSEMrushData(keyword),
  24 * 60 * 60 * 1000 // 24 hours
);
```

### 4. Logging & Monitoring

```javascript
async function apiCallWithLogging(service, endpoint, params) {
  const startTime = Date.now();
  
  try {
    const response = await fetch(endpoint, params);
    const duration = Date.now() - startTime;
    
    // Log successful request
    await logApiCall({
      service: service,
      endpoint: endpoint,
      status: response.status,
      duration: duration,
      timestamp: new Date()
    });
    
    return response;
  } catch (error) {
    const duration = Date.now() - startTime;
    
    // Log failed request
    await logApiError({
      service: service,
      endpoint: endpoint,
      error: error.message,
      duration: duration,
      timestamp: new Date()
    });
    
    throw error;
  }
}
```

### 5. Graceful Degradation

```javascript
async function getKeywordData(keyword) {
  try {
    // Try primary source (SEMrush)
    return await fetchSEMrushData(keyword);
  } catch (error) {
    console.warn('SEMrush failed, trying Ahrefs:', error.message);
    
    try {
      // Fallback to secondary source (Ahrefs)
      return await fetchAhrefsData(keyword);
    } catch (error2) {
      console.warn('Ahrefs failed, using cached data:', error2.message);
      
      // Final fallback to cached data
      const cached = await getCachedData(keyword);
      if (cached) return cached;
      
      // No data available
      throw new Error('All data sources failed');
    }
  }
}
```

### 6. Webhook Security

```javascript
// Verify webhook signatures
function verifyWebhookSignature(payload, signature, secret) {
  const hmac = crypto.createHmac('sha256', secret);
  const digest = hmac.update(payload).digest('hex');
  return crypto.timingSafeEqual(
    Buffer.from(signature),
    Buffer.from(digest)
  );
}

// Validate webhook payload
app.post('/webhook/keyword-intelligence', (req, res) => {
  const signature = req.headers['x-signature'];
  const payload = JSON.stringify(req.body);
  
  if (!verifyWebhookSignature(payload, signature, WEBHOOK_SECRET)) {
    return res.status(401).json({ error: 'Invalid signature' });
  }
  
  // Process webhook
  processKeywordRequest(req.body);
  res.json({ success: true });
});
```

---

**API Integration Guide Version**: 1.0  
**Last Updated**: January 2026  
**Maintained By**: Nexus Digital Strategy Group Technical Team
