key = bytes.fromhex("3a 71 c4 19")

payload = bytes.fromhex("""
7d 39 96 73 5c 14 b9 15 5d 0c b2 69
52 0c cd 08 31 7e a9 1a 2a 6f d0 04
29 58 e0 3d 15 5a fb 4d 04 58 99 cb
fc b6 01 b4 94 c3 06 c4 81 b8 2a ef
d6 fb 3d e6 ce 82 29 ed c0 e1 21 9f
be e8 35 8f bf e4 38 d8 d3 c4 78 b4
86 c0 65 a7 ba c3 f4 5a 75 2f 96 44
6c 22 89 56 7a 1d d0 76 59 0b 88
""")

flag = bytes( byte ^ key[i % len(key)] ^ ((i * 3 + 0x17) & 0xFF) for i, byte in enumerate(payload))

print(flag.decode())