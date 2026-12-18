import random
def generateotp():
    otp=''
    cap_l=[chr(i) for i in range(ord('A'),ord('z')+1)]
    sma_l=[chr(i) for i in range(ord('a'),ord('z')+1)]
    for i in range(2):
        otp=otp+random.choice(cap_l)+str(random.randint(0,9))+random.choice(sma_l)
    return otp
