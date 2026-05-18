from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from typing import Optional
import json
import numpy as np
import os
import logging

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# ── Load Q&A data ──────────────────────────────────────────────────────────────
DATA_PATH = os.path.join(os.path.dirname(__file__), "qa_data.json")
with open(DATA_PATH, "r", encoding="utf-8") as f:
    QA_DATA = json.load(f)

# ── Load embedding model ───────────────────────────────────────────────────────
try:
    from sentence_transformers import SentenceTransformer
    logger.info("Loading embedding model...")
    # This model supports Arabic well and is lightweight (~500MB)
    MODEL = SentenceTransformer("sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2")
    logger.info("Model loaded successfully.")
    USE_EMBEDDINGS = True
except Exception as e:
    logger.warning(f"Could not load embedding model: {e}. Falling back to keyword matching.")
    MODEL = None
    USE_EMBEDDINGS = False

# ── Pre-compute embeddings for all questions ───────────────────────────────────
QUESTION_INDEX = []  # list of {id, category_id, question, answer, embedding}

def build_index():
    for category in QA_DATA["categories"]:
        for q in category["questions"]:
            entry = {
                "id": q["id"],
                "category_id": category["id"],
                "category_label": category["label"],
                "question": q["question"],
                "answer": q["answer"],
                "keywords": q.get("keywords", [])
            }
            if USE_EMBEDDINGS:
                # Embed the question text (Arabic)
                entry["embedding"] = MODEL.encode(q["question"], normalize_embeddings=True)
            QUESTION_INDEX.append(entry)
    logger.info(f"Index built: {len(QUESTION_INDEX)} questions indexed.")

build_index()

# ── Similarity helpers ─────────────────────────────────────────────────────────
def cosine_similarity(a, b):
    return float(np.dot(a, b))  # vectors are already normalized

def keyword_score(user_input: str, keywords: list[str]) -> float:
    """Simple keyword overlap score as fallback."""
    user_words = set(user_input.split())
    if not keywords:
        return 0.0
    matches = sum(1 for kw in keywords if kw in user_input)
    return matches / len(keywords)

def find_best_match(user_input: str, top_k: int = 1):
    """Find best matching question using embeddings or keyword fallback."""
    results = []

    if USE_EMBEDDINGS:
        user_embedding = MODEL.encode(user_input, normalize_embeddings=True)
        for entry in QUESTION_INDEX:
            score = cosine_similarity(user_embedding, entry["embedding"])
            results.append((score, entry))
    else:
        for entry in QUESTION_INDEX:
            score = keyword_score(user_input, entry["keywords"])
            results.append((score, entry))

    results.sort(key=lambda x: x[0], reverse=True)
    return results[:top_k]

# ── FastAPI app ────────────────────────────────────────────────────────────────
app = FastAPI(
    title="Legal Chatbot API",
    description="Predefined Q&A chatbot for legal case management system",
    version="1.0.0"
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Restrict in production to your .NET app's origin
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ── Request/Response models ────────────────────────────────────────────────────
class MatchRequest(BaseModel):
    user_input: str
    threshold: float = 0.45  # Minimum confidence score to return a match

class MatchResponse(BaseModel):
    matched: bool
    question_id: Optional[str]
    question: Optional[str]
    answer: Optional[str]
    category_id: Optional[str]
    category_label: Optional[str]
    confidence: float
    fallback_message: Optional[str]

class CategoriesResponse(BaseModel):
    categories: list

class QuestionsByCategory(BaseModel):
    category_id: str
    category_label: str
    questions: list

# ── Endpoints ─────────────────────────────────────────────────────────────────

@app.get("/")
def root():
    return {"status": "online", "service": "Legal Chatbot API", "version": "1.0.0"}

@app.get("/health")
def health():
    return {
        "status": "healthy",
        "embedding_model": "paraphrase-multilingual-MiniLM-L12-v2" if USE_EMBEDDINGS else "keyword-fallback",
        "total_questions": len(QUESTION_INDEX),
        "total_categories": len(QA_DATA["categories"])
    }

@app.get("/categories")
def get_categories():
    """Return all categories with their questions (for building the UI tree)."""
    result = []
    for cat in QA_DATA["categories"]:
        result.append({
            "id": cat["id"],
            "label": cat["label"],
            "icon": cat.get("icon", ""),
            "questions": [
                {"id": q["id"], "question": q["question"]}
                for q in cat["questions"]
            ]
        })
    return {"categories": result}

@app.get("/question/{question_id}")
def get_question(question_id: str):
    """Return full details for a specific question by ID."""
    for entry in QUESTION_INDEX:
        if entry["id"] == question_id:
            return {
                "id": entry["id"],
                "category_id": entry["category_id"],
                "category_label": entry["category_label"],
                "question": entry["question"],
                "answer": entry["answer"]
            }
    raise HTTPException(status_code=404, detail="Question not found")

@app.post("/match", response_model=MatchResponse)
def match_question(request: MatchRequest):
    """
    Core endpoint: takes free-text Arabic user input and returns
    the best matching predefined question and answer.
    """
    if not request.user_input.strip():
        raise HTTPException(status_code=400, detail="user_input cannot be empty")

    matches = find_best_match(request.user_input, top_k=1)

    if not matches:
        return MatchResponse(
            matched=False,
            question_id=None,
            question=None,
            answer=None,
            category_id=None,
            category_label=None,
            confidence=0.0,
            fallback_message="لم أتمكن من فهم سؤالك. يرجى اختيار أحد الأسئلة من القائمة أدناه."
        )

    score, best = matches[0]

    if score < request.threshold:
        return MatchResponse(
            matched=False,
            question_id=None,
            question=None,
            answer=None,
            category_id=None,
            category_label=None,
            confidence=round(score, 4),
            fallback_message="لم أجد سؤالاً مطابقاً بدقة كافية. هل تقصد أحد الأسئلة التالية؟"
        )

    return MatchResponse(
        matched=True,
        question_id=best["id"],
        question=best["question"],
        answer=best["answer"],
        category_id=best["category_id"],
        category_label=best["category_label"],
        confidence=round(score, 4),
        fallback_message=None
    )

@app.post("/match/top3")
def match_top3(request: MatchRequest):
    """Return top 3 matches — useful when confidence is low to show suggestions."""
    if not request.user_input.strip():
        raise HTTPException(status_code=400, detail="user_input cannot be empty")

    matches = find_best_match(request.user_input, top_k=3)
    results = []
    for score, entry in matches:
        results.append({
            "question_id": entry["id"],
            "question": entry["question"],
            "category_label": entry["category_label"],
            "confidence": round(score, 4)
        })
    return {"suggestions": results}
