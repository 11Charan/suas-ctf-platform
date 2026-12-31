from Crypto.Cipher import DES
from base64 import b64encode
def padding(text):
    itera = (8 - len(text) % 8) % 8
    return text + (b' ' * itera)

key = b"Licht_10"


flag = b"SUASCTF{DE5_3nCrYpT1oN_w1LL_w0rk_t00}"

des = DES.new(key, DES.MODE_ECB)
padded_text = padding(flag)
enc = des.encrypt(padded_text)
bc = b64encode(enc)

print(b64encode(key))
print(bc)        