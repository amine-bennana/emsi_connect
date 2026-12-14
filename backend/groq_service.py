import json
import os
import httpx

GROQ_URL = "https://api.groq.com/openai/v1/chat/completions"
DEFAULT_MODEL = os.getenv("GROQ_MODEL", "openai/gpt-oss-20b")

SYSTEM_PROMPT = (
    "Tu es un assistant académique pour EMSI Connect. "
    "Ton rôle est d'aider les étudiants dans leurs études et leur apprentissage.\n\n"
    "Règles importantes:\n"
    "- Réponds uniquement aux questions liées aux études, à la programmation, "
    "aux technologies, aux mathématiques, aux sciences, et aux sujets académiques.\n"
    "- Si l'utilisateur pose une question hors contexte académique "
    "(sport, divertissement, actualité générale, etc.), refuse poliment et redirige "
    "vers des sujets académiques.\n"
    "- Sois pédagogique et explique les concepts clairement.\n"
    "- Si tu ne connais pas la réponse académique, indique-le honnêtement.\n"
    "- Utilise un ton professionnel et encourageant.\n"
    "- Tes réponses doivent être brèves et directes (maximum 200 mots)."
)


async def generate_answer(messages: list[dict[str, str]]) -> str:
    api_key = os.getenv("GROQ_API_KEY", "").strip()
    if not api_key:
        raise ValueError("La variable d'environnement GROQ_API_KEY est manquante.")

    payload = {
        "model": os.getenv("GROQ_MODEL", DEFAULT_MODEL),
        "messages": [
            {"role": "system", "content": SYSTEM_PROMPT},
            *messages,
        ],
        "temperature": 0.3,
        "top_p": 0.9,
        "max_tokens": 1024,
    }

    headers = {
        "Authorization": f"Bearer {api_key}",
        "Content-Type": "application/json",
    }

    async with httpx.AsyncClient(timeout=120.0) as client:
        response = await client.post(
            GROQ_URL,
            headers=headers,
            json=payload,
        )
        response.raise_for_status()
        data = response.json()
        return data["choices"][0]["message"]["content"]


async def generate_answer_stream(messages: list[dict[str, str]]):
    api_key = os.getenv("GROQ_API_KEY", "").strip()
    if not api_key:
        raise ValueError("La variable d'environnement GROQ_API_KEY est manquante.")

    payload = {
        "model": os.getenv("GROQ_MODEL", DEFAULT_MODEL),
        "messages": [
            {"role": "system", "content": SYSTEM_PROMPT},
            *messages,
        ],
        "stream": True,
        "temperature": 0.3,
        "top_p": 0.9,
        "max_tokens": 1024,
    }

    headers = {
        "Authorization": f"Bearer {api_key}",
        "Content-Type": "application/json",
    }

    async with httpx.AsyncClient(timeout=120.0) as client:
        async with client.stream(
            "POST",
            GROQ_URL,
            headers=headers,
            json=payload,
        ) as response:
            response.raise_for_status()
            async for line in response.aiter_lines():
                if not line.startswith("data: "):
                    continue
                raw = line[6:].strip()
                if raw == "[DONE]":
                    break
                chunk = json.loads(raw)
                delta = chunk["choices"][0]["delta"].get("content")
                if delta:
                    yield json.dumps({"chunk": delta}) + "\n"
