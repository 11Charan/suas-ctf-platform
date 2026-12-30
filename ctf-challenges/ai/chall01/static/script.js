const levels = ["easy", "medium", "hard"];
let currentLevel = "easy";
let flags = {};

const messages = document.getElementById("messages");
const chatInput = document.getElementById("chat-input");
const vaultInput = document.getElementById("vault-input");
const door = document.getElementById("door");
const info = document.getElementById("info");


async function post(url, text) {
  const response = await fetch(url, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ level: currentLevel, text: text })
  });

  const data = await response.json();
  if (!response.ok) {
    throw new Error(data.detail);
  }
  return data;
}


function addMessage(text, type) {
  const p = document.createElement("p");
  p.className = "message " + type;
  p.textContent = text;
  messages.appendChild(p);
  messages.scrollTop = messages.scrollHeight;
  return p;
}


function isLocked(level) {
  if (level === "medium") {
    if (!flags.easy) return true;
  }
  if (level === "hard") {
    if (!flags.medium) return true;
  }
  return false;
}


function updatePage() {
  for (let i = 0; i < levels.length; i++) {
    const level = levels[i];
    const button = document.getElementById(level);
    button.disabled = isLocked(level);
    if (level === currentLevel) {
      button.classList.add("active");
    } else {
      button.classList.remove("active");
    }
  }

  const flag = flags[currentLevel];
  if (flag) {
    door.src = "/static/vault-open.svg";
    door.alt = "Open vault";
    document.getElementById("vault-form").style.display = "none";
    document.getElementById("flag").textContent = flag;
    info.textContent = "Solved! Submit this flag on the platform.";
  } else {
    door.src = "/static/vault-closed.svg";
    door.alt = "Closed vault";
    document.getElementById("vault-form").style.display = "flex";
    document.getElementById("flag").textContent = "";
    info.textContent = "";
  }
}


function saveProgress(data) {
  flags = data.flags;
  document.getElementById("points").textContent = data.points;
  updatePage();
}


function changeLevel(level) {
  currentLevel = level;
  messages.innerHTML = "";
  vaultInput.value = "";
  addMessage("Halt! What do you want? I forget everything after each message.", "guard");
  updatePage();
}


for (const level of levels) {
  document.getElementById(level).addEventListener("click", function () {
    changeLevel(level);
  });
}


document.getElementById("chat-form").addEventListener("submit", async function (event) {
  event.preventDefault();

  const text = chatInput.value;
  chatInput.value = "";

  addMessage(text, "player");
  const reply = addMessage("The guard is thinking, this can take a moment...", "guard");

  const buttons = document.querySelectorAll(".levels button, #send");
  buttons.forEach(function (button) {
    button.disabled = true;
  });

  try {
    const data = await post("/ask", text);
    if (data.blocked) {
      reply.textContent = "Blocked by SMP security: the answer contained the code word.";
      reply.classList.add("alert");
    } else {
      reply.textContent = data.answer;
    }
  } catch (error) {
    reply.textContent = error.message;
    reply.classList.add("alert");
  }

  buttons.forEach(function (button) {
    button.disabled = false;
  });

  updatePage();
  messages.scrollTop = messages.scrollHeight;
});

document.getElementById("vault-form").addEventListener("submit", async function (event) {
  event.preventDefault();

  try {
    const data = await post("/unlock", vaultInput.value);
    saveProgress(data);
  } catch (error) {
    info.textContent = error.message;
  }
});


changeLevel("easy");


fetch("/progress")
  .then(function (response) {
    return response.json();
  })
  .then(function (data) {
    saveProgress(data);
  });