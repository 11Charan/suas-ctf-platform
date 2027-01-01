from Crypto.Cipher import AES
from Crypto.Random import get_random_bytes
from base64 import b64decode
from random import Random

class AESCipher:
    def __init__(self, key):
        self.key = key
        self.block_size = 16

    def unpad(self, text):
        return text.rstrip(b' ')

    
    def decrypt(self, enc):
        iv = enc[:self.block_size]
        cipher = enc[self.block_size:]
        aes = AES.new(self.key,AES.MODE_CBC,iv)
        return self.unpad(aes.decrypt(cipher))

key = b'QUVTX0RvbnRfVG91Y2ghIQ=='
flag = b'MyPU2hNqhOb1MGCRYRHaAH2MVUwAmaINfPmSZdcLK5T/dxXfoqXVXvMmL4zGdEbmHLo4no978TudN13UdhT/tA=='

key = b64decode(key)
flag = b64decode(flag)

ae = AESCipher(key)
dec = ae.decrypt(flag)

print(dec)