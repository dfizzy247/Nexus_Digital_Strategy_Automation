# Agent 3: Content Creation Workflow

## Overview

The Content Creation Agent automates the end-to-end content production process, from ideation and research to writing, optimization, and publishing. This workflow leverages AI to generate high-quality, SEO-optimized content at scale while maintaining brand voice and editorial standards.

## Workflow Objectives

- **Primary Goal**: Automate content creation from research to publication
- **Secondary Goals**:
  - Generate SEO-optimized content briefs
  - Create multiple content formats (blogs, guides, social posts)
  - Optimize content for target keywords
  - Ensure brand voice consistency
  - Automate content publishing workflow
  - Generate content performance predictions

## Trigger Mechanisms

### Scheduled Triggers
- **Weekly Content Batch**: Every Monday at 9:00 AM (generate week's content calendar)
- **Daily Content Creation**: Every day at 10:00 AM (create scheduled content)

### Event-Driven Triggers
- **Keyword Opportunity**: Triggered by Agent 1 when high-value keyword identified
- **Content Gap**: Triggered by Agent 2 when competitor content gap found
- **Manual Request**: Webhook for on-demand content creation
- **Content Calendar**: Triggered by scheduled content calendar entries

### API Webhook
```
POST /webhook/content-creation
Headers:
  - Content-Type: application/json
  - X-API-Key: [secure-token]
Body:
  {
    "client_id": "string",
    "content_type": "blog|guide|case_study|social_post|email",
    "target_keyword": "string",
    "topic": "string",
    "word_count": 1500,
    "tone": "professional|casual|technical|friendly",
    "publish_immediately": false,
    "scheduled_date": "2026-01-15T10:00:00Z"
  }
```

## Workflow Steps

### Step 1: Content Research & Planning

#### 1.1 Topic Research
**Node Type**: OpenAI

**Configuration**:
```json
{
  "model": "gpt-4",
  "messages": [
    {
      "role": "system",
      "content": "You are a content strategist. Research and outline a comprehensive content piece based on the topic and keyword provided. Include: 1) Main angles to cover, 2) Subtopics, 3) Related questions, 4) Unique perspectives."
    },
    {
      "role": "user",
      "content": "Topic: {{$json.topic}}\nTarget Keyword: {{$json.target_keyword}}\nIndustry: {{$json.client_industry}}\nTarget Audience: {{$json.target_audience}}"
    }
  ],
  "temperature": 0.6,
  "max_tokens": 1500
}
```

**Output Processing**:
- Extract main themes and subtopics
- Identify key questions to answer
- List supporting data points needed
- Determine content structure

#### 1.2 SERP Analysis
**Node Type**: HTTP Request (SEMrush or Custom SERP API)

**Configuration**:
```json
{
  "method": "GET",
  "url": "https://api.semrush.com/analytics/v1/",
  "parameters": {
    "type": "phrase_organic",
    "key": "={{$env.SEMRUSH_API_KEY}}",
    "phrase": "={{$json.target_keyword}}",
    "database": "us",
    "export_columns": "Dn,Ur,Tc,Oc,Fk,Fp"
  }
}
```

**Analysis**:
```javascript
// Analyze top-ranking content
const serpResults = $input.all();
const topResults = serpResults.slice(0, 10);

const analysis = {
  avg_word_count: 0,
  common_headings: [],
  content_types: [],
  media_usage: { images: 0, videos: 0, infographics: 0 },
  common_topics: []
};

// Scrape and analyze top results
for (const result of topResults) {
  const content = await scrapeUrl(result.url);
  analysis.avg_word_count += content.word_count;
  analysis.common_headings.push(...content.headings);
  analysis.content_types.push(content.type);
}

analysis.avg_word_count = Math.round(analysis.avg_word_count / topResults.length);

return analysis;
```

#### 1.3 Competitor Content Analysis
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Fetch competitor content on same topic from Agent 2 data
const competitorContent = await getCompetitorContent($json.target_keyword);

const insights = {
  content_angles: [],
  gaps_to_exploit: [],
  unique_data_points: [],
  better_approaches: []
};

// Analyze what competitors covered
for (const content of competitorContent) {
  insights.content_angles.push(content.main_angle);
  
  // Identify what they missed
  const missingTopics = identifyGaps(content.topics, $json.comprehensive_topics);
  insights.gaps_to_exploit.push(...missingTopics);
}

return insights;
```

#### 1.4 Content Brief Generation
**Node Type**: OpenAI

**Configuration**:
```json
{
  "model": "gpt-4",
  "messages": [
    {
      "role": "system",
      "content": "You are a senior content strategist creating detailed content briefs. Generate a comprehensive brief including: title options, meta description, outline with H2/H3 structure, key points to cover, SEO requirements, and content goals."
    },
    {
      "role": "user",
      "content": "Target Keyword: {{$json.target_keyword}}\nSERP Analysis: {{$json.serp_analysis}}\nCompetitor Insights: {{$json.competitor_insights}}\nWord Count Target: {{$json.word_count}}\nTone: {{$json.tone}}\n\nGenerate detailed content brief."
    }
  ],
  "temperature": 0.5,
  "max_tokens": 2000
}
```

**Brief Structure**:
```json
{
  "title_options": ["Title 1", "Title 2", "Title 3"],
  "meta_description": "SEO-optimized meta description",
  "target_keyword": "primary keyword",
  "secondary_keywords": ["keyword1", "keyword2"],
  "outline": [
    {
      "heading": "H2 Heading",
      "subheadings": ["H3 Subheading 1", "H3 Subheading 2"],
      "key_points": ["Point 1", "Point 2"]
    }
  ],
  "word_count_target": 1500,
  "tone": "professional",
  "cta": "Call to action text",
  "internal_links": ["url1", "url2"],
  "external_sources": ["authoritative source 1", "authoritative source 2"]
}
```

### Step 2: Content Generation

#### 2.1 Main Content Writing
**Node Type**: OpenAI (GPT-4 or Claude)

**Configuration**:
```json
{
  "model": "gpt-4-turbo",
  "messages": [
    {
      "role": "system",
      "content": "You are an expert content writer specializing in {{$json.client_industry}}. Write engaging, informative, and SEO-optimized content that provides real value to readers. Maintain a {{$json.tone}} tone and incorporate keywords naturally. Use the provided brief as your guide."
    },
    {
      "role": "user",
      "content": "Content Brief:\n{{$json.content_brief}}\n\nWrite the complete article following this brief. Include:\n- Engaging introduction with hook\n- Well-structured body sections\n- Data and examples\n- Clear conclusion with CTA\n- Natural keyword integration"
    }
  ],
  "temperature": 0.7,
  "max_tokens": 4000
}
```

**Quality Checks**:
```javascript
// Validate generated content
function validateContent(content, brief) {
  const checks = {
    word_count: content.split(' ').length,
    keyword_density: calculateKeywordDensity(content, brief.target_keyword),
    readability_score: calculateReadability(content),
    heading_structure: validateHeadings(content),
    has_introduction: content.includes('introduction') || content.startsWith('In '),
    has_conclusion: content.toLowerCase().includes('conclusion') || content.toLowerCase().includes('in summary'),
    has_cta: content.toLowerCase().includes(brief.cta.toLowerCase())
  };
  
  // Ensure quality standards
  if (checks.word_count < brief.word_count_target * 0.9) {
    throw new Error('Content too short');
  }
  
  if (checks.keyword_density < 0.5 || checks.keyword_density > 2.5) {
    throw new Error('Keyword density out of range');
  }
  
  if (checks.readability_score < 60) {
    throw new Error('Content too difficult to read');
  }
  
  return checks;
}
```

#### 2.2 Content Enhancement
**Node Type**: OpenAI

**Configuration**:
```json
{
  "model": "gpt-4",
  "messages": [
    {
      "role": "system",
      "content": "You are a content editor. Enhance the provided content by: 1) Adding relevant statistics and data points, 2) Including expert quotes or insights, 3) Adding actionable tips, 4) Improving transitions, 5) Strengthening the conclusion."
    },
    {
      "role": "user",
      "content": "Original Content:\n{{$json.original_content}}\n\nEnhance this content while maintaining the core message and structure."
    }
  ],
  "temperature": 0.6,
  "max_tokens": 4000
}
```

#### 2.3 SEO Optimization
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Optimize content for SEO
function optimizeForSEO(content, brief) {
  let optimized = content;
  
  // 1. Ensure keyword in first 100 words
  const first100Words = optimized.split(' ').slice(0, 100).join(' ');
  if (!first100Words.toLowerCase().includes(brief.target_keyword.toLowerCase())) {
    // Add keyword naturally to introduction
    optimized = addKeywordToIntro(optimized, brief.target_keyword);
  }
  
  // 2. Add secondary keywords
  for (const keyword of brief.secondary_keywords) {
    if (!optimized.toLowerCase().includes(keyword.toLowerCase())) {
      optimized = addKeywordNaturally(optimized, keyword);
    }
  }
  
  // 3. Optimize headings
  optimized = optimizeHeadings(optimized, brief.target_keyword);
  
  // 4. Add internal links
  for (const link of brief.internal_links) {
    optimized = addInternalLink(optimized, link);
  }
  
  // 5. Add alt text suggestions for images
  const imageSuggestions = generateImageAltText(optimized, brief.target_keyword);
  
  return {
    content: optimized,
    image_alt_texts: imageSuggestions,
    seo_score: calculateSEOScore(optimized, brief)
  };
}

function calculateSEOScore(content, brief) {
  let score = 0;
  
  // Keyword in title (20 points)
  if (content.toLowerCase().includes(brief.target_keyword.toLowerCase())) score += 20;
  
  // Keyword density (20 points)
  const density = calculateKeywordDensity(content, brief.target_keyword);
  if (density >= 0.5 && density <= 2.5) score += 20;
  
  // Content length (20 points)
  const wordCount = content.split(' ').length;
  if (wordCount >= brief.word_count_target) score += 20;
  
  // Heading structure (20 points)
  if (hasProperHeadingStructure(content)) score += 20;
  
  // Internal links (10 points)
  if (countInternalLinks(content) >= 3) score += 10;
  
  // Readability (10 points)
  if (calculateReadability(content) >= 60) score += 10;
  
  return score;
}
```

#### 2.4 Meta Data Generation
**Node Type**: OpenAI

**Configuration**:
```json
{
  "model": "gpt-4",
  "messages": [
    {
      "role": "system",
      "content": "Generate SEO-optimized meta data. Create: 1) Title tag (50-60 chars), 2) Meta description (150-160 chars), 3) URL slug, 4) Social media titles and descriptions for Facebook and Twitter."
    },
    {
      "role": "user",
      "content": "Content: {{$json.content}}\nTarget Keyword: {{$json.target_keyword}}\n\nGenerate all meta data."
    }
  ],
  "temperature": 0.4,
  "max_tokens": 500
}
```

**Output Structure**:
```json
{
  "title_tag": "SEO Title | Brand Name",
  "meta_description": "Compelling 160-char description with keyword",
  "url_slug": "seo-friendly-url-slug",
  "og_title": "Facebook optimized title",
  "og_description": "Facebook optimized description",
  "twitter_title": "Twitter optimized title",
  "twitter_description": "Twitter optimized description"
}
```

### Step 3: Content Formatting & Media

#### 3.1 HTML Formatting
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Convert markdown/plain text to HTML with proper formatting
function formatContentHTML(content) {
  let html = content;
  
  // Convert headings
  html = html.replace(/^## (.+)$/gm, '<h2>$1</h2>');
  html = html.replace(/^### (.+)$/gm, '<h3>$1</h3>');
  
  // Convert lists
  html = convertListsToHTML(html);
  
  // Add paragraph tags
  html = wrapParagraphs(html);
  
  // Format bold and italic
  html = html.replace(/\*\*(.+?)\*\*/g, '<strong>$1</strong>');
  html = html.replace(/\*(.+?)\*/g, '<em>$1</em>');
  
  // Add links
  html = html.replace(/\[(.+?)\]\((.+?)\)/g, '<a href="$2">$1</a>');
  
  // Add table of contents
  const toc = generateTableOfContents(html);
  html = toc + html;
  
  return html;
}

function generateTableOfContents(html) {
  const headings = html.match(/<h2>(.+?)<\/h2>/g) || [];
  
  if (headings.length < 3) return ''; // Only add TOC if 3+ sections
  
  let toc = '<div class="table-of-contents"><h2>Table of Contents</h2><ul>';
  
  headings.forEach((heading, index) => {
    const text = heading.replace(/<\/?h2>/g, '');
    const anchor = text.toLowerCase().replace(/\s+/g, '-');
    toc += `<li><a href="#${anchor}">${text}</a></li>`;
  });
  
  toc += '</ul></div>';
  
  return toc;
}
```

#### 3.2 Image Generation/Selection
**Node Type**: HTTP Request (DALL-E or Unsplash API)

**DALL-E Configuration**:
```json
{
  "method": "POST",
  "url": "https://api.openai.com/v1/images/generations",
  "headers": {
    "Authorization": "Bearer ={{$env.OPENAI_API_KEY}}",
    "Content-Type": "application/json"
  },
  "body": {
    "model": "dall-e-3",
    "prompt": "Professional, modern illustration for blog post about {{$json.topic}}. Style: clean, corporate, high-quality. No text in image.",
    "n": 1,
    "size": "1792x1024",
    "quality": "hd"
  }
}
```

**Unsplash Configuration** (Alternative):
```json
{
  "method": "GET",
  "url": "https://api.unsplash.com/search/photos",
  "parameters": {
    "query": "={{$json.image_keywords}}",
    "per_page": 5,
    "orientation": "landscape",
    "client_id": "={{$env.UNSPLASH_ACCESS_KEY}}"
  }
}
```

**Image Processing**:
```javascript
// Select and optimize images
async function processImages(content, topic) {
  const images = [];
  
  // Featured image
  const featuredImage = await generateOrSelectImage(topic, 'featured');
  images.push({
    type: 'featured',
    url: featuredImage.url,
    alt: `${topic} - comprehensive guide`,
    caption: ''
  });
  
  // Section images (1 per major section)
  const sections = extractSections(content);
  for (const section of sections) {
    const sectionImage = await generateOrSelectImage(section.heading, 'section');
    images.push({
      type: 'section',
      url: sectionImage.url,
      alt: `${section.heading} illustration`,
      caption: section.heading
    });
  }
  
  return images;
}
```

#### 3.3 Schema Markup Generation
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Generate JSON-LD schema markup
function generateSchemaMarkup(content, metadata) {
  const schema = {
    "@context": "https://schema.org",
    "@type": "Article",
    "headline": metadata.title_tag,
    "description": metadata.meta_description,
    "image": metadata.featured_image_url,
    "author": {
      "@type": "Organization",
      "name": metadata.client_name
    },
    "publisher": {
      "@type": "Organization",
      "name": metadata.client_name,
      "logo": {
        "@type": "ImageObject",
        "url": metadata.client_logo_url
      }
    },
    "datePublished": new Date().toISOString(),
    "dateModified": new Date().toISOString(),
    "mainEntityOfPage": {
      "@type": "WebPage",
      "@id": metadata.article_url
    }
  };
  
  // Add FAQ schema if content has Q&A sections
  const faqs = extractFAQs(content);
  if (faqs.length > 0) {
    schema["@graph"] = [
      schema,
      {
        "@type": "FAQPage",
        "mainEntity": faqs.map(faq => ({
          "@type": "Question",
          "name": faq.question,
          "acceptedAnswer": {
            "@type": "Answer",
            "text": faq.answer
          }
        }))
      }
    ];
  }
  
  return JSON.stringify(schema, null, 2);
}
```

### Step 4: Quality Assurance

#### 4.1 Plagiarism Check
**Node Type**: HTTP Request (Copyscape or similar API)

**Configuration**:
```json
{
  "method": "POST",
  "url": "https://www.copyscape.com/api/",
  "body": {
    "u": "={{$env.COPYSCAPE_USERNAME}}",
    "k": "={{$env.COPYSCAPE_API_KEY}}",
    "o": "csearch",
    "t": "={{$json.content}}"
  }
}
```

**Validation**:
```javascript
// Check plagiarism results
if (plagiarismResults.percentmatched > 10) {
  // Too much matching content
  throw new Error('Content failed plagiarism check - rewrite required');
}
```

#### 4.2 Grammar & Spelling Check
**Node Type**: HTTP Request (Grammarly API or LanguageTool)

**Configuration**:
```json
{
  "method": "POST",
  "url": "https://api.languagetool.org/v2/check",
  "body": {
    "text": "={{$json.content}}",
    "language": "en-US",
    "enabledOnly": false
  }
}
```

**Auto-Correction**:
```javascript
// Apply grammar corrections
function applyGrammarCorrections(content, corrections) {
  let corrected = content;
  
  // Sort corrections by offset (reverse order to maintain positions)
  corrections.sort((a, b) => b.offset - a.offset);
  
  for (const correction of corrections) {
    if (correction.replacements.length > 0) {
      const before = corrected.substring(0, correction.offset);
      const after = corrected.substring(correction.offset + correction.length);
      corrected = before + correction.replacements[0].value + after;
    }
  }
  
  return corrected;
}
```

#### 4.3 Readability Analysis
**Node Type**: Code (JavaScript)

**Function**:
```javascript
// Calculate Flesch Reading Ease score
function calculateReadability(content) {
  const sentences = content.split(/[.!?]+/).length;
  const words = content.split(/\s+/).length;
  const syllables = countSyllables(content);
  
  const avgWordsPerSentence = words / sentences;
  const avgSyllablesPerWord = syllables / words;
  
  const fleschScore = 206.835 - 1.015 * avgWordsPerSentence - 84.6 * avgSyllablesPerWord;
  
  return {
    flesch_score: Math.round(fleschScore),
    grade_level: getGradeLevel(fleschScore),
    avg_words_per_sentence: Math.round(avgWordsPerSentence),
    avg_syllables_per_word: avgSyllablesPerWord.toFixed(2),
    recommendation: fleschScore < 60 ? 'Simplify language' : 'Good readability'
  };
}

function countSyllables(text) {
  const words = text.toLowerCase().split(/\s+/);
  let count = 0;
  
  for (const word of words) {
    count += word.replace(/[^aeiouy]/g, '').length;
  }
  
  return count;
}
```

#### 4.4 Brand Voice Compliance
**Node Type**: OpenAI

**Configuration**:
```json
{
  "model": "gpt-4",
  "messages": [
    {
      "role": "system",
      "content": "You are a brand compliance checker. Analyze if the content matches the brand voice guidelines. Brand voice: {{$json.brand_voice_guidelines}}"
    },
    {
      "role": "user",
      "content": "Content to check:\n{{$json.content}}\n\nDoes this match the brand voice? Provide score (0-100) and specific feedback."
    }
  ],
  "temperature": 0.3,
  "max_tokens": 500
}
```

### Step 5: Publishing & Distribution

#### 5.1 WordPress Publishing
**Node Type**: WordPress

**Configuration**:
```json
{
  "operation": "create",
  "resource": "posts",
  "title": "={{$json.metadata.title_tag}}",
  "content": "={{$json.formatted_html}}",
  "excerpt": "={{$json.metadata.meta_description}}",
  "status": "={{$json.publish_immediately ? 'publish' : 'draft'}}",
  "categories": "={{$json.categories}}",
  "tags": "={{$json.tags}}",
  "featured_media": "={{$json.featured_image_id}}",
  "meta": {
    "yoast_wpseo_title": "={{$json.metadata.title_tag}}",
    "yoast_wpseo_metadesc": "={{$json.metadata.meta_description}}",
    "yoast_wpseo_focuskw": "={{$json.target_keyword}}"
  }
}
```

**Post-Publishing Actions**:
```javascript
// After successful publish
const publishedPost = $json;

// 1. Submit to Google Search Console
await submitToGoogleSearchConsole(publishedPost.link);

// 2. Update internal linking
await updateInternalLinks(publishedPost.id);

// 3. Create social media posts
await triggerSocialMediaAgent(publishedPost);

// 4. Add to content calendar
await updateContentCalendar(publishedPost);
```

#### 5.2 Webflow Publishing (Alternative)
**Node Type**: HTTP Request (Webflow API)

**Configuration**:
```json
{
  "method": "POST",
  "url": "https://api.webflow.com/collections/{{$json.collection_id}}/items",
  "headers": {
    "Authorization": "Bearer ={{$env.WEBFLOW_API_TOKEN}}",
    "Content-Type": "application/json"
  },
  "body": {
    "fields": {
      "name": "={{$json.metadata.title_tag}}",
      "slug": "={{$json.metadata.url_slug}}",
      "post-body": "={{$json.formatted_html}}",
      "post-summary": "={{$json.metadata.meta_description}}",
      "main-image": "={{$json.featured_image_url}}",
      "_archived": false,
      "_draft": "={{!$json.publish_immediately}}"
    }
  }
}
```

#### 5.3 Google Search Console Indexing
**Node Type**: Google Search Console

**Configuration**:
```json
{
  "operation": "urlInspection.index.inspect",
  "inspectionUrl": "={{$json.published_url}}",
  "siteUrl": "={{$json.client_website}}"
}
```

**Request Indexing**:
```json
{
  "operation": "urlNotifications.publish",
  "url": "={{$json.published_url}}",
  "type": "URL_UPDATED"
}
```

### Step 6: Data Storage & Tracking

#### 6.1 Save to PostgreSQL
**Node Type**: PostgreSQL

**Table Schema**:
```sql
CREATE TABLE content_library (
  id SERIAL PRIMARY KEY,
  client_id VARCHAR(50) NOT NULL,
  content_id VARCHAR(100) UNIQUE NOT NULL,
  title VARCHAR(500) NOT NULL,
  url VARCHAR(500),
  content_type VARCHAR(50),
  target_keyword VARCHAR(255),
  word_count INTEGER,
  seo_score INTEGER,
  readability_score DECIMAL(5,2),
  publish_date TIMESTAMP,
  status VARCHAR(20),
  performance_score DECIMAL(5,2),
  created_by VARCHAR(50) DEFAULT 'ai_agent',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE content_keywords (
  id SERIAL PRIMARY KEY,
  content_id VARCHAR(100) REFERENCES content_library(content_id),
  keyword VARCHAR(255),
  keyword_type VARCHAR(20), -- primary, secondary, lsi
  density DECIMAL(5,2),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE content_performance (
  id SERIAL PRIMARY KEY,
  content_id VARCHAR(100) REFERENCES content_library(content_id),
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
```

#### 6.2 Update Content Calendar
**Node Type**: Google Sheets or Airtable

**Google Sheets Configuration**:
```json
{
  "operation": "update",
  "sheetId": "={{$json.client_sheet_id}}",
  "range": "Content Calendar!A:L",
  "values": [
    [
      "={{$json.publish_date}}",
      "={{$json.title}}",
      "={{$json.content_type}}",
      "={{$json.target_keyword}}",
      "={{$json.status}}",
      "={{$json.url}}",
      "={{$json.word_count}}",
      "={{$json.seo_score}}",
      "Published",
      "={{$now.toFormat('yyyy-MM-dd HH:mm:ss')}}"
    ]
  ]
}
```

### Step 7: Notifications & Handoffs

#### 7.1 Slack Notification
**Node Type**: Slack

**Configuration**:
```json
{
  "channel": "#content-published",
  "text": "✅ New Content Published!",
  "blocks": [
    {
      "type": "header",
      "text": {
        "type": "plain_text",
        "text": "{{$json.title}}"
      }
    },
    {
      "type": "section",
      "fields": [
        {
          "type": "mrkdwn",
          "text": "*Type:* {{$json.content_type}}"
        },
        {
          "type": "mrkdwn",
          "text": "*Word Count:* {{$json.word_count}}"
        },
        {
          "type": "mrkdwn",
          "text": "*SEO Score:* {{$json.seo_score}}/100"
        },
        {
          "type": "mrkdwn",
          "text": "*Target Keyword:* {{$json.target_keyword}}"
        }
      ]
    },
    {
      "type": "actions",
      "elements": [
        {
          "type": "button",
          "text": { "type": "plain_text", "text": "View Article" },
          "url": "{{$json.url}}"
        }
      ]
    }
  ]
}
```

#### 7.2 Trigger Social Media Agent
**Node Type**: Webhook

**Configuration**:
```json
{
  "method": "POST",
  "url": "http://localhost:5678/webhook/social-media-management",
  "body": {
    "trigger_source": "content_creation",
    "client_id": "={{$json.client_id}}",
    "content_url": "={{$json.url}}",
    "content_title": "={{$json.title}}",
    "content_excerpt": "={{$json.excerpt}}",
    "featured_image": "={{$json.featured_image_url}}",
    "action": "create_social_posts"
  }
}
```

#### 7.3 Email Notification to Client
**Node Type**: Gmail

**Configuration**:
```json
{
  "operation": "send",
  "to": "={{$json.client_email}}",
  "subject": "New Content Published: {{$json.title}}",
  "htmlBody": "<h2>Your new content is live!</h2><p>We've just published a new {{$json.content_type}} on your website.</p><p><strong>Title:</strong> {{$json.title}}</p><p><strong>URL:</strong> <a href='{{$json.url}}'>{{$json.url}}</a></p><p><strong>SEO Score:</strong> {{$json.seo_score}}/100</p><p>The content has been optimized for the keyword '{{$json.target_keyword}}' and is now being indexed by search engines.</p>"
}
```

## Error Handling & Recovery

### Content Generation Failures
```javascript
// Retry with different model or parameters
async function generateContentWithFallback(brief) {
  const models = ['gpt-4-turbo', 'claude-3-opus', 'gpt-4'];
  
  for (const model of models) {
    try {
      const content = await generateContent(brief, model);
      if (validateContent(content, brief)) {
        return content;
      }
    } catch (error) {
      console.log(`Failed with ${model}, trying next...`);
      continue;
    }
  }
  
  throw new Error('All content generation attempts failed');
}
```

### Publishing Failures
```javascript
// Save as draft if publish fails
try {
  await publishToWordPress(content, 'publish');
} catch (error) {
  // Save as draft instead
  await publishToWordPress(content, 'draft');
  
  // Notify team
  await sendSlackAlert('Publishing failed, saved as draft', error);
}
```

## Performance Optimization

### Batch Content Creation
```javascript
// Create multiple pieces of content in parallel
const contentQueue = $json.content_requests;
const batchSize = 3;

for (let i = 0; i < contentQueue.length; i += batchSize) {
  const batch = contentQueue.slice(i, i + batchSize);
  
  await Promise.all(batch.map(async (request) => {
    return createContent(request);
  }));
}
```

### Content Caching
- Cache SERP analysis for 7 days
- Cache competitor analysis for 24 hours
- Reuse content briefs for similar topics
- Store generated images for reuse

## Monitoring & Metrics

### Key Performance Indicators
- **Content Created**: Number of pieces generated
- **Average SEO Score**: Quality metric
- **Publishing Success Rate**: Percentage published successfully
- **Average Generation Time**: Time from trigger to publish
- **Content Performance**: Traffic and engagement metrics

### Quality Metrics
- SEO Score: Target >80/100
- Readability Score: Target >60
- Plagiarism: Target <5% match
- Grammar Errors: Target <5 per 1000 words

---

**Workflow Version**: 1.0  
**Last Updated**: January 2026  
**Estimated Execution Time**: 15-25 minutes per article  
**Resource Requirements**: 2GB RAM, 2 CPU cores
