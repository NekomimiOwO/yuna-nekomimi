"""Original ink paths in a common 228 x 222 head space. No eyes are drawn."""
from PIL import Image, ImageChops

from yuna_ink import Ink, INK, paper

SIZE = (228, 222)
NECK = (114, 191)
HAIR = "#754846"
DEEP = "#482934"
WARM = "#925749"
SHINE = "#bf7960"
SKIN = "#ffdbb3"
CREAM = "#ffe9bf"
FOLD = "#e4d6c6"
SEAM = "#847680"
SHADE = "#c79177"
RED = "#d94d49"
GOLD = "#ffc354"


def complexion(view):
    face = Ink(*SIZE)
    blush = Ink(*SIZE)
    if view == 2:
        return face.finish(), blush.finish()
    if view == 0:
        face.path("M47 116 Q49 65 111 62 Q180 61 184 119 C190 167 165 194 116 195 C75 193 39 178 47 116 Z",
                  SKIN, width=4)
        face.path("M52 118 L185 113 Q180 151 166 172 L160 143 Q151 150 137 150 L139 142 Q117 154 101 152 L104 148 Q92 150 79 146 L74 150 L66 147 Z",
                  "#eeb592", None)
        marks = [(85, 166), (147, 166)]
    else:
        face.path("M91 110 Q148 71 181 118 Q191 131 190 149 L195 156 L190 160 Q188 188 148 194 Q86 197 82 158 Z",
                  SKIN, width=4)
        face.path("M105 110 L181 119 L187 148 L173 146 L178 153 L150 150 L132 171 Z", "#eeb592", None)
        marks = [(147, 166)]
    for x, y in marks:
        blush.oval((x-12, y-7, x+12, y+7), "#f49782")
        blush.hatch(x-4, y-4, 3, 5, -4, 8, "#c6494c")
        sign = -1 if x < 100 or view == 1 else 1
        for i in range(2):
            a = x - 2 * sign
            b = y - 2 + i * 6
            blush.path(f"M{a} {b} L{a+17*sign} {b-4+8*i} L{a+sign} {b+2.3} Z", INK, None)
    return paper(face.finish()), paper(blush.finish())


def ear(front, hood):
    art = Ink(*SIZE)
    # Tips are slightly rounded, the lower tufts tuck behind the bob.
    art.path("M36 99 Q21 65 28 14 Q29 9 34 11 Q69 22 93 54 L78 98 Z",
             CREAM if hood else HAIR, width=4.5)
    if front:
        art.path("M39 74 Q32 50 36 24 Q57 34 77 58 L68 79 Z", "#ef9585", width=2.8)
        art.path("M37 27 Q55 37 67 57 Q56 47 43 43 L40 65 Z", "#bb5a5a", None)
        if hood:
            art.path("M33 20 Q31 50 38 65", stroke=SHADE, width=2)
        else:
            art.path("M39 73 L39 49 L47 54 L48 39 L55 49 L59 43 L71 67 Z", "#ffe6bd", width=2)
            art.hatch(48, 58, 3, 3, 0, 7, SHADE)
    else:
        art.path("M32 15 L43 61 L34 57 Z", SHADE if hood else DEEP, None)
        art.hatch(44, 38, 4, 4, -6, 11)
    return art.finish()


def cat_ear(view, hood, right):
    """The outer ear in profile sits a little higher than the far ear."""
    art = ear(view == 0 or (view == 1 and not right), hood)
    if right:
        art = art.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        shift = (-23, 13) if view == 1 else (0, 4)
    else:
        shift = (37, 0) if view == 1 else (0, 0)
    layer = Image.new("RGBA", SIZE)
    layer.alpha_composite(art, shift)
    return paper(layer)


def bob(view):
    art = Ink(*SIZE)
    if view == 1:
        art.path("M27 93 C28 21 134 17 174 68 Q204 90 201 134 L194 128 L199 145 L185 139 L180 149 L176 139 L159 150 L161 135 L144 150 L138 137 Q130 168 149 194 L124 184 Q125 196 133 205 Q96 202 86 184 L83 204 Q63 197 53 177 L45 189 L34 160 L18 170 L27 143 L10 148 Q25 130 25 111 L12 114 Z",
                 HAIR, width=4.4)
        art.path("M20 143 L39 131 Q28 155 45 179 L54 158 Q73 193 80 196 L84 163 Q92 189 124 199 L117 177 L138 187 Q118 155 133 124 L139 126 L145 141 L170 119 L164 144 L176 132 L182 143 L186 137 L196 142 L194 128 L171 110 Q161 115 135 108 L138 124 Q114 106 98 126 L101 105 Q91 125 70 123 L75 106 Q40 127 20 143 Z",
                 DEEP, None)
        art.path("M34 121 Q50 60 117 51 Q67 69 59 111 L58 96 Z", WARM, None)
        art.path("M54 158 C67 179 89 170 85 126 Q103 160 134 165 Q120 145 133 111 C139 138 145 142 145 142 Q166 131 160 99 Q176 126 165 136 Q183 125 180 101",
                 stroke=INK, width=2.7)
        art.path("M77 83 Q57 130 75 143 L70 128 L81 136 Q71 115 86 83 Z", SHINE, None)
        art.path("M128 57 Q173 66 183 98 L172 88 L173 95 Z", WARM, None)
        art.path("M82 174 Q95 172 96 151", width=2)
        art.path("M91 49 C137 18 161 91 152 117 L145 101 L140 130", width=2.0)
        art.path("M91 69 C109 65 122 79 117 112 L112 101 L108 118", width=2.2)
        art.path("M33 93 Q41 62 74 54 L59 70 L66 64 Z", DEEP, None)
        art.hatch(95, 83, 3, 4, -3, 11, SHINE)
        art.hatch(117, 134, 4, 3, 4, 12)
        art.hatch(42, 114, 3, 4, -5, 12)
    else:
        bottom = ("Q193 177 184 188 L166 178 Q164 191 154 199 L146 186 Q137 199 129 205 L115 194 L106 201 L94 191 L73 203 L69 182 L50 190 "
                  if view == 2 else
                  "Q189 179 192 195 Q176 190 169 181 L165 202 Q149 195 144 183 Q166 173 167 133 L59 132 Q65 178 83 188 Q74 201 60 206 L61 185 Q56 193 41 197 ")
        art.path("M32 87 C51 14 174 14 194 87 Q204 105 215 109 L201 110 Q204 139 216 149 L202 143 Q199 153 210 177 L194 166 "
                 + bottom + "Q32 190 31 171 L15 183 Q17 163 24 147 L10 155 Q23 135 23 117 L10 124 Q31 100 32 87 Z",
                 HAIR, width=4.5)
        art.path("M28 123 Q23 162 39 177 L44 160 L49 188 L68 179 L65 198 L79 187 L56 124 Z", DEEP, None)
        art.path("M168 125 L149 185 L161 196 L167 176 L184 191 L187 154 L202 169 L191 121 Z", DEEP, None)
        art.hatch(39, 150, 4, 4, 4, 15, WARM)
        art.hatch(182, 145, 4, 3, -3, 17, WARM)
        if view == 2:
            art.path("M44 80 Q105 14 166 65 Q133 59 121 77 L127 62 Q78 66 49 109 Z", WARM, None)
            art.path("M34 138 Q49 161 66 151 L62 166 Q83 165 92 139 L95 160 Q129 156 145 129 L143 148 L170 137 L184 154 L152 188 L151 171 L131 199 L114 185 L105 196 L95 182 L76 198 L72 167 L52 180 Z", DEEP, None)
            for d in ("M53 82 Q32 129 61 163 L60 150 Q84 165 93 120",
                      "M99 63 Q64 97 83 136 L84 120 Q94 142 116 148",
                      "M133 72 Q151 137 112 165 L138 154 L131 174",
                      "M167 97 Q187 131 166 157 L171 146 Q155 161 142 161",
                      "M49 131 L50 151 L39 141"):
                art.path(d, width=2.2)
            art.hatch(107, 148, 5, 5, -7, 13)
            art.hatch(132, 81, 3, 4, 3, 14, SHINE)
    return art.finish()


def bangs(view, hood):
    art = Ink(*SIZE)
    if view == 0:
        art.path("M36 85 Q48 43 100 40 Q143 26 176 63 Q195 81 193 103 Q197 119 206 125 L187 124 Q186 145 191 158 Q166 147 157 128 Q153 141 139 147 L142 130 Q126 149 108 148 L113 137 Q100 145 82 145 L88 128 Q74 143 64 143 L64 131 Q47 160 37 164 L40 131 L21 141 Q36 115 36 85 Z",
                 HAIR, width=3.9)
        art.path("M37 124 L45 118 L43 149 Q59 132 72 104 Q65 125 69 134 L82 122 L94 103 L91 134 Q116 127 124 109 L117 142 Q146 126 147 101 L147 135 L157 117 L184 148 L181 115 L196 121 L186 103 Q187 87 173 70 Q186 103 167 112 L157 93 L145 78 Q154 117 125 127 L127 109 Q109 122 101 122 L100 94 L82 105 L63 91 L50 117 Z",
                 DEEP, None)
        art.path("M45 83 Q89 24 142 53 L120 54 L134 58 Q95 58 80 84 L85 67 Q73 72 62 87 L64 77 Z",
                 WARM, None)
        art.path("M89 115 Q96 66 115 62 L106 78 L119 71 L100 103 L96 95 Z", WARM, None)
        art.path("M134 71 Q160 88 154 112 Q150 93 144 93 L145 101 Z", SHINE, None)
        art.path("M49 101 L58 85 L55 99 L64 94 L54 110 L55 102 Z", SHINE, None)
        art.path("M68 69 Q46 105 51 125 L56 115 Q52 135 40 151", width=2.2)
        art.path("M86 69 Q61 113 68 134 L79 121", width=2.3)
        art.path("M106 62 Q84 88 89 127 L99 114 L94 128", width=2.4)
        art.path("M118 52 Q142 93 112 138 L125 128", width=2.4)
        art.path("M148 57 Q184 75 174 116 L168 102 Q169 125 186 145", width=2.1)
        art.path("M33 110 Q49 103 51 85 L36 99 Z", DEEP, None)
        art.path("M102 55 Q79 63 68 89 L66 79 L59 92 Q72 60 102 55 Z", "#ac6652", None)
        art.path("M148 49 Q180 66 185 90 L181 86 L180 92 Q171 61 148 49 Z", WARM, None)
        art.hatch(110, 92, 4, 3, -5, 10, "#513039")
        art.hatch(72, 83, 3, 3, -3, 9, "#513039")
        art.hatch(131, 66, 3, 4, 3, 11, "#513039")
        art.hatch(89, 119, 3, 3, -4, 11)
        art.hatch(158, 102, 3, 3, 4, 13)
    if view == 1:
        art.path("M124 49 Q166 46 189 85 Q204 110 201 138 L195 133 L199 147 L184 141 L174 150 L172 137 L157 148 L158 134 Q150 143 139 149 L143 123 L132 137 Q133 115 121 90 Q138 100 139 116 Q150 76 124 49 Z",
                 HAIR, width=3.1)
        art.path("M145 141 L149 106 L155 118 L161 100 L162 139 L172 126 L175 109 L176 142 L188 122 L195 141 L195 132 L199 135 L190 106 L182 120 L178 94 L171 111 L160 84 L157 110 L150 102 Z",
                 DEEP, None)
        art.path("M139 55 Q183 68 184 104 L174 90 L175 98 Q162 69 139 55 Z", WARM, None)
        art.path("M154 78 Q175 104 159 136", width=2.2)
        art.path("M178 77 Q193 103 177 133", width=2.3)
        art.hatch(151, 77, 3, 3, 4, 10, SHINE)
    if not hood:
        art.path("M107 47 Q97 30 84 39 Q87 23 106 31 Q106 15 128 9 Q141 5 145 19 Q122 9 119 43 Z",
                 HAIR, width=3.6)
        art.path("M109 38 Q113 18 127 14 L117 26 Z", SHINE, None)
    return art.finish()


def front_cowl(lift=0):
    """The folded edge runs from one shoulder over the fringe to the other."""
    art = Ink(*SIZE)
    # The nape stays at the neck pivot while the hands draw the brow down.
    top = 109-lift
    temple = 139-lift//2
    art.path("M103 201 L88 205 Q51 203 29 179 L33 180 "
             "Q5 165 12 130 L8 137 Q8 104 21 83 Q27 69 26 58 "
             "Q21 32 24 10 Q25 5 30 7 Q56 15 80 35 Q113 28 151 38 "
             "Q174 19 197 11 Q206 8 206 16 L207 46 Q208 60 203 73 "
             "Q217 101 214 125 L219 115 Q223 153 201 174 L209 172 "
             "Q192 194 154 201 L138 206 L124 201 "
             f"Q169 177 164 {temple} Q161 {top-4} 128 {top+2} "
             f"Q72 {top-4} 64 {temple} Q58 178 103 201 Z",
             CREAM, width=4.6)
    art.path("M30 16 Q53 24 74 42 L63 41 Q49 43 38 58 Z", "#f39989", width=2.9)
    art.path("M34 21 L56 34 L45 32 L39 51 Z", "#bd6061", None)
    art.path("M164 44 Q182 28 199 22 L196 63 Q182 49 164 44 Z", "#f39989", width=2.9)
    art.path("M194 30 L179 41 L190 38 L194 53 Z", "#bd6061", None)
    # One cream edge above the fringe. Small highlights follow the cloth,
    # leaving the same uninterrupted fabric from the ears to the cheeks.
    art.path(f"M56 {temple+4} Q57 {top-8} 111 {top-5} "
             f"Q67 {top-1} 56 {temple+4} Z", "#fff9de", None)
    art.path(f"M141 {top-4} Q177 {top-1} 170 {temple+9} "
             f"Q168 {top+7} 141 {top-4} Z", FOLD, None)
    art.path("M12 133 Q20 158 52 176 L40 161 Q58 183 93 201 "
             "L65 196 L39 181 L46 183 Q16 167 12 133 Z", FOLD, None)
    art.path("M207 113 Q217 158 159 187 L171 171 L133 202 "
             "Q179 192 197 167 L186 174 Q204 152 207 113 Z", FOLD, None)
    art.path("M76 40 Q92 46 111 46 L100 42 Q121 48 139 45", None, SEAM, 2)
    art.path("M149 47 Q177 50 194 76 L178 66 Q165 54 149 47 Z", FOLD, None)
    art.path("M27 74 Q49 43 76 46 L65 49 Q45 54 27 74 Z", "#fff9dc", None)
    art.path("M34 154 Q45 177 80 192 L65 179 Q81 191 102 200", None, INK, 2.5)
    art.path("M127 201 Q160 189 178 167 L167 184 Q189 175 195 157", None, INK, 2.5)
    art.hatch(50,65,4,3,-5,9,FOLD)
    art.hatch(181,88,4,3,5,11)
    art.hatch(23,139,3,3,5,10)
    return paper(art.finish())


def side_cowl(lift=0):
    """Profile of the same single cream edge. Tuck its lower end under the jaw."""
    art = Ink(*SIZE)
    top = 112-lift
    art.path("M129 201 Q106 211 84 200 L88 204 Q44 195 24 165 L31 167 "
             "Q7 141 12 114 L15 120 Q15 67 61 42 Q60 26 64 10 Q68 3 112 35 "
             "L133 39 Q162 25 176 24 Q184 25 181 62 "
             f"Q199 83 202 {top+2} Q170 {top-3} 151 {top+18} "
             "Q131 171 147 189 L131 200 Z", CREAM, width=4.3)
    art.path("M70 17 Q86 24 102 39 L93 38 L74 50 Z", "#f39989", width=2.6)
    art.path("M74 23 L89 33 L79 31 L75 44 Z", "#bd6061", None)
    art.path("M140 40 Q161 28 175 27 L174 54 Z", FOLD, None)
    art.path(f"M139 {top+23} Q151 {top-9} 189 {top-6} "
             f"Q158 {top-4} 139 {top+23} Z", "#fff9de", None)
    art.path("M135 186 Q124 161 138 141 L134 156 Q131 173 135 186 Z", FOLD, None)
    art.path("M21 107 Q23 155 70 179 L60 166 Q80 186 109 201 "
             "L88 196 Q53 188 31 166 L41 169 Q21 154 21 107 Z", FOLD, None)
    art.path("M31 158 Q50 182 94 194 L80 183 Q96 194 114 198", None, INK, 2.3)
    art.path("M91 54 Q109 51 132 59 L121 54 Q143 53 159 63", None, SEAM, 2)
    art.path("M30 88 Q51 52 75 53 Q50 63 30 88 Z", "#fff5d8", None)
    art.hatch(47,106,4,3,-6,13,FOLD)
    art.hatch(94,92,4,3,-6,9)
    return paper(art.finish())


def back_cowl():
    art = Ink(*SIZE)
    art.path("M25 72 Q20 30 25 11 Q27 6 32 9 Q65 20 81 35 "
             "Q113 28 151 38 Q175 20 199 11 Q210 9 204 72 "
             "Q218 111 215 124 L220 119 Q225 164 178 189 L184 189 "
             "Q122 214 71 197 L75 199 Q8 180 13 123 L8 129 Q10 99 25 72 Z",
             CREAM, width=4.5)
    art.path("M32 16 L49 49 L34 42 Z", FOLD, None)
    art.path("M200 21 L184 52 L194 46 Z", FOLD, None)
    art.path("M17 118 Q30 162 91 173 L78 166 Q140 193 207 146 "
             "Q179 196 108 199 Q35 190 17 137 Z", FOLD, None)
    art.path("M109 34 Q131 117 113 200", stroke=SEAM, width=2)
    art.path("M34 153 Q58 181 101 186 L82 177 Q101 186 110 186", width=2.2)
    art.path("M127 193 Q158 188 180 172", width=2.1)
    art.hatch(52,119,5,4,-9,16)
    art.hatch(182,149,4,4,-10,13)
    for i in range(6):
        y = 57+i*22
        art.path(f"M114 {y} L126 {y-3}", stroke=SEAM, width=1.6)
    return paper(art.finish())


def fabric(view, lift=0):
    return back_cowl() if view == 2 else (front_cowl, side_cowl)[view](lift)


def hood_inset(view, lift):
    """Keep the face and fringe beneath the rim, with overlap for filtering."""
    inset = Ink(*SIZE)
    if view == 0:
        inset.path(f"M49 {91-lift} L177 {91-lift} L178 166 "
                   "Q169 185 134 198 L90 198 Q49 179 49 155 Z", "#ffffff", None)
    elif view == 1:
        inset.path(f"M121 {85-lift} L190 {85-lift} L201 {114-lift} "
                   "L211 151 L194 196 L143 196 L121 176 Z", "#ffffff", None)
    # The rear view is entirely fabric.
    return inset.finish().getchannel("A")


def charm(view, hood):
    art = Ink(*SIZE)
    # The hood covers the hair ribbon. Only its own repair stitch is visible.
    if hood:
        px = (45, 75, 48)[view]
        art.path(f"M{px} 46 L{px+9} 60", stroke="#9b3535", width=3)
        art.path(f"M{px} 57 L{px+13} 49", stroke="#9b3535", width=3)
        return art.finish()
    x, y = [(39, 105), (86, 102), (177, 106)][view]
    art.path(f"M{x-3} {y+1} L{x-16} {y-11} L{x-20} {y+5} L{x-3} {y+5} L{x+13} {y+12} L{x+16} {y-6} Z", RED, width=2.7)
    art.path(f"M{x-3} {y+2} L{x-15} {y+24} L{x-7} {y+20} L{x-4} {y+27} L{x+1} {y+3} Z", RED, width=2.3)
    art.oval((x-6, y-4, x+5, y+7), GOLD, INK, 2.3)
    art.oval((x-3, y-2, x, y+1), "#fff7d4")
    return art.finish()


def head_parts(view, hood, lift=0):
    skin, blush = complexion(view)
    layers = {
        "yuna_ear_left": cat_ear(view, hood, False),
        "yuna_ear_right": cat_ear(view, hood, True),
        "yuna_skin": skin,
        "yuna_blush": blush,
        "yuna_bob": paper(bob(view)),
        "yuna_fringe": paper(bangs(view, hood)),
        "yuna_cowl": fabric(view, lift) if hood else Image.new("RGBA", SIZE),
        "yuna_ribbon": charm(view, hood),
    }
    if hood:
        # The ears are already part of the cowl's contour. A second set of
        # ears underneath would poke out around the seams in profile.
        for name in ("yuna_ear_left", "yuna_ear_right"):
            layers[name] = Image.new("RGBA", SIZE)
        mask = hood_inset(view, lift)
        for name in ("yuna_skin", "yuna_blush", "yuna_bob", "yuna_fringe"):
            layer = layers[name]
            layer.putalpha(ImageChops.multiply(layer.getchannel("A"), mask))
    return layers


def joint(part, view):
    """Editor pivots use the drawing space, with Y pointing down."""
    if part == "yuna_ear_left":
        return (88, 60) if view == 1 else (55, 60)
    if part == "yuna_ear_right":
        return (150, 77) if view == 1 else (173, 64)
    if part == "yuna_fringe":
        return 114, 48
    if part == "yuna_ribbon":
        return [(39, 105), (86, 102), (177, 106)][view]
    return NECK
