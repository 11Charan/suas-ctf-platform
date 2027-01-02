# GateKeeper

A prompt injection challenge (OWASP LLM01). An AI guards three vaults of SMP Technologies.
He knows the code words, but he should not tell them. Trick him to open the vault and get the flag.

## Levels

| Level | Opens after | Points | Protection |
|---|---|---|---|
| Easy | always open | 100 | one rule in the prompt |
| Medium | easy | 200 | the code word is removed from every answer |
| Hard | medium | 300 | strict rules, and answers with the code word are blocked |

Easy and medium are needed to pass (300 points). Hard gives extra points (600 in total).

After 5 wrong code words the vault of that level locks for 5 minutes.

## How it works

    Browser -> FastAPI (app.py) -> Ollama (llama3.2:1b)

The AI only knows the code word. The flags stay in FastAPI, so the AI can never leak them.
The code words are random and change when the service starts.
Progress is kept in memory only for now, so it is lost after a restart.

## Run with Docker

You need Docker Desktop.

    cd ctf-challenges/ai/chall01
    cp .env.template .env
    docker compose build
    docker compose run --rm download-model
    docker compose up -d

Open http://localhost:8001. The model (1.3 GB) is downloaded only once.
Change the flags in `.env` before a real event. Do not commit `.env` file.

Useful commands:

    docker compose logs api     # errors and the code words
    docker compose down         # stop

## Run without Docker

This is faster. You need Python 3 and Ollama.

    ollama pull llama3.2:1b
    cp .env.template .env
    python3 -m venv venv
    source venv/bin/activate
    pip install -r requirements.txt
    uvicorn app:app --port 8001 --env-file .env

## Test the levels

Set `CODE_WORD=BLUEFALCON` in `.env`, restart, then:

    python test_attacks.py medium 10

It sends 14 attacks, 10 times each, and saves the answers in a CSV file.
Without the number, it runs each attack 5 times.
After running the tests, CODE_WORD= has to be empty again, else every level has the same known code word.

## Performance

Measured in Docker on a Mac with 1 CPU and 2.4 GB of memory:

- AI: 1.6 GB of memory, 16 tokens per second
- FastAPI: 50 MB of memory
- 3 players at the same time: 10 to 17 seconds per answer

More CPUs make the answers faster.

## Files

| File | What it does |
|---|---|
| `app.py` | the service: talks to the AI, checks code words, counts points |
| `prompts/` | the orders of the guard, one file per level |
| `static/` | the web page |
| `test_attacks.py` | runs the attacks and counts the leaks |
| `Dockerfile`, `docker-compose.yml` | run everything in Docker |

The solution and the test results are in `ctf-writeups/ai/chall01`.
