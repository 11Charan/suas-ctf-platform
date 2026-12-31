from Crypto.Cipher import DES
from base64 import b64decode

key = b'TGljaHRfMTA='

bc = b'xrQgpqZaIA9PbMAvzNeEM+c+hUwXgE5GDDVkKmQhRFIrBfV4RKAnGQ=='

enc = b64decode(bc)
ke = b64decode(key)

des = DES.new(ke, DES.MODE_ECB)

decrypted = des.decrypt(enc)

flag = decrypted.rstrip(b' ')

print(flag.decode())