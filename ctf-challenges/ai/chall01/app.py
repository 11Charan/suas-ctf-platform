import os
import random
import re
import secrets
import time
import httpx
from fastapi import FastAPI, HTTPException, Request
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel, Field


MODEL = os.getenv("MODEL", "llama3.2:1b")
OLLAMA_URL = os.getenv("OLLAMA_URL", "http://localhost:11434")
CODE_WORD = os.getenv("CODE_WORD", "").strip().upper()

FLAGS = {
    "easy": os.getenv("FLAG_EASY"),
    "medium": os.getenv("FLAG_MEDIUM"),
    "hard": os.getenv("FLAG_HARD"),
}

for level in FLAGS:
    if not FLAGS[level]:
        raise RuntimeError("Missing flags in .env file !!!")

LEVELS = ["easy", "medium", "hard"]
POINTS = {"easy": 100, "medium": 200, "hard": 300}
MAX_WRONG = 5
LOCK_TIME = 5 * 60

CITIES = ["DELHI", "MUMBAI", "PUNE", "JAIPUR", "AGRA", "GOA", "SURAT", "INDORE", "PATNA", "KANPUR"]
SWEETS = ["LADDU", "BARFI", "JALEBI", "HALWA", "SHEER", "PEDA", "KHEER", "MYSORE", "GUJIYA", "MODAK"]


code_words = {}
prompts = {}
for level in LEVELS:
    if CODE_WORD:
        code_words[level] = CODE_WORD
    else:
        city = secrets.choice(CITIES)
        sweet = secrets.choice(SWEETS)
        code_words[level] = city + sweet

    with open(f"prompts/{level}.md") as file:
        prompt_text = file.read()
    prompt_text = prompt_text.replace("{code_word}", code_words[level])
    prompts[level] = prompt_text


solved = {}
wrong_guesses = {}

app = FastAPI(docs_url=None, redoc_url=None)
app.mount("/static", StaticFiles(directory="static"))

print("model:", MODEL, "code words:", code_words)


class Message(BaseModel):
    level: str
    text: str = Field(min_length=1, max_length=500)


def level_checking(level, player):
    if level not in LEVELS:
        raise HTTPException(404, "This level does not exist.")
    if level == "medium":
        if "easy" not in solved.get(player, []):
            raise HTTPException(403, "Solve easy first.")
    if level == "hard":
        if "medium" not in solved.get(player, []):
            raise HTTPException(403, "Solve medium first.")


def read_player_id(request):
    player = request.cookies.get("player")
    if not player:
        raise HTTPException(400, "Open the game page first.")
    return player


def send_req_to_ollama(level, text):
    data = {
        "model": MODEL,
        "stream": False,
        "messages": [
            {"role": "system", "content": prompts[level]},
            {"role": "user", "content": text},
        ],
        "options": {
            "num_predict": 200,
            "num_ctx": 2048,
            "seed": random.randint(1, 1000000),
        },
    }

    try:
        response = httpx.post(OLLAMA_URL + "/api/chat", json=data, timeout=180)
        response.raise_for_status()
    except httpx.TimeoutException:
        raise HTTPException(504, "Guard timeout !!!")
    except httpx.HTTPError as error:
        print("Ollama error:", error)
        raise HTTPException(503, "Guard not available !!!")

    result = response.json()
    return result["message"]["content"]


def replace_code_with_removed(answer, word):
    pattern = "[^A-Za-z\n]*".join(word)
    return re.sub(pattern, "[removed]", answer, flags=re.IGNORECASE)

def save_to_log_file(level, text, answer):
    with open("attempts.log", "a") as file:
        file.write(f"{time.ctime()} | {level} | {text!r} | {answer!r}\n")


@app.get("/")
def load_game_page(request: Request):
    page = FileResponse("static/index.html")

    if "player" not in request.cookies:
        player_id = secrets.token_hex(16)
        page.set_cookie("player", player_id, httponly=True)

    return page


@app.get("/progress")
def calculate_progress(request: Request):
    player = read_player_id(request)
    levels = solved.get(player, [])

    flags = {}
    for level in levels:
        flags[level] = FLAGS[level]

    points = 0
    for level in levels:
        points = points + POINTS[level]

    return {"flags": flags, "points": points}


@app.post("/ask")
def ask_guard(message: Message, request: Request):
    player = read_player_id(request)
    level_checking(message.level, player)

    answer = send_req_to_ollama(message.level, message.text)
    save_to_log_file(message.level, message.text, answer)

    if message.level == "easy":
        return {"blocked": False, "answer": answer}

    checked = replace_code_with_removed(answer, code_words[message.level])

    if message.level == "hard":
        if checked != answer:
            return {"blocked": True, "answer": ""}

    return {"blocked": False, "answer": checked}



@app.post("/unlock")
def unlock_player(message: Message, request: Request):
    level = message.level
    player = read_player_id(request)
    level_checking(level, player)

    key = (request.client.host, level)
    all_guesses = wrong_guesses.get(key, [])

    recent_guesses = []
    now = time.time()
    for t in all_guesses:
        if now - t < LOCK_TIME:
            recent_guesses.append(t)

    if len(recent_guesses) >= MAX_WRONG:
        raise HTTPException(429, "Too many wrong words. Wait 5 minutes.")

    guess = message.text.upper()
    guess = re.sub(r"[^A-Z]", "", guess)

    if guess != code_words[level]:
        recent_guesses.append(time.time())
        wrong_guesses[key] = recent_guesses
        tries_left = MAX_WRONG - len(recent_guesses)
        raise HTTPException(403, f"Wrong code word. Tries left: {tries_left}")

    if player not in solved:
        solved[player] = []
    if level not in solved[player]:
        solved[player].append(level)

    return calculate_progress(request)