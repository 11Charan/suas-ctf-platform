from Crypto.Util.number import *
from libnum import invmod
from binascii import *

p = getPrime(512)
q = getPrime(512)

n = p*q
e = 65537
phi = (p-1) * (q-1)
d = invmod(e,phi)
flag= "SUASCTF{RSA_V4ULT_0!_G035_D0WN!!}"

m = bytes_to_long(flag.encode())
cipher = pow(m,e,n)

print("p:",p)
print("q:",q)
print("n:",n)
print("e:",e)
print("cipher:",hex(cipher))
