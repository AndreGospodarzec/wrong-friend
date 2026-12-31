# Second batch: things that lie on the shelves, and the food court seats. Same rules as build_shop.py.
# These stand on their zero point. The game stretches them to the size of the box they replace.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_shop as S
from build_shop import *
FACE = [(0, -0.62), (-0.42, -0.30), (-0.60, 0.20), (-0.62, 0.72), (-0.28, 0.52), (0, 0.48), (0.28, 0.52), (0.62, 0.72), (0.60, 0.20), (0.42, -0.30)][::-1]
def plate(at, size, mat): return cbox(at, size, mat, 0)
# 1.3 wide, 1.5 high, 0.7 deep
def sleeves(cover):
    p = []
    for i, (mat, y, lean) in enumerate((("Main", -0.29, -4), ("White", -0.18, -2), ("Dark", -0.07, 1), ("Main", 0.05, 3), ("White", 0.16, 4), ("Main", 0.27, 5))):
        p += turned([cbox((0, 0, 0.70-0.02*(i % 3)), (1.26-0.05*(i % 2), 0.075, 1.40-0.05*(i % 3)), mat, 0.012, 1)], (0.02*(i % 2), y, 0), (lean, 0, 0))
    return p + turned(cover, (0, -0.335, 0.70), (-4, 0, 0))
def records_a():      # the disc peeps out at the top
    return sleeves([disc((0, 0, 0), 0.50, 0.02, "Dark", 20), disc((0, -0.012, 0), 0.20, 0.02, "Gold", 14), plate((0, -0.005, -0.60), (1.0, 0.015, 0.07), "White")]) + turned([disc((0, 0, 0), 0.60, 0.03, "Dark", 20)], (0.05, -0.235, 0.88), (-3, 0, 0))
def records_b():      # the mask on the cover
    return sleeves(turned([slab(curve(FACE, 1), 0.02, "White", 0, 0)]+grin((0, 0, 0.06), 1.0, "Dark", -0.012, 0.008), (0, 0, 0.0), size=0.78)+[plate((0, -0.005, 0.60), (1.1, 0.015, 0.06), "Gold")])
def records_c():      # sunrise stripes
    return sleeves([plate((0, 0, -0.45+0.15*i), (1.08, 0.02, 0.075), ("Gold", "White")[i % 2]) for i in range(4)]+[slab([(0.42*cos(pi*i/10), 0.10+0.42*sin(pi*i/10)) for i in range(11)][::-1], 0.02, "Gold", 0, 0)])
# 1.5 wide, 1.4 high, 0.8 deep, with a toy behind the window
def toybox():
    p = [cbox((0, 0.03, 0.70), (1.46, 0.70, 1.40), "Main", 0.03, 1), cbox((0, -0.335, 0.62), (1.14, 0.05, 0.84), "White", 0.02, 1), cbox((0, -0.352, 0.62), (1.00, 0.04, 0.70), "Dark", 0)]
    p += [cbox((0, -0.335, 1.22), (1.30, 0.05, 0.18), "Gold", 0.02, 1), cbox((-0.22, -0.375, 0.42), (0.26, 0.04, 0.26), "Cyanlight", 0.02, 1), disc((0.12, -0.375, 0.46), 0.17, 0.04, "Pinklight", 12), slab([(0.20, 0.62), (0.46, 0.62), (0.33, 0.86)][::-1], 0.04, "Gold", -0.375, 0), disc((-0.20, -0.375, 0.76), 0.11, 0.04, "White", 10)]
    return p
def toycube(): return toyblock(1)   # for the shelves: only the front is worked out
def toyblock(sides=4):       # 0.75 each way; a raised frame and a sign on four sides
    h = 0.375; p = [cbox((0, 0, h), (0.70, 0.70, 0.70), "Main", 0.05, 1)]
    for k in range(sides):
        side = [cbox((0, -0.355, z), (0.60, 0.03, 0.06), "White", 0) for z in (-0.27, 0.27)]+[cbox((x, -0.355, 0), (0.06, 0.03, 0.48), "White", 0) for x in (-0.27, 0.27)]
        side += grin((0, 0, 0.0), 0.44, "White", -0.355, 0.012) if k % 2 == 0 else [slab([(0.17*(1 if i % 2 == 0 else 0.45)*sin(pi*i/5), 0.17*(1 if i % 2 == 0 else 0.45)*cos(pi*i/5)) for i in range(10)], 0.03, "White", -0.355, 0)]
        p += turned(side, (0, 0, h), (0, 0, 90*k))
    return p
def carton():         # 1.7 wide, 1.3 high, 0.8 deep
    p = [cbox((0, 0, 0.62), (1.66, 0.76, 1.24), "Main", 0.025, 1)]
    for k in (-1, 1): p += turned([cbox((0, 0, 0), (1.62, 0.36, 0.03), "Main", 0)], (0, k*0.19, 1.265), (k*-5, 0, 0))
    p += [cbox((0, 0, 1.29), (0.20, 0.72, 0.015), "Gold", 0), cbox((0, -0.386, 1.10), (0.20, 0.015, 0.30), "Gold", 0), cbox((0, 0.386, 1.10), (0.20, 0.015, 0.30), "Gold", 0)]
    p += [slab([(x-0.07, 0.10), (x-0.07, 0.24), (x-0.12, 0.24), (x, 0.37), (x+0.12, 0.24), (x+0.07, 0.24), (x+0.07, 0.10)][::-1], 0.012, "Dark", -0.386, 0) for x in (0.46, 0.68)]
    return p
def suitcase():       # 1.52 wide, 1.04 high, 0.52 deep
    p = [cbox((0, 0, 0.53), (1.50, 0.46, 0.96), "Main", 0.10, 2), cbox((0, 0, 0.53), (1.515, 0.035, 0.975), "Dark", 0.0)]
    p += [cbox((x, 0, 0.53), (0.13, 0.49, 0.985), "Wood", 0.02, 1) for x in (-0.44, 0.44)] + [cbox((x, -0.25, 0.70), (0.17, 0.03, 0.12), "Gold", 0) for x in (-0.44, 0.44)]
    p += [tube([(-0.2, 0, 1.0), (-0.17, 0, 1.12), (0.17, 0, 1.12), (0.2, 0, 1.0)], 0.035, M["Dark"], 6)] + [ball((x, y, z), (0.17, 0.17, 0.17), M["Gold"], 1) for x in (-0.70, 0.70) for y in (-0.18, 0.18) for z in (0.09, 0.97)]
    return p + [disc((-0.05, -0.236, 0.42), 0.15, 0.015, "White", 12)] + turned(grin((0, 0, 0), 0.24, "Dark", 0, 0.004), (-0.05, -0.249, 0.44))
def booth():          # 8 wide, 1.6 high, 1.7 deep
    p = [cbox((0, 0, 0.50), (7.6, 1.36, 0.80), "Dark", 0.06, 1), cbox((0, 0, 0.92), (7.96, 1.66, 0.12), "Gold", 0.04, 1)]
    for i in range(4): p.append(cbox((-2.97+1.98*i, 0, 1.24), (1.95, 1.64, 0.56), "Main", 0.16, 3))
    return p + [cbox((0, k*0.69, 0.18), (7.4, 0.04, 0.08), "Pinklight", 0) for k in (-1, 1)]
def teddy():
    def soft(at, size, mat, sub=2, rot=(0, 0, 0)): return ball(at, size, M[mat], sub, rot)
    p = [soft((0, 0, 0.45), (0.86, 0.74, 0.90), "Main", 3), soft((0, 0, 1.13), (0.78, 0.70, 0.72), "Main", 3), soft((0, -0.25, 0.46), (0.56, 0.34, 0.60), "Cream"), soft((0, -0.32, 1.04), (0.34, 0.22, 0.26), "Cream")]
    for k in (-1, 1):
        p += [soft((k*0.31, 0.02, 1.43), (0.28, 0.18, 0.28), "Main"), soft((k*0.31, -0.055, 1.43), (0.16, 0.08, 0.16), "Cream", 1), soft((k*0.42, -0.14, 0.62), (0.26, 0.30, 0.46), "Main", 2, (30, k*-30, 0)), soft((k*0.29, -0.30, 0.17), (0.32, 0.44, 0.32), "Main"), soft((k*0.29, -0.49, 0.18), (0.20, 0.08, 0.20), "Cream", 1), soft((k*0.16, -0.325, 1.21), (0.085, 0.06, 0.10), "Black", 1), soft((k*0.12, -0.38, 0.80), (0.24, 0.10, 0.17), "Bow", 1, (0, k*18, 0))]
    return p + [soft((0, -0.425, 1.10), (0.12, 0.07, 0.085), "Black", 1), soft((0, -0.41, 0.80), (0.09, 0.09, 0.09), "Bow", 1)]
S.PALETTE["Bow"] = ((206, 39, 144), 0.4, 0, 0)
S.main(dict(RecordsA=records_a, RecordsB=records_b, RecordsC=records_c, Toybox=toybox, Toyblock=toyblock, Toycube=toycube, Carton=carton, Suitcase=suitcase, Booth=booth, Plush=teddy), "Shelf pieces", "Parts 2.luau")
