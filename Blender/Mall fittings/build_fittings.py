# Third batch: doors, shop badges, vending machines, information stand and the weak spots in the shops.
# Same rules as "Shop pieces/build_shop.py". Every piece stands on its zero point, front = -y.
import sys, os; HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.dirname(HERE)+"/Shop pieces")
import build_shop as S
from build_shop import *
HERE = S.HERE = os.path.dirname(os.path.abspath(__file__))
for n, c, r in (("Orange", (255, 140, 60), .5), ("Purple", (112, 82, 214), .5), ("Teal", (44, 150, 184), .5), ("Pink", (226, 60, 160), .5), ("Leafdark", (38, 116, 70), .7), ("Frost", (225, 240, 255), .3), ("Glass", (150, 200, 235), .1)): S.PALETTE[n] = (c, r, 0, 0)
S.PALETTE["Mainlight"] = ((255, 160, 60), .4, 0, 3)     # the glow that takes the colour of the shop
def mats():
    old()
    b = M["Glass"].node_tree.nodes["Principled BSDF"]; b.inputs["Alpha"].default_value = .18      # see-through in the pictures; the game sets its own glass
old = S.mats; S.mats = mats
def lathe(profile, mat, *a, **k):       # a loose band gets a back, so that it is seen from outside for sure
    if profile[0][0] > 0 and profile[-1][0] > 0: profile = profile+[(profile[-1][0]-.03, profile[-1][1]), (profile[0][0]-.03, profile[0][1]), profile[0]]
    return kit.lathe(profile, mat, *a, **k)
FACE = [(0, -0.62), (-0.42, -0.30), (-0.60, 0.20), (-0.62, 0.72), (-0.28, 0.52), (0, 0.48), (0.28, 0.52), (0.62, 0.72), (0.60, 0.20), (0.42, -0.30)][::-1]
def B(x, y, z, w, d, h, mat, bevel=0.0, seg=1, rot=(0, 0, 0)): return cbox((x, y, z), (w, d, h), mat, bevel, seg, rot)
def span(x0, x1, y0, y1, z0, z1, mat, bevel=0.0, seg=1): return B((x0+x1)/2, (y0+y1)/2, (z0+z1)/2, x1-x0, y1-y0, z1-z0, mat, bevel, seg)
def mask(at, size, y=0): return turned([slab(curve(FACE, 2), 0.10, "White", 0, 0.02, 1)]+grin((0, 0, 0.06), 1.0, "Dark", -0.06, 0.012), at, size=size)
def star(r, n=5, inner=0.45): return [(r*(1 if i % 2 == 0 else inner)*sin(pi*i/n), r*(1 if i % 2 == 0 else inner)*cos(pi*i/n)) for i in range(2*n)]
def fours(make): return [o for k in range(4) for o in turned(make(), (0, 0, 0), (0, 0, 90*k))]
def twos(make): return [o for k in range(2) for o in turned(make(), (0, 0, 0), (0, 0, 180*k))]

# ---- Doors. The opening is 10 wide and 10 high, the wall is 2 thick
def portal():
    def side():
        p = []
        for k in (-1, 1):
            p += [B(k*5.40, -1.17, 5.10, 0.80, 0.34, 10.2, "Dark", 0.07, 2), B(k*5.02, -1.22, 4.95, 0.10, 0.30, 9.9, "Silver"), B(k*5.42, -1.345, 5.0, 0.13, 0.05, 8.6, "Mainlight"), B(k*5.40, -1.20, 0.35, 0.94, 0.46, 0.70, "Silver", 0.05, 1)]
            p += [B(k*4.965, -0.60, 4.95, 0.07, 0.80, 9.9, "Dark")]
        p += [B(0, -1.17, 10.32, 11.7, 0.36, 0.86, "Dark", 0.08, 2), B(0, -1.22, 9.90, 10.1, 0.30, 0.10, "Silver"), B(0, -1.36, 10.32, 7.0, 0.05, 0.12, "Mainlight"), B(0, -0.60, 9.93, 10, 0.80, 0.10, "Dark")]
        # the box with the sensor of the automatic door
        p += [B(0, -1.40, 10.30, 1.9, 0.26, 0.62, "Black", 0.08, 2), B(0, -1.54, 10.12, 0.9, 0.03, 0.10, "Cyanlight")] + grin((0, 0, 10.42), 0.62, "Mainlight", -1.535, 0.008)
        return p
    p = twos(side) + [B(0, 0, 0.045, 9.95, 2.75, 0.09, "Silver", 0.03, 1)] + [B(0, y, 0.10, 9.6, 0.09, 0.03, "Dark") for y in (-1.05, -0.7, -0.35, 0, 0.35, 0.7, 1.05)]
    return p
def leaf():             # one sliding half, 5 wide; the handle side is at +x
    p = [span(-2.5, -2.28, -.10, .10, .12, 9.85, "Silver"), span(2.24, 2.5, -.10, .10, .12, 9.85, "Silver"), span(-2.28, 2.24, -.10, .10, 9.5, 9.85, "Silver"), span(-2.28, 2.24, -.10, .10, .12, 1.0, "Silver"), span(-2.28, 2.24, -.07, .07, 3.62, 3.72, "Silver")]
    p.append(span(-2.28, 2.24, -.03, .03, 1.0, 9.5, "Glass"))
    for y in (-1, 1):
        p += [B(0, y*.115, .56, 4.1, .03, .56, "Dark"), tube([(1.95, y*.10, 3.0), (1.95, y*.34, 3.15), (1.95, y*.34, 5.95), (1.95, y*.10, 6.1)], .065, M["Gold"], 6)]
        p += [slab([(x-.13, 4.75), (x, 4.56), (x+.13, 4.75), (x, 4.94)], .02, "Mainlight", y*.045, 0) for x in (-1.8, -1.2, -.6, 0, .6, 1.2)]
    return p
def exitdoor():         # two glass halves with the street at night behind them; lies on the old door
    p = []
    for k in (-1, 1):
        a, b = sorted((k*.06, k*4.98)); m = (a+b)/2
        p += [span(a, a+.46, -.26, 0, .1, 9.95, "Dark", .04), span(b-.46, b, -.26, 0, .1, 9.95, "Dark", .04), span(a+.4, b-.4, -.24, 0, 9.35, 9.95, "Dark", .03), span(a+.4, b-.4, -.24, 0, .1, 1.5, "Dark", .03), span(a+.2, b-.2, -.29, -.2, .25, 1.35, "Silver", .02)]
        p += [span(a+.44, b-.44, -.17, -.13, 1.5, 9.35, "Glass"), span(a+.44, b-.44, -.21, -.10, 5.9, 6.05, "Dark")]
        p += [B(m, -.42, 4.0, 4.1, .16, .34, "Silver", .05, 2), B(m, -.51, 4.0, 2.6, .03, .16, "Redlight")] + [B(m+s*2.05, -.36, 4.0, .34, .34, .56, "Black", .05, 1) for s in (-1, 1)]
        p += [tube([(k*.42, -.24, 4.9), (k*.42, -.52, 5.05), (k*.42, -.52, 7.6), (k*.42, -.24, 7.75)], .075, M["Gold"], 6), B(m, -.34, 9.62, 1.7, .22, .34, "Silver", .05, 1), rod((m+k*.5, -.45, 9.75), (m+k*1.9, -.45, 9.98), .045, "Silver", 5)]
        p += [cbox((k*4.86, -.28, z), (.16, .16, .7), "Silver", .03, 1) for z in (1.2, 5, 8.8)]
        tall = (3.2, 5.2, 4.1, 6.3, 2.9) if k < 0 else (4.4, 3.1, 5.8, 3.6, 4.9); w = 3.98/5
        for i, h in enumerate(tall):
            x = a+.47+w*(i+.5); p.append(B(x, -.045, 1.5+h/2, w*.99, .05, h, "Black")); p += [B(x+dx, -.08, 1.5+z, .16, .02, .24, "Warmlight") for z in (h-.6, h-1.3, h-2.0) for dx in (-.18, .18) if (int(z*10)+i+(dx > 0)) % 3]
    p += [disc((3.3, -.04, 8.4), .48, .05, "Cream", 18), B(0, -.2, 5, .12, .2, 9.8, "Black")]
    return p
# ---- Round badges over the shop doors, 2.9 across, zero point in the middle on the wall
def badge(sign):
    def make(): return [disc((0, -.12, 0), 1.45, .24, "Dark", 28), ringxz((0, -.25, 0), 1.33, .085, "Gold", 28, 6), ringxz((0, -.25, 0), 1.14, .035, "Mainlight", 28, 4)] + sign()
    return make
def flat(pts, mat="Mainlight", y=-.27, t=.07): return slab(pts, t, mat, y, 0)
def b_arcade(): return [flat([(-.72, -.62), (.72, -.62), (.60, -.30), (-.60, -.30)][::-1], "White"), B(-.12, -.28, .05, .13, .08, .8, "White"), ball((-.12, -.30, .52), (.50, .24, .50), M["Mainlight"], 2), disc((.36, -.30, -.12), .13, .1, "Mainlight", 10)]
def b_toys(): return [flat(star(.62)), ringxz((0, -.27, 0), .80, .05, "White", 20, 4)]
def b_music(): return [flat([(-.36, .60), (.56, .78), (.56, .50), (-.36, .32)][::-1]), B(-.31, -.27, .05, .10, .07, .95, "Mainlight"), B(.51, -.27, .2, .10, .07, .95, "Mainlight"), disc((-.50, -.27, -.42), .25, .07, "Mainlight", 14), disc((.32, -.27, -.27), .25, .07, "Mainlight", 14)]
def b_photo(): return [B(0, -.27, -.05, 1.5, .10, .95, "White", .04, 1), B(0, -.27, .50, .6, .10, .22, "White"), disc((0, -.33, -.05), .37, .06, "Dark", 18), ringxz((0, -.36, -.05), .28, .05, "Mainlight", 18, 4), disc((.56, -.33, .25), .08, .04, "Mainlight", 8)]
def b_food(): return [flat([(.66*cos(pi*i/12), .10+.52*sin(pi*i/12)) for i in range(13)][::-1]), B(0, -.27, -.03, 1.44, .08, .12, "Leaf"), B(0, -.27, -.20, 1.34, .08, .14, "White"), flat([(-.64, -.34), (.64, -.34), (.50, -.62), (-.50, -.62)])]
def b_garden(): return [flat(curve([(0, -.72), (.50, -.30), (.56, .25), (0, .85), (-.56, .25), (-.50, -.30)][::-1], 3)), B(0, -.32, -.12, .06, .03, 1.5, "White")] + [B(k*.17, -.32, z, .42, .03, .05, "White", 0, 1, (0, k*-40, 0)) for k in (-1, 1) for z in (-.25, .1)]
def b_service():
    g = []
    for i in range(8):
        a = 2*pi*i/8; g += [(r*sin(a+d), r*cos(a+d)) for r, d in ((.56, -.25), (.80, -.15), (.80, .15), (.56, .25))]
    return [flat(g), disc((0, -.31, 0), .26, .05, "Dark", 14)]
def b_lost(): return [flat([(.74*cos(pi*i/12), .05+.66*sin(pi*i/12)) for i in range(13)][::-1]), B(0, -.27, -.25, .08, .07, .75, "White"), tube([(0, -.27, -.6), (.06, -.27, -.74), (.2, -.27, -.76), (.28, -.27, -.62)], .045, M["White"], 5), B(0, -.27, .76, .07, .07, .2, "White")]
# ---- Vending machines, 3.2 wide, 7.2 high, 2.2 deep
COLORS = ("Orange", "Purple", "Teal", "Pink", "Leaf", "Gold")
def can(x, z, m): return [lathe([(0, 0), (.125, 0), (.15, .04), (.15, .50), (.115, .56), (0, .56)], M[m], 9, (x, -.62, z)), lathe([(.153, .16), (.153, .32)], M["White"], 9, (x, -.62, z))]
def bottle(x, z, m): return [lathe([(0, 0), (.15, 0), (.155, .40), (.06, .60), (.06, .70), (0, .70)], M[m], 9, (x, -.62, z)), lathe([(0, 0), (.075, 0), (.075, .08), (0, .08)], M["White"], 7, (x, -.62, z+.70)), lathe([(.159, .14), (.159, .31)], M["White"], 9, (x, -.62, z))]
def bag(x, z, m): return [slab([(-.19, 0), (.19, 0), (.165, .1), (.165, .56), (.19, .66), (-.19, .66), (-.165, .56), (-.165, .1)][::-1], .16, m, 0, .03, 1), disc((0, -.09, .34), .10, .02, "White", 8)]
def carton(x, z, m): return [B(0, 0, .30, .36, .22, .60, m, .015), B(0, -.115, .36, .26, .01, .20, "White"), B(0, -.115, .12, .26, .01, .06, "White")]
def ring(x, z, m): return [tube([(.13*cos(2*pi*i/10), 0, .23+.13*sin(2*pi*i/10)) for i in range(10)], .085, M["Cream"], 6, True), tube([(.13*cos(2*pi*i/10), -.035, .23+.13*sin(2*pi*i/10)) for i in range(10)], .078, M[m], 6, True)]
def machine(goods, a, b):
    p = [span(-1.6, 1.6, -.2, 1.1, .2, 7.0, "Main", .06, 2), span(-1.6, -1.36, -1.08, -.1, .2, 7.0, "Main", .06, 2), span(.70, 1.6, -1.08, -.1, .2, 7.0, "Main", .06, 2), span(-1.38, .72, -1.07, -.1, 6.05, 6.98, "Main"), span(-1.38, .72, -1.07, -.1, .22, 1.72, "Main")]
    p += [span(-1.36, .70, -.24, -.19, 1.72, 6.05, "Warmlight"), span(-1.36, .70, -1.02, -.98, 1.72, 6.05, "Glass"), span(-1.5, 1.5, -.95, 1.0, 0, .22, "Black"), span(-1.62, 1.62, -1.10, 1.1, 6.95, 7.2, "Dark", .05, 1)]
    for x in (-1.40, .74): p.append(B(x, -1.09, 3.89, .07, .06, 4.42, a))
    for z in (1.69, 6.09): p.append(B(-.33, -1.09, z, 2.21, .06, .07, a))
    p += [B(0, -1.09, 6.75, 3.0, .04, .72, "Black", 0), B(0, -1.11, 6.38, 3.0, .05, .05, b), B(0, -1.11, 7.09, 3.0, .05, .05, b)]
    for i in range(4):
        z = 1.74+1.08*i; p += [span(-1.36, .70, -.90, -.24, z, z+.05, "Silver"), span(-1.36, .70, -.94, -.90, z-.03, z+.10, "Dark")]
        for j in range(4):
            x = -1.09+.505*j; make = goods[(i*2+j//2) % len(goods)] if goods[0] is not can else goods[i % len(goods)]; m = COLORS[(i*5+j*(1 if i % 2 else 2)) % 6]
            p += make(x, z+.05, m) if make in (can, bottle) else turned(make(x, z+.05, m), (x, -.62, z+.05))
            p.append(B(x, -.945, z+.035, .2, .012, .06, "White"))
    # the side with the buttons
    p += [B(1.17, -1.09, 3.95, .72, .05, 3.7, "Dark", .02), B(1.17, -1.125, 5.42, .56, .03, .42, "Cyanlight"), B(1.17, -1.13, 3.10, .56, .05, .40, "Black", .02), B(1.17, -1.16, 3.10, .40, .02, .05, a)]
    p += [B(1.17+.18*(i-1), -1.13, 4.95-.2*j, .13, .05, .13, "White" if j < 3 else (a, "White", b)[i], .015) for i in range(3) for j in range(4)]
    p += [disc((1.17, -1.13, 3.78), .20, .06, "Silver", 14), B(1.17, -1.165, 3.78, .05, .02, .22, "Black"), B(1.17, -1.12, 2.55, .44, .05, .30, "Silver", .02), B(1.17, -1.15, 2.53, .32, .02, .18, "Black")]
    p += [B(-.33, -1.09, 1.02, 2.0, .06, .86, "Silver", .03, 1), B(-.33, -1.12, 1.02, 1.82, .05, .68, "Black"), B(-.33, -1.16, 1.08, 1.70, .04, .50, "Dark", .02, 1), B(-.33, -1.19, .90, .8, .04, .05, "Silver")] + grin((1.17, 0, 1.12), .74, "White", -1.09, .012)
    for x in (-1, 1): p += [B(x*1.61, .1, 4.0, .03, 1.1, 5.0, "Dark"), B(x*1.625, -.50, 4.0, .03, .07, 5.0, a), B(x*1.625, .70, 4.0, .03, .07, 5.0, b)]
    return p + mask((0, -.86, 7.62), .78)
def snacks(): return machine((bag, carton, bag, ring), "Pinklight", "Mainlight")
def drinks(): return machine((can, bottle), "Cyanlight", "Mainlight")
# ---- Information stand, 8 by 8, screens on four sides (5.6 by 5.2, middle 6.1 high, 3.84 out)
def stand():
    def side():
        p = [B(0, -3.72, 6.1, 6.5, .22, 6.1, "Silver", .07, 2), B(0, -3.80, 6.1, 6.0, .14, 5.6, "Black", .03, 1), B(0, -3.90, 8.80, 5.6, .06, .07, "Cyanlight"), B(0, -3.90, 3.40, 5.6, .06, .07, "Cyanlight")]
        p += [B(0, -3.62, 1.72, 6.0, .20, 1.5, "Purple", .05, 1), B(0, -3.74, 2.44, 5.9, .06, .05, "Gold"), B(0, -3.74, 1.02, 5.9, .06, .05, "Gold")] + grin((0, 0, 1.80), 1.5, "Pinklight", -3.735, .015)
        desk = [B(0, 0, 0, 5.4, 1.00, .16, "Dark", .05, 2), B(0, -.50, 0, 5.4, .05, .10, "Cyanlight"), B(-1.75, .02, .085, 1.5, .56, .03, "Cyanlight", .02), B(1.75, .02, .085, 1.5, .56, .03, "Black", .02)]
        desk += [disc((x, 0, .10), .17, .09, m, 12, (0, 0, 0)) for x, m in ((-.6, "Pinklight"), (-.2, "Mainlight"), (.2, "Cyanlight"), (.6, "White"))]
        desk += [B(1.25+.25*i, .12-.2*j, .11, .16, .12, .03, "White") for i in range(5) for j in range(2)]
        p += turned(desk, (0, -4.02, 2.90), (24, 0, 0)) + [B(x, -3.78, 2.66, .22, .50, .50, "Silver", .04, 1) for x in (-2.2, 2.2)]
        for x in (-2.0, 2.0): p.append(disc((x, -3.90, 9.02), .05, .04, "Black", 6))
        p += [B(0, -2.80, 11.3, 5.62, .10, 2.0, "Gold", .04, 1), B(0, -2.83, 11.3, 5.30, .08, 1.70, "Black")]
        return p
    p = fours(side) + [B(0, 0, .25, 8.7, 8.7, .50, "Dark", .12, 2), B(0, 0, .60, 8.3, 8.3, .22, "Silver", .05, 1), B(0, 0, .57, 8.45, 8.45, .11, "Pinklight"), B(0, 0, 5.1, 7.3, 7.3, 9.0, "Dark"), B(0, 0, 9.62, 8.4, 8.4, .30, "Silver", .08, 2), B(0, 0, 9.84, 8.0, 8.0, .16, "Pinklight"), B(0, 0, 10.05, 7.4, 7.4, .28, "Dark", .08, 1), B(0, 0, 11.3, 5.5, 5.5, 2.2, "Dark"), B(0, 0, 12.42, 6.0, 6.0, .24, "Dark", .08, 2), lathe([(0, 12.5), (1.5, 12.5), (1.3, 12.75), (.5, 12.95), (0, 12.95)], M["Gold"], 20)]
    for x in (-3.72, 3.72):
        for y in (-3.72, 3.72):
            p += [lathe([(.44, .7), (.44, .95), (.34, 1.05), (.34, 9.2), (.44, 9.3), (.44, 9.5)], M["Dark"], 14, (x, y, 0)), lathe([(.36, 1.3), (.39, 1.3), (.39, 1.45), (.36, 1.45)], M["Gold"], 14, (x, y, 0)), lathe([(.36, 8.8), (.39, 8.8), (.39, 8.95), (.36, 8.95)], M["Gold"], 14, (x, y, 0)), B(x*1.064, y*1.064, 5.1, .09, .09, 6.9, "Cyanlight", 0, 1, (0, 0, 45))]
    return p
# ---- Arcade: claw machine, 4 by 4, 8 high
def claw():
    p = [B(0, 0, .15, 3.7, 3.7, .3, "Black"), B(0, 0, 1.5, 4.0, 4.0, 2.5, "Main", .12, 2), B(0, 0, 2.82, 4.1, 4.1, .16, "Silver", .04, 1), B(0, 0, 7.35, 4.2, 4.2, 1.0, "Dark", .12, 2), B(0, 0, 7.88, 4.0, 4.0, .1, "Mainlight"), B(0, 0, 6.84, 4.24, 4.24, .08, "Mainlight")]
    for x in (-1.88, 1.88):
        for y in (-1.88, 1.88): p.append(B(x, y, 4.85, .22, .22, 4.0, "Silver", .04, 1))
    p += [B(0, k*1.9, 4.85, 3.6, .05, 3.95, "Glass") for k in (-1, 1)] + [B(k*1.9, 0, 4.85, .05, 3.6, 3.95, "Glass") for k in (-1, 1)]
    p += [B(0, -2.12, 7.35, 3.1, .05, .62, "Mainlight", .02)] + grin((0, 0, 7.42), .85, "Dark", -2.15, .01) + [ball((x, -2.12, 7.35), (.17, .12, .17), M["Warmlight"], 1) for x in (-1.8, 1.8)]
    p += turned([B(0, 0, 0, 3.0, .9, .16, "Dark", .05, 1), rod((-.7, 0, .05), (-.7, 0, .55), .05, "Silver", 6), ball((-.7, 0, .62), (.28, .28, .28), M["Redlight"], 2), disc((.35, 0, .11), .2, .1, "Mainlight", 12, (0, 0, 0)), disc((.9, 0, .11), .13, .1, "Cyanlight", 10, (0, 0, 0))], (0, -2.3, 2.62), (14, 0, 0))
    p += [B(-.95, -2.02, 1.15, 1.3, .08, 1.2, "Silver", .03, 1), B(-.95, -2.06, 1.15, 1.1, .06, 1.0, "Black"), B(.95, -2.02, 1.45, .7, .06, .9, "Dark", .02), B(.95, -2.06, 1.6, .08, .03, .3, "Mainlight")] + [slab([(x*.5+.95, z*.5+.7) for x, z in star(.55)], .03, "Gold", -2.02, 0)]
    p += [B(0, 0, 6.72, .16, 3.6, .14, "Silver"), B(.35, .2, 6.6, .7, .5, .2, "Dark", .04, 1), rod((.35, .2, 6.5), (.35, .2, 5.75), .05, "Silver", 6), lathe([(0, 0), (.26, .05), (.30, .22), (.12, .36), (0, .36)], M["Gold"], 12, (.35, .2, 5.45))]
    for i in range(3):
        a = 2*pi*i/3+.4; p.append(tube([(.35+r*cos(a), .2+r*sin(a), z) for r, z in ((.2, 5.55), (.52, 5.3), (.50, 4.95), (.16, 4.75))], .05, M["Gold"], 5))
    import random; random.seed(3)
    for i in range(16):
        x, y = ((i % 4)-1.5)*.85+random.uniform(-.1, .1), ((i//4)-1.5)*.85+random.uniform(-.1, .1); m = ("Purple", "Orange", "Teal", "Leaf", "Gold")[(i*3) % 5]; z = 3.25+random.uniform(0, .18)
        if i % 3 == 1: p += turned([ball((0, 0, 0), (.72, .66, .70), M["Cream"], 2), ball((-.26, 0, .34), (.26, .16, .26), M["Cream"], 1), ball((.26, 0, .34), (.26, .16, .26), M["Cream"], 1), ball((-.12, -.32, .08), (.08, .06, .1), M["Black"], 1), ball((.12, -.32, .08), (.08, .06, .1), M["Black"], 1), ball((0, -.33, -.06), (.14, .08, .1), M["Black"], 1)], (x, y, z+.1), (0, random.uniform(-15, 15), 0))
        else: p.append(ball((x, y, z), (.8, .8, .8), M[m], 2))
    return p
# ---- Food court: boba bar, 14 by 4, 10 high, the same on both long sides
def boba():
    def side():
        p = [B(-6.3+1.4*i, -1.94, 1.95, 1.26, .12, 2.9, ("Purple", "Dark")[i % 2], .05, 1) for i in range(10)] + [B(0, -2.03, .42, 13.8, .06, .08, "Pinklight"), B(0, -2.03, 3.48, 13.8, .06, .08, "Pinklight")]
        p += [B(0, -.30, 6.0, 12.6, .06, 4.0, "Warmlight")]
        for z in (5.15, 6.75):
            p += [B(0, -.62, z, 12.4, .62, .10, "Wood", .02)]
        for i in range(12):
            x = -5.7+1.036*i
            if abs(x) > 1.6 : p += turned([lathe([(0, 0), (.24, 0), (.24, .7), (.09, .95), (.09, 1.15), (0, 1.15)], M[COLORS[i % 6]], 10), lathe([(.247, .2), (.247, .5)], M["White"], 10), lathe([(0, 1.15), (.12, 1.15), (.12, 1.27), (0, 1.27)], M["Dark"], 8)], (x, -.62, 6.8))
            if abs(x) > 1.6 and i % 2: p += [lathe([(0, 0), (.26, 0), (.36, .95), (0, .95)], M["White"], 12, (x, -.62, 5.2)), lathe([(.3, .32), (.335, .32), (.36, .62), (.33, .62)], M[COLORS[(i+2) % 6]], 12, (x, -.62, 5.2))]
        p += [B(0, -.75, 5.2, 2.6, 1.0, 2.6, "Silver", .08, 2), B(0, -1.27, 6.1, 2.0, .04, .5, "Cyanlight"), B(0, -1.27, 4.35, 2.1, .06, .9, "Black")]
        for i, m in enumerate(("Pink", "Teal", "Orange")): p += [B(-.65+.65*i, -1.36, 5.35, .3, .22, .4, m, .04, 1), rod((-.65+.65*i, -1.4, 5.2), (-.65+.65*i, -1.4, 4.95), .06, "Dark", 6)]
        for i in range(12):          # awning with round ends
            x = -6.6+1.2*i; m = ("Pink", "White")[i % 2]; w = .6
            out = [(-w, 0), (-w, 1.75)]+[(w, 1.75), (w, 0)]+[(w*cos(pi*j/6), -.36*sin(pi*j/6)) for j in range(1, 6)]
            p += turned([slab(out, .08, m, 0, 0)], (x, -3.62, 7.50), (-62, 0, 0))
        p += [B(0, -2.02, 8.32, 14.0, .1, .12, "Gold")]
        return p
    p = twos(side) + [B(0, 0, 1.85, 14, 3.8, 3.4, "Dark", .05, 1), B(0, 0, 3.68, 14.3, 4.3, .24, "White", .07, 2), B(0, 0, .12, 13.8, 3.7, .24, "Black"), B(0, 0, 6.0, 12.6, .54, 4.5, "Dark"), B(0, 0, 9.15, 14, 4.0, 1.7, "Main", .12, 2), B(0, 0, 10.05, 13.6, 3.6, .12, "Pinklight")]
    p += [B(x, y, 6.05, .5, .5, 4.6, "Dark", .08, 2) for x in (-6.75, 6.75) for y in (-1.7, 1.7)] + [B(k*6.35, 0, 6.05, .12, 3.0, 4.5, "Dark") for k in (-1, 1)]
    cup = [lathe([(0, 0), (.85, 0), (.9, .06), (1.18, 2.5), (0, 2.5)], M["Cream"], 24), lathe([(1.02, .95), (1.06, .95), (1.115, 1.75), (1.08, 1.75)], M["Main"], 24), lathe([(1.22, 2.46), (1.30, 2.5), (1.30, 2.62), (1.05, 2.75), (.8, 3.05), (.4, 3.22), (0, 3.25)], M["White"], 24), rod((.15, 0, 2.6), (.5, 0, 4.2), .13, "Pink", 10)]
    cup += [ball((cos(a)*(.86+.035*r), sin(a)*(.86+.035*r), .2+.3*r), (.27, .27, .27), M["Black"], 1) for r in range(2) for a in (2*pi*(i+.5*r)/14 for i in range(14))]
    cup += turned(grin((0, 0, 0), 1.0, "White", 0, .012), (0, -1.10, 1.40), (-6, 0, 0)) + turned(grin((0, 0, 0), 1.0, "White", 0, .012), (0, 1.10, 1.40), (-6, 0, 180))
    return p + turned(cup, (0, 0, 10.1), (0, 0, 0), .95)
def till():             # 1.4 wide, stands on the counter
    p = [B(0, .05, .10, 1.3, 1.0, .20, "Dark", .05, 1), B(0, -.46, .10, 1.0, .03, .09, "Silver"), rod((0, .15, .2), (0, .15, .7), .10, "Silver", 8)]
    p += turned([B(0, 0, 0, 1.5, .10, .95, "Dark", .04, 2), B(0, -.06, 0, 1.34, .03, .80, "Cyanlight"), B(-.36, -.08, .05, .5, .02, .5, "White"), B(.33, -.08, .22, .5, .02, .14, "Mainlight"), B(.33, -.08, 0, .5, .02, .14, "Pinklight"), B(.33, -.08, -.22, .5, .02, .14, "White")], (0, 0, .92), (-14, 0, 0))
    return p + [B(.95, .1, .22, .5, .6, .44, "Dark", .05, 1), B(.95, -.02, .50, .34, .02, .22, "White", 0, 1, (-15, 0, 0)), B(-.95, -.2, .16, .36, .6, .10, "Black", .03, 1, (18, 0, 0)), B(-.95, -.12, .24, .24, .2, .03, "Cyanlight", 0, 1, (18, 0, 0))]
# ---- Photo studio
def vanity():           # 8.6 wide; hangs on the wall, y = 0 is the wall
    p = [slab([(x*4.3+k*0, z) for x, z, k in ((-1, 4.9, 0), (-1, 10.2, 0), (-.94, 10.5, 0), (.94, 10.5, 0), (1, 10.2, 0), (1, 4.9, 0))], .20, "Dark", -.10, .05, 2), B(0, -.21, 7.65, 7.5, .06, 4.5, "Gold", .02), B(0, -.24, 7.65, 7.3, .05, 4.3, "Frost")]
    for i in range(6): p += [o for z in (10.18, 5.12) for o in (disc((-3.25+1.3*i, -.22, z), .24, .06, "Gold", 12), ball((-3.25+1.3*i, -.33, z), (.36, .36, .36), M["Warmlight"], 2))]
    for z in (6.3, 7.65, 9.0): p += [o for x in (-4.0, 4.0) for o in (disc((x, -.22, z), .24, .06, "Gold", 12), ball((x, -.33, z), (.36, .36, .36), M["Warmlight"], 2))]
    p += [B(0, -.62, 4.52, 8.6, 1.24, .20, "White", .06, 2), B(0, -.52, 4.0, 8.2, 1.0, .86, "Dark", .05, 1)] + [B(-2.72+2.72*i, -1.03, 4.0, 2.5, .06, .66, "White", .03, 1) for i in range(3)] + [B(-2.72+2.72*i, -1.09, 4.0, .7, .06, .08, "Gold") for i in range(3)]
    p += [slab([(-.05, 6.0), (.05, 6.0), (1.2, 9.4), (.9, 9.4)], .01, "White", -.27, 0)]
    z = 4.62
    p += [lathe([(0, 0), (.24, 0), (.24, .5), (0, .5)], M["Pink"], 12, (-3.2, -.65, z))] + [o for k in (-1, 0, 1) for o in (rod((-3.2+k*.06, -.65, z+.3), (-3.2+k*.2, -.65, z+.95), .03, "Wood", 5), ball((-3.2+k*.22, -.65, z+1.05), (.14, .12, .28), M["Cream"], 1))]
    for x, m, r, h in ((-2.3, "Purple", .3, .22), (-1.6, "Teal", .22, .32), (1.3, "Gold", .3, .2), (2.05, "Leaf", .2, .36)): p += [lathe([(0, 0), (r, 0), (r, h), (0, h)], M["White"], 14, (x, -.65, z)), lathe([(0, h), (r+.02, h), (r+.02, h+.12), (0, h+.16)], M[m], 14, (x, -.65, z))]
    for x in (2.75, 3.05, 3.35): p += [lathe([(0, 0), (.1, 0), (.1, .28), (0, .28)], M["Gold"], 8, (x, -.65, z)), rod((x, -.65, z+.28), (x, -.65, z+.44), .06, "Pink", 8)]
    return p + turned([disc((0, 0, 0), .34, .10, "Pink", 16), B(0, 0, -.45, .10, .08, .5, "Pink", .03, 1), disc((0, -.06, 0), .27, .02, "Frost", 14)], (-.5, -.7, z+.08), (80, 0, 30))
def photobooth():       # 6.6 wide, 8.6 high, 3.6 deep
    p = [B(0, 0, .15, 6.4, 3.4, .30, "Black"), B(0, 1.66, 4.2, 6.6, .28, 8.0, "Main", .06, 1), B(1.95, 0, 4.2, 2.7, 3.5, 8.0, "Main", .10, 2), B(-3.18, 0, 4.2, .26, 3.5, 8.0, "Main", .08, 1), B(0, 0, 8.05, 6.6, 3.6, 1.1, "Dark", .12, 2), B(0, -1.82, 7.55, 6.3, .05, .08, "Pinklight"), B(0, -1.82, 8.52, 6.3, .05, .08, "Pinklight"), B(-1.25, 0, .38, 3.6, 3.2, .16, "Wood")]
    p += [rod((-3.1, -1.5, 7.2), (.6, -1.5, 7.2), .06, "Gold", 6)]
    for i in range(9): p.append(lathe([(0, 2.9+.1*(i % 2)), (.17, 2.9+.1*(i % 2)), (.15, 5.0), (.13, 7.2), (0, 7.2)], M["Pink"], 8, (-2.95+.2*i, -1.5-.05*(i % 2), 0)))
    p += [rod((-1.2, .3, .4), (-1.2, .3, 1.7), .14, "Silver", 8), disc((-1.2, .3, 1.85), .62, .3, "Pinklight", 18, (0, 0, 0), .08), B(-1.3, 1.48, 4.6, 3.3, .05, 5.0, "Warmlight")]
    p += [B(1.95, -1.78, 5.3, 2.2, .08, 2.6, "Dark", .04, 1), B(1.95, -1.84, 5.3, 1.96, .03, 2.36, "Black")]
    for i in range(2):
        for j in range(3): x, z = 1.5+.9*i, 6.1-.78*j; p += [B(x, -1.86, z, .78, .02, .66, "White"), B(x, -1.875, z+.04, .66, .02, .48, COLORS[(i*3+j) % 6]), disc((x, -1.89, z+.10), .11, .02, "Cream", 10), slab([(x-.18, z-.20), (x+.18, z-.20), (x+.10, z), (x-.10, z)], .02, "Dark", -1.89, 0)]
    p += [B(1.95, -1.79, 3.1, 1.5, .08, .9, "Silver", .04, 1), B(1.95, -1.84, 3.0, .9, .06, .44, "Black"), B(1.95, -1.90, 2.9, .36, .12, .5, "White"), B(1.95, -1.85, 3.42, .9, .03, .07, "Cyanlight")]
    p += grin((1.95, 0, 1.6), 1.5, "White", -1.76, .015) + [B(.58, -1.79, 4.2, .08, .06, 6.4, "Cyanlight"), B(3.2, -1.76, 4.2, .08, .05, 6.4, "Cyanlight"), B(.5, 0, 4.6, .1, 1.5, 1.6, "Black"), disc((.42, .2, 4.9), .3, .1, "Cyanlight", 14, (0, 90, 0))]
    return p
# ---- Music store
def headphones():       # 2.2 wide; zero point between the ears, on the wall
    p = [B(0, -.12, 1.02, .5, .24, .18, "Silver", .04, 1), tube([(.92*cos(pi*i/14), -.30, .18+.98*sin(pi*i/14)) for i in range(15)], .085, M["White"], 8), tube([(.84*cos(pi*i/12), -.30, .24+.86*sin(pi*i/12)) for i in range(2, 11)], .10, M["Black"], 8)]
    for k in (-1, 1): p += [rod((k*.92, -.30, .25), (k*.92, -.30, -.1), .06, "Silver", 6), lathe([(0, -.05), (.44, -.05), (.50, .03), (.48, .18), (.30, .25), (0, .25)], M["Main"], 18, (k*.80, -.30, 0), (0, k*90, 0)), lathe([(.20, -.22), (.42, -.22), (.47, -.12), (.42, -.03), (.2, -.03)], M["Black"], 18, (k*.80, -.30, 0), (0, k*90, 0)), lathe([(.26, .25), (.32, .25), (.32, .275), (.26, .275)], M["Gold"], 14, (k*.80, -.30, 0), (0, k*90, 0))]
    return p + [tube(curve([(-.8, -.3, -.45), (-.75, -.25, -1.0), (-.2, -.2, -1.35), (.1, -.12, -1.0), (0, -.06, -.75)], 4, False), .035, M["Black"], 5)]
def wedge():            # stage monitor, 2.4 wide, 1.2 high, 1.6 deep, the slope looks to the front
    side = [(-.80, 0), (.80, 0), (.80, 1.0), (.62, 1.2), (.30, 1.2), (-.80, .35)]
    p = turned([slab(side[::-1], 2.3, "Black", 0, .04, 1)], (0, 0, 0), (0, 0, 90)) + turned([slab(side[::-1], .10, "Dark", s*1.2, .02, 1) for s in (-1, 1)], (0, 0, 0), (0, 0, 90))
    f = [B(0, 0, 0, 2.05, .04, 1.12, "Grey", .02)] + [o for k in (-1, 1) for o in (disc((k*.5, -.03, 0), .44, .06, "Dark", 18), ringxz((k*.5, -.07, 0), .40, .035, "Silver", 18, 4), lathe([(0, .02), (.15, .02), (.36, .07), (.36, 0), (0, 0)], M["Black"], 16, (k*.5, -.05, 0), (90, 0, 0)))]
    return p + turned(f, (0, -.30, .80), (-52, 0, 0)) + [B(0, -.82, .16, 1.9, .03, .06, "Mainlight")]
# ---- Service hall
def locker():           # 2.2 wide, 6 high, 0.6 deep
    p = [B(0, .05, 3.0, 2.2, .50, 6.0, "Main", .03, 1), B(0, -.23, 3.02, 2.0, .07, 5.7, "Main", .05, 2), B(0, -.27, 3.3, 1.7, .02, .05, "Dark")]
    for z in (5.0, 4.82, 4.64, 4.46, 1.25, 1.07, .89): p.append(B(0, -.27, z, 1.2, .03, .08, "Black"))
    return p + [B(0, -.275, 5.45, .6, .03, .30, "White", .01), B(-.70, -.31, 3.0, .20, .10, .80, "Silver", .04, 1), B(-.70, -.37, 2.72, .20, .10, .22, "Gold", .03, 1), ringxz((-.70, -.37, 2.86), .07, .02, "Silver", 8, 4)] + [B(1.02, -.24, z, .08, .12, .4, "Silver", .02) for z in (1, 5)] + [slab([(.35, 3.75), (.75, 3.75), (.75, 4.1), (.35, 4.1)][::-1], .02, "Gold", -.275, 0)]
def cone():             # 1.65 wide, 2.5 high
    return [B(0, 0, .10, 1.65, 1.65, .20, "Black", .06, 1), lathe([(.66, .2), (.60, .32), (.50, .80)], M["Orange"], 18), lathe([(.50, .80), (.36, 1.28)], M["White"], 18), lathe([(.36, 1.28), (.29, 1.55)], M["Orange"], 18), lathe([(.29, 1.55), (.20, 1.90)], M["White"], 18), lathe([(.20, 1.90), (.10, 2.4), (.06, 2.45), (0, 2.45)], M["Orange"], 18), lathe([(.66, .2), (.74, .2), (.74, .3), (.60, .33)], M["Orange"], 18)]
def fusebox():          # 3 wide, 3.6 high, 0.6 deep, zero point low in the middle
    p = [B(0, .05, 1.8, 3.0, .5, 3.6, "Grey", .06, 2), B(-.55, -.23, 1.8, 1.75, .08, 3.3, "Grey", .04, 1), B(.95, -.22, 1.8, 1.0, .05, 3.3, "Black", .02), slab([(.62*sin(2*pi*i/3)-.55, 2.3+.62*cos(2*pi*i/3)) for i in range(3)], .04, "Gold", -.28, 0), slab([(-.50, 2.68), (-.74, 2.22), (-.56, 2.22), (-.62, 1.98), (-.36, 2.36), (-.53, 2.36)][::-1], .03, "Black", -.31, 0), B(.1, -.31, 1.5, .14, .10, .6, "Silver", .03, 1)]
    for i in range(6): p += [B(.95, -.27, 3.0-.36*i, .66, .06, .24, "White", .02), B(1.08 if i % 2 else .82, -.32, 3.0-.36*i, .2, .10, .16, "Dark", .02)]
    p += [disc((x, -.27, .55), .09, .06, m, 10) for x, m in ((.65, "Cyanlight"), (.95, "Mainlight"), (1.25, "Redlight"))]
    return p + [rod((x, .05, 3.55), (x, .05, 6.6), .11, "Silver", 8) for x in (-.8, 0)] + [disc((x, .05, 3.7), .17, .16, "Dark", 8, (0, 0, 0)) for x in (-.8, 0)]
def mopbucket():        # 2.2 wide, mop up to 6 high
    p = [lathe([(0, .35), (.72, .35), (.92, 1.75), (1.0, 1.78), (1.0, 1.9), (.86, 1.9), (.80, 1.5), (0, 1.5)], M["Gold"], 18), lathe([(0, 1.6), (.8, 1.6)], M["Teal"], 18), B(0, .62, 1.95, 1.3, .60, .5, "Dark", .06, 1), rod((.6, .6, 2.0), (1.15, .5, 3.1), .05, "Silver", 6), ball((1.17, .5, 3.15), (.2, .2, .2), M["Pink"], 1)]
    p += [o for a in (45, 135, 225, 315) for o in (disc((.62*cos(radians(a)), .62*sin(radians(a)), .16), .16, .10, "Black", 10), rod((.62*cos(radians(a)), .62*sin(radians(a)), .2), (.62*cos(radians(a)), .62*sin(radians(a)), .4), .06, "Silver", 5))]
    p += [rod((-.25, -.1, 1.5), (-1.15, .7, 6.0), .07, "Wood", 7), rod((-.15, -.2, 1.35), (-.32, -.04, 2.0), .14, "Pink", 8)] + [rod((-.2, -.15, 1.8), (-.2+.55*cos(i), -.15+.5*sin(i), 1.45), .07, "White", 5) for i in range(7)]
    return p + turned(grin((0, 0, 0), .7, "Dark", 0, .012), (0, -.83, 1.05), (8, 0, 0))
# ---- Garden
def tree():             # trunk 8 high, crown up to 12.8
    import random; random.seed(11); from mathutils import noise
    p = [tube(curve([(0, 0, 0), (.10, .05, 2.2), (-.10, .08, 4.6), (.05, 0, 7.2), (0, 0, 9.4)], 3, False), .64, M["Wood"], 9, False, lambda t: 1.12-.62*t)]
    for i in range(5): a = 2*pi*i/5+.3; p.append(tube([(.25*cos(a), .25*sin(a), 1.1), (.60*cos(a), .60*sin(a), .4), (1.05*cos(a), 1.05*sin(a), .0)], .26, M["Wood"], 6, False, lambda t: 1.1-.75*t))
    for i, (h, l) in enumerate(((5.6, 2.0), (6.4, 2.1), (6.9, 1.9))): a = 2.2*i+.4; p.append(tube([(0, 0, h), (.5*l*cos(a), .5*l*sin(a), h+1.0), (l*cos(a), l*sin(a), h+2.2)], .22, M["Wood"], 6, False, lambda t: 1-.6*t))
    for i, (x, y, z, s) in enumerate(((0, 0, 10.9, 5.6), (1.9, .5, 9.6, 4.0), (-1.7, -1.0, 9.7, 4.2), (.1, 1.9, 9.4, 3.8), (.4, -1.9, 9.5, 3.8), (-1.5, 1.3, 10.6, 3.4), (1.3, -1.0, 11.0, 3.2))):
        o = ball((0, 0, 0), (s, s, s*.72), M[("Leaf", "Leafdark")[i in (1, 2, 4)]], 3)
        for v in o.data.vertices: q = v.co*1.1+Vector((i*7, 0, 0)); v.co = v.co*(1+.16*noise.noise(q)+.10*noise.noise(q*2.6))
        o.location = (x, y, z); p.append(o)
    return p
def flower():           # 1.3 high
    p = [tube([(0, 0, 0), (.03, 0, .5), (0, 0, 1.0)], .035, M["Leaf"], 5), disc((0, 0, 1.05), .13, .12, "Gold", 8, (0, 0, 0))]
    for i in range(6): p += turned([add("petal", [(0, .06, 0), (.13, .22, .03), (.10, .40, .06), (0, .46, .05), (-.10, .40, .06), (-.13, .22, .03), (0, .24, -.06)], [(0, 1, 2, 3, 4, 5)]+[((j+1) % 6, j, 6) for j in range(6)], M["Main"], False)], (0, 0, 1.03), (0, 0, 60*i))
    for k in (-1, 1): p += [add("leaf", [(0, 0, .25), (k*.18, .09, .42), (k*.42, 0, .55), (k*.18, -.09, .42), (k*.2, 0, .33)], [(0, 1, 2, 3), (1, 0, 4), (2, 1, 4), (3, 2, 4), (0, 3, 4)], M["Leaf"], False)]
    return p
def gardenbench():      # 10 wide, 4 high, 3 deep
    p = [B(0, -1.15+.56*i, 1.95, 10, .46, .16, "Wood", .05, 2) for i in range(5)] + [B(0, 1.42+.10*i, 2.55+.46*i, 10, .14, .36, "Wood", .05, 2) for i in range(3)]
    for x in (-4.7, 0, 4.7):
        p += [tube(curve([(x, -1.35, 0), (x, -1.05, .6), (x, -1.20, 1.8)], 4, False), .11, M["Dark"], 6), tube(curve([(x, 1.55, 0), (x, 1.15, .8), (x, 1.40, 2.2), (x, 1.80, 4.0)], 4, False), .11, M["Dark"], 6), rod((x, -1.2, 1.80), (x, 1.35, 1.80), .09, "Dark", 6)]
        if x: p += [tube(curve([(x, -1.2, 1.8), (x, -1.35, 2.7), (x, -.6, 3.05), (x, 1.5, 2.95)], 4, False), .10, M["Dark"], 6), ball((x, -1.32, 2.72), (.28, .28, .28), M["Gold"], 1)]
    return p + mask((0, 1.42, 3.7), .7)
def bin_():             # 2 wide, 3.4 high
    p = [lathe([(0, 0), (.86, 0), (.90, .1), (1.0, 2.5), (0, 2.5)], M["Main"], 20), lathe([(1.0, 2.42), (1.08, 2.46), (1.08, 2.62), (.98, 2.66)], M["Gold"], 20), lathe([(1.02, 2.62), (.98, 2.85), (.7, 3.2), (.3, 3.36), (0, 3.4)], M["Dark"], 20), lathe([(.905, .28), (.94, .28), (.945, .40), (.912, .40)], M["Cyanlight"], 20)]
    return p + [B(0, -.82, 3.00, 1.06, .16, .46, "Gold", .04, 1, (-39, 0, 0)), B(0, -.87, 3.04, .90, .12, .32, "Black", .03, 1, (-39, 0, 0))] + turned(grin((0, 0, 0), .95, "White", 0, .03), (0, -.985, 1.5), (3, 0, 0))
PIECES = dict(Portal=portal, Leaf=leaf, Exitdoor=exitdoor, Badgearcade=badge(b_arcade), Badgetoys=badge(b_toys), Badgemusic=badge(b_music), Badgephoto=badge(b_photo), Badgefood=badge(b_food), Badgegarden=badge(b_garden), Badgeservice=badge(b_service), Badgelost=badge(b_lost),
    Snacks=snacks, Drinks=drinks, Stand=stand, Claw=claw, Boba=boba, Till=till, Vanity=vanity, Photobooth=photobooth, Headphones=headphones, Wedge=wedge, Locker=locker, Cone=cone, Fusebox=fusebox, Mopbucket=mopbucket, Tree=tree, Flower=flower, Gardenbench=gardenbench, Bin=bin_)
if __name__ == "__main__": S.main(PIECES, "Mall fittings", "Parts.luau")
