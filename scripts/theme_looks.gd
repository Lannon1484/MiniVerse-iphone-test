extends RefCounted
# Phase 64: how each theme looks. Names, prices and unlocks are in economy.gd, and the scenes are drawn by theme_scene.gd.
# Every theme in Economy.SHOP_THEMES needs an entry here. The test checks that its text is readable.
#
#   panel, navy   cards, and the darkest background
#   trim          borders and card titles
#   glow          ready rewards and equipped items
#   primary       Play buttons
#   button        ordinary buttons. Selected tabs and main buttons use the theme's color in economy.gd.
#   radius        how round the corners are
#   sky           the scene's sky, from top to bottom
#   far/mid/near  the scene's layers, from back to front
#   light         the scene's sun, moon or lights
#   mark          the shape on dividers
#   bits, bit_color, flow   small shapes in the scene, and whether they "rise", "fall" or "float"
#   living        the scene moves. Every premium theme's scene does.
const LOOKS := {
    # The original look, with its original pictures.
    "classic": {"panel": "#36265f", "navy": "#17152f", "trim": "#ffd15a", "glow": "#43e9ff", "primary": "#287bff", "button": "",
        "radius": 18, "sky": ["#1f1566", "#140c45", "#0d1030"], "far": "#3a2a78", "mid": "#2a1f5e", "near": "#1b1540", "light": "#c9b8ff",
        "mark": "star", "bits": "", "bit_color": "#ffffff", "flow": "float", "living": false},

    # ---- sold for coins ----
    "sunset": {"panel": "#5c2147", "navy": "#14194a", "trim": "#ffbe6b", "glow": "#ffe98a", "primary": "#ad510f", "button": "#1d6878",
        "radius": 22, "sky": ["#33206e", "#c2456b", "#ffa45c"], "far": "#9a4a86", "mid": "#5a3a86", "near": "#1f3a5c", "light": "#ffe7a0",
        "mark": "sun", "bits": "", "bit_color": "#ffe0b0", "flow": "float", "living": false},
    "ocean": {"panel": "#573f2a", "navy": "#06304d", "trim": "#a5f7ff", "glow": "#fff0a8", "primary": "#1a699c", "button": "#a1452f",
        "radius": 26, "sky": ["#1f4fa0", "#2aa5c4", "#ffe3ae"], "far": "#2a8fae", "mid": "#15708f", "near": "#0b4f70", "light": "#fff6c8",
        "mark": "wave", "bits": "", "bit_color": "#d9fbff", "flow": "float", "living": false},
    "emerald": {"panel": "#12452f", "navy": "#1c1038", "trim": "#ffdf85", "glow": "#9dffcf", "primary": "#8140bd", "button": "#34589c",
        "radius": 14, "sky": ["#2c1a66", "#1f7f86", "#d3ee8a"], "far": "#4a5aa8", "mid": "#1d7052", "near": "#0f4436", "light": "#f3ffc4",
        "mark": "gem", "bits": "star", "bit_color": "#dcffb8", "flow": "float", "living": false},
    "autumn": {"panel": "#1d4544", "navy": "#26122a", "trim": "#ffc765", "glow": "#ffe99a", "primary": "#b24a1c", "button": "#85355a",
        "radius": 16, "sky": ["#2f5390", "#a886a8", "#ffd07a"], "far": "#75649c", "mid": "#5f7d3c", "near": "#3a4f2e", "light": "#ffe9ae",
        "mark": "leaf", "bits": "leaf", "bit_color": "#ff9d42", "flow": "fall", "living": false},
    "frost": {"panel": "#1f4273", "navy": "#1a1344", "trim": "#f5caff", "glow": "#9effee", "primary": "#1a774a", "button": "#6148ad",
        "radius": 8, "sky": ["#1a1650", "#2f5fa6", "#bfe6f5"], "far": "#86b4d8", "mid": "#5687b5", "near": "#dcecf8", "light": "#8dffd9",
        "mark": "snow", "bits": "snow", "bit_color": "#ffffff", "flow": "fall", "living": false},
    "candy": {"panel": "#6b2560", "navy": "#2a1a5c", "trim": "#a8fff0", "glow": "#fff29a", "primary": "#17727c", "button": "#6a45b5",
        "radius": 30, "sky": ["#5b4fc4", "#e07ac0", "#ffd9a8"], "far": "#c973c9", "mid": "#7fd6c0", "near": "#e58ab2", "light": "#fff6d6",
        "mark": "candy", "bits": "candy", "bit_color": "#ffe98a", "flow": "float", "living": false},

    # ---- earned by playing ----
    "challenger": {"panel": "#541d2d", "navy": "#0f1a3b", "trim": "#ffe27a", "glow": "#a8e4ff", "primary": "#2560a8", "button": "#74408f",
        "radius": 6, "sky": ["#1c1c54", "#8f2c4a", "#ff8a3c"], "far": "#5a3670", "mid": "#34406b", "near": "#1c2140", "light": "#ffb347",
        "mark": "flame", "bits": "ember", "bit_color": "#ffb347", "flow": "rise", "living": false},
    "meadow": {"panel": "#263e70", "navy": "#0b2529", "trim": "#ffeaa0", "glow": "#a9f0c6", "primary": "#ad3f78", "button": "#2a7350",
        "radius": 20, "sky": ["#1b1a5c", "#4a50a8", "#c79ad0"], "far": "#4a6a9c", "mid": "#2c7a68", "near": "#1a5244", "light": "#fff8d8",
        "mark": "moon", "bits": "star", "bit_color": "#fff3c0", "flow": "float", "living": false},
    "champion": {"panel": "#26307c", "navy": "#2c0f30", "trim": "#ffdc66", "glow": "#fff6c8", "primary": "#b02a42", "button": "#82591a",
        "radius": 12, "sky": ["#1d2a80", "#7c58b0", "#ffd884"], "far": "#6a4fa8", "mid": "#8a3a6a", "near": "#3a2468", "light": "#fff6c4",
        "mark": "crown", "bits": "star", "bit_color": "#fff2b0", "flow": "float", "living": false},
    "cavern": {"panel": "#372b70", "navy": "#08213a", "trim": "#8ff3ff", "glow": "#ffb3ec", "primary": "#17774f", "button": "#98358f",
        "radius": 4, "sky": ["#0c1f45", "#33227a", "#7a3aa8"], "far": "#28488c", "mid": "#1f2f6b", "near": "#15103a", "light": "#8ff5ff",
        "mark": "gem", "bits": "star", "bit_color": "#baf7ff", "flow": "float", "living": false},
    "master": {"panel": "#3d1768", "navy": "#06193b", "trim": "#7be8ff", "glow": "#ff9be9", "primary": "#ad510f", "button": "#a32c80",
        "radius": 2, "sky": ["#080a2c", "#37125e", "#e0429a"], "far": "#1c1247", "mid": "#140d38", "near": "#0a0824", "light": "#ffd86b",
        "mark": "bolt", "bits": "star", "bit_color": "#9fefff", "flow": "float", "living": false},
    # The hardest theme to earn (level 50) is the only earned one that moves.
    "legend": {"panel": "#47256b", "navy": "#0f1440", "trim": "#ffe08a", "glow": "#9dfff0", "primary": "#17757c", "button": "#a1397c",
        "radius": 24, "sky": ["#1a1c66", "#7a3ab0", "#ff9fc0"], "far": "#4a5ac0", "mid": "#4b2780", "near": "#2b1554", "light": "#b6fff2",
        "mark": "crown", "bits": "star", "bit_color": "#ffe8ff", "flow": "rise", "living": true},

    # ---- premium: real money only ----
    "rose": {"panel": "#1b4a41", "navy": "#33102f", "trim": "#ffb8ce", "glow": "#ffe9a6", "primary": "#b8325f", "button": "#77408f",
        "radius": 28, "sky": ["#33247c", "#c2417f", "#ffc09a"], "far": "#7050a0", "mid": "#2f7560", "near": "#1c4a44", "light": "#ffe6ec",
        "mark": "heart", "bits": "heart", "bit_color": "#ffc2d4", "flow": "rise", "living": true},
    "dragonfire": {"panel": "#35245a", "navy": "#260a12", "trim": "#ffc157", "glow": "#ffd9a0", "primary": "#b8301d", "button": "#87501a",
        "radius": 5, "sky": ["#171046", "#7a1c4a", "#ff6a2c"], "far": "#4a2c78", "mid": "#34204f", "near": "#1b1138", "light": "#ffcf5a",
        "mark": "flame", "bits": "ember", "bit_color": "#ffb13d", "flow": "rise", "living": true},
    "cosmic": {"panel": "#28266b", "navy": "#1d0a36", "trim": "#ffb3f1", "glow": "#8ff0e6", "primary": "#1d7746", "button": "#a04f16",
        "radius": 32, "sky": ["#05041c", "#231561", "#6a2c94"], "far": "#e08a5a", "mid": "#5fb7d4", "near": "#191245", "light": "#ffffff",
        "mark": "planet", "bits": "star", "bit_color": "#ffffff", "flow": "float", "living": true},
    "neon_city": {"panel": "#172556", "navy": "#250b42", "trim": "#ff9bde", "glow": "#78fbf1", "primary": "#bf2870", "button": "#0f6d7d",
        "radius": 0, "sky": ["#0c1440", "#5a1c86", "#ff5c9a"], "far": "#2c3a94", "mid": "#3a1c6b", "near": "#150a33", "light": "#6dfaf0",
        "mark": "bolt", "bits": "rain", "bit_color": "#8ff8ff", "flow": "fall", "living": true},
    "firefly": {"panel": "#164745", "navy": "#1f1040", "trim": "#f1f08c", "glow": "#8ff5d0", "primary": "#ad432f", "button": "#7a43b5",
        "radius": 20, "sky": ["#241a5c", "#1c6a78", "#b5d86b"], "far": "#2a5f7c", "mid": "#35347a", "near": "#191c4a", "light": "#f5ff9c",
        "mark": "mushroom", "bits": "firefly", "bit_color": "#f5ff8a", "flow": "float", "living": true},
    "coral": {"panel": "#0e3c63", "navy": "#051b33", "trim": "#ffb8a0", "glow": "#8ff7f0", "primary": "#b04a5c", "button": "#23628c",
        "radius": 36, "sky": ["#2cb5cf", "#1272a5", "#083a70"], "far": "#15609a", "mid": "#0f4a80", "near": "#08305c", "light": "#d8fff6",
        "mark": "shell", "bits": "bubble", "bit_color": "#d6fbff", "flow": "rise", "living": true},
    "sakura": {"panel": "#2d3278", "navy": "#2a1033", "trim": "#ffc2da", "glow": "#ffe0a0", "primary": "#b03c6c", "button": "#27695f",
        "radius": 18, "sky": ["#222a7c", "#9a55a8", "#ffbfa8"], "far": "#6a68b8", "mid": "#3a6f8a", "near": "#234a52", "light": "#fff3dc",
        "mark": "blossom", "bits": "petal", "bit_color": "#ffc4da", "flow": "fall", "living": true},
}


static func find(id: String) -> Dictionary:
    return LOOKS.get(id, LOOKS["classic"])
