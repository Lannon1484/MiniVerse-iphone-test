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
    "sunset": {"panel": "#4a2033", "navy": "#23101f", "trim": "#ffc07a", "glow": "#ffe27a", "primary": "#b83a4b", "button": "#8c3a3f",
        "radius": 22, "sky": ["#472066", "#c2456b", "#ffa45c"], "far": "#8a3a6b", "mid": "#5f2858", "near": "#35183f", "light": "#ffe7a0",
        "mark": "sun", "bits": "", "bit_color": "#ffe0b0", "flow": "float", "living": false},
    "ocean": {"panel": "#0d3a55", "navy": "#06202f", "trim": "#7fe9f5", "glow": "#fff0a8", "primary": "#0f6f94", "button": "#17607c",
        "radius": 26, "sky": ["#0b3f73", "#1c8fb0", "#8ee6dc"], "far": "#2a8fae", "mid": "#15708f", "near": "#0b4f70", "light": "#fff6c8",
        "mark": "wave", "bits": "", "bit_color": "#d9fbff", "flow": "float", "living": false},
    "emerald": {"panel": "#123f32", "navy": "#07231c", "trim": "#a6f2b4", "glow": "#f6ef8a", "primary": "#1c7a4f", "button": "#1f6a4b",
        "radius": 14, "sky": ["#0a3b3d", "#1b7a62", "#a3e07c"], "far": "#2b8364", "mid": "#1a6149", "near": "#0d4033", "light": "#f3ffc4",
        "mark": "gem", "bits": "star", "bit_color": "#dcffb8", "flow": "float", "living": false},
    "autumn": {"panel": "#4b2a1b", "navy": "#24130e", "trim": "#ffc45e", "glow": "#ff9f6b", "primary": "#a9431f", "button": "#86451f",
        "radius": 16, "sky": ["#54304f", "#b75a43", "#f5bd62"], "far": "#8f4a3b", "mid": "#6b3327", "near": "#3f1f1b", "light": "#ffe9ae",
        "mark": "leaf", "bits": "leaf", "bit_color": "#ff9d42", "flow": "fall", "living": false},
    "frost": {"panel": "#213f66", "navy": "#0e2038", "trim": "#d3f1ff", "glow": "#9effee", "primary": "#2c69ac", "button": "#3a628f",
        "radius": 8, "sky": ["#0d2350", "#295a94", "#a9dcee"], "far": "#86b4d8", "mid": "#5687b5", "near": "#dcecf8", "light": "#8dffd9",
        "mark": "snow", "bits": "snow", "bit_color": "#ffffff", "flow": "fall", "living": false},
    "candy": {"panel": "#592a63", "navy": "#2c1238", "trim": "#ffc1e3", "glow": "#a8fff0", "primary": "#a83583", "button": "#8a3b82",
        "radius": 30, "sky": ["#6b3fa8", "#e07ac0", "#ffd9a8"], "far": "#c973c9", "mid": "#8fd0c4", "near": "#e58ab2", "light": "#fff6d6",
        "mark": "candy", "bits": "candy", "bit_color": "#ffe98a", "flow": "float", "living": false},

    # ---- earned by playing ----
    "challenger": {"panel": "#4a2118", "navy": "#1f0d0b", "trim": "#ffb054", "glow": "#ffe66b", "primary": "#b5391a", "button": "#8f3a1c",
        "radius": 6, "sky": ["#2a0f1d", "#7a2419", "#e2642a"], "far": "#6b2a22", "mid": "#451a19", "near": "#260f12", "light": "#ffb347",
        "mark": "flame", "bits": "ember", "bit_color": "#ffb347", "flow": "rise", "living": false},
    "meadow": {"panel": "#263a63", "navy": "#101c38", "trim": "#f5e6a1", "glow": "#a9f0c6", "primary": "#3c65b0", "button": "#40609c",
        "radius": 20, "sky": ["#101a4a", "#2f4c93", "#86a8d8"], "far": "#3f5f94", "mid": "#2b5170", "near": "#1b3b4b", "light": "#fff8d8",
        "mark": "moon", "bits": "star", "bit_color": "#fff3c0", "flow": "float", "living": false},
    "champion": {"panel": "#4b3613", "navy": "#241909", "trim": "#ffe27a", "glow": "#fffbe0", "primary": "#8f6410", "button": "#7c5a1c",
        "radius": 12, "sky": ["#4a2d0c", "#b87a1c", "#ffe08a"], "far": "#b8862f", "mid": "#8a5f1c", "near": "#4f340f", "light": "#fff6c4",
        "mark": "crown", "bits": "star", "bit_color": "#fff2b0", "flow": "float", "living": false},
    "cavern": {"panel": "#322a66", "navy": "#14112f", "trim": "#c7b6ff", "glow": "#7df6ff", "primary": "#6447bd", "button": "#594596",
        "radius": 4, "sky": ["#130f33", "#2b2270", "#4a3fa8"], "far": "#352b78", "mid": "#251d58", "near": "#15103a", "light": "#8ff5ff",
        "mark": "gem", "bits": "star", "bit_color": "#baf7ff", "flow": "float", "living": false},
    "master": {"panel": "#10224f", "navy": "#070d26", "trim": "#6fe3ff", "glow": "#ff8be6", "primary": "#1f5fc4", "button": "#26508f",
        "radius": 2, "sky": ["#080a2c", "#37125e", "#e0429a"], "far": "#1c1247", "mid": "#140d38", "near": "#0a0824", "light": "#ffd86b",
        "mark": "bolt", "bits": "star", "bit_color": "#9fefff", "flow": "float", "living": false},
    # The hardest theme to earn (level 50) is the only earned one that moves.
    "legend": {"panel": "#472463", "navy": "#1d0e31", "trim": "#ffd9ff", "glow": "#9dfff0", "primary": "#8f37b8", "button": "#7a3c9c",
        "radius": 24, "sky": ["#190b45", "#6b2aa0", "#f08ad0"], "far": "#6a3aa0", "mid": "#4b2780", "near": "#2b1554", "light": "#b6fff2",
        "mark": "crown", "bits": "star", "bit_color": "#ffe8ff", "flow": "rise", "living": true},

    # ---- premium: real money only ----
    "rose": {"panel": "#5a2142", "navy": "#2b0e22", "trim": "#ffc4d6", "glow": "#ffe9a6", "primary": "#b8325f", "button": "#973a63",
        "radius": 28, "sky": ["#4d1650", "#c2417f", "#ffb3b5"], "far": "#93396f", "mid": "#6a2456", "near": "#3c1438", "light": "#ffe6ec",
        "mark": "heart", "bits": "heart", "bit_color": "#ffc2d4", "flow": "rise", "living": true},
    "dragonfire": {"panel": "#461a1c", "navy": "#1b090d", "trim": "#ffbf4f", "glow": "#ff9c8a", "primary": "#b32d1d", "button": "#8c2d24",
        "radius": 5, "sky": ["#14081c", "#5c1426", "#f0562a"], "far": "#4a1a2a", "mid": "#2f1020", "near": "#170812", "light": "#ffcf5a",
        "mark": "flame", "bits": "ember", "bit_color": "#ffb13d", "flow": "rise", "living": true},
    "cosmic": {"panel": "#25235e", "navy": "#0b0a26", "trim": "#b9c4ff", "glow": "#ffb3f1", "primary": "#4a50c8", "button": "#4a4a9e",
        "radius": 32, "sky": ["#05041c", "#231561", "#6a2c94"], "far": "#e08a5a", "mid": "#5fb7d4", "near": "#191245", "light": "#ffffff",
        "mark": "planet", "bits": "star", "bit_color": "#ffffff", "flow": "float", "living": true},
    "neon_city": {"panel": "#2a1850", "navy": "#0d0722", "trim": "#ff8ad8", "glow": "#6dfaf0", "primary": "#b02a90", "button": "#74318f",
        "radius": 0, "sky": ["#0b0626", "#3d1268", "#c23a94"], "far": "#4b2280", "mid": "#2c1559", "near": "#150a33", "light": "#6dfaf0",
        "mark": "bolt", "bits": "rain", "bit_color": "#8ff8ff", "flow": "fall", "living": true},
    "firefly": {"panel": "#1c3b3a", "navy": "#08191c", "trim": "#e6ee92", "glow": "#8ff5d0", "primary": "#2b7466", "button": "#2e685a",
        "radius": 20, "sky": ["#06202b", "#12514f", "#4f9a72"], "far": "#17554f", "mid": "#0e3b3b", "near": "#061f24", "light": "#f5ff9c",
        "mark": "mushroom", "bits": "firefly", "bit_color": "#f5ff8a", "flow": "float", "living": true},
    "coral": {"panel": "#0e3c63", "navy": "#051b33", "trim": "#ffb8a0", "glow": "#8ff7f0", "primary": "#b04a5c", "button": "#23628c",
        "radius": 36, "sky": ["#2cb5cf", "#1272a5", "#083a70"], "far": "#15609a", "mid": "#0f4a80", "near": "#08305c", "light": "#d8fff6",
        "mark": "shell", "bits": "bubble", "bit_color": "#d6fbff", "flow": "rise", "living": true},
    "sakura": {"panel": "#4a2750", "navy": "#20112b", "trim": "#ffcfe0", "glow": "#ffd98f", "primary": "#a8406f", "button": "#84447a",
        "radius": 18, "sky": ["#2a1a58", "#8a4d94", "#ffb9b4"], "far": "#7c5a9c", "mid": "#57366f", "near": "#2c1b40", "light": "#fff3dc",
        "mark": "blossom", "bits": "petal", "bit_color": "#ffc4da", "flow": "fall", "living": true},
}


static func find(id: String) -> Dictionary:
    return LOOKS.get(id, LOOKS["classic"])
