from typing import Literal
import httpx
from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import StreamingResponse
from pydantic import BaseModel, Field

from groq_service import generate_answer, generate_answer_stream

load_dotenv()

app = FastAPI(title="EMSI Connect AI API")

app.add_middleware(
    CORSMiddleware,
    allow_origin_regex=r"http://(localhost|127\.0\.0\.1)(:\d+)?",
    allow_methods=["GET", "POST"],
    allow_headers=["Content-Type"],
)


class ChatMessage(BaseModel):
    role: Literal["user", "assistant"]
    content: str = Field(min_length=1, max_length=8000)


class ChatRequest(BaseModel):
    messages: list[ChatMessage] = Field(min_length=1, max_length=30)


@app.get("/health")
def health():
    return {"status": "ok"}


@app.post("/chat")
async def chat(request: ChatRequest):
    try:
        messages = [message.model_dump() for message in request.messages]
        answer = await generate_answer(messages)
        return {"answer": answer}
    except ValueError as e:
        raise HTTPException(status_code=500, detail=str(e))
    except httpx.TimeoutException:
        raise HTTPException(
            status_code=504,
            detail="Temps de génération dépassé",
        )
    except httpx.ConnectError:
        raise HTTPException(
            status_code=503,
            detail="Service Groq indisponible",
        )
    except httpx.HTTPStatusError as e:
        raise HTTPException(
            status_code=502,
            detail=f"Erreur du service Groq ({e.response.status_code})",
        )
    except httpx.HTTPError:
        raise HTTPException(
            status_code=502,
            detail="Erreur du service Groq",
        )


@app.post("/chat/stream")
async def chat_stream(request: ChatRequest):
    messages = [message.model_dump() for message in request.messages]
    return StreamingResponse(
        generate_answer_stream(messages),
        media_type="application/x-ndjson",
    )
