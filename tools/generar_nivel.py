# Genera niveles/nivel_1_1.txt imitando el mundo 1-1 de Super Mario Bros.
W, H = 212, 15
g = [[' '] * W for _ in range(H)]
def put(x, r, c):
    if 0 <= x < W and 0 <= r < H: g[r][x] = c
huecos = {69, 70, 86, 87, 88, 153, 154}
for x in range(W):
    if x not in huecos:
        put(x, 13, '#'); put(x, 14, '#')
# bloques fila baja (r=9) y alta (r=5)
for x, c in [(16,'?'),(20,'B'),(21,'?'),(22,'B'),(23,'?'),(24,'B'),(77,'B'),(78,'?'),(79,'B'),(94,'B'),
             (100,'B'),(101,'B'),(106,'?'),(109,'?'),(112,'?'),(118,'B'),(129,'B'),(130,'B'),
             (168,'B'),(169,'B'),(170,'?'),(171,'B')]: put(x, 9, c)
for x in list(range(80, 88)) + [91, 92, 93, 121, 122, 123, 128, 131]: put(x, 5, 'B')
for x in [22, 94, 109, 129, 130]: put(x, 5, '?')
# troncos (tuberias): x, altura
for x, h in [(28,2),(38,3),(46,4),(57,4),(163,2),(179,2)]:
    for dx in (0, 1):
        for k in range(h): put(x+dx, 12-k, 'T')
# escaleras de madera
def col(x, h):
    for k in range(h): put(x, 12-k, 'S')
for i in range(4): col(134+i, i+1); col(140+i, 4-i); col(148+i, i+1); col(155+i, 4-i)
col(152, 4)
for i in range(8): col(181+i, i+1)
col(189, 8)
# enemigos: Z = zorro, M = mapache
for x in [22, 40, 51, 97, 98, 114, 115, 128, 129, 174]: put(x, 12, 'Z')
for x in [53, 107, 125, 176]: put(x, 12, 'M')
put(81, 4, 'Z'); put(84, 4, 'Z')
# decoracion: a = arbusto (delante), A = arbol (fondo)
for x in [11, 17, 41, 60, 71, 89, 104, 119, 137, 160, 167, 193]:
    if g[12][x] == ' ': put(x, 12, 'a')
for x in [2, 25, 35, 49, 64, 75, 92, 111, 124, 145, 172, 186, 200, 207]:
    if g[12][x] == ' ': put(x, 12, 'A')
put(3, 12, 'P')      # inicio del jugador
put(198, 12, 'F')    # bandera de la UA = meta
# hogueras intermedias (puntos de control)
for x in [74, 117, 161]:
    put(x, 12, 'C')
# luciérnagas (l) y mariposas (m): (x, fila). Fila 11 = 1.5 m, fila 10 = 2.5 m, etc.
def libre(x, r): return g[r][x] == ' '
for x, r in [(13, 11), (27, 9), (38, 8), (49, 10), (57, 7), (69, 9), (79, 11), (87, 9), (97, 10),
             (108, 11), (121, 11), (131, 11), (137, 7), (144, 10), (153, 8), (166, 10), (174, 9),
             (185, 5), (192, 10)]:
    if libre(x, r): put(x, r, 'l')
    else: print("ocupado", x, r, repr(g[r][x]))
put(86, 4, 'm'); put(150, 7, 'm')
open('niveles/nivel_1_1.txt', 'w').write('\n'.join(''.join(r) for r in g) + '\n')
print('\n'.join(''.join(r)[:110] for r in g))
