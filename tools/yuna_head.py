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


def profile_ear():
    """Near ear seen over the hair, with a few locks crossing its root."""
    art = Ink(*SIZE)
    art.path("M55 60 Q51 38 54 12 Q55 7 60 9 Q88 19 110 49 L97 55 L75 56 Z", HAIR, None)
    art.path("M55 60 Q51 38 54 12 Q55 7 60 9 Q88 19 110 49", width=4.4)
    art.path("M59 16 Q63 31 58 52 L56 39 Z", DEEP, None)
    art.path("M65 52 Q61 33 64 21 Q84 30 99 48 L79 48 Z", "#ef9585", width=2.8)
    art.path("M65 23 Q83 33 92 44 Q77 37 69 37 L66 46 Z", "#bb5a5a", None)
    art.path("M63 55 L65 41 L71 45 L73 33 L81 42 L85 39 L92 50 Z", CREAM, width=2.1)
    art.path("M51 62 Q61 50 73 47 L68 54 Q82 45 100 47 L110 49 L98 58 L70 63 Z", HAIR, None)
    art.path("M51 62 Q61 50 73 47 L68 54 Q82 45 100 47", width=2.7)
    return art.finish()


def cat_ear(view, hood, right):
    """The near ear has its own root where it comes through the hair."""
    if view == 1 and not right and not hood:
        art = profile_ear()
        shift = (26, 6)
    else:
        art = ear(view == 0, hood)
        shift = (0, 0)
        if right:
            art = art.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            shift = (-27, 13) if view == 1 else (0, 4)
    layer = Image.new("RGBA", SIZE)
    layer.alpha_composite(art, shift)
    return paper(layer)


def head_order(view, hood):
    parts = ["yuna_ear_left", "yuna_ear_right", "yuna_skin", "yuna_blush",
             "yuna_bob", "yuna_fringe", "yuna_cowl", "yuna_ribbon"]
    if view == 1 and not hood:
        parts.remove("yuna_ear_left")
        parts.insert(parts.index("yuna_cowl"), "yuna_ear_left")
    return parts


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
    """A loose arch with two turned edges that fall onto the shoulders."""
    art = Ink(*SIZE)
    top = 84 - lift
    temple = 129 - lift//2
    art.path("M96 202 Q79 216 50 206 L56 205 Q26 204 10 180 Q18 182 20 179 "
             "Q5 167 8 138 L6 142 Q11 96 22 79 Q28 67 26 56 "
             "Q21 32 24 10 Q25 5 30 7 Q56 15 80 35 Q113 28 151 38 "
             "Q174 19 197 11 Q206 8 206 16 L207 46 Q208 60 203 73 "
             "Q217 98 221 140 L217 132 Q223 159 207 177 L219 174 "
             "Q202 201 177 199 L185 201 Q160 216 132 203 "
             f"C172 194 199 165 188 {temple} C176 {top+2} 153 {top+11} 126 {top+5} "
             f"C86 {top-5} 50 {top+4} 39 {temple} C24 167 54 195 96 202 Z",
             CREAM, width=4.5)
    art.path("M30 16 Q53 24 74 42 L63 41 Q49 43 38 58 Z", "#f39989", width=2.9)
    art.path("M34 21 L56 34 L45 32 L39 51 Z", "#bd6061", None)
    art.path("M164 44 Q182 28 199 22 L196 63 Q182 49 164 44 Z", "#f39989", width=2.9)
    art.path("M194 30 L179 41 L190 38 L194 53 Z", "#bd6061", None)
    # Light on the brow, cool shadows where the cloth rolls away from the face.
    art.path(f"M27 {temple+7} C27 {top+1} 86 {top-24} 142 {top-4} "
             f"Q71 {top-15} 41 {temple-16} Z", "#fff9de", None)
    art.path(f"M144 {top} Q194 {top+1} 201 {temple+20} "
             f"Q193 {temple+1} 185 {temple-15} Q176 {top+8} 144 {top} Z", FOLD, None)
    art.path(f"M30 {temple-6} Q47 {top-10} 96 {top-5}", stroke=SEAM, width=1.65)
    if lift < 30:
        art.path("M76 40 Q92 46 111 46 L100 42 Q121 48 139 45", stroke=SEAM, width=2)
    art.path("M149 47 Q175 50 191 71 L178 63 Q164 54 149 47 Z", FOLD, None)
    art.path("M27 74 Q49 43 76 46 L65 49 Q45 54 27 74 Z", "#fff9dc", None)
    art.path("M12 143 Q20 176 62 192 L48 179 Q64 193 92 203 "
             "Q73 213 53 205 L64 205 Q28 201 16 184 L33 186 Q12 169 12 143 Z", FOLD, None)
    art.path("M211 139 Q207 171 166 191 L178 176 Q157 193 136 203 "
             "Q157 211 177 201 L167 199 Q197 192 211 179 L195 185 Q210 167 211 139 Z",
             FOLD, None)
    art.path("M25 174 Q39 197 79 202 L61 193 Q83 201 96 201", width=2.35)
    art.path("M134 203 Q164 201 185 182 L176 194 Q202 185 208 169", width=2.35)
    art.path("M30 131 Q26 157 45 172 L38 158 Q36 143 30 131 Z", "#fff9de", None)
    art.hatch(52, 62, 3, 3, -5, 8, FOLD)
    art.hatch(186, 83, 3, 3, 5, 10)
    art.hatch(18, 143, 3, 3, 4, 10)
    return paper(art.finish())


def side_cowl(lift=0):
    """The lip projects beyond the fringe and hangs free of the cheek."""
    art = Ink(*SIZE)
    top = 89 - lift
    art.path("M141 201 Q114 216 80 205 L87 209 Q42 207 18 180 L29 181 "
             "Q5 161 10 119 L6 127 Q9 72 61 42 Q60 26 64 10 Q68 3 112 35 "
             "L133 39 Q162 25 176 24 Q184 25 181 62 "
             f"Q204 73 209 {top+7} Q214 {top+14} 207 {top+14} Q169 {top+1} 139 {top+28} "
             f"C111 {top+58} 101 183 141 201 Z", CREAM, width=4.4)
    art.path("M70 17 Q86 24 102 39 L93 38 L74 50 Z", "#f39989", width=2.6)
    art.path("M74 23 L89 33 L79 31 L75 44 Z", "#bd6061", None)
    art.path("M140 40 Q161 28 175 27 L174 54 Z", FOLD, None)
    art.path(f"M117 {top+45} Q144 {top-14} 200 {top+7} "
             f"Q146 {top+1} 117 {top+45} Z", "#fff9de", None)
    art.path(f"M107 {top+42} Q129 {top-4} 184 {top}", stroke=SEAM, width=1.65)
    art.path("M103 177 Q95 152 114 130 Q98 164 124 190 L107 178 Z", FOLD, None)
    art.path("M17 120 Q19 164 78 185 L67 172 Q92 188 128 200 "
             "Q102 210 84 201 Q48 196 33 181 L47 186 Q17 168 17 120 Z", FOLD, None)
    art.path("M24 159 Q47 191 92 195 L74 184 Q103 199 134 201", width=2.4)
    art.path("M91 54 Q109 51 132 59 L121 54 Q143 53 159 63", stroke=SEAM, width=2)
    art.path("M25 99 Q41 58 75 53 Q46 66 25 99 Z", "#fff5d8", None)
    art.hatch(46, 105, 4, 3, -6, 13, FOLD)
    art.hatch(87, 92, 4, 3, -6, 9)
    return paper(art.finish())


def back_cowl():
    art = Ink(*SIZE)
    art.path("M25 72 Q20 30 25 11 Q27 6 32 9 Q65 20 81 35 "
             "Q113 28 151 38 Q175 20 199 11 Q210 9 204 72 "
             "Q218 103 219 126 L215 120 Q224 155 207 172 L216 168 "
             "Q203 191 175 198 L181 199 Q150 214 113 205 "
             "Q72 215 46 199 L54 198 Q24 194 12 168 L20 175 "
             "Q4 154 11 121 L6 130 Q9 100 25 72 Z", CREAM, width=4.5)
    art.path("M32 16 L49 49 L34 42 Z", FOLD, None)
    art.path("M200 21 L184 52 L194 46 Z", FOLD, None)
    art.path("M15 136 Q29 177 84 180 L70 169 Q125 197 177 161 L166 175 "
             "Q202 163 212 138 Q203 177 187 182 L201 179 "
             "Q183 201 114 202 Q78 207 50 197 L60 196 Q24 187 15 136 Z", FOLD, None)
    art.path("M109 34 Q130 98 116 154 Q111 174 115 184", stroke=SEAM, width=2)
    art.path("M23 163 Q46 192 89 194 L74 184 Q103 196 133 192", width=2.3)
    art.path("M130 200 Q163 196 189 174 L178 190 Q199 182 204 167", width=2.3)
    art.hatch(53, 119, 5, 4, -9, 16)
    art.hatch(182, 143, 4, 4, -10, 13)
    for i, x in enumerate((115, 118, 120, 119, 116, 114)):
        y = 56+i*22
        art.path(f"M{x-6} {y} L{x+6} {y-3}", stroke=SEAM, width=1.6)
    return paper(art.finish())


def fabric(view, lift=0):
    return back_cowl() if view == 2 else (front_cowl, side_cowl)[view](lift)


def hood_inset(view, lift):
    """Keep the face and fringe beneath the rim, with overlap for filtering."""
    inset = Ink(*SIZE)
    if view == 0:
        inset.path(f"M29 {68-lift} L199 {68-lift} L202 167 "
                   "Q187 189 142 198 L88 198 Q34 185 27 158 Z", "#ffffff", None)
    elif view == 1:
        inset.path(f"M103 {67-lift} L182 {67-lift} L201 {104-lift} "
                   "L211 152 L194 196 L122 196 L99 174 Z", "#ffffff", None)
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
    return {name: layers[name] for name in head_order(view, hood)}


def joint(part, view):
    """Editor pivots use the drawing space, with Y pointing down."""
    if part == "yuna_ear_left":
        return (104, 59) if view == 1 else (55, 60)
    if part == "yuna_ear_right":
        return (146, 77) if view == 1 else (173, 64)
    if part == "yuna_fringe":
        return 114, 48
    if part == "yuna_ribbon":
        return [(39, 105), (86, 102), (177, 106)][view]
    return NECK
