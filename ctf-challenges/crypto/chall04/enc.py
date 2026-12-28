from Crypto.Util.number import *
from libnum import invmod
from binascii import *
from SMP_Technologies import flag


while True:
	p = getPrime(512)
	q = p+10
	if isPrime(q):
		break
n = p*q
e = 65537
phi = (p-1)*(q-1)

d = invmod(e, phi)

m = bytes_to_long(flag.encode())
ciphertext = pow(m, e, n)
print("n:",n)
print("e:",e)
print("cipher:",hex(ciphertext))

