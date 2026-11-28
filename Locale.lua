-- ForeverCube - texts. English is the base; German is used on German clients.
ForeverCube = ForeverCube or {}
local L = {}
ForeverCube.L = L

---------------------------------------------------------------- English
L.TITLE = "FOREVER CUBE"
L.SUBTITLE = "The Cube of Azeroth"
L.ON, L.OFF = "on", "off"
L.SOUND = "Sound"
L.NO_3D = "This client cannot draw 3D surfaces. The net view is used instead."
L.USAGE_SIZE = "Usage: /fcube size 2-10"
L.USAGE_VIEW = "Usage: /fcube view bird | top | net"
L.USAGE_SCALE = "Usage: /fcube scale 0.6-1.6"
L.USAGE_TUTORIAL = "Usage: /fcube tutorial off | beginner | advanced | speed"
L.HELP = {
    "/fcube - open/close the window",
    "/fcube new - scramble,  /fcube size 2-10 - cube size",
    "/fcube view bird|top|net,  /fcube tutorial off|beginner|advanced|speed,  /fcube options",
    "/fcube lb - leaderboard, /fcube keys - keyboard on/off, /fcube sound, /fcube minimap, /fcube scale 1.0, /fcube resetpos",
}
L.SIZE = "Size"
L.VIEW = "View"
L.VIEW_BIRD, L.VIEW_TOP, L.VIEW_NET = "Bird", "Top", "Net"
L.NEW = "Scramble"
L.UNDO = "Undo"
L.LAYER = "Layer"
L.TURNS = "Turn"
L.CAMERA = "Camera"
L.MOVES = "Moves"
L.TIME = "Time"
L.BEST = "Best"
L.NONE = "-"
L.SOLVED = "SOLVED!"
L.SOLVED_RECORD = "New best time!"
L.SOLVED_ASSISTED = "Solved with help - does not count as a best time."
L.SOUND_ON, L.SOUND_OFF = "Sound: on", "Sound: off"
L.LEADERBOARD = "Leaderboard"
L.LB_GUILD, L.LB_FRIENDS, L.LB_PERSONAL = "Guild", "Friends", "Personal"
L.LB_REFRESH = "Refresh"
L.LB_CLOSE = "Close"
L.LB_RANK, L.LB_NAME, L.LB_TIME = "#", "Player", "Time"
L.LB_EMPTY = "No times yet. Only players with ForeverCube installed appear here."
L.LB_NOTE = "Times are self-reported. Friends must be mutual character friends."
L.YOU = "You"

L.TUTORIAL = "Tutorial"
L.TUT_OFF, L.TUT_BEGINNER, L.TUT_ADVANCED = "Off", "Beginner", "Advanced"
L.TUT_CHOOSE = "Choose Beginner (every turn is shown on the cube) or Advanced (patterns only)."
L.TUT_DO = "Show & do next turn"
L.TUT_UNDO = "Wrong turn - turn it back:"
L.TUT_REPLAN = "New solution calculated."
L.TUT_UNAVAILABLE = "The tutorial is available for 2x2 and 3x3. Larger cubes will follow in a later version."
L.TUT_DONE = "Done! The cube is solved."
L.TUT_FRONT = "Front: %s side"
L.TUT_PATTERN = "Pattern"
L.TUT_IN_PATTERN = "turn %d of %d"
L.TUT_STAGE = "Stage %d/%d: %s"
L.TUT_REMAIN = "%d turns left"
L.TUT_KEY = "Key"
L.TUT_CROSS_EDGE = "Bring the %s/%s edge down"
L.TUT_HINT_KEYS = "Keys: %s up, %s down, %s left, %s right, %s front, %s back. Shift = counter-clockwise, 1-0 = layer"
L.OPTIONS = "Options"
L.OPT_SPEED = "Turn animation"
L.OPT_BOOK_SPEED = "Move book animation"
L.SPEED_SLOW, L.SPEED_MID, L.SPEED_FAST, L.SPEED_INSTANT = "Slow", "Medium", "Fast", "Very fast"
L.OPT_SCALE = "Window size"
L.OPT_SOUND, L.OPT_COMBAT, L.OPT_MINIMAP, L.OPT_LOCK = "Sound", "Hide in combat", "Minimap button", "Lock middle"
L.OPT_KEYS = "Key bindings"
L.OPT_CAPTURE = "Use keyboard"
L.KEYS_FREE = "Keyboard is free for the game (walking etc.). Turn the cube with the mouse or the buttons - switch in Options."
L.OPT_KEYS_HINT = "Click a box and press a key. Right click clears it. Shift always turns counter-clockwise, 1-0 select the layer."
L.OPT_KEYS_RESET = "Default keys"
L.OPT_PRESS_KEY = "Press key..."
L.ACTION_NAMES = {
    faceU = "Top face", faceD = "Bottom face", faceL = "Left face", faceR = "Right face",
    faceF = "Front face", faceB = "Back face", undo = "Undo", view = "Switch view",
    next = "Tutorial: next turn", book = "Move book", camLeft = "Camera left", camRight = "Camera right",
    camUp = "Camera up", camDown = "Camera down",
}
L.KEY_NAMES = {
    SPACE = "Space", BACKSPACE = "Backspace", LEFT = "Left", RIGHT = "Right", UP = "Up", DOWN = "Down",
    ENTER = "Enter", TAB = "Tab", DELETE = "Delete", INSERT = "Insert", HOME = "Home", END = "End",
    PAGEUP = "PgUp", PAGEDOWN = "PgDn",
}
L.ERROR = "Error"
L.COLOR_NAMES = { "Yellow", "White", "Blue", "Green", "Red", "Orange" }
-- {D} = colour of the bottom centre, {U} = colour of the top centre
L.STAGE_NAMES = {
    "{D} cross", "{D} corners", "Middle layer", "{U} cross",
    "{U} edges", "Place {U} corners", "Twist {U} corners",
}
L.STAGE_NAMES_2 = { [2] = "Bottom layer", [6] = "Place top corners", [7] = "Twist top corners" }
L.STAGE_TEXT = {
    "Build a cross on the {D} bottom face. Each {D} edge must also match the centre colour on its side.",
    "Insert the four {D} corners: turn the corner above its slot, then insert it with the pattern that fits where {D} is pointing.",
    "Place the four middle layer edges: line the edge up on top, then insert it to the right or to the left.",
    "Make a {U} cross on top. Line: F R U R' U' F', angle: F U R U' R' F'.",
    "Turn the {U} edges so they match the side centres (Sune / Anti-Sune).",
    "Move the {U} corners to their correct places. They may still be twisted.",
    "Twist each {U} corner at front-right (R' D' R D twice, or D' R' D R twice) until {U} is on top. The lower layers come back at the end.",
}
L.STAGE_TEXT_2 = {
    [2] = "Solve the bottom layer first: insert the four corners with the right-hand trick.",
    [6] = "Move the top corners to their correct places. They may still be twisted.",
    [7] = "Twist each top corner at front-right with R' D' R D until it fits. The bottom layer comes back at the end.",
}
L.ALG_NAMES = {
    cornerR = "Insert corner (colour faces right)", cornerF = "Insert corner (colour faces front)",
    cornerU = "Insert corner (colour faces up)", lift = "Lift corner out",
    right = "Insert edge right", left = "Insert edge left",
    ycross = "Top cross (line)", ycrossL = "Top cross (angle)", sune = "Sune", antisune = "Anti-Sune",
    niklas = "Corner swap (Niklas)", twist = "Twist corner", twistBack = "Twist corner (reverse)",
    auf = "Align top layer", next = "Next corner to front-right", cross = "Edge into the cross",
}
L.AUF_SEQ = "U / U' / U2"
L.FACE_WORDS = {
    U = "top face", D = "bottom face", F = "front face",
    B = "back face", R = "right face", L = "left face",
}
L.DIR_CW, L.DIR_CCW, L.DIR_HALF = "clockwise", "counter-clockwise", "half turn"
L.MINIMAP_LEFT = "Left click: open / close"
L.MINIMAP_RIGHT = "Right click: scramble"
L.MINIMAP_DRAG = "Drag: move around the minimap"
L.HELP_MOUSE = "Mouse: drag a sticker = turn layer, drag background or right-drag = camera, wheel = zoom"
L.CENTER_FREE, L.CENTER_LOCKED = "Middle: free", "Middle: locked"
L.CENTER_TIP = "Locked: the middle layer of odd cubes cannot be turned, so the centres always stay in place."
L.CENTER_BLOCKED = "The middle layer is locked (button in the Turn panel)."
L.MOVEBOOK = "Move book"
L.MOVEBOOK_DO = "Do"
L.MOVEBOOK_BACK = "Reverse"
L.MOVEBOOK_HINT = "Hold the side named as front towards you. Moves follow the current view."


---------------------------------------------------------------- speed method + 4x4 (English)
L.TUT_SPEED = "Speed"
L.TUT_TIP_OFF = "Tutorial off."
L.TUT_TIP_BEGINNER = "Beginner method: every turn is shown on the cube."
L.TUT_TIP_ADVANCED = "Beginner method, but only the stage and the pattern are shown."
L.TUT_TIP_SPEED = "Faster method (F2L, 2-look OLL and PLL): far fewer turns, every turn is shown."
L.TUT_SPEED_2X2 = "On the 2x2 the speed mode uses the beginner method."
L.TUT_BUSY = "Calculating the solution..."
L.TUT_UNAVAILABLE = "The tutorial covers 2x2, 3x3 and 4x4. Bigger cubes work like the 4x4: build the centres, pair the edges, then solve like a 3x3."
L.LAYER_WORDS = "layer %d (%s)"
L.F2L_SEQ = "Intuitive - no fixed pattern"
L.TUT_HINT_KEYS = "Keys: %s up, %s down, %s left, %s right, %s front, %s back. Shift = counter-clockwise, 1-0 = layer for the next turn"
L.STAGE_NAMES[11] = "F2L: corner + edge pairs"
L.STAGE_NAMES[12] = "OLL 1: top cross ({U})"
L.STAGE_NAMES[13] = "OLL 2: whole top ({U})"
L.STAGE_NAMES[14] = "PLL 1: top corners"
L.STAGE_NAMES[15] = "PLL 2: top edges"
L.STAGE_NAMES[20] = "Bottom centre ({D})"
L.STAGE_NAMES[21] = "Top centre ({U})"
L.STAGE_NAMES[22] = "Side centres"
L.STAGE_NAMES[23] = "Pair the edges"
L.STAGE_NAMES[24] = "OLL parity"
L.STAGE_NAMES[25] = "PLL parity"
L.STAGE_TEXT[11] = "Join a {D} corner with its middle-layer edge in the top layer and insert both at once. There is no fixed pattern; the arrows show one short way."
L.STAGE_TEXT[12] = "Orient the top edges: line -> F R U R' U' F', angle -> F U R U' R' F'."
L.STAGE_TEXT[13] = "Turn the top corners until the whole top is {U}: Sune, Anti-Sune, H, Pi, Headlights, T or L."
L.STAGE_TEXT[14] = "Swap the top corners into place: T perm (neighbours) or Y perm (diagonal)."
L.STAGE_TEXT[15] = "Cycle the top edges into place: Ua or Ub perm, H perm for opposite pairs."
L.STAGE_TEXT[20] = "Collect the four {D} centre pieces on the bottom: line a piece up below an inner layer, lift it in, turn the face, inner layer back."
L.STAGE_TEXT[21] = "The same for the top ({U}). Inner layers that pass the bottom bring their pieces back, so the bottom stays intact."
L.STAGE_TEXT[22] = "Build the four side centres in the colour order of the corners. Inner layers parallel to top and bottom do not touch them."
L.STAGE_TEXT[23] = "Every edge has two pieces. Line up two matching pieces, join them with an inner layer, move the finished edge away (flip pattern) and turn the inner layer back. Single pieces can also be swapped with a 3-cycle."
L.STAGE_TEXT[24] = "4x4 special case: one top edge is flipped, which never happens on a 3x3. One long pattern fixes it."
L.STAGE_TEXT[25] = "4x4 special case: two edges are swapped. A short pattern with inner layers swaps them back."
L.ALG_NAMES.f2l = "F2L pair"
L.ALG_NAMES.ocllH, L.ALG_NAMES.ocllPi, L.ALG_NAMES.ocllU = "OLL: H", "OLL: Pi", "OLL: Headlights"
L.ALG_NAMES.ocllT, L.ALG_NAMES.ocllL = "OLL: T", "OLL: L"
L.ALG_NAMES.tperm, L.ALG_NAMES.yperm = "T perm", "Y perm"
L.ALG_NAMES.uaperm, L.ALG_NAMES.ubperm, L.ALG_NAMES.hperm = "Ua perm", "Ub perm", "H perm"
L.ALG_NAMES.center = "Insert centre piece"
L.ALG_NAMES.pairEdge = "Slice - flip - slice"
L.ALG_NAMES.edgeSetup = "Bring the edge pieces into place"
L.ALG_NAMES.edgeFlip = "Swap edge pieces (parity)"
L.ALG_NAMES.wingCycle = "Edge piece 3-cycle"
L.ALG_NAMES.ollParity = "OLL parity"
L.ALG_NAMES.pllParity = "PLL parity"

---------------------------------------------------------------- German
local locale = GetLocale and GetLocale() or "enUS"
if locale == "deDE" then
    L.SUBTITLE = "Der Würfel von Azeroth"
    L.ON, L.OFF = "an", "aus"
    L.SOUND = "Klang"
    L.NO_3D = "Dieser Client kann keine 3D-Flächen zeichnen. Die Netz-Ansicht wird benutzt."
    L.USAGE_SIZE = "Benutzung: /fcube size 2-10"
    L.USAGE_VIEW = "Benutzung: /fcube view vogel | drauf | netz"
    L.USAGE_SCALE = "Benutzung: /fcube scale 0.6-1.6"
    L.USAGE_TUTORIAL = "Benutzung: /fcube tutorial aus | anfaenger | profi | speed"
    L.HELP = {
        "/fcube - Fenster öffnen/schließen",
        "/fcube neu - neu mischen,  /fcube size 2-10 - Größe",
        "/fcube view vogel|drauf|netz,  /fcube tutorial aus|anfaenger|profi|speed,  /fcube optionen",
        "/fcube lb - Bestenliste, /fcube tastatur - Tastatur an/aus, /fcube sound, /fcube minimap, /fcube scale 1.0, /fcube resetpos",
    }
    L.SIZE = "Größe"
    L.VIEW = "Ansicht"
    L.VIEW_BIRD, L.VIEW_TOP, L.VIEW_NET = "Vogel", "Drauf", "Netz"
    L.NEW = "Neu mischen"
    L.UNDO = "Rückgängig"
    L.LAYER = "Ebene"
    L.TURNS = "Drehen"
    L.CAMERA = "Kamera"
    L.MOVES = "Züge"
    L.TIME = "Zeit"
    L.BEST = "Bestzeit"
    L.SOLVED = "GELÖST!"
    L.SOLVED_RECORD = "Neue Bestzeit!"
    L.SOLVED_ASSISTED = "Mit Hilfe gelöst - zählt nicht als Bestzeit."
    L.SOUND_ON, L.SOUND_OFF = "Klang: an", "Klang: aus"
    L.LEADERBOARD = "Bestenliste"
    L.LB_GUILD, L.LB_FRIENDS, L.LB_PERSONAL = "Gilde", "Freunde", "Persönlich"
    L.LB_REFRESH = "Aktualisieren"
    L.LB_CLOSE = "Schließen"
    L.LB_NAME, L.LB_TIME = "Spieler", "Zeit"
    L.LB_EMPTY = "Noch keine Zeiten. Hier erscheinen nur Spieler, die ForeverCube installiert haben."
    L.LB_NOTE = "Zeiten werden von den Spielern selbst gemeldet. Freunde müssen sich gegenseitig als Charakter-Freund haben."
    L.YOU = "Du"
    L.TUT_OFF, L.TUT_BEGINNER, L.TUT_ADVANCED = "Aus", "Anfänger", "Profi"
    L.TUT_CHOOSE = "Wähle Anfänger (jeder Zug wird am Würfel gezeigt) oder Profi (nur die Muster)."
    L.TUT_DO = "Zug zeigen & ausführen"
    L.TUT_UNDO = "Falscher Zug - dreh ihn zurück:"
    L.TUT_REPLAN = "Neuer Lösungsweg berechnet."
    L.TUT_UNAVAILABLE = "Das Tutorial gibt es bisher für 2x2 und 3x3. Für größere Würfel folgt es in einer späteren Version."
    L.TUT_DONE = "Fertig! Der Würfel ist gelöst."
    L.TUT_FRONT = "Vorne: %s-Seite"
    L.TUT_PATTERN = "Muster"
    L.TUT_IN_PATTERN = "Zug %d von %d"
    L.TUT_STAGE = "Stufe %d/%d: %s"
    L.TUT_REMAIN = "noch %d Züge"
    L.TUT_KEY = "Taste"
    L.TUT_CROSS_EDGE = "Bringe die Kante %s/%s nach unten"
    L.TUT_HINT_KEYS = "Tasten: %s oben, %s unten, %s links, %s rechts, %s vorne, %s hinten. Shift = gegen den Uhrzeigersinn, 1-0 = Ebene"
    L.OPTIONS = "Optionen"
    L.OPT_SPEED = "Dreh-Animation"
    L.OPT_BOOK_SPEED = "Animation im Zugbuch"
    L.SPEED_SLOW, L.SPEED_MID, L.SPEED_FAST, L.SPEED_INSTANT = "Langsam", "Mittel", "Schnell", "Sehr schnell"
    L.OPT_SCALE = "Fenstergröße"
    L.OPT_SOUND, L.OPT_COMBAT, L.OPT_MINIMAP, L.OPT_LOCK = "Klang", "Im Kampf ausblenden", "Minimap-Knopf", "Mitte sperren"
    L.OPT_KEYS = "Tastenbelegung"
    L.OPT_CAPTURE = "Tastatur nutzen"
    L.KEYS_FREE = "Tastatur ist frei fürs Spiel (Laufen usw.). Würfel mit Maus oder Knöpfen drehen - umschalten in den Optionen."
    L.OPT_KEYS_HINT = "Feld anklicken und Taste drücken. Rechtsklick löscht. Shift dreht immer gegen den Uhrzeigersinn, 1-0 wählen die Ebene."
    L.OPT_KEYS_RESET = "Standard-Tasten"
    L.OPT_PRESS_KEY = "Taste drücken..."
    L.ACTION_NAMES = {
        faceU = "Obere Seite", faceD = "Untere Seite", faceL = "Linke Seite", faceR = "Rechte Seite",
        faceF = "Vordere Seite", faceB = "Hintere Seite", undo = "Rückgängig", view = "Ansicht wechseln",
        next = "Tutorial: nächster Zug", book = "Zugbuch", camLeft = "Kamera links", camRight = "Kamera rechts",
        camUp = "Kamera hoch", camDown = "Kamera runter",
    }
    L.KEY_NAMES = {
        SPACE = "Leertaste", BACKSPACE = "Rücktaste", LEFT = "Links", RIGHT = "Rechts", UP = "Hoch", DOWN = "Runter",
        ENTER = "Enter", TAB = "Tab", DELETE = "Entf", INSERT = "Einfg", HOME = "Pos1", END = "Ende",
        PAGEUP = "Bild hoch", PAGEDOWN = "Bild runter",
    }
    L.ERROR = "Fehler"
    L.COLOR_NAMES = { "Gelb", "Weiß", "Blau", "Grün", "Rot", "Orange" }
    L.STAGE_NAMES = {
        "Kreuz unten ({D})", "Ecken unten ({D})", "Mittlere Ebene", "Kreuz oben ({U})",
        "Kanten oben ausrichten ({U})", "Ecken oben platzieren ({U})", "Ecken oben drehen ({U})",
    }
    L.STAGE_NAMES_2 = { [2] = "Untere Ebene", [6] = "Obere Ecken platzieren", [7] = "Obere Ecken drehen" }
    L.STAGE_TEXT = {
        "Baue auf der Unterseite ({D}) ein Kreuz. Jede {D}-Kante muss auch seitlich zur Farbe der Mitte passen.",
        "Setze die vier {D}-Ecken ein: Ecke über ihren Platz drehen, dann mit dem Muster einsetzen, das zur Richtung von {D} passt.",
        "Bringe die vier Kanten der mittleren Ebene an ihren Platz: Kante oben passend ausrichten, dann nach rechts oder links einsetzen.",
        "Mache oben ein Kreuz ({U}). Linie: F R U R' U' F', Winkel: F U R U' R' F'.",
        "Drehe die oberen Kanten so, dass sie seitlich zu den Mitten passen (Sune / Anti-Sune).",
        "Bringe die oberen Ecken an die richtigen Plätze. Sie dürfen noch verdreht sein.",
        "Drehe jede obere Ecke vorne rechts (2x R' D' R D oder 2x D' R' D R), bis {U} oben ist. Die unteren Ebenen kommen am Ende zurück.",
    }
    L.STAGE_TEXT_2 = {
        [2] = "Löse zuerst die untere Ebene: setze die vier Ecken mit dem Rechte-Hand-Trick ein.",
        [6] = "Bringe die oberen Ecken an die richtigen Plätze. Sie dürfen noch verdreht sein.",
        [7] = "Drehe jede obere Ecke vorne rechts mit R' D' R D, bis sie passt. Die untere Ebene kommt am Ende zurück.",
    }
    L.ALG_NAMES = {
        cornerR = "Ecke einsetzen (Farbe zeigt nach rechts)", cornerF = "Ecke einsetzen (Farbe zeigt nach vorne)",
        cornerU = "Ecke einsetzen (Farbe zeigt nach oben)", lift = "Ecke herausholen",
        right = "Kante rechts einsetzen", left = "Kante links einsetzen",
        ycross = "Kreuz oben (Linie)", ycrossL = "Kreuz oben (Winkel)", sune = "Sune", antisune = "Anti-Sune",
        niklas = "Ecken-Tausch (Niklas)", twist = "Ecke drehen", twistBack = "Ecke drehen (rückwärts)",
        auf = "Obere Ebene ausrichten", next = "Nächste Ecke nach vorne rechts", cross = "Kante ins Kreuz bringen",
    }
    L.FACE_WORDS = {
        U = "obere Seite", D = "untere Seite", F = "vordere Seite",
        B = "hintere Seite", R = "rechte Seite", L = "linke Seite",
    }
    L.DIR_CW, L.DIR_CCW, L.DIR_HALF = "im Uhrzeigersinn", "gegen den Uhrzeigersinn", "halbe Drehung"
    L.MINIMAP_LEFT = "Linksklick: öffnen / schließen"
    L.MINIMAP_RIGHT = "Rechtsklick: neu mischen"
    L.MINIMAP_DRAG = "Ziehen: am Minimap-Rand verschieben"
    L.HELP_MOUSE = "Maus: Sticker ziehen = Ebene drehen, Hintergrund ziehen oder Rechtsklick ziehen = Kamera, Mausrad = Zoom"
    L.CENTER_FREE, L.CENTER_LOCKED = "Mitte: frei", "Mitte: gesperrt"
    L.CENTER_TIP = "Gesperrt: Die mittlere Ebene ungerader Würfel lässt sich nicht drehen, die Mittelsteine bleiben immer an ihrem Platz."
    L.CENTER_BLOCKED = "Die mittlere Ebene ist gesperrt (Knopf im Bereich Drehen)."
    L.MOVEBOOK = "Zugbuch"
    L.MOVEBOOK_DO = "Ausführen"
    L.MOVEBOOK_BACK = "Rückwärts"
    L.MOVEBOOK_HINT = "Halte die genannte Seite nach vorne. Die Züge richten sich nach der aktuellen Ansicht."
    ------------------------------------------------------------ Speed-Methode + 4x4 (Deutsch)
    L.TUT_SPEED = "Speed"
    L.TUT_TIP_OFF = "Tutorial aus."
    L.TUT_TIP_BEGINNER = "Anfänger-Methode: jeder Zug wird am Würfel gezeigt."
    L.TUT_TIP_ADVANCED = "Anfänger-Methode, aber nur Stufe und Muster werden angezeigt."
    L.TUT_TIP_SPEED = "Schnellere Methode (F2L, 2-Look-OLL und -PLL): deutlich weniger Züge, jeder Zug wird gezeigt."
    L.TUT_SPEED_2X2 = "Beim 2x2 nutzt der Speed-Modus die Anfänger-Methode."
    L.TUT_BUSY = "Lösung wird berechnet..."
    L.TUT_UNAVAILABLE = "Das Tutorial gibt es für 2x2, 3x3 und 4x4. Größere Würfel gehen wie der 4x4: Mitten bauen, Kanten paaren, dann wie einen 3x3 lösen."
    L.LAYER_WORDS = "%d. Ebene (%s)"
    L.F2L_SEQ = "Intuitiv - kein festes Muster"
    L.TUT_HINT_KEYS = "Tasten: %s oben, %s unten, %s links, %s rechts, %s vorne, %s hinten. Shift = gegen den Uhrzeigersinn, 1-0 = Ebene für den nächsten Zug"
    L.STAGE_NAMES[11] = "F2L: Paare aus Ecke und Kante"
    L.STAGE_NAMES[12] = "OLL 1: Kreuz oben ({U})"
    L.STAGE_NAMES[13] = "OLL 2: ganze Oberseite ({U})"
    L.STAGE_NAMES[14] = "PLL 1: obere Ecken"
    L.STAGE_NAMES[15] = "PLL 2: obere Kanten"
    L.STAGE_NAMES[20] = "Mitte unten ({D})"
    L.STAGE_NAMES[21] = "Mitte oben ({U})"
    L.STAGE_NAMES[22] = "Seitenmitten"
    L.STAGE_NAMES[23] = "Kanten paaren"
    L.STAGE_NAMES[24] = "OLL-Parität"
    L.STAGE_NAMES[25] = "PLL-Parität"
    L.STAGE_TEXT[11] = "Verbinde eine {D}-Ecke oben mit ihrer Kante der mittleren Ebene und setze beide zusammen ein. Es gibt kein festes Muster, die Pfeile zeigen einen kurzen Weg."
    L.STAGE_TEXT[12] = "Richte die oberen Kanten aus: Linie -> F R U R' U' F', Winkel -> F U R U' R' F'."
    L.STAGE_TEXT[13] = "Drehe die oberen Ecken, bis die ganze Oberseite {U} ist: Sune, Anti-Sune, H, Pi, Scheinwerfer, T oder L."
    L.STAGE_TEXT[14] = "Tausche die oberen Ecken an ihren Platz: T-Perm (Nachbarn) oder Y-Perm (diagonal)."
    L.STAGE_TEXT[15] = "Bringe die oberen Kanten an ihren Platz: Ua- oder Ub-Perm, H-Perm für gegenüberliegende Paare."
    L.STAGE_TEXT[20] = "Sammle die vier {D}-Mittelstücke unten: Stück unter eine innere Ebene bringen, hochholen, Seite drehen, innere Ebene zurück."
    L.STAGE_TEXT[21] = "Genauso für oben ({U}). Innere Ebenen, die über die Unterseite laufen, bringen ihre Stücke zurück, die Unterseite bleibt heil."
    L.STAGE_TEXT[22] = "Baue die vier Seitenmitten in der Farbreihenfolge der Ecken. Innere Ebenen parallel zu oben und unten berühren diese nicht."
    L.STAGE_TEXT[23] = "Jede Kante besteht aus zwei Stücken. Zwei passende Stücke ausrichten, mit einer inneren Ebene zusammenführen, die fertige Kante wegdrehen (Flip-Muster) und die innere Ebene zurückdrehen. Einzelne Stücke lassen sich auch per Dreier-Tausch umsetzen."
    L.STAGE_TEXT[24] = "4x4-Sonderfall: eine obere Kante ist umgedreht, was beim 3x3 nie vorkommt. Ein langes Muster behebt das."
    L.STAGE_TEXT[25] = "4x4-Sonderfall: zwei Kanten sind vertauscht. Ein kurzes Muster mit inneren Ebenen tauscht sie zurück."
    L.ALG_NAMES.f2l = "F2L-Paar"
    L.ALG_NAMES.ocllH, L.ALG_NAMES.ocllPi, L.ALG_NAMES.ocllU = "OLL: H", "OLL: Pi", "OLL: Scheinwerfer"
    L.ALG_NAMES.ocllT, L.ALG_NAMES.ocllL = "OLL: T", "OLL: L"
    L.ALG_NAMES.tperm, L.ALG_NAMES.yperm = "T-Perm", "Y-Perm"
    L.ALG_NAMES.uaperm, L.ALG_NAMES.ubperm, L.ALG_NAMES.hperm = "Ua-Perm", "Ub-Perm", "H-Perm"
    L.ALG_NAMES.center = "Mittelstück einsetzen"
    L.ALG_NAMES.pairEdge = "Ebene - Flip - Ebene"
    L.ALG_NAMES.edgeSetup = "Kantenstücke ausrichten"
    L.ALG_NAMES.edgeFlip = "Kantenstücke tauschen (Parität)"
    L.ALG_NAMES.wingCycle = "Dreier-Tausch von Kantenstücken"
    L.ALG_NAMES.ollParity = "OLL-Parität"
    L.ALG_NAMES.pllParity = "PLL-Parität"
end
