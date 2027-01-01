from Crypto.Cipher import AES
from Crypto.Random import get_random_bytes
from base64 import b64encode
from random import Random

class AESCipher:
    def __init__(self, key):
        self.key = key
        self.block_size = 16

    def pad(self,text):
        itera = (self.block_size - len(text) % self.block_size) % self.block_size
        return text + (b' ' * itera)

    
    
    def encrypt(self, raw):
        raw = self.pad(raw)
        iv = get_random_bytes(AES.block_size)
        cipher = AES.new(self.key, AES.MODE_CBC, iv)
        return b64encode(iv + cipher.encrypt(raw)) 

    
key = b'AES_Dont_Touch!!'
aes = AESCipher(key)
text = b'SUASCTF{AE5_1n_TH15_Ec0N0mY?????}'
print(b64encode(key))
print(aes.encrypt(text))