<<<<<<< HEAD
# HR Policy Chatbot — Technical Documentation

A self-hosted, fully offline AI-powered chatbot for HR policy Q&A. Built for deployment on client networks with no external API dependencies. Supports Arabic RTL interface with semantic text matching across 96 predefined HR policy questions.

---

## Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [How It Works](#how-it-works)
- [Request Flow](#request-flow)
- [Project Structure](#project-structure)
- [Libraries and Dependencies](#libraries-and-dependencies)
- [Infrastructure Components](#infrastructure-components)
- [Deployment](#deployment)
- [API Reference](#api-reference)
- [.NET Integration](#net-integration)
- [Adding or Editing Questions](#adding-or-editing-questions)
- [Confidence Threshold Tuning](#confidence-threshold-tuning)
- [Upgrading to Full AI Agent](#upgrading-to-full-ai-agent)

---

## Overview

This chatbot answers employee questions about the company HR policy in Arabic. It operates in two modes:

- **Predefined Q&A mode** — users browse categorized questions and click to get instant answers
- **Semantic matching mode** — users type in natural language and the system finds the closest matching question using AI embeddings

The system runs entirely on-premise. No data leaves the client's network. No external API calls are made after the initial model download.

---

## Architecture

```
┌─────────────────────────────────────────────────────────┐
│                    Client Machine                        │
│                                                          │
│   Browser / .NET Application                            │
│   └── HTTP requests to VM port 80                       │
└─────────────────────────┬───────────────────────────────┘
                          │ HTTP :80
┌─────────────────────────▼───────────────────────────────┐
│                Docker Container                          │
│                                                          │
│  ┌──────────────────────────────────────────────────┐   │
│  │  Nginx :80                                        │   │
│  │   GET  /          → serves index.html             │   │
│  │   ANY  /api/*     → proxies to FastAPI :8000      │   │
│  └───────────────────────┬──────────────────────────┘   │
│                           │ internal proxy               │
│  ┌────────────────────────▼───────────────────────────┐  │
│  │  FastAPI (Uvicorn) :8000                            │  │
│  │   /health         → service status                  │  │
│  │   /categories     → full Q&A tree                   │  │
│  │   /match          → semantic text matching          │  │
│  │   /match/top3     → top 3 suggestions               │  │
│  │   /question/{id}  → single question answer          │  │
│  └────────────────────────────────────────────────────┘  │
│                                                          │
│  Supervisor manages both Nginx and Uvicorn processes     │
└──────────────────────────────────────────────────────────┘
                          │
               ┌──────────▼──────────┐
               │   Docker Volume      │
               │   model-cache/       │
               │   (~500MB, persists  │
               │   across rebuilds)   │
               └─────────────────────┘
```

---

## How It Works

### Startup

When the container starts, FastAPI loads `qa_data.json` and converts every question into a 384-dimensional vector using the `paraphrase-multilingual-MiniLM-L12-v2` sentence embedding model. These vectors are stored in memory. This happens once at startup and takes approximately 30–60 seconds.

```
qa_data.json (96 questions)
        ↓
Sentence Transformer model
        ↓
384-number vector per question
        ↓
Stored in memory (QUESTION_INDEX)
```

### Semantic Matching

When a user types free text, the same model converts their input into a vector. The system then computes cosine similarity between the user's vector and all 96 stored vectors, returning the closest match.

```
User input: "كم أيام إجازتي السنوية؟"
        ↓
Embedding model → vector [0.021, -0.334, 0.891, ...]
        ↓
Cosine similarity against 96 stored vectors
        ↓
Best match: lv_001 (score: 0.91) → "ما هو رصيد الإجازة السنوية؟"
        ↓
Return predefined answer
```

If the best match score is below the threshold (0.42), the system returns the top 3 suggestions instead of a single answer.

---

## Request Flow

### Path 1 — Predefined question (user clicks from sidebar)

```
User clicks question in sidebar
        ↓
GET /api/question/{id}
        ↓
Nginx strips /api prefix → FastAPI /question/{id}
        ↓
FastAPI looks up question by ID in QUESTION_INDEX
        ↓
Returns JSON { question, answer, category_label }
        ↓
Browser renders answer bubble
```

> No model inference involved. Response is instant.

---

### Path 2 — Free text input (user types a question)

```
User types: "كم أيام إجازتي؟"
        ↓
POST /api/match  { "user_input": "...", "threshold": 0.42 }
        ↓
Nginx strips /api prefix → FastAPI /match
        ↓
FastAPI embeds user text → 384-number vector
        ↓
Dot product against all 96 stored vectors
        ↓
Score > 0.42?
├── YES → return matched question + answer + confidence score
└── NO  → return fallback message
           browser calls POST /api/match/top3
           returns 3 closest questions as clickable suggestion chips
        ↓
Browser renders response
```

---
=======
# ⚖️ Legal Chatbot POC — Deployment Guide
>>>>>>> 2bfe614 (initial commit)

## Project Structure

```
legal-chatbot/
├── api/
<<<<<<< HEAD
│   ├── main.py              ← FastAPI app — all endpoints and matching logic
│   ├── qa_data.json         ← 96 HR policy Q&A across 10 categories
│   └── requirements.txt     ← Python dependencies
│
├── frontend/
│   └── index.html           ← Single-file Arabic RTL chat UI (HTML + CSS + JS)
│
├── docker/
│   ├── nginx.conf           ← Nginx config: serves frontend, proxies /api to FastAPI
│   └── supervisord.conf     ← Supervisor: manages Nginx + Uvicorn inside one container
│
├── Dockerfile               ← Builds the container image
├── docker-compose.yml       ← Single-command deployment with named volume
├── .dockerignore            ← Excludes dev files from the image
├── setup.sh                 ← Bare-metal Linux setup (alternative to Docker)
├── run_dev.sh               ← Quick dev server without Docker
└── README.md                ← This file
=======
│   ├── main.py              ← FastAPI service
│   ├── qa_data.json         ← Arabic Q&A content (edit this to add questions)
│   └── requirements.txt
├── frontend/
│   └── index.html           ← Arabic RTL chatbot UI
├── docker/
│   ├── nginx.conf           ← Nginx: serves frontend + proxies /api to FastAPI
│   └── supervisord.conf     ← Runs nginx + uvicorn inside single container
├── Dockerfile
├── docker-compose.yml
├── run_dev.sh               ← Quick local dev (no Docker)
└── setup.sh                 ← Bare-metal Linux setup (no Docker)
>>>>>>> 2bfe614 (initial commit)
```

---

<<<<<<< HEAD
## Libraries and Dependencies

### Python API

#### FastAPI

| | |
|---|---|
| **Role** | Web framework. Defines all API endpoints, handles request validation, serializes JSON responses |
| **Version** | 0.115.0 |
| **License** | MIT |
| **Commercial use** | ✅ Permitted |
| **Cost** | Free |
| **Website** | [fastapi.tiangolo.com](https://fastapi.tiangolo.com) |

FastAPI automatically generates interactive API documentation at `/api/docs` (Swagger UI). Every endpoint is immediately testable from the browser without any additional tooling.

---

#### Uvicorn

| | |
|---|---|
| **Role** | ASGI web server. Runs the FastAPI application and handles HTTP connections |
| **Version** | 0.30.6 |
| **License** | BSD |
| **Commercial use** | ✅ Permitted |
| **Cost** | Free |

Uvicorn is to FastAPI what IIS is to ASP.NET — the server layer that accepts HTTP connections and passes them to the application.

---

#### Sentence Transformers

| | |
|---|---|
| **Role** | Loads the embedding model and converts Arabic text into 384-dimensional semantic vectors |
| **Version** | 3.1.1 |
| **License** | Apache 2.0 |
| **Commercial use** | ✅ Explicitly permitted |
| **Cost** | Free |
| **Website** | [sbert.net](https://www.sbert.net) |

This is the core AI library of the system. It downloads and manages the embedding model, handles Arabic tokenization, and produces the vectors used for semantic matching. The model (`paraphrase-multilingual-MiniLM-L12-v2`) is downloaded once on first startup (~500MB) and cached in the Docker volume. All subsequent runs are fully offline.

---

#### PyTorch (CPU build)

| | |
|---|---|
| **Role** | Deep learning framework. Executes the math operations that produce embeddings. Never called directly — used internally by Sentence Transformers |
| **Version** | 2.4.1+cpu |
| **License** | BSD |
| **Commercial use** | ✅ Permitted |
| **Cost** | Free |
| **Created by** | Meta (Facebook) |

The `+cpu` variant strips NVIDIA CUDA GPU libraries, saving approximately 1.8GB of disk space. This is the correct choice for CPU-only deployments.

---

#### Transformers (Hugging Face)

| | |
|---|---|
| **Role** | Handles model architecture loading and text tokenization. Used internally by Sentence Transformers |
| **Version** | 4.44.2 |
| **License** | Apache 2.0 |
| **Commercial use** | ✅ Explicitly permitted |
| **Cost** | Free |
| **Created by** | Hugging Face |

---

#### NumPy

| | |
|---|---|
| **Role** | Scientific computing. Used for one operation: computing dot product between two normalized vectors (cosine similarity) |
| **Version** | 1.26.4 |
| **License** | BSD |
| **Commercial use** | ✅ Permitted |
| **Cost** | Free |

Single usage in `main.py`: `float(np.dot(user_embedding, entry["embedding"]))` — this one line is the entire matching algorithm.

---

#### Pydantic

| | |
|---|---|
| **Role** | Data validation. Validates incoming request bodies and defines the shape of all API responses |
| **Version** | 2.9.2 |
| **License** | MIT |
| **Commercial use** | ✅ Permitted |
| **Cost** | Free |

FastAPI is built on top of Pydantic. Every request and response model (`MatchRequest`, `MatchResponse`, etc.) is a Pydantic model.

---

### Infrastructure

#### Nginx

| | |
|---|---|
| **Role** | Web server inside the container. Serves `index.html` on `/`, proxies `/api/*` to FastAPI, handles CORS headers |
| **License** | BSD 2-Clause |
| **Commercial use** | ✅ Permitted |
| **Cost** | Free (open source version) |

The `nginx.conf` strips the `/api` prefix before forwarding requests to FastAPI. Also sets a 120-second proxy timeout to accommodate model inference time on slower hardware.

---

#### Supervisor

| | |
|---|---|
| **Role** | Process manager inside the container. Runs and monitors both Nginx and Uvicorn simultaneously |
| **License** | MIT |
| **Commercial use** | ✅ Permitted |
| **Cost** | Free |

Docker containers normally run one process. Supervisor is the standard solution for running multiple processes inside a single container. If either process crashes, Supervisor restarts it automatically.

---

### Frontend

#### Cairo (Google Fonts)

| | |
|---|---|
| **Role** | Arabic typeface used throughout the chat UI |
| **License** | SIL Open Font License |
| **Commercial use** | ✅ Permitted, embedding allowed |
| **Cost** | Free |
| **Loaded from** | Google Fonts CDN (`fonts.googleapis.com`) |

> **Note for air-gapped networks:** If the client network has no internet access, the font file must be self-hosted. Download the `.woff2` file once and serve it through Nginx. The UI will fall back to the system Arabic font if the CDN is unreachable.

---

### Embedding Model

#### paraphrase-multilingual-MiniLM-L12-v2

| | |
|---|---|
| **Role** | Converts Arabic text to 384-dimensional semantic vectors for similarity matching |
| **License** | Apache 2.0 |
| **Commercial use** | ✅ Explicitly permitted |
| **Cost** | Free to download, free to run, no usage limits |
| **Created by** | Microsoft Research |
| **Downloaded from** | Hugging Face Model Hub (first run only) |
| **Size on disk** | ~500MB |
| **Hardware** | CPU only — no GPU required |

Chosen specifically for strong Arabic language support among lightweight models that run on CPU. Supports 50+ languages and performs well on Arabic HR and legal terminology.

---

### Full Dependency Summary

| Component | Library / Tool | License | Commercial Use | Cost |
|---|---|---|---|---|
| API framework | FastAPI 0.115.0 | MIT | ✅ Yes | Free |
| Web server | Uvicorn 0.30.6 | BSD | ✅ Yes | Free |
| Embedding engine | Sentence Transformers 3.1.1 | Apache 2.0 | ✅ Yes | Free |
| Math engine | PyTorch 2.4.1+cpu | BSD | ✅ Yes | Free |
| Model loader | Transformers 4.44.2 | Apache 2.0 | ✅ Yes | Free |
| Vector math | NumPy 1.26.4 | BSD | ✅ Yes | Free |
| Data validation | Pydantic 2.9.2 | MIT | ✅ Yes | Free |
| Reverse proxy | Nginx | BSD 2-Clause | ✅ Yes | Free |
| Process manager | Supervisor | MIT | ✅ Yes | Free |
| Arabic font | Cairo (Google Fonts) | OFL | ✅ Yes | Free |
| Embedding model | MiniLM-L12-v2 | Apache 2.0 | ✅ Yes | Free |

> **All dependencies are free and open source. No external APIs are called at runtime. No per-request fees. No data leaves the client's network.**

---

## Deployment

### Requirements

| Resource | Minimum | Recommended |
|---|---|---|
| OS | Ubuntu 22.04 / RHEL 8+ | Ubuntu 22.04 LTS |
| CPU | 2 cores | 4 cores |
| RAM | 4 GB | 8 GB |
| Disk | 5 GB free | 10 GB free |
| Docker | 20.x+ | Latest stable |

### Install Docker (if not installed)

```bash
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER
newgrp docker
```

### First-time deployment

```bash
# Copy project to server
scp -r ./legal-chatbot user@YOUR_SERVER_IP:~/

# SSH into server
ssh user@YOUR_SERVER_IP
cd ~/legal-chatbot

# Build and start (first run downloads ~500MB model — takes 5-10 mins)
docker compose up -d --build

# Watch startup logs
docker compose logs -f
```

Wait for this line before testing:

```
uvicorn | INFO: Index built: 96 questions indexed.
```

### Verify it is running

```bash
curl http://localhost/api/health
```

Expected response:

```json
{
  "status": "healthy",
  "embedding_model": "paraphrase-multilingual-MiniLM-L12-v2",
  "total_questions": 96,
  "total_categories": 10
}
```

### Access points

| URL | Description |
|---|---|
| `http://YOUR_SERVER_IP/` | Chat UI |
| `http://YOUR_SERVER_IP/api/health` | Health check |
| `http://YOUR_SERVER_IP/api/docs` | Interactive API documentation |

### Day-to-day operations

```bash
# Stop the container
docker compose down

# Restart without rebuilding
docker compose restart

# Rebuild after editing qa_data.json or any code file
=======
## Container Architecture

```
Browser / .NET App
        │  HTTP :80
        ▼
┌───────────────────────────────┐
│        Docker Container       │
│                               │
│  Nginx :80                    │
│   GET  /          → index.html│
│   ANY  /api/*     → :8000     │
│                               │
│  FastAPI :8000 (internal)     │
│   /health                     │
│   /categories                 │
│   /match          (POST)      │
│   /match/top3     (POST)      │
│   /question/{id}              │
└──────────────┬────────────────┘
               │ HF_HOME
               ▼
        Docker Volume
        model-cache/
        (~500MB, downloaded once)
```

---

## Requirements

| Item   | Minimum        |
|--------|----------------|
| Docker | 20.x+          |
| RAM    | 4 GB           |
| Disk   | 3 GB free      |
| CPU    | 2 cores        |
| OS     | Any (Linux recommended for production) |

---

## Deployment (Docker)

### First time

```bash
# Copy project to VM
scp -r ./legal-chatbot user@YOUR_VM_IP:~/
ssh user@YOUR_VM_IP
cd ~/legal-chatbot

# Build and start
docker compose up -d --build
```

On first start, the container downloads the embedding model (~500MB).
This happens **once** — cached in a named volume, survives restarts and rebuilds.

### Watch startup logs

```bash
docker compose logs -f
```

You'll see model download progress, then:
```
uvicorn  | INFO: Application startup complete.
uvicorn  | INFO: Index built: 17 questions indexed.
```

### Access

| URL | What |
|-----|------|
| `http://YOUR_VM_IP/` | Chatbot frontend |
| `http://YOUR_VM_IP/api/health` | API health check |
| `http://YOUR_VM_IP/api/docs` | Swagger API docs |

---

## Day-to-Day Operations

```bash
# Stop
docker compose down

# Restart
docker compose restart

# Rebuild after code changes (model cache preserved)
>>>>>>> 2bfe614 (initial commit)
docker compose up -d --build

# View live logs
docker compose logs -f

<<<<<<< HEAD
# Check container status and port bindings
docker compose ps
```

### Firewall configuration

```bash
# Ubuntu / Debian
sudo ufw allow 80/tcp
sudo ufw enable

# RHEL / CentOS
sudo firewall-cmd --permanent --add-port=80/tcp
sudo firewall-cmd --reload
```

### Troubleshooting

**Port 80 already in use:**

```bash
# Find what is using port 80
sudo fuser -v 80/tcp

# Stop system Nginx or Apache if running
sudo systemctl stop nginx
sudo systemctl disable nginx

# Restart Docker networking
sudo systemctl restart docker

# Try again
docker compose up -d
```

**iptables error on startup:**

```bash
docker compose down
sudo systemctl restart docker
docker compose up -d
```

**No space left on device during build:**

```bash
# Clean all unused Docker data
docker system prune -a -f

# Verify free space (need at least 4GB)
df -h /
```

---

## API Reference

### GET /api/health

Returns service status and statistics.

**Response:**
```json
{
  "status": "healthy",
  "embedding_model": "paraphrase-multilingual-MiniLM-L12-v2",
  "total_questions": 96,
  "total_categories": 10
}
```

---

### GET /api/categories

Returns the full Q&A category tree. Call this once when the chatbot UI loads to populate the sidebar.

**Response:**
```json
{
  "categories": [
    {
      "id": "leaves",
      "label": "سياسة الإجازات",
      "icon": "📅",
      "questions": [
        {
          "id": "lv_001",
          "question": "ما هو رصيد الإجازة السنوية المستحق للموظف؟"
        }
      ]
    }
  ]
}
```

---

### GET /api/question/{id}

Returns the full answer for a specific question ID. Call this when a user clicks a predefined question.

**Example:** `GET /api/question/lv_001`

**Response:**
```json
{
  "id": "lv_001",
  "category_id": "leaves",
  "category_label": "سياسة الإجازات",
  "question": "ما هو رصيد الإجازة السنوية المستحق للموظف؟",
  "answer": "يستحق الموظف 21 يوم عمل إجازة سنوية في السنة الأولى من الخدمة..."
}
```

---

### POST /api/match

Maps free-text user input to the best matching predefined question.

**Request:**
```json
{
  "user_input": "كم أيام إجازتي السنوية؟",
  "threshold": 0.42
}
```

**Response — matched (score above threshold):**
```json
{
  "matched": true,
  "question_id": "lv_001",
  "question": "ما هو رصيد الإجازة السنوية المستحق للموظف؟",
  "answer": "يستحق الموظف 21 يوم عمل...",
  "category_id": "leaves",
  "category_label": "سياسة الإجازات",
  "confidence": 0.9134,
  "fallback_message": null
}
```

**Response — no match (score below threshold):**
```json
{
  "matched": false,
  "question_id": null,
  "question": null,
  "answer": null,
  "category_id": null,
  "category_label": null,
  "confidence": 0.3102,
  "fallback_message": "لم أجد سؤالاً مطابقاً. هل تقصد أحد الأسئلة التالية؟"
}
```

When `matched` is `false`, call `/api/match/top3` with the same input to get suggestion chips.

---

### POST /api/match/top3

Returns the 3 best matching questions regardless of threshold. Used to display suggestion chips when `/api/match` returns no confident result.

**Request:**
```json
{
  "user_input": "كم أيام إجازتي السنوية؟"
}
```

**Response:**
```json
{
  "suggestions": [
    {
      "question_id": "lv_001",
      "question": "ما هو رصيد الإجازة السنوية؟",
      "category_label": "سياسة الإجازات",
      "confidence": 0.87
    },
    {
      "question_id": "lv_002",
      "question": "متى يستحق الموظف الجديد الإجازة السنوية؟",
      "category_label": "سياسة الإجازات",
      "confidence": 0.71
    },
    {
      "question_id": "lv_003",
      "question": "ما هو الحد الأقصى لأيام الإجازة العارضة؟",
      "category_label": "سياسة الإجازات",
      "confidence": 0.64
    }
  ]
}
=======
# Health check
curl http://localhost/api/health
```

---

## Updating Q&A Content

Edit `api/qa_data.json`, then:

```bash
docker compose up -d --build
```

Model volume is preserved — no re-download.

---

## Firewall

```bash
sudo ufw allow 80/tcp
sudo ufw enable
>>>>>>> 2bfe614 (initial commit)
```

---

## .NET Integration

<<<<<<< HEAD
### Configuration

```json
// appsettings.json
{
  "HRChatbot": {
    "BaseUrl": "http://YOUR_SERVER_IP"
  }
}
```

### Register the service

```csharp
// Program.cs
builder.Services.AddHttpClient<HRChatbotService>(client => {
    client.BaseAddress = new Uri(builder.Configuration["HRChatbot:BaseUrl"]);
    client.Timeout = TimeSpan.FromSeconds(120);
});
```

### Service class

```csharp
public class HRChatbotService
{
    private readonly HttpClient _http;

    public HRChatbotService(HttpClient http)
    {
        _http = http;
    }

    // Load category tree — call once when chatbot window opens
    public async Task<CategoriesResponse> GetCategoriesAsync()
        => await _http.GetFromJsonAsync<CategoriesResponse>("/api/categories");

    // Get answer for predefined question — user clicked from sidebar
    public async Task<QuestionDetail> GetAnswerAsync(string questionId)
        => await _http.GetFromJsonAsync<QuestionDetail>($"/api/question/{questionId}");

    // Match free-text input to closest predefined question
    public async Task<MatchResponse> MatchAsync(string userInput)
    {
        var response = await _http.PostAsJsonAsync("/api/match",
            new { user_input = userInput, threshold = 0.42 });
        response.EnsureSuccessStatusCode();
        return await response.Content.ReadFromJsonAsync<MatchResponse>();
    }

    // Get top 3 suggestions when match confidence is low
    public async Task<SuggestionsResponse> GetSuggestionsAsync(string userInput)
    {
        var response = await _http.PostAsJsonAsync("/api/match/top3",
            new { user_input = userInput });
        response.EnsureSuccessStatusCode();
        return await response.Content.ReadFromJsonAsync<SuggestionsResponse>();
    }
}
```

### Usage in a controller

```csharp
[HttpPost("send")]
public async Task<IActionResult> SendMessage([FromBody] string userInput)
{
    var result = await _chatbot.MatchAsync(userInput);

    if (result.Matched)
        return Ok(new { answer = result.Answer, confidence = result.Confidence });

    // No confident match — return suggestions
    var suggestions = await _chatbot.GetSuggestionsAsync(userInput);
    return Ok(new { suggestions = suggestions.Suggestions });
}
=======
```csharp
var client = new HttpClient();
client.BaseAddress = new Uri("http://YOUR_VM_IP");

// Match free-text input
var response = await client.PostAsJsonAsync("/api/match", new {
    user_input = userText,
    threshold  = 0.45
});
var result = await response.Content.ReadFromJsonAsync<MatchResponse>();

if (result.Matched) {
    ShowAnswer(result.Question, result.Answer);
} else {
    // Call /api/match/top3 and show suggestion chips
}

// Load category tree on chatbot open
var cats = await client.GetFromJsonAsync<CategoriesResponse>("/api/categories");
>>>>>>> 2bfe614 (initial commit)
```

---

<<<<<<< HEAD
## Adding or Editing Questions

All questions live in `api/qa_data.json`. The structure:

```json
{
  "categories": [
    {
      "id": "unique_category_id",
      "label": "اسم الفئة بالعربية",
      "icon": "📋",
      "questions": [
        {
          "id": "unique_question_id",
          "question": "نص السؤال بالعربية؟",
          "answer": "نص الإجابة الكاملة بالعربية.",
          "keywords": ["كلمة", "مفتاحية"]
        }
      ]
    }
  ]
}
```

After editing, rebuild the container:

```bash
docker compose up -d --build
```

The model volume is preserved — no re-download needed. Build takes approximately 2 minutes.

> **Keywords** act as a fallback when the embedding model is unavailable. Including relevant keywords improves matching accuracy for short or ambiguous user inputs.
=======
## API Reference

### POST /api/match

**Request:**
```json
{ "user_input": "متى موعد الجلسة القادمة؟", "threshold": 0.45 }
```

**Matched response:**
```json
{
  "matched": true,
  "question_id": "cc_002",
  "question": "متى موعد الجلسة القادمة؟",
  "answer": "يمكن الاطلاع على موعد الجلسة...",
  "category_id": "court_cases",
  "category_label": "قضايا المحاكم",
  "confidence": 0.9341
}
```

**No match response:**
```json
{
  "matched": false,
  "confidence": 0.31,
  "fallback_message": "لم أجد سؤالاً مطابقاً. هل تقصد أحد الأسئلة التالية؟"
}
```

When `matched: false`, call `/api/match/top3` with the same input to get suggestions.
>>>>>>> 2bfe614 (initial commit)

---

## Confidence Threshold Tuning

<<<<<<< HEAD
The default matching threshold is `0.42`. Adjust based on real-world testing with your users:

| Threshold | Behavior |
|---|---|
| `0.30` | More matches returned — higher chance of incorrect match |
| `0.42` | Balanced — recommended default |
| `0.55` | Fewer matches, higher precision, more fallbacks to suggestions |
| `0.70` | Very strict — only near-exact matches returned |

To change the threshold, update the value in the `.NET` service call or in the frontend JavaScript (`threshold: 0.42`).

---

## Upgrading to Full AI Agent

This POC uses semantic matching against predefined answers. The next phase adds a generative AI model (Qwen 2.5 7B via Ollama) and a vector database (ChromaDB) to answer any question in natural language directly from the HR policy document.

### Additional hardware requirements

| Resource | Minimum | Recommended |
|---|---|---|
| RAM | 16 GB | 32 GB |
| GPU VRAM | None (slow, ~30s/response) | 16 GB NVIDIA (2–4s/response) |
| Additional disk | 10 GB | 20 GB |

### New components in Phase 2

| Component | Tool | Role |
|---|---|---|
| Language model | Qwen 2.5 7B via Ollama | Generates natural language answers in Arabic |
| Vector database | ChromaDB | Stores and searches HR document chunks |
| Document ingestion | Python script | Processes HR policy PDF into searchable chunks |
| New endpoint | `POST /api/chat` | Full RAG pipeline — retrieve relevant chunks then generate answer |

### What stays the same

The existing `/api/match`, `/api/categories`, and `/api/question` endpoints remain unchanged. The `.NET` integration requires no modifications to existing calls — only a new `/api/chat` endpoint is added alongside the current ones.

---

## License

This project is proprietary. All rights reserved.
=======
| Threshold | Behavior |
|-----------|----------|
| 0.35 | More matches, some may be incorrect |
| 0.45 | Balanced — recommended default |
| 0.60 | Fewer matches, higher precision |

---

## Phase 2 Upgrade Path (GPU + RAG)

When the client approves GPU hardware:
1. Add Ollama + ChromaDB services to `docker-compose.yml`
2. Swap embedding model for `nomic-embed-text` via Ollama
3. Add `/api/chat` endpoint with RAG pipeline
4. **Zero changes to .NET app** — same API contract
>>>>>>> 2bfe614 (initial commit)
