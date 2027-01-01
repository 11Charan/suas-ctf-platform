
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.io.wavfile import write


MESSAGE = "SUASCTF{4ud10!}"

SAMPLE_RATE = 44100
FONT_SIZE = 55

MIN_FREQ = 500
MAX_FREQ = 8000

COLUMN_DURATION = 0.08


font_path = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"

font = ImageFont.truetype(font_path, FONT_SIZE)

dummy = Image.new("L", (1, 1))
draw = ImageDraw.Draw(dummy)

bbox = draw.textbbox((0, 0), MESSAGE, font=font)

text_width = bbox[2] - bbox[0]
text_height = bbox[3] - bbox[1]

W = text_width + 40
H = text_height + 40

img = Image.new("L", (W, H), 0)
draw = ImageDraw.Draw(img)

draw.text(
    (20 - bbox[0], 20 - bbox[1]),
    MESSAGE,
    fill=255,
    font=font
)

img.save("preview.png")

pixels = np.array(img, dtype=np.float32) / 255.0


samples_per_column = int(SAMPLE_RATE * COLUMN_DURATION)

t = np.arange(samples_per_column) / SAMPLE_RATE

audio = []

for x in range(W):

    column = pixels[:, x]

    signal = np.zeros(samples_per_column)

    for y in range(H):

        intensity = column[y]

        if intensity > 0.05:

            freq = MIN_FREQ + (
                (H - 1 - y) / (H - 1)
            ) * (MAX_FREQ - MIN_FREQ)

            signal += intensity * np.sin(
                2 * np.pi * freq * t
            )

    audio.extend(signal)


audio = np.array(audio, dtype=np.float32)

peak = np.max(np.abs(audio))

if peak > 0:
    audio = audio / peak * 0.9

audio_int16 = (audio * 32767).astype(np.int16)

write("mole_bgm.wav", SAMPLE_RATE, audio_int16)

