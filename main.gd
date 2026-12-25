extends Node2D
const KFONT := preload("res://KoreanFont.ttf")
# 귀신 게임 - 육각형 턴제 전투 + 카드 덱
# 공격 카드: 행동 1 + 한 1 / 한 풀기 카드: 행동 1 / 움직이기: 행동 1
# 매 턴 덱에서 2장 뽑기 (패 최대 4장), 덱은 최대 10장

const SIZE := 41.0
const PX := 2.0   # 도트 1칸 = 화면 2px (모든 그림 공통)
const RADIUS := 4
const CENTER := Vector2(640, 292)
const DIRS := [Vector2i(1,0), Vector2i(1,-1), Vector2i(0,-1), Vector2i(-1,0), Vector2i(-1,1), Vector2i(0,1)]
const ACTION_PER_TURN := 2
const HAN_MAX := 6
const DECK_MAX := 10
const COPY_MAX := 3
const HAND_MAX := 4
const DRAW_PER_TURN := 4
const HAN_PER_TURN := 1          # 2턴마다 1개
const ITEMS := ["실과 바늘", "새 옷", "천 조각", "한지", "맑은 물", "숫돌", "볏짚", "새끼줄", "벼루", "인주"]
const REACT := {"좋음": {"chance": 70, "amount": 3}, "보통": {"chance": 50, "amount": 1}, "나쁨": {"chance": 25, "amount": 1}}
const OUTCOMES := [-2, -1, 0, 2, 3]
const OUTCOME_DIST := {"좋음": [50, 30, 15, 5, 0], "보통": [15, 35, 30, 15, 5], "나쁨": [5, 15, 30, 30, 20]}
const OUTCOME_HINT := {"좋음": "주로 -2~-1", "보통": "주로 -1~0", "나쁨": "주로 0~+2"}
const TALISMAN_MAX := 2
const STEP_UP := {"나쁨": "보통", "보통": "좋음", "좋음": "좋음"}
const LUCK_OBJECTS := {
	"복주머니": {"han": "all", "bonus": 10},
	"명주실 타래": {"han": "슬픔", "bonus": 20},
	"녹슨 열쇠": {"han": "억울", "bonus": 20},
	"끊어진 끈": {"han": "집착", "bonus": 20},
	"제삿밥 그릇": {"han": "분노", "bonus": 20},
}
const VERSION := "12-25 폰 가로"
const SAVE_PATH := "user://mugarok.json"
const RUNS_PATH := "user://runs.json"

# ---------- 카드 ----------
# type: attack / soothe, kind: 공격 속성, method: 한 풀기 방법
const BASE_CARDS := {
	"salt":     {"name": "소금", "type": "attack", "kind": "원", "desc": "2~3칸, 피해 2"},
	"pat":      {"name": "팥 뿌리기", "type": "attack", "kind": "원", "desc": "2칸 안, 피해 1, 한 턴 못 움직임"},
	"water":    {"name": "성수", "type": "attack", "kind": "원", "desc": "2칸 안, 피해 2, 귀신 주변 한 얼룩 지움"},
	"arrow":    {"name": "하마야 화살", "type": "attack", "kind": "원", "desc": "한 줄 4칸까지, 피해 2"},
	"peach":    {"name": "복숭아나무 가지", "type": "attack", "kind": "근", "desc": "바로 옆, 피해 3"},
	"bell":     {"name": "방울", "type": "attack", "kind": "근", "desc": "주변 6칸, 피해 1, 밀어냄", "instant": true},
	"mirror":   {"name": "팔괘 거울", "type": "attack", "kind": "근", "desc": "이번 턴 막고 되돌림", "instant": true},
	"silver":   {"name": "은 단검", "type": "attack", "kind": "근", "desc": "바로 옆, 피해 1, 다음 피해 1.5배"},
	"talisman": {"name": "부적", "type": "attack", "kind": "진", "desc": "2칸 안에 놓음, 밟으면 피해 2 (최대 2장)"},
	"rope":     {"name": "금줄", "type": "attack", "kind": "진", "desc": "2칸 안, 3턴 동안 못 지나감"},
	"incense":  {"name": "향로", "type": "soothe", "method": "달래기", "desc": "3칸 안, 슬픔이면 +20%"},
	"lullaby":  {"name": "자장가", "type": "soothe", "method": "달래기", "desc": "2칸 안, 모든 귀신 +10%"},
	"soulbell": {"name": "넋 부르는 방울", "type": "soothe", "method": "사연 묻기", "desc": "2칸 안, 억울이면 공격 범위 줄임"},
	"scissors": {"name": "무녀의 가위", "type": "soothe", "method": "타이르기", "desc": "바로 옆, 집착이면 +20%·못 쫓아옴"},
	"altar":    {"name": "제물상", "type": "soothe", "method": "아이템 주기", "desc": "2칸 안, 아이템 올림, 분노면 한 턴 쉼"},
	"breath":   {"name": "숨 고르기", "type": "skill", "desc": "이번 턴 한 토큰 +2", "instant": true, "act": 1, "han": 0},
	"cup":      {"name": "술잔", "type": "soothe", "method": "아이템 주기", "desc": "3칸 안, 성공하면 한 토큰 +1"},
}
const ALLY_CARDS := {
	"c_doll":     {"name": "대신 맞기", "type": "ally", "from": "버려진 인형", "desc": "이번 턴 공격을 한 번 대신 맞아 줌", "instant": true, "act": 1, "han": 2},
	"c_umbrella": {"name": "빗물 받기", "type": "ally", "from": "찢어진 우산", "desc": "내 주변 1칸 한 얼룩을 모두 지움", "instant": true, "act": 1, "han": 1},
	"c_mirror":   {"name": "비춰 보기", "type": "ally", "from": "깨진 거울", "desc": "모르는 한 풀기 반응 하나를 알려 줌", "instant": true, "act": 1, "han": 1},
	"c_fan":      {"name": "부채질", "type": "ally", "from": "불탄 부채", "desc": "바로 옆 귀신을 1칸 밀어냄. 밀린 칸의 부적·내 얼룩이 바로 발동, 벽·금줄에 막히면 부딪혀 피해 1.5", "act": 1, "han": 1},
}
const ALLY_ORDER := ["c_doll", "c_umbrella", "c_mirror", "c_fan"]
# 귀신 능력 카드 (라오루식: 귀신이 쓰는 패턴·특징을 카드로, 한을 풀면 3장 중 1장)
const GHOST_CARDS := {
	"g_sweep":   {"name": "주변 휩쓸기", "type": "attack", "kind": "근", "desc": "바로 옆 귀신, 피해 1.5", "act": 1, "han": 1, "pat": "ring"},
	"g_thrust":  {"name": "찌르기", "type": "attack", "kind": "원", "desc": "한 줄 3칸 안, 피해 2", "act": 1, "han": 2, "pat": "line"},
	"g_fork":    {"name": "두 갈래", "type": "attack", "kind": "원", "desc": "겨눈 줄과 반대쪽 줄 3칸씩, 그 안의 귀신·잡귀 모두 피해 1.5", "act": 1, "han": 2, "pat": "double"},
	"g_follow":  {"name": "따라붙기", "type": "skill", "desc": "3칸 안, 귀신 바로 옆 빈칸으로 이동, 다음 공격 피해 +1", "act": 1, "han": 1, "pat": "chase"},
	"g_flame":   {"name": "불길 부채", "type": "attack", "kind": "원", "desc": "2칸 안, 피해 1.5 (바로 옆이면 2)", "act": 1, "han": 2, "pat": "fan"},
	"g_rain":    {"name": "빗방울", "type": "attack", "kind": "원", "desc": "2칸 안, 피해 1을 두 번", "act": 1, "han": 2, "pat": "drop"},
	"g_star":    {"name": "별 찌르기", "type": "attack", "kind": "원", "desc": "딱 2칸 떨어진 귀신만, 피해 2.5", "act": 2, "han": 2, "pat": "star"},
	"g_far":     {"name": "바깥 고리", "type": "attack", "kind": "진", "desc": "딱 2칸 떨어진 귀신, 피해 1.5, 1칸 밀어냄", "act": 1, "han": 2, "pat": "far"},
	"g_stain":   {"name": "얼룩 심기", "type": "attack", "kind": "진", "desc": "2칸 안 빈칸에 내 얼룩, 귀신이 지나가면 피해 1.5 (최대 2개)", "act": 1, "han": 2, "trait": "stain"},
	"g_reflect": {"name": "되비추기", "type": "skill", "desc": "이번 턴 공격은 맞지만, 맞으면 귀신에게 피해 3 되돌림", "instant": true, "act": 2, "han": 2, "trait": "reflect"},
	"g_quick":   {"name": "잰걸음", "type": "skill", "desc": "이번 턴 공짜 이동 +2", "instant": true, "act": 1, "han": 1, "trait": "quick"},
	"g_charge":  {"name": "기 모으기", "type": "skill", "desc": "이번 턴엔 공격 못 함, 다음 턴 첫 공격 피해 2배", "instant": true, "act": 1, "han": 2, "pat": "charge"},
	"g_brush":   {"name": "쓸어내기", "type": "attack", "kind": "원", "desc": "한 줄 3칸 안, 피해 1.5. 다음 턴 시작에 바로 옆 두 줄에 있으면 피해 1", "act": 1, "han": 2, "pat": "sweep"},
}
const GHOST_CARD_ORDER := ["g_sweep", "g_thrust", "g_fork", "g_follow", "g_flame", "g_rain", "g_star", "g_far", "g_stain", "g_reflect", "g_quick", "g_charge", "g_brush"]
const KIND_LABEL := {"원": "원(遠)", "근": "근(近)", "진": "진(陣)"}
const KIND_COLOR := {"원": Color(0.45, 0.8, 1.0), "근": Color(1.0, 0.6, 0.3), "진": Color(0.95, 0.82, 0.3)}
const PAT_NAME := {"ring": "주변", "line": "한 줄", "double": "두 줄", "chase": "추적", "fan": "부채꼴", "drop": "빗방울", "star": "별", "far": "바깥 고리", "charge": "모으기", "blast": "터뜨리기", "sweep": "쓸기", "rest": "쉼", "stamp": "먹물", "march": "나란히 걷기!"}
var CARDS := {}
const CARD_ORDER := ["salt", "pat", "water", "arrow", "peach", "bell", "mirror", "silver", "talisman", "rope",
	"incense", "lullaby", "soulbell", "scissors", "altar", "cup", "breath"]

# ---------- 귀신 ----------
const GHOSTS := [
	{"name": "찢어진 우산", "grade": "縛", "han": "슬픔", "hp": 10.0, "han_max": 7,
	 "resist": {"원": 1.5, "근": 1.0, "진": 0.5},
	 "patterns": ["ring", "line", "chase", "drop"], "speed": 1, "stain": 4, "reflect": false,
	 "react": {"달래기": "좋음", "사연 묻기": "보통", "타이르기": "나쁨", "아이템 주기": "보통"}, "item": "실과 바늘",
	 "hint": "...비가 그치질 않아... 아무도 날 다시 펴 주지 않아..."},
	{"name": "버려진 인형", "grade": "縛", "han": "집착", "hp": 10.0, "han_max": 7,
	 "resist": {"원": 1.0, "근": 0.5, "진": 1.5},
	 "patterns": ["ring", "chase", "line"], "speed": 2, "keep": 1, "reflect": false,
	 "react": {"달래기": "나쁨", "사연 묻기": "보통", "타이르기": "좋음", "아이템 주기": "보통"}, "item": "새 옷",
	 "hint": "...안 놓을 거야... 넌 계속 나랑 놀아야 해... 이 옷은 너무 더러워..."},
	{"name": "깨진 거울", "grade": "怨", "han": "억울", "hp": 14.0, "han_max": 10,
	 "resist": {"원": 0.5, "근": 1.5, "진": 1.0},
	 "patterns": ["double", "chase", "ring", "line", "star", "far"], "speed": 1, "reflect": true,
	 "react": {"달래기": "보통", "사연 묻기": "좋음", "타이르기": "나쁨", "아이템 주기": "나쁨"}, "item": "천 조각",
	 "hint": "...내가 깬 게 아니야... 아무도 내 말을 안 들어... 금이 간 얼굴을 가리고 싶어..."},
	{"name": "불탄 부채", "grade": "縛", "han": "분노", "hp": 10.0, "han_max": 7,
	 "resist": {"원": 1.0, "근": 0.5, "진": 1.5},
	 "patterns": ["fan", "ring", "line"], "speed": 1, "reflect": false, "stain": 2,
	 "react": {"달래기": "나쁨", "사연 묻기": "나쁨", "타이르기": "보통", "아이템 주기": "좋음"}, "item": "한지",
	 "hint": "...다 타 버려라... 시원한 바람 같은 건 이제 없어... 찢긴 종이라도 다시 붙일 수 있다면..."},
	{"name": "금 간 항아리", "grade": "縛", "han": "슬픔", "hp": 10.0, "han_max": 7,
	 "resist": {"원": 1.0, "근": 1.5, "진": 0.5},
	 "patterns": ["ring", "charge", "drop"], "speed": 1, "reflect": false, "crack": true,
	 "react": {"달래기": "좋음", "사연 묻기": "보통", "타이르기": "나쁨", "아이템 주기": "보통"}, "item": "맑은 물",
	 "hint": "...눈물이 자꾸 새어 나가... 아무리 담아도 채워지지 않아... 맑은 물이라도 한 번 담아 봤으면..."},
	{"name": "녹슨 가위", "grade": "怨", "han": "분노", "hp": 14.0, "han_max": 10,
	 "resist": {"원": 1.0, "근": 0.5, "진": 1.5},
	 "patterns": ["sweep", "line", "double", "chase", "charge"], "speed": 1, "reflect": false, "cut": true,
	 "react": {"달래기": "나쁨", "사연 묻기": "보통", "타이르기": "좋음", "아이템 주기": "보통"}, "item": "숫돌",
	 "hint": "...다 잘라 버릴 거야... 아무도 날 쓰지 않아... 녹만 슬어 가... 날만 다시 세울 수 있다면..."},
	# --- 둘이 같이 다니는 귀신 (PAIRS). 체력·한은 PAIR_RATE 만큼 줄어서 나옴 ---
	# 짚신: 서로에게 다가가고, 붙으면 공격 칸이 늘어남. 한쪽의 한을 풀면 다른 쪽도 한이 줄어듦
	{"name": "짚신 왼짝", "grade": "縛", "han": "집착", "hp": 10.0, "han_max": 7,
	 "resist": {"원": 1.5, "근": 1.0, "진": 0.5},
	 "patterns": ["ring", "line", "drop"], "speed": 2, "reflect": false, "mate": true,
	 "react": {"달래기": "보통", "사연 묻기": "나쁨", "타이르기": "좋음", "아이템 주기": "보통"}, "item": "볏짚",
	 "hint": "...내 짝은 어디 있어... 혼자서는 걸을 수가 없어... 밑이 다 해졌어, 볏짚이라도 덧대면..."},
	{"name": "짚신 오른짝", "grade": "縛", "han": "집착", "hp": 10.0, "han_max": 7,
	 "resist": {"원": 0.5, "근": 1.5, "진": 1.0},
	 "patterns": ["ring", "drop", "line"], "speed": 2, "reflect": false, "mate": true,
	 "react": {"달래기": "보통", "사연 묻기": "좋음", "타이르기": "보통", "아이템 주기": "나쁨"}, "item": "새끼줄",
	 "hint": "...왼짝아, 거기 있니... 끈이 끊어져서 못 가겠어... 다시 묶을 줄만 있으면..."},
	# 붓과 문서: 붓이 먹물을 남기고, 문서가 다음 턴에 그 칸을 침
	{"name": "거짓을 쓴 붓", "grade": "縛", "han": "억울", "hp": 10.0, "han_max": 7,
	 "resist": {"원": 1.0, "근": 1.5, "진": 0.5},
	 "patterns": ["line", "ring", "drop"], "speed": 1, "reflect": false, "ink": true,
	 "react": {"달래기": "나쁨", "사연 묻기": "좋음", "타이르기": "보통", "아이템 주기": "보통"}, "item": "벼루",
	 "hint": "...내가 쓰고 싶어서 쓴 게 아니야... 시키는 대로 적었을 뿐인데... 먹을 새로 갈아 바르게 쓰고 싶어..."},
	{"name": "구겨진 문서", "grade": "縛", "han": "억울", "hp": 10.0, "han_max": 7,
	 "resist": {"원": 0.5, "근": 1.0, "진": 1.5},
	 "patterns": ["line", "ring"], "speed": 1, "reflect": false, "stamp": true,
	 "react": {"달래기": "보통", "사연 묻기": "좋음", "타이르기": "나쁨", "아이템 주기": "보통"}, "item": "인주",
	 "hint": "...여기 적힌 건 다 거짓말이야... 도장이 찍히면 진짜가 되는 줄 알았어... 붉은 도장을 다시 제대로..."},
]
# 같이 나오는 짝 (GHOSTS 번호)
const PAIRS := [[6, 7], [8, 9]]

var cells: Array[Vector2i] = []      # 걸을 수 있는 칸 (장애물 칸은 빠짐)
var all_cells: Array[Vector2i] = []  # 판 전체 칸
var obstacles: Array = []            # {"kind", "cells", "base"}
var obstacle_tex := {}
var mode := "map"               # map / deck / battle / shop / event / rest / result
var ui: Control

# 덱
var deck_counts := {"salt": 2, "peach": 2, "talisman": 2, "incense": 1, "soulbell": 1, "scissors": 1, "altar": 1}
var owned := deck_counts.duplicate()   # 가진 카드 (덱은 이 안에서 고름)
var deck_max := DECK_MAX

# 지도
const FLOORS := 7
var map_nodes: Array = []        # 층마다 [{type, x, links:[다음 층 번호]}]
var cur_floor := -1
var cur_node := -1
var node_type := ""              # 지금 들어간 칸 종류
var shop_offer: Array = []
var event_id := ""
var event_done := false
var draw_pile: Array = []
var discard: Array = []
var hand: Array = []

# 싸움 상태
var player := Vector2i(-2, 1)
var ghost := Vector2i(2, -1)
var ghost_index := 0
var g: Dictionary = {}
var talismans: Array[Vector2i] = []
var stains := {}                 # 한 얼룩: 칸 -> 남은 턴
var ropes := {}                  # 칸 -> 남은 턴
var player_hp := 5
var ghost_hp := 10.0
var han_gauge := HAN_MAX
var han_max := HAN_MAX
var action_max := ACTION_PER_TURN   # 상점·이벤트로 늘어남
const HAN_BASE := 2                 # 매 턴 채워지는 한 토큰
var relics: Array = []               # 유물
var next_turn_han := 0               # 다음 턴에만 더 받는 한 토큰
var first_turn_han_mod := 0          # 다음 싸움 첫 턴 한 토큰 보정 (쉼터·저주)
const RELICS := {
	"방울 끈": "2턴마다 행동 토큰 +1",
	"향 주머니": "2턴마다 한 토큰 +1",
	"낡은 염주": "싸움 첫 턴 한 토큰 +2",
	"무당 부채": "한이 풀릴 때마다 다음 턴 한 토큰 +1",
}
var action_tokens := ACTION_PER_TURN
var han_tokens := 3
var items_left: Array = ITEMS.duplicate()
var item_pick := 0
var luck_objects: Array = ["복주머니"]
var boost := false
var angry := false
var shrink := false
var rooted := false
var resting := false
var reflecting := false
var vulnerable := false
var blocking := false
var free_move := 1               # 매 턴 공짜 이동 1칸
var was_in_danger := false       # 턴 시작 때 붉은 칸에 서 있었는지
var grappling := false          # 이번 턴 근 카드를 씀 (닿음 피해 없음)
var mugarok := {}
var companions: Array = []
var materials := 3
var aim := -1                    # 고른 패 번호
var danger: Array[Vector2i] = []
var pattern := 0
var cur_pattern := ""
var chase_on := false
var chase_followed := false
var chase_center := Vector2i(0, 0)
var last_step := 1
var runs: Array = []             # 지난 판 기록
var run := {}                    # 이번 판 기록
var battle_turn0 := 0
var battle_log: Array = []        # 턴별 기록 (이번 싸움)
var battle_hp0 := 5
var prev_mode := ""
var rec_page := 0
var floats: Array = []           # 떠오르는 글자 {text, pos, color, t}
# 화면 효과 (pixelfx 그림, res://fx/)
const FX := {
	"bell": {"n": 23, "w": 74, "h": 52, "cols": 5, "px": 20, "py": 44, "fps": 20, "loop": false},
	"burst": {"n": 37, "w": 104, "h": 75, "cols": 6, "px": 52, "py": 62, "fps": 20, "loop": false},
	"calm": {"n": 28, "w": 56, "h": 54, "cols": 6, "px": 28, "py": 47, "fps": 20, "loop": false},
	"crit": {"n": 28, "w": 108, "h": 68, "cols": 5, "px": 42, "py": 53, "fps": 30, "loop": false},
	"ember": {"n": 48, "w": 88, "h": 50, "cols": 6, "px": 44, "py": 43, "fps": 12, "loop": true},
	"shatter": {"n": 57, "w": 112, "h": 56, "cols": 6, "px": 34, "py": 45, "fps": 20, "loop": false},
	"fanslash": {"n": 24, "w": 68, "h": 52, "cols": 5, "px": 22, "py": 46, "fps": 30, "loop": false},
	"gust": {"n": 24, "w": 92, "h": 52, "cols": 4, "px": 6, "py": 25, "fps": 20, "loop": true},
	"firebreath": {"n": 23, "w": 80, "h": 58, "cols": 5, "px": 6, "py": 36, "fps": 15, "loop": true},
	"freed": {"n": 54, "w": 96, "h": 116, "cols": 9, "px": 48, "py": 102, "fps": 15, "loop": false},
	"hands": {"n": 48, "w": 100, "h": 58, "cols": 6, "px": 50, "py": 50, "fps": 15, "loop": false},
	"hurt": {"n": 16, "w": 68, "h": 40, "cols": 4, "px": 22, "py": 32, "fps": 30, "loop": false},
	"poof": {"n": 33, "w": 56, "h": 46, "cols": 6, "px": 28, "py": 40, "fps": 20, "loop": false},
	"rage": {"n": 18, "w": 40, "h": 40, "cols": 5, "px": 20, "py": 35, "fps": 15, "loop": true},
	"rain": {"n": 29, "w": 88, "h": 40, "cols": 4, "px": 44, "py": 25, "fps": 12, "loop": true},
	"shield": {"n": 36, "w": 44, "h": 42, "cols": 6, "px": 22, "py": 34, "fps": 15, "loop": true},
	"sigil": {"n": 64, "w": 84, "h": 64, "cols": 7, "px": 42, "py": 56, "fps": 15, "loop": false},
	"slash": {"n": 24, "w": 68, "h": 52, "cols": 5, "px": 22, "py": 46, "fps": 30, "loop": false},
	"snare": {"n": 55, "w": 64, "h": 48, "cols": 7, "px": 32, "py": 39, "fps": 20, "loop": false},
	"spark": {"n": 16, "w": 68, "h": 40, "cols": 4, "px": 22, "py": 32, "fps": 30, "loop": false},
	"splash": {"n": 51, "w": 88, "h": 50, "cols": 6, "px": 44, "py": 39, "fps": 20, "loop": false},
	"tendrils": {"n": 49, "w": 104, "h": 65, "cols": 6, "px": 52, "py": 53, "fps": 15, "loop": false},
}
var fx_tex := {}
var fx_list: Array = []          # {id, pos, t, sc, speed, rot, flip, life, any}
var fx_clock := 0.0
const USE_FX := false            # 그림 효과(pixelfx) 켜기/끄기. 지금은 꺼 둠 (도형 그림과 안 어울려서)
var fan_from := Vector2i.ZERO      # 부채꼴 공격을 정한 자리
var fan_dir := Vector2i.ZERO
var log_lines: Array = []        # 최근 일 기록
var hover_hex := Vector2i(99, 99)
const CARD_BASE := {"salt": 2.0, "pat": 1.0, "water": 2.0, "arrow": 2.0, "peach": 3.0, "silver": 1.0, "talisman": 2.0,
	"g_sweep": 1.5, "g_thrust": 2.0, "g_fork": 1.5, "g_flame": 1.5, "g_rain": 2.0, "g_star": 2.5, "g_far": 1.5, "g_stain": 1.5, "g_brush": 1.5}
const PATTERN_TEXT := {"ring": "주변 6칸 공격", "line": "내 쪽으로 한 줄 3칸 찌르기", "double": "양쪽으로 두 줄 3칸씩", "chase": "추적: 내 자리 주변 7칸, 벗어나면 한 칸 따라와 그 칸만 공격", "fan": "부채꼴: 내 쪽으로 불길 6칸", "drop": "빗방울: 내 자리와 주변 무작위 2칸", "star": "별: 6방향으로 2칸째만", "far": "바깥 고리: 2칸 떨어진 칸 중 내 쪽 6칸", "charge": "모으기: 노란 칸에 기를 모음 (이번 턴은 안 침, 다음 턴에 노란 칸이 전부 터짐)", "blast": "터뜨리기: 모았던 노란 칸 전부", "sweep": "쓸기: 한 줄이 3턴 동안 한 칸씩 옆으로 움직임 (주황 테두리가 다음 줄)"}
var turn := 1
var message := ""
var game_over := false
var pending_blast: Array[Vector2i] = []   # 모으기: 다음 턴에 터질 칸 (노란 칸)
var charge_warn: Array[Vector2i] = []
var sweep_left := 0               # 쓸기: 남은 턴
var sweep_t := 0
var sweep_base := Vector2i.ZERO
var sweep_ai := 0
var sweep_si := 1
var sweep_next: Array[Vector2i] = []
var plan_start := -1
var plan_snap := {}
var crack_hits := 0               # 항아리: 맞은 횟수
var minions: Array = []           # 잡귀 {pos, hp}
const MINION_HP := 2.0
var hold_attack := false          # 기 모으기: 이번 턴 공격 못 함
var charge_next := false
var charge_ready := false         # 다음 공격 2배
var brush_lines: Array[Vector2i] = []   # 쓸어내기: 다음 턴 시작에 칠 칸
var ghost_skill := 1              # 0 서툼, 1 보통, 2 잘함 (안 보임)
var pat_hist := {}                # 공격 번호 -> 고른 패턴 (무작위, 같은 턴 다시 짜도 그대로)
var my_stains: Array[Vector2i] = []   # 내가 심은 얼룩
var follow_bonus := 0.0          # 따라붙기: 다음 공격 피해 +
var counter := false             # 되비추기
var reward_opts: Array = []      # 한 풀기 보상 카드 3장
var reward_queue: Array = []     # 아직 안 고른 보상 {opts, from} (귀신 둘을 다 풀면 두 번 고름)
var reward_from := ""

# 귀신 여러 마리: 아래 이름의 변수들은 "지금 고른 귀신"의 것이고, 나머지 귀신 것은 foes 에 넣어 둠
const FOE_VARS := ["g", "ghost", "ghost_hp", "han_gauge", "han_max", "danger", "pending_blast", "charge_warn",
	"sweep_left", "sweep_t", "sweep_base", "sweep_ai", "sweep_si", "sweep_next", "plan_start", "plan_snap",
	"crack_hits", "pat_hist", "pattern", "cur_pattern", "last_step", "chase_on", "chase_followed", "chase_center",
	"angry", "shrink", "rooted", "resting", "vulnerable", "fan_from", "fan_dir", "ghost_skill", "foe_end"]
var foe_defs: Array = []         # 이번 싸움에 나올 귀신들
var foes: Array = []
var cur := 0
var foe_end := ""                # 이 귀신이 어떻게 끝났는지 ("" 이면 아직 싸우는 중)
# 나란히 걷기: 짚신 둘이 붙으면 쓰는 강한 기술 (폭 2칸 길, 피해 2). 떼어 놓거나 묶으면 취소
var march_on := false
var march_lead := 0
var march_dir := Vector2i.ZERO
var march_cd := 0
var march_done := false          # 이번 턴에 썼음 (그 턴엔 따로 안 움직임)
const MARCH_DMG := 2
var inks: Array[Vector2i] = []       # 붓이 이번에 남긴 먹물 (다음 턴에 문서가 침)
var ink_now: Array[Vector2i] = []    # 지금 문서가 치는 먹물 칸
const PAIR_RATE := 0.7           # 둘일 때 체력·한 비율
const PAIR_TILES := 4            # 둘일 때 한 귀신이 노리는 칸 수 (추적은 규칙이 달라서 그대로)
var reward_text := ""
var winning := false             # 이긴 뒤 잠깐 화면에 머무는 중
var win_start := 0.0

var player_tex: Texture2D = null
var player_atk_tex: Texture2D = null   # 공격 동작 4장 (가로로 이어 붙인 그림)
var atk_anim_t := -1.0
var atk_flip := false
const ATK_FRAME_TIME := 0.09
var pile_view := ""               # 덱/버린 카드 목록 보기: "draw" / "discard" / ""
var info_on := ""                 # 눌러서 보는 정보: "ghost" / "minion" / ""
var info_idx := -1
var floor_tex: Texture2D = null   # 지금 싸움의 바닥 그림
var floor_tex2: Texture2D = null  # 두 번째 바닥 (칸의 3할쯤 섞임)
var floor_seed := 0
var marks := {}                   # 표식 그림 (Gemini)

# 칸 위에 표식 그림 하나 얹기 (그림이 없으면 false)
func _mark(name: String, c: Vector2, a := 1.0, rot := 0.0) -> bool:
	if name == "mark_ink" and not marks.has(name):
		draw_circle(c, 11, Color(0.05, 0.04, 0.09, 0.8 * a))
		return true
	if not marks.has(name):
		return false
	var t: Texture2D = marks[name]
	var sz := t.get_size() * PX   # 도트 1칸 = 2px 고정
	if rot != 0.0:
		draw_set_transform(c, rot, Vector2.ONE)
		draw_texture_rect(t, Rect2(-sz / 2.0, sz), false, Color(1, 1, 1, a))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_texture_rect(t, Rect2((c - sz / 2.0).round(), sz), false, Color(1, 1, 1, a))
	return true
var card_frames := {}             # 카드 틀 (Gemini)
var card_icons := {}              # 손패용 작은 그림 51×36칸 (res://art/cards/<id>.png)
var card_bigs := {}               # 큰 카드용 그림 76×52칸 (res://art/cards/<id>_big.png)

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # 픽셀 그림이 번지지 않게
	texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR   # 바닥 그림을 이음매 없이 이어 붙이기
	if ResourceLoader.exists("res://art/player.png"):
		player_tex = load("res://art/player.png")
	if ResourceLoader.exists("res://art/player_attack.png"):
		player_atk_tex = load("res://art/player_attack.png")
	for fk in ["attack", "soothe", "ally", "skill"]:
		var fp := "res://art/cards/frame_%s.png" % fk
		if ResourceLoader.exists(fp):
			card_frames[fk] = load(fp)
	for mk in ["mark_danger", "mark_charge", "mark_chase", "mark_arrow", "mark_move", "mark_ink", "item_stain", "item_talisman", "item_rope"]:
		var mp := "res://art/marks/%s.png" % mk
		if ResourceLoader.exists(mp):
			marks[mk] = load(mp)
	for cid in CARD_ORDER + ALLY_ORDER + GHOST_CARD_ORDER:
		var ip := "res://art/cards/%s.png" % cid
		if ResourceLoader.exists(ip):
			card_icons[cid] = load(ip)
		var bp := "res://art/cards/%s_big.png" % cid
		if ResourceLoader.exists(bp):
			card_bigs[cid] = load(bp)
	CARDS = BASE_CARDS.duplicate(true)
	CARDS.merge(ALLY_CARDS.duplicate(true))
	CARDS.merge(GHOST_CARDS.duplicate(true))
	for q in range(-RADIUS, RADIUS + 1):
		for r in range(max(-RADIUS, -q - RADIUS), min(RADIUS, -q + RADIUS) + 1):
			cells.append(Vector2i(q, r))
	all_cells = cells.duplicate()
	for ok in OBSTACLE_SHAPE.keys():
		var op := "res://art/obstacles/%s.png" % ok
		if ResourceLoader.exists(op):
			obstacle_tex[ok] = load(op)
	_load_mugarok()
	ui = Control.new()
	add_child(ui)
	phone = _check_phone()
	if phone:
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		get_window().size_changed.connect(_fit)
		_fit.call_deferred()
	_load_runs()
	run = {"date": Time.get_datetime_string_from_system(false, true), "result": "", "battles": [], "card_use": {}}
	_make_map()
	_show_map()

# ================= 폰 가로 화면 =================
# 폰이면 화면을 옆으로 끝까지 쓰고(남는 폭은 양옆 판에 줌), 글씨와 단추를 키움. 도트 크기는 그대로
var phone := false
var ox := 0.0                     # 1280 바깥으로 남는 왼쪽·오른쪽 폭
var tall := false                 # 폰을 세워 들고 있음
var deck_page := 0

func _check_phone() -> bool:
	if "phone" in OS.get_cmdline_user_args():
		return true
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("matchMedia('(pointer: coarse)').matches && Math.min(screen.width, screen.height) < 900", true))
	return OS.has_feature("mobile")

func _fit() -> void:
	if not phone:
		return
	var vs := get_viewport_rect().size
	tall = vs.y > vs.x
	ox = maxf(0.0, floorf((vs.x - 1280.0) / 2.0))
	position = Vector2(ox, maxf(0.0, floorf((vs.y - 720.0) / 2.0)))
	ui.visible = not tall
	if mode == "battle" and not foes.is_empty():
		_build_battle_ui()
	queue_redraw()

func fs(n: int) -> int:
	return n if not phone or n >= 26 else roundi(n * 1.25)

func _go_wide() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(function(){var e=document.documentElement;if(document.fullscreenElement){document.exitFullscreen();return;}if(e.requestFullscreen){e.requestFullscreen().then(function(){try{screen.orientation.lock('landscape').catch(function(){});}catch(x){}}).catch(function(){});}})()", true)

func _can_go_wide() -> bool:
	return phone and OS.has_feature("web") and bool(JavaScriptBridge.eval("!!document.fullscreenEnabled", true))

func _restart() -> void:
	get_tree().reload_current_scene()

# 폰에서 싸울 때 왼쪽·오른쪽 정보 (큰 글씨)
func _draw_phone_battle(f: Font, sel: int, aim_id: String) -> void:
	var x := 14.0 - ox
	var w := 306.0 + ox
	draw_string(f, Vector2(x, 34), "턴 %d · 지도 %d/%d" % [turn, cur_floor + 1, FLOORS], HORIZONTAL_ALIGNMENT_LEFT, w, 24)
	draw_string(f, Vector2(x, 72), "내 체력 %d/5" % player_hp, HORIZONTAL_ALIGNMENT_LEFT, -1, 23)
	_draw_bar(Vector2(x + 140, 58), minf(170.0, w - 150), player_hp / 5.0, Color(0.9, 0.4, 0.4))
	for row in [["행동", action_tokens, action_max, Color(0.4, 0.9, 0.5), 104.0], ["한", han_tokens, 0, Color(0.75, 0.5, 1.0), 142.0]]:
		draw_string(f, Vector2(x, row[4] + 8), row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 23)
		for i in mini(maxi(row[1], row[2]), 8):
			var c := Vector2(x + 76 + i * 28, row[4])
			if i < int(row[1]):
				draw_circle(c, 11, row[3])
			else:
				draw_arc(c, 11, 0, TAU, 20, Color(row[3]).darkened(0.4), 3.0)
	draw_string(f, Vector2(x, 184), "공짜 이동 %d" % free_move + (" · 다음 턴 한 +%d" % next_turn_han if next_turn_han > 0 else ""), HORIZONTAL_ALIGNMENT_LEFT, w, 19, Color(0.6, 0.9, 1.0))
	if aim_id != "":
		# 고른 카드 설명
		var c: Dictionary = CARDS[aim_id]
		var r := Rect2(x - 4, 204, w, 372)
		draw_rect(r, Color(0.99, 0.96, 0.86))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 10)), _card_type_color(c))
		var yy := 222.0
		if card_bigs.has(aim_id):
			var sz: Vector2 = card_bigs[aim_id].get_size() * PX
			draw_texture_rect(card_bigs[aim_id], Rect2(Vector2(r.get_center().x - sz.x / 2.0, yy).round(), sz), false)
			yy += sz.y + 4
		yy = _wrap(f, r.position.x + 14, yy, r.size.x - 28, c["name"], 26, INK)
		yy = _wrap(f, r.position.x + 14, yy, r.size.x - 28, c["desc"], 21, INK)
		if c["type"] in ["attack", "soothe"] and predict_text(aim_id) != "":
			yy = _wrap(f, r.position.x + 14, yy + 2, r.size.x - 28, predict_text(aim_id), 19, _card_type_color(c))
		_wrap(f, r.position.x + 14, yy + 2, r.size.x - 28, "카드를 한 번 더 누르면 써요" if c.get("instant", false) else "색칠된 칸을 눌러요", 19, INK_RED)
	else:
		var my := _wrap(f, x, 206, w - 6, message, 21, Color(1, 1, 1))
		_wrap(f, x, my + 8, w - 6, _who() + ": \"" + g["hint"] + "\"", 19, Color(0.8, 0.8, 0.95))
	# 오른쪽: 귀신
	var rx := 970.0
	var rw := 296.0 + ox
	var y := 36.0
	for fi in foes.size():
		_use_foe(fi)
		var gone := foe_end != ""
		draw_string(f, Vector2(rx, y), ("▶ " if fi == sel and foes.size() > 1 and not gone else "") + "【%s】 %s" % [g["grade"], g["name"]] + ((" · " + foe_end) if gone else ""), HORIZONTAL_ALIGNMENT_LEFT, rw, 23, Color(0.55, 0.55, 0.6) if gone else Color(1, 1, 1))
		if gone:
			y += 44
			continue
		_draw_bar(Vector2(rx, y + 18), 170, ghost_hp / float(g["hp"]), Color(0.9, 0.4, 0.4))
		draw_string(f, Vector2(rx + 180, y + 31), "체력 %s" % str(snappedf(ghost_hp, 0.1)), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 0.75, 0.75))
		_draw_bar(Vector2(rx, y + 46), 170, float(han_gauge) / han_max, Color(0.7, 0.4, 0.9))
		draw_string(f, Vector2(rx + 180, y + 59), "한 %d/%d" % [han_gauge, han_max], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.85, 0.7, 1.0))
		y += 98
	_use_foe(sel)

# ================= 공통 =================
func _clear_ui() -> void:
	for c in ui.get_children():
		c.queue_free()

func _btn(text: String, pos: Vector2, sz: Vector2, cb: Callable, disabled := false) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = sz
	b.disabled = disabled
	b.pressed.connect(cb)
	if mode in PAPER_MODES:
		_plank_style(b)
	if phone:
		b.add_theme_font_size_override("font_size", 28 if sz.x < 64 else 20)
	ui.add_child(b)
	return b

# ================= 한지 화면 꾸미기 (그림은 Gemini) =================
const PAPER_MODES := ["map", "bag", "shop", "event", "rest", "deck", "reward", "records", "result"]
const INK := Color(0.18, 0.13, 0.14)
const INK2 := Color(0.42, 0.31, 0.24)
const INK_RED := Color(0.62, 0.16, 0.14)
var map_tex_cache := {}
var plank_boxes := {}

func _mtex(id: String) -> Texture2D:
	if not map_tex_cache.has(id):
		var path := "res://art/map/%s.png" % id
		map_tex_cache[id] = load(path) if ResourceLoader.exists(path) else null
	return map_tex_cache[id]

# 도트 그림을 가운데 기준으로, 늘 1칸 = 화면 2칸
func _draw_dot(id: String, at: Vector2, col := Color.WHITE) -> void:
	var t := _mtex(id)
	if t == null:
		return
	var sz := t.get_size() * PX
	draw_texture_rect(t, Rect2(((at - sz / 2.0) / PX).round() * PX, sz), false, col)

# 나무 명패 단추: 끝과 못은 그대로 두고 가운데만 늘림
func _plank_box(tint: Color) -> StyleBox:
	if plank_boxes.has(tint):
		return plank_boxes[tint]
	var t := _mtex("plank")
	if t == null:
		return StyleBoxFlat.new()
	var img := t.get_image()
	img.resize(int(img.get_width() * PX), int(img.get_height() * PX), Image.INTERPOLATE_NEAREST)
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(img)
	sb.texture_margin_left = 16
	sb.texture_margin_right = 16
	sb.texture_margin_top = 8
	sb.texture_margin_bottom = 8
	sb.modulate_color = tint
	plank_boxes[tint] = sb
	return sb

func _plank_style(b: Button) -> void:
	b.add_theme_stylebox_override("normal", _plank_box(Color(1.14, 1.14, 1.14)))
	b.add_theme_stylebox_override("hover", _plank_box(Color(1.35, 1.3, 1.2)))
	b.add_theme_stylebox_override("pressed", _plank_box(Color(0.8, 0.76, 0.74)))
	b.add_theme_stylebox_override("disabled", _plank_box(Color(0.72, 0.7, 0.7)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, INK)
	b.add_theme_color_override("font_disabled_color", Color(INK, 0.7))
	if b.size.x < 60:   # 작은 단추(+, -)는 못 없는 나무 조각으로
		for k in ["normal", "hover", "pressed", "disabled"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = {"normal": Color(0.74, 0.53, 0.33), "hover": Color(0.86, 0.65, 0.42), "pressed": Color(0.6, 0.42, 0.26), "disabled": Color(0.74, 0.62, 0.45, 0.3)}[k]
			sb.border_color = Color(INK2, 0.35) if k == "disabled" else INK2
			sb.set_border_width_all(2)
			b.add_theme_stylebox_override(k, sb)

# 그림 위에 올리는 보이지 않는 단추
func _ghost_btn(r: Rect2, cb: Callable) -> void:
	var b := Button.new()
	b.position = r.position
	b.size = r.size
	b.flat = true
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for k in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	b.pressed.connect(cb)
	ui.add_child(b)

# 펼친 한지 두루마리: 위아래 나무 봉 사이에 종이
func _draw_scroll() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.11, 0.09, 0.12))
	var t := _mtex("paper")
	var r := Rect2(24, 20, 1232, 680)
	if t == null:
		draw_rect(r, Color(0.99, 0.95, 0.82))
		return
	# 네 귀퉁이와 가장자리는 낡은 부분, 가운데는 깨끗한 부분을 이어 붙임
	var m := 10.0
	var inner := t.get_size() - Vector2(m, m) * 2.0
	var xs := [[0.0, m, r.position.x]]
	var x := r.position.x + m * PX
	while x < r.end.x - m * PX:
		var w := minf(inner.x, (r.end.x - m * PX - x) / PX)
		xs.append([m, w, x])
		x += w * PX
	xs.append([t.get_width() - m, m, r.end.x - m * PX])
	var ys := [[0.0, m, r.position.y]]
	var y := r.position.y + m * PX
	while y < r.end.y - m * PX:
		var h := minf(inner.y, (r.end.y - m * PX - y) / PX)
		ys.append([m, h, y])
		y += h * PX
	ys.append([t.get_height() - m, m, r.end.y - m * PX])
	for a in xs:
		for b in ys:
			draw_texture_rect_region(t, Rect2(a[2], b[2], a[1] * PX, b[1] * PX), Rect2(a[0], b[0], a[1], b[1]))
	for ry in [4.0, 688.0]:
		_draw_rod(ry)

func _draw_rod(y: float) -> void:
	var t := _mtex("rod")
	if t == null:
		return
	var e := 10.0
	var h := t.get_height() * PX
	draw_texture_rect_region(t, Rect2(4, y, e * PX, h), Rect2(0, 0, e, t.get_height()))
	draw_texture_rect_region(t, Rect2(1276 - e * PX, y, e * PX, h), Rect2(t.get_width() - e, 0, e, t.get_height()))
	var x := 4 + e * PX
	var mid := t.get_width() - e * 2.0
	while x < 1276 - e * PX:
		var w := minf(mid, (1276 - e * PX - x) / PX)
		draw_texture_rect_region(t, Rect2(x, y, w * PX, h), Rect2(e, 0, w, t.get_height()))
		x += w * PX

# 종이에 스민 큰 먹그림 풍경: 먼 산줄기, 구름, 앞쪽 강과 마을과 소나무
func _draw_land() -> void:
	for part in [["land_far", Vector2(24, 32), 0.3], ["cloud_big", Vector2(832, 44), 0.45], ["land_near", Vector2(24, 32), 0.42]]:
		var t := _mtex(part[0])
		if t != null:
			draw_texture_rect(t, Rect2(part[1], t.get_size() * PX), false, Color(1, 1, 1, part[2]))

# 두루마리를 가득 채우는 장소 그림 616×328칸 (res://art/places/<id>.png)
var place_cache := {}
func _draw_place(id: String) -> bool:
	if not place_cache.has(id):
		var path := "res://art/places/%s.png" % id
		place_cache[id] = load(path) if ResourceLoader.exists(path) else null
	var t: Texture2D = place_cache[id]
	if t == null:
		_draw_land()
		return false
	draw_texture_rect(t, Rect2(Vector2(24, 32), t.get_size() * PX), false)
	return true

# 그림 위에서 글씨가 잘 보이게 까는 한지 쪽지
func _draw_note(r: Rect2, a := 0.94) -> void:
	draw_rect(r, Color(0.99, 0.95, 0.82, a))
	draw_rect(r, INK, false, 2.0)
	draw_rect(r.grow(-6), Color(INK2, 0.5), false, 2.0)

func _txt(f: Font, at: Vector2, t: String, sz: int, col := INK, w := -1.0, al := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(f, at, t, al, w, sz, col)

func deck_total() -> int:
	var t := 0
	for k in deck_counts:
		t += int(deck_counts[k])
	return t

# ================= 덱 고르기 화면 =================
func _show_deck_screen() -> void:
	mode = "deck"
	_clear_ui()
	var y0 := 108.0
	var deck_list: Array = _deck_list()
	if phone:
		var pages := maxi(1, ceili(deck_list.size() / 10.0))
		deck_page = clampi(deck_page, 0, pages - 1)
		for i in mini(10, deck_list.size() - deck_page * 10):
			var pid: String = deck_list[deck_page * 10 + i]
			var pp := _deck_spot(i)
			var pc: int = deck_counts.get(pid, 0)
			_btn("-", pp + Vector2(0, 8), Vector2(60, 64), _change_count.bind(pid, -1), pc <= 0)
			_btn("+", pp + Vector2(180, 8), Vector2(60, 64), _change_count.bind(pid, 1), pc >= mini(COPY_MAX, int(owned.get(pid, 0))) or deck_total() >= deck_max)
		_btn("◀ 앞", Vector2(560, 610), Vector2(130, 62), _deck_flip.bind(-1), deck_page <= 0)
		_btn("뒤 ▶", Vector2(700, 610), Vector2(130, 62), _deck_flip.bind(1), deck_page >= pages - 1)
		_btn("싸우러 가기", Vector2(960, 610), Vector2(260, 62), _start_battle, deck_total() == 0)
		queue_redraw()
		return
	var per := _deck_rows(deck_list.size())
	for i in deck_list.size():
		var id: String = deck_list[i]
		var col := floori(float(i) / per)
		var row := i % per
		var x := 54.0 + col * 596.0
		var y := y0 + row * _deck_step(per)
		var cnt: int = deck_counts.get(id, 0)
		var bh := minf(36.0, _deck_step(per) - 4.0)
		_btn("-", Vector2(x, y), Vector2(36, bh), _change_count.bind(id, -1), cnt <= 0)
		_btn("+", Vector2(x + 40, y), Vector2(36, bh), _change_count.bind(id, 1), cnt >= mini(COPY_MAX, int(owned.get(id, 0))) or deck_total() >= deck_max)
	_btn("싸우러 가기", Vector2(1016, 616), Vector2(210, 56), _start_battle, deck_total() == 0)
	queue_redraw()

func _deck_spot(i: int) -> Vector2:
	return Vector2(54.0 + floori(i / 5.0) * 594.0, 112.0 + (i % 5) * 97.0)

func _deck_flip(d: int) -> void:
	deck_page += d
	_show_deck_screen()

# 덱 화면 목록: 기본 카드 전부 + 가진 동료·귀신 능력 카드
func _deck_list() -> Array:
	var out: Array = CARD_ORDER.duplicate()
	for id in ALLY_ORDER + GHOST_CARD_ORDER:
		if int(owned.get(id, 0)) > 0:
			out.append(id)
	if phone:   # 폰은 자리가 좁으니 가진 카드만
		out = out.filter(func(k): return int(owned.get(k, 0)) > 0)
	return out

func _deck_rows(n: int) -> int:
	return maxi(10, ceili(n / 2.0))

func _deck_step(per: int) -> float:
	return minf(46.0, 500.0 / per)

func _change_count(id: String, d: int) -> void:
	deck_counts[id] = clampi(int(deck_counts.get(id, 0)) + d, 0, mini(COPY_MAX, int(owned.get(id, 0))))
	if deck_total() > deck_max:
		deck_counts[id] = int(deck_counts[id]) - 1
	_show_deck_screen()

# ================= 귀신 여러 마리 =================
func _save_foe() -> void:
	for k in FOE_VARS:
		foes[cur][k] = get(k)

func _use_foe(i: int) -> void:
	if i == cur or i < 0 or i >= foes.size():
		return
	_save_foe()
	cur = i
	for k in FOE_VARS:
		set(k, foes[i][k])

func _is_pair() -> bool:
	return foes.size() > 1

func _foe(i: int, k: String):
	return get(k) if i == cur else foes[i][k]

func _foe_ids() -> Array:
	var out := []
	for i in foes.size():
		if String(_foe(i, "foe_end")) == "":
			out.append(i)
	return out

# 그 칸에 있는 귀신 번호, 없으면 -1
func _foe_at(h: Vector2i) -> int:
	for i in _foe_ids():
		if _foe(i, "ghost") == h:
			return i
	return -1

func _foe_dist(h: Vector2i) -> int:
	var best := 99
	for i in _foe_ids():
		best = mini(best, dist(h, _foe(i, "ghost")))
	return best

func _near_foe(h: Vector2i) -> bool:
	for i in _foe_ids():
		if dist(h, _foe(i, "ghost")) == 1:
			return true
	return false

func _in_danger(h: Vector2i) -> bool:
	for i in _foe_ids():
		if h in _foe(i, "danger"):
			return true
	return false

# 둘일 때 부르는 짧은 이름 (한 마리면 그냥 "귀신")
func _who() -> String:
	return String(g["name"]).split(" ")[-1] if _is_pair() else "귀신"

# 지금 고른 귀신이 끝났으면 남은 귀신으로 바꿈
func _fix_active() -> void:
	if mode == "battle" and foe_end != "" and not _foe_ids().is_empty():
		_use_foe(_foe_ids()[0])

# 지금 귀신과의 싸움이 끝남. 남은 귀신이 있으면 싸움은 이어짐
func _foe_done(text: String, how: String) -> void:
	foe_end = how
	danger.clear(); charge_warn.clear(); pending_blast.clear(); sweep_next.clear()
	sweep_left = 0
	chase_on = false
	info_on = ""
	var mt := -1
	if how == "한 풀기" and g.get("mate", false):
		for i in _foe_ids():
			mt = i
	if mt >= 0 and int(foes[mt]["han_gauge"]) > 1:
		foes[mt]["han_gauge"] = int(foes[mt]["han_gauge"]) - 1
		text += " 짝의 소식을 들은 다른 짚신도 한 -1."
	if _foe_ids().is_empty():
		_next_ghost(text)
		return
	message = text + " 아직 한 마리가 남았어요!"
	battle_log.append("%d턴 %s: %s" % [turn, _who(), how])

# 밀린 칸에 다른 귀신이 있으면 둘이 부딪혀 둘 다 다침
func _bump(to: Vector2i) -> bool:
	var other := _foe_at(to)
	if other < 0 or other == cur:
		return false
	var me := cur
	_use_foe(other)
	hit_ghost("부딪힘", 1.5)
	_use_foe(me)
	if _alive():
		hit_ghost("부딪힘", 1.5)
	if mode == "battle" and not game_over:
		message = "귀신 둘이 부딪혔어요! 둘 다 피해 1.5"
	return true

# 모든 귀신의 다음 공격을 정하고, 피할 칸이 남는지 확인
func _plan_all() -> void:
	var me := cur
	ink_now = inks.duplicate()
	inks.clear()
	march_on = false
	for i in _foe_ids():
		_use_foe(i)
		_plan_attack()
	_plan_march()
	_use_foe(me)
	_keep_safe_tile()
	_drop_ink()
	was_in_danger = _in_danger(player)

# 붓: 내 자리와 옆 칸에 먹물을 남김. 문서가 없으면 안 남김
func _drop_ink() -> void:
	var brush := false
	var paper := false
	for i in _foe_ids():
		brush = brush or bool(_foe(i, "g").get("ink", false))
		paper = paper or bool(_foe(i, "g").get("stamp", false))
	if not (brush and paper):
		return
	inks.append(player)
	var near: Array[Vector2i] = []
	for d in DIRS:
		if player + d in cells:
			near.append(player + d)
	near.shuffle()
	inks.append_array(near.slice(0, 4))

# 짚신 둘이 붙어 있으면 이번 공격은 나란히 걷기
func _plan_march() -> void:
	march_cd = maxi(march_cd - 1, 0)
	if march_cd > 0 or _foe_ids().size() < 2:
		return
	_use_foe(_foe_ids()[0])
	if not _bonded() or rooted or _foe(_mate(), "rooted"):
		return
	var a := ghost
	var b: Vector2i = _foe(_mate(), "ghost")
	var best: Array[Vector2i] = []
	var best_sc := 99.0
	for d in DIRS:
		if a + d == b or b + d == a:
			continue   # 나란히 서서 갈 수 있는 방향만
		var lane: Array[Vector2i] = []
		for from in [a, b]:
			for k in range(1, 9):
				var h: Vector2i = from + d * k
				if h in cells and not (h in lane):
					lane.append(h)
		var near := 99
		for h in lane:
			near = mini(near, dist(h, player))
		var sc := near + randf() * 0.5
		if sc < best_sc:
			best_sc = sc
			best = lane
			march_dir = d
	if best_sc >= 2.0:
		return   # 길이 나한테 안 닿으면 보통 공격
	march_on = true
	march_lead = cur
	var mt := _mate()
	danger = best
	cur_pattern = "march"
	chase_on = false
	_use_foe(mt)
	danger.clear()
	cur_pattern = "march"
	chase_on = false
	message += "  짚신 둘이 붙었어요! 나란히 걷기가 와요 (피해 %d). 떼어 놓거나 묶으면 취소돼요" % MARCH_DMG

# 짚신이 떨어졌거나 묶였거나 하나가 끝났으면 취소
func _check_march() -> void:
	if not march_on or mode != "battle" or game_over:
		return
	var ids := _foe_ids()
	var ok := ids.size() == 2 and dist(_foe(ids[0], "ghost"), _foe(ids[1], "ghost")) == 1
	for i in ids:
		if _foe(i, "rooted"):
			ok = false
	if ok:
		return
	march_on = false
	var me := cur
	for i in ids:
		_use_foe(i)
		danger.clear()
		cur_pattern = "rest"
	_use_foe(me)
	message += "  나란히 걷기를 막았어요! 이번 턴엔 공격 못 해요"
	battle_log.append("%d턴 나: 나란히 걷기를 취소시킴" % turn)

# 걷고 나면 앞선 쪽이 길을 따라 나가서 둘이 떨어짐
func _march_apart() -> void:
	march_on = false
	march_done = true
	march_cd = 2
	_use_foe(march_lead)
	var mt := _mate()
	if mt < 0:
		return
	for pair in [[march_lead, march_dir], [mt, -march_dir]]:
		_use_foe(pair[0])
		for k in 4:
			var h: Vector2i = ghost + pair[1]
			var other: Vector2i = _foe(mt if cur == march_lead else march_lead, "ghost")
			if dist(ghost, other) >= 4 or not (h in cells) or h == player or not _ghost_can_enter(h):
				break
			ghost = h
	battle_log.append("%d턴 귀신: 나란히 걷기 뒤 둘이 떨어짐" % turn)

# 짚신: 살아 있는 짝의 번호, 없으면 -1
func _mate() -> int:
	if g.get("mate", false):
		for i in _foe_ids():
			if i != cur:
				return i
	return -1

func _bonded() -> bool:
	var m := _mate()
	return m >= 0 and dist(ghost, _foe(m, "ghost")) == 1

# 둘 다 공격할 때: 걸어서 갈 수 있는 안전한 칸이 꼭 하나는 남게 함
# (추적이 있으면 두 걸음 안, 없으면 한 걸음 안)
func _keep_safe_tile() -> void:
	if not _is_pair() or _foe_ids().size() < 2:
		return
	var chasers := []
	for i in _foe_ids():
		if _foe(i, "chase_on") and not _foe(i, "shrink"):
			chasers.append(i)
	var steps := 1 if chasers.is_empty() else 2
	var reach: Array[Vector2i] = [player]
	for st in steps:
		for a in reach.duplicate():
			for d in DIRS:
				var h: Vector2i = a + d
				if h in cells and not (h in reach) and _foe_at(h) < 0 and _minion_at(h) < 0:
					reach.append(h)
	var best := Vector2i(99, 99)
	var best_n := 99
	for h in reach:
		var ok := true
		for i in chasers:
			if dist(h, _foe(i, "chase_center")) < 2:
				ok = false
		if not ok:
			continue
		var n := 0
		for i in _foe_ids():
			if h in _foe(i, "danger"):
				n += 1
		if n < best_n or (n == best_n and dist(h, player) < dist(best, player)):
			best_n = n
			best = h
	if best_n > 0 and best_n < 99:
		for i in _foe_ids():
			_foe(i, "danger").erase(best)

# ================= 싸움 시작 =================
func _start_battle() -> void:
	mode = "battle"
	player = Vector2i(-2, 1)
	reward_queue.clear()
	reward_opts.clear()
	if foe_defs.is_empty():
		foe_defs = [g]
	inks.clear(); ink_now.clear()
	march_on = false; march_cd = 0; march_done = false
	var starts := [Vector2i(2, -1)] if foe_defs.size() == 1 else [Vector2i(2, -2), Vector2i(2, 1)]
	if foe_defs[0].get("mate", false):
		starts = [Vector2i(0, -3), Vector2i(1, 2)]   # 짚신은 서로 멀리 떨어져서 시작
	foes.clear()
	for fi in foe_defs.size():
		var fd: Dictionary = foe_defs[fi]
		foes.append({"g": fd, "ghost": starts[fi], "ghost_hp": float(fd["hp"]), "han_gauge": int(fd.get("han_max", 8)), "han_max": int(fd.get("han_max", 8)),
			"danger": [] as Array[Vector2i], "pending_blast": [] as Array[Vector2i], "charge_warn": [] as Array[Vector2i],
			"sweep_left": 0, "sweep_t": 0, "sweep_base": Vector2i.ZERO, "sweep_ai": 0, "sweep_si": 1, "sweep_next": [] as Array[Vector2i],
			"plan_start": -1, "plan_snap": {}, "crack_hits": 0, "pat_hist": {}, "pattern": 0, "cur_pattern": "", "last_step": 1,
			"chase_on": false, "chase_followed": false, "chase_center": Vector2i.ZERO,
			"angry": false, "shrink": false, "rooted": false, "resting": false, "vulnerable": false,
			"fan_from": Vector2i.ZERO, "fan_dir": Vector2i.ZERO, "foe_end": "",
			"ghost_skill": mini(randi_range(0, 2) + (1 if node_type in ["elite", "boss"] else 0), 2)})
	cur = 0
	for k in FOE_VARS:
		set(k, foes[0][k])
	talismans.clear()
	my_stains.clear()
	follow_bonus = 0.0
	counter = false
	hold_attack = false; charge_next = false; charge_ready = false
	brush_lines.clear()
	stains.clear()
	fx_list.clear()
	floor_tex = _floor_for_ghost("")
	floor_tex2 = _floor_for_ghost("_2")
	floor_seed = randi() % 1000
	_place_obstacles()
	ropes.clear()
	reflecting = false; blocking = false; boost = false; grappling = false
	free_move = 1
	action_tokens = action_max
	next_turn_han = 0
	han_tokens = HAN_BASE + first_turn_han_mod + (2 if "낡은 염주" in relics else 0)
	first_turn_han_mod = 0
	if "향 주머니" in relics:
		han_tokens += 1
	aim = -1
	draw_pile.clear(); discard.clear(); hand.clear()
	items_left = ITEMS.duplicate()
	item_pick = 0
	battle_log = []
	var where := []
	for fo in foes:
		where.append(("%s %s" % [String(fo["g"]["name"]).split(" ")[-1], tile_name(fo["ghost"])]) if _is_pair() else ("귀신 " + tile_name(fo["ghost"])))
	battle_log.append("%d턴 시작: 나 %s, %s" % [turn, tile_name(player), ", ".join(PackedStringArray(where))])
	battle_turn0 = turn
	battle_hp0 = player_hp
	for id in deck_counts:
		for n in int(deck_counts[id]):
			draw_pile.append(id)
	draw_pile.shuffle()
	_draw_cards(DRAW_PER_TURN)
	log_lines.clear()
	_spawn_minions()
	if minions.size() > 0:
		var mp: Array[Vector2i] = []
		for mm in minions:
			mp.append(mm["pos"])
		battle_log.append("%d턴 잡귀 %d마리: %s" % [turn, minions.size(), tiles_text(mp)])
	_plan_all()
	message = "【%s】 %s 등장! 카드를 눌러 범위를 보고, 칸을 클릭해 쓰세요" % [g["grade"], g["name"]]
	if _is_pair():
		message = "%s, %s 등장! 둘 다 공격해요. 귀신을 누르면 그 귀신 정보가 보여요" % [foes[0]["g"]["name"], foes[1]["g"]["name"]]
	_build_battle_ui()

func _draw_cards(n: int) -> void:
	for i in n:
		if hand.size() >= HAND_MAX:
			return
		if draw_pile.is_empty():
			if discard.is_empty():
				return
			draw_pile = discard.duplicate()
			discard.clear()
			draw_pile.shuffle()
			_float("버린 카드를 다시 섞음!", Vector2(560, 560), Color(1.0, 0.9, 0.5))
		hand.append(draw_pile.pop_back())

func _next_ghost(text: String) -> void:
	# 싸움에서 이김 (쓰러트리거나 한을 풀었음) → 효과를 보여 주고 잠깐 뒤에 넘어감
	if not winning:
		winning = true
		game_over = true
		win_start = fx_clock
		danger.clear()
		message = text
		_build_battle_ui()
		get_tree().create_timer(1.5).timeout.connect(_after_win.bind(text))
		return

func _after_win(text: String) -> void:
	if mode != "battle":
		return
	winning = false
	game_over = false
	if not reward_queue.is_empty():
		_show_reward(text)
		return
	_finish_ghost(text)

# 한 풀기 보상: 그 귀신의 패턴·특징 카드 + 동료 카드 중 무작위 3장
func _reward_pool() -> Array:
	var pool := []
	for id in GHOST_CARD_ORDER:
		var c: Dictionary = GHOST_CARDS[id]
		var ok := false
		if c.has("pat"):
			ok = c["pat"] in g["patterns"]
		match c.get("trait", ""):
			"stain":
				ok = int(g.get("stain", 0)) > 0
			"reflect":
				ok = bool(g["reflect"])
			"quick":
				ok = int(g["speed"]) >= 2
		if ok:
			pool.append(id)
	pool.append_array(ALLY_ORDER)
	pool.shuffle()
	return pool.slice(0, 3)

func _show_reward(text: String) -> void:
	mode = "reward"
	reward_text = text
	var rw: Dictionary = reward_queue.pop_front()
	reward_opts = rw["opts"]
	reward_from = rw["from"]
	_clear_ui()
	for i in reward_opts.size():
		_btn("이걸로 고르기", Vector2(200 + i * 300, 416), Vector2(260, 46), _pick_reward.bind(reward_opts[i]))
	queue_redraw()

func _pick_reward(id: String) -> void:
	owned[id] = int(owned.get(id, 0)) + 1
	reward_opts.clear()
	var got_text := reward_text + " 「%s」을(를) 얻었어요!" % CARDS[id]["name"]
	if not reward_queue.is_empty():
		_show_reward(got_text)
		return
	mode = "battle"
	_finish_ghost(got_text + " (덱 짜기에서 넣을 수 있어요)")

func _finish_ghost(text: String) -> void:
	var ends := []
	for i in foes.size():
		ends.append(_foe(i, "foe_end"))
	_record_battle(" + ".join(PackedStringArray(ends)))
	if node_type == "boss":
		message = text + "  우두머리를 넘었어요!"
		_finish_run("우두머리 통과")
		_show_result()
		return
	if node_type == "elite":
		var rl := _random_relic()
		if rl != "":
			relics.append(rl)
			text += " 강한 귀신 보상: 유물 「%s」 (%s)" % [rl, RELICS[rl]]
		else:
			var not_owned := []
			for k in LUCK_OBJECTS.keys():
				if not (k in luck_objects):
					not_owned.append(k)
			if not_owned.size() > 0:
				var got: String = not_owned.pick_random()
				luck_objects.append(got)
				text += " 강한 귀신 보상: 「%s」" % got
	message = text
	_show_map()

# ================= 육각형 계산 =================
func hex_to_pixel(h: Vector2i) -> Vector2:
	return CENTER + Vector2(SIZE * sqrt(3.0) * (h.x + h.y * 0.5), SIZE * 1.5 * h.y)

func pixel_to_hex(p: Vector2) -> Vector2i:
	p -= CENTER
	var q := (sqrt(3.0) / 3.0 * p.x - p.y / 3.0) / SIZE
	var r := (2.0 / 3.0 * p.y) / SIZE
	var s := -q - r
	var rq := roundf(q); var rr := roundf(r); var rs := roundf(s)
	var dq := absf(rq - q); var dr := absf(rr - r); var ds := absf(rs - s)
	if dq > dr and dq > ds:
		rq = -rr - rs
	elif dr > ds:
		rr = -rq - rs
	return Vector2i(int(rq), int(rr))

func dist(a: Vector2i, b: Vector2i) -> int:
	var d := a - b
	return (absi(d.x) + absi(d.y) + absi(d.x + d.y)) / 2

func hex_points(h: Vector2i, shrink_px := 2.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var c := hex_to_pixel(h)
	for i in 6:
		var a := deg_to_rad(60.0 * i - 30.0)
		pts.append(c + Vector2(cos(a), sin(a)) * (SIZE - shrink_px))
	return pts

func on_straight_line(a: Vector2i, b: Vector2i, max_len: int) -> bool:
	for d in DIRS:
		for i in range(1, max_len + 1):
			if a + d * i == b:
				return true
	return false

# ================= 피해 =================
func hit_ghost(kind: String, base: float) -> void:
	if foe_end != "":
		return
	var mult: float = g["resist"].get(kind, 1.0)
	var dmg := base * mult
	if vulnerable:
		dmg *= 1.5
		vulnerable = false
	ghost_hp -= dmg
	var word := "보통"
	var fcol := Color(1, 1, 1)
	if mult > 1.0:
		word = "약점!"
		fcol = Color(1, 0.45, 0.45)
	elif mult < 1.0:
		word = "강함..."
		fcol = Color(0.5, 0.65, 1)
	_float("-%s %s" % [str(snappedf(dmg, 0.1)), word], hex_to_pixel(ghost) + Vector2(-30, -40), fcol)
	if mult > 1.0:
		_fx("crit", hex_to_pixel(ghost) + Vector2(-6, 10), 1.19)
	else:
		_fx("spark", hex_to_pixel(ghost) + Vector2(-12, 6), 1.36)
	message = "%s 공격! %s (피해 %s)" % [kind, word, str(snappedf(dmg, 0.1))]
	if g["reflect"] and kind == "원":
		player_hp -= 1
		_float("-1 반사!", hex_to_pixel(player) + Vector2(-24, -30), Color(1, 0.3, 0.3))
		_fx("hurt", hex_to_pixel(player) + Vector2(-12, 6), 1.36)
		message += "  거울이 던진 걸 되돌렸어요! 내 체력 -1"
		if player_hp <= 0:
			_lose()
			return
	if bool(g.get("crack", false)) and ghost_hp > 0:
		crack_hits += 1
		if crack_hits == 3:
			for d in DIRS:
				var sh: Vector2i = ghost + d
				if sh in cells:
					stains[sh] = 3
			_fx("splash", hex_to_pixel(ghost) + Vector2(0, 14), 1.8)
			message += "  항아리가 깨지며 물이 쏟아졌어요! 주변 6칸에 얼룩"
			battle_log.append("%d턴 귀신: 항아리가 깨져 주변에 얼룩 (%s)" % [turn, tile_name(ghost)])
	if ghost_hp <= 0:
		_fx("poof", hex_to_pixel(ghost) + Vector2(0, 14), 2.04)
		materials += 1
		var text: String = g["name"] + "을(를) 쓰러트려 재료를 얻었어요!"
		var not_owned := []
		for k in LUCK_OBJECTS.keys():
			if not (k in luck_objects):
				not_owned.append(k)
		if not_owned.size() > 0 and randf() < 0.5:
			var got: String = not_owned.pick_random()
			luck_objects.append(got)
			text += " 「%s」도 떨어졌어요!" % got
		_foe_done(text, "쓰러트림")

func _lose() -> void:
	player_hp = 0
	game_over = true
	message = "쓰러졌어요..."
	_record_battle("패배")
	_finish_run("%d층에서 쓰러짐" % (cur_floor + 1))

# ================= 한 풀기 =================
func _load_mugarok() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		var data = JSON.parse_string(f.get_as_text())
		if data is Dictionary:
			mugarok = data

func _save_mugarok() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(mugarok))

func known_react(m: String) -> String:
	var page: Dictionary = mugarok.get(g["name"], {})
	return page.get(m, "?")

func luck_bonus() -> int:
	var bonus := 0
	for o in luck_objects:
		var info: Dictionary = LUCK_OBJECTS[o]
		if info["han"] == "all" or info["han"] == g["han"]:
			bonus += int(info["bonus"])
	return bonus

func current_item() -> String:
	if items_left.is_empty():
		return ""
	return items_left[item_pick % items_left.size()]

func card_bonus(id: String) -> int:
	match id:
		"incense":
			return 20 if g["han"] == "슬픔" else 0
		"lullaby":
			return 10
		"scissors":
			return 20 if g["han"] == "집착" else 0
	return 0

func reaction_for(id: String) -> String:
	var m: String = CARDS[id]["method"]
	var r: String = g["react"][m]
	if id == "altar" and current_item() == g["item"]:
		r = STEP_UP[r]
	return r

# 운: 결과가 한 단계 좋아질 확률
func chance_for(id: String) -> int:
	return clampi(luck_bonus() + card_bonus(id) + (20 if boost else 0), 0, 90)

func roll_outcome(r: String, luck: int) -> int:
	var dist: Array = OUTCOME_DIST[r]
	var x := randi() % 100
	var idx := 0
	var acc := 0
	for i in dist.size():
		acc += int(dist[i])
		if x < acc:
			idx = i
			break
	if idx > 0 and randi() % 100 < luck:
		idx -= 1
	return OUTCOMES[idx]

func _soothe(id: String) -> bool:
	var m: String = CARDS[id]["method"]
	if boost and han_tokens < 1:
		message = "+20%를 쓰려면 한 토큰이 필요해요"
		return false
	var r := reaction_for(id)
	var c := chance_for(id)
	action_tokens -= 1
	if boost:
		han_tokens -= 1
		boost = false
	var it := ""
	if id == "altar":
		it = current_item()
		items_left.erase(it)
	if not mugarok.has(g["name"]):
		mugarok[g["name"]] = {}
	mugarok[g["name"]][m] = g["react"][m]
	_save_mugarok()
	# 카드 특수 효과 (성공과 상관없이)
	var extra := ""
	if id == "soulbell" and g["han"] == "억울":
		shrink = true
		pattern -= last_step
		_plan_attack()
		_keep_safe_tile()
		extra = " 공격 범위가 줄었어요."
	if id == "scissors" and g["han"] == "집착":
		rooted = true
		extra = " 한 턴 못 쫓아와요."
	if id == "altar" and g["han"] == "분노":
		resting = true
		danger.clear()
		extra = " 귀신이 한 턴 쉬어요."
	var head := "%s(%s)%s 점사: %s, 운 +%d%% → " % [CARDS[id]["name"], m, (" [" + it + "]") if it != "" else "", r, c]
	var v := roll_outcome(r, c)
	han_gauge = mini(han_gauge + v, han_max)
	var gp := hex_to_pixel(ghost) + Vector2(-34, -40)
	if v < 0:
		_fx("calm", hex_to_pixel(ghost) + Vector2(0, 10), 1.87)
	elif v == 3:
		_fx("rage", hex_to_pixel(ghost) + Vector2(0, 12), 1.7, 1.0, 0.0, false, 1.6)
	match v:
		-2:
			_float("크게 풀림! 한 -2", gp, Color(0.5, 1, 0.5))
			message = head + "크게 풀렸어요! 한 -2." + extra
		-1:
			_float("풀림 한 -1", gp, Color(0.7, 1, 0.7))
			message = head + "조금 풀렸어요. 한 -1." + extra
		0:
			_float("반응 없음 0", gp, Color(0.85, 0.85, 0.85))
			message = head + "아무 반응이 없어요." + extra
		2:
			_float("한 +2", gp, Color(1, 0.7, 0.45))
			message = head + "한이 쌓였어요... 한 +2." + extra
		3:
			_float("한 +3 화남!", gp, Color(1, 0.35, 0.35))
			angry = true
			pattern -= last_step
			_plan_attack()
			_keep_safe_tile()
			message = head + "크게 쌓이고 귀신이 화났어요! 한 +3, 공격이 넓어져요." + extra
	if id == "cup" and v < 0:
		han_tokens += 1
		message += " 이번 턴 한 토큰 +1"
	if v < 0 and "무당 부채" in relics:
		next_turn_han += 1
		message += " (무당 부채: 다음 턴 한 +1)"
	if han_gauge <= 0:
		_fx("freed", hex_to_pixel(ghost) + Vector2(0, 16), 1.53, 2.4)
		companions.append(g["name"])
		var free_text: String = g["name"] + "의 한이 풀렸어요! 동료가 됐어요. 카드 한 장을 골라 가져가요."
		reward_queue.append({"opts": _reward_pool(), "from": g["name"]})
		_foe_done(free_text, "한 풀기")
	return true

# ================= 귀신 =================
func _toward_player() -> Vector2i:
	var best: Vector2i = DIRS[0]
	for d in DIRS:
		if dist(ghost + d, player) < dist(ghost + best, player):
			best = d
	return best

func _pattern_tiles(p: String) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	match p:
		"ring":
			for h in cells:
				var dd := dist(h, ghost)
				if dd == 1 or (angry and dd == 2):
					out.append(h)
		"line", "double":
			var dir := _toward_player()
			var dirs := [dir]
			if p == "double":
				dirs.append(-dir)
			for dv in dirs:
				for i in range(1, 5 if angry else 4):
					var h: Vector2i = ghost + dv * i
					if h in cells:
						out.append(h)
		"fan":
			var dir := _toward_player()
			var di := DIRS.find(dir)
			var cone := [dir, DIRS[(di + 1) % 6], DIRS[(di + 5) % 6]]
			fan_from = ghost
			fan_dir = dir
			for dv in cone:
				for k in range(1, 3 if not angry else 4):
					var h: Vector2i = ghost + dv * k
					if h in cells and not (h in out):
						out.append(h)
		"chase":
			chase_on = true
			chase_center = player
			out = _chase_area()
		"far":
			var ring2: Array[Vector2i] = []
			for h in cells:
				if dist(h, ghost) == 2:
					ring2.append(h)
			if angry:
				out = ring2
			else:
				ring2.sort_custom(func(a, b): return dist(a, player) < dist(b, player))
				for i in mini(6, ring2.size()):
					out.append(ring2[i])
		"star":
			for dv in DIRS:
				for kk in ([2, 3] if angry else [2]):
					var h: Vector2i = ghost + dv * kk
					if h in cells:
						out.append(h)
		"drop":
			out.append(player)
			var near: Array[Vector2i] = []
			for h in cells:
				if dist(h, player) == 1 and h != ghost:
					near.append(h)
			near.shuffle()
			for i in mini(4 if angry else 2, near.size()):
				out.append(near[i])
	return out

func _chase_area() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for h in cells:
		if dist(h, chase_center) <= (2 if angry else 1):
			out.append(h)
	return out

func is_double() -> bool:
	return node_type in ["elite", "boss"]

func _plan_attack() -> void:
	if march_on and g.get("mate", false):
		pattern += last_step   # 나란히 걷기는 화나도 안 바뀜
		return
	# 같은 턴에 다시 짜면(범위 줄임·화남) 이어지는 공격(모으기·쓸기) 상태를 되돌림
	if pattern == plan_start and not plan_snap.is_empty():
		pending_blast = plan_snap["blast"].duplicate()
		sweep_left = int(plan_snap["sl"])
		sweep_t = int(plan_snap["st"])
	else:
		plan_start = pattern
		plan_snap = {"blast": pending_blast.duplicate(), "sl": sweep_left, "st": sweep_t}
	danger.clear()
	charge_warn.clear()
	sweep_next.clear()
	chase_on = false
	chase_followed = false
	if resting:
		cur_pattern = "rest"
		last_step = 1
		return
	var pats: Array = g["patterns"]
	var names := []
	last_step = 2 if is_double() and pats.size() > 1 else 1
	var slots := last_step
	# 지난 턴에 모은 칸이 이번에 터짐
	if not pending_blast.is_empty():
		names.append("blast")
		for h in pending_blast:
			if not (h in danger):
				danger.append(h)
		pending_blast.clear()
		slots -= 1
	# 쓸기가 이어지는 중이면 한 칸 옆으로
	if sweep_left > 0 and slots > 0:
		sweep_t += 1
		sweep_left -= 1
		names.append("sweep")
		for h in _sweep_tiles(sweep_t):
			if not (h in danger):
				danger.append(h)
		if sweep_left > 0:
			sweep_next = _sweep_tiles(sweep_t + 1)
		slots -= 1
	# 문서: 지난 턴 먹물이 있으면 그 칸을 치고, 자기 공격도 조금(3칸) 함
	if g.get("stamp", false) and not ink_now.is_empty():
		names.append("stamp")
		danger.append_array(ink_now)
	for k in slots:
		var p: String = _pick_pat(pattern + k, last_step)
		names.append(p)
		match p:
			"charge":
				for h in cells:
					if dist(h, player) <= (3 if angry else 2) - (1 if _is_pair() else 0) and h != ghost:
						pending_blast.append(h)
				charge_warn = pending_blast.duplicate()
			"sweep":
				sweep_ai = randi() % 6
				sweep_si = (sweep_ai + (1 if randf() < 0.5 else 4)) % 6
				sweep_base = player
				sweep_t = 0
				sweep_left = 2
				for h in _sweep_tiles(0):
					if not (h in danger):
						danger.append(h)
				sweep_next = _sweep_tiles(1)
			_:
				var tiles := _pattern_tiles(p)
				if _is_pair() and p != "chase" and _foe_ids().size() > 1:
					# 둘 다 공격하는 대신 한 귀신이 노리는 칸은 적게 (내 쪽 칸부터)
					tiles.sort_custom(func(a, b): return dist(a, player) < dist(b, player))
					var cap := PAIR_TILES + (2 if angry else 0) + (1 if g.get("mate", false) else 0)
					if g.get("stamp", false):
						cap = 4 if angry else 3   # 먹물이 없으면 이것만 남아서 약해짐
					tiles = tiles.slice(0, cap)
				for h in tiles:
					if not (h in danger):
						danger.append(h)
	cur_pattern = "+".join(PackedStringArray(names))
	if shrink:
		danger.sort_custom(func(a, b): return dist(a, player) < dist(b, player))
		var keep: Array[Vector2i] = []
		for h in danger:
			if dist(h, ghost) <= 2 and keep.size() < 3:
				keep.append(h)
		danger = keep
	pattern += last_step

# 쓸기: t번째 줄 (처음 줄을 옆으로 t칸 옮긴 것)
func _sweep_tiles(t: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for k in range(-4, 5):
		var h: Vector2i = sweep_base + DIRS[sweep_ai] * k + DIRS[sweep_si] * t
		if h in cells and h != ghost:
			out.append(h)
	return out

# 공격 패턴 고르기: 귀신 실력(싸움마다 무작위, 화면엔 안 보임)에 따라
# 서툼 = 아무거나 / 보통 = 반은 아무거나 반은 좋은 것 / 잘함 = 지금 상황에 제일 좋은 것
func _pick_pat(idx: int, step: int) -> String:
	if pat_hist.has(idx):
		return pat_hist[idx]
	var pats: Array = g["patterns"]
	var opts := []
	for p in pats:
		var same_turn := false
		for j in range(pattern, idx):
			if pat_hist.get(j, "") == p:
				same_turn = true
		if p == "sweep" and sweep_left > 0:
			continue
		if p == "charge" and not pending_blast.is_empty():
			continue
		if not same_turn:
			opts.append(p)
	if opts.is_empty():
		opts = pats.duplicate()
	var smart := ghost_skill == 2 or (ghost_skill == 1 and randf() < 0.5)
	var pick: String = opts.pick_random()
	if smart:
		var best := -1
		var bests := []
		for p in opts:
			var sc := _pat_score(p)
			if sc > best:
				best = sc
				bests = [p]
			elif sc == best:
				bests.append(p)
		pick = bests.pick_random()
	pat_hist[idx] = pick
	return pick

# 패턴이 내 자리(3점)와 바로 옆 칸(1점)을 얼마나 덮는지
func _pat_score(p: String) -> int:
	if p in ["chase", "charge", "sweep"]:
		return 4   # 내 자리를 늘 덮지만 피할 시간이 있거나 한 칸만 쫓아옴
	var keep_chase := chase_on
	var keep_center := chase_center
	var keep_ff := fan_from
	var keep_fd := fan_dir
	var sc := 0
	for h in _pattern_tiles(p):
		if h == player:
			sc += 3
		elif dist(h, player) == 1:
			sc += 1
	chase_on = keep_chase
	chase_center = keep_center
	fan_from = keep_ff
	fan_dir = keep_fd
	return sc

# 추적 공격: 내가 움직였으면 한 칸 따라옴
# ================= 잡귀 (念) =================
# 귀신마다 어울리는 바닥 (Gemini 그림), 우두머리는 사당 돌바닥
func _floor_for_ghost(suffix: String) -> Texture2D:
	var nm: String = g["name"]
	var key := _floor_key()
	return _floor_tex_for(key, suffix) if nm != "" else null

func _floor_tex_for(key: String, suffix: String) -> Texture2D:
	var path := "res://art/floors/floor_%s%s.png" % [key, suffix]
	if ResourceLoader.exists(path):
		return load(path)
	return null

# ================= 장애물 =================
# 움직임만 막고 공격은 지나감. 장애물 칸은 cells 에서 빠짐
const OBSTACLE_SHAPE := {
	"tree": [Vector2i(0, 0)], "wall": [Vector2i(0, 0), Vector2i(1, 0)], "chest": [Vector2i(0, 0)],
	"screen": [Vector2i(0, 0), Vector2i(1, 0)], "pillar": [Vector2i(0, 0)], "jar": [Vector2i(0, 0)],
	"vanity": [Vector2i(0, 0)], "loom": [Vector2i(0, 0), Vector2i(1, 0)], "rack": [Vector2i(0, 0), Vector2i(1, 0)],
	"buddha": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, -1)], "lantern": [Vector2i(0, 0)],
}
const OBSTACLE_SET := {
	"rain_yard": ["tree", "wall"], "attic": ["chest", "screen"], "scorched": ["pillar", "pillar"],
	"jar_yard": ["jar", "jar", "wall"], "maru": ["vanity", "screen"], "sewing": ["rack", "chest"],
	"shrine_stone": ["buddha", "lantern", "lantern"],
}

func _floor_key() -> String:
	var nm: String = g["name"]
	if node_type == "boss":
		return "shrine_stone"
	for pair in [["우산", "rain_yard"], ["인형", "attic"], ["부채", "scorched"], ["항아리", "jar_yard"], ["거울", "maru"], ["가위", "sewing"], ["짚신", "jar_yard"], ["붓", "maru"], ["문서", "maru"]]:
		if pair[0] in nm:
			return pair[1]
	return "jar_yard"

func _place_obstacles() -> void:
	obstacles.clear()
	cells = all_cells.duplicate()
	var kinds: Array = OBSTACLE_SET.get(_floor_key(), [])
	for kind in kinds:
		for tries in 60:
			var base: Vector2i = all_cells.pick_random()
			var fp: Array[Vector2i] = []
			var ok := true
			for off in OBSTACLE_SHAPE[kind]:
				var h: Vector2i = base + off
				if not (h in cells) or dist(h, player) < 2 or _foe_dist(h) < 2:
					ok = false
					break
				for ob in obstacles:
					for oc in ob["cells"]:
						if dist(h, oc) < 2:
							ok = false
				fp.append(h)
			if not ok:
				continue
			var trial := cells.duplicate()
			for h in fp:
				trial.erase(h)
			if not _connected(trial):
				continue
			cells = trial
			obstacles.append({"kind": kind, "cells": fp, "base": base})
			break

func _connected(cs: Array[Vector2i]) -> bool:
	if cs.is_empty():
		return true
	var seen := {cs[0]: true}
	var stack: Array[Vector2i] = [cs[0]]
	while not stack.is_empty():
		var h: Vector2i = stack.pop_back()
		for d in DIRS:
			var n: Vector2i = h + d
			if n in cs and not seen.has(n):
				seen[n] = true
				stack.append(n)
	return seen.size() == cs.size()

func _draw_obstacles() -> void:
	# 위쪽(뒤쪽) 것부터 그리기
	var order := obstacles.duplicate()
	order.sort_custom(func(a, b): return hex_to_pixel(a["base"]).y < hex_to_pixel(b["base"]).y)
	var things: Array[Vector2] = [hex_to_pixel(player)]
	for fi in _foe_ids():
		things.append(hex_to_pixel(_foe(fi, "ghost")))
	for mm in minions:
		things.append(hex_to_pixel(mm["pos"]))
	for t in talismans:
		things.append(hex_to_pixel(t))
	for k in stains.keys():
		things.append(hex_to_pixel(k))
	# 규칙: 막힌 칸은 어둡게 칠하고 테두리를 그어 어디가 막혔는지 보이게
	for ob in order:
		for h in ob["cells"]:
			draw_colored_polygon(hex_points(h, 3.0), Color(0.05, 0.04, 0.06, 0.55))
			var e := hex_points(h, 3.0)
			e.append(e[0])
			draw_polyline(e, Color(0.1, 0.08, 0.1, 0.9), 3.0)
	for ob in order:
		var fp: Array = ob["cells"]
		var lo := Vector2(INF, -INF)
		var minx := INF
		var maxx := -INF
		for h in fp:
			var c := hex_to_pixel(h)
			minx = minf(minx, c.x)
			maxx = maxf(maxx, c.x)
			lo.y = maxf(lo.y, c.y)
		var w := (maxx - minx) + SIZE * sqrt(3.0) * 0.9
		var bottom := Vector2((minx + maxx) / 2.0, lo.y + SIZE * 0.55)
		var r: Rect2
		if obstacle_tex.has(ob["kind"]):
			var t: Texture2D = obstacle_tex[ob["kind"]]
			var ts := t.get_size()
			# 규칙: 도트 1칸 = 2px. 2배로 하면 차지한 칸보다 넓은 그림(나무·담)만 새 그림이 올 때까지 폭에 맞춰 줄임
			var ww := ts.x * PX
			var h := ts.y * PX
			if ww > (maxx - minx) + SIZE * sqrt(3.0) + 2.0:
				ww = w
				h = ww * ts.y / ts.x
			r = Rect2((bottom - Vector2(ww / 2.0, h)).round(), Vector2(ww, h))
		else:
			r = Rect2(bottom - Vector2(w / 2.0, SIZE * 1.6), Vector2(w, SIZE * 1.6))
		var a := 1.0
		for p in things:
			var on_ob := false
			for h in fp:
				if hex_to_pixel(h) == p:
					on_ob = true
			# 옆에 붙어 있어도 그림이 겹치면 반투명 (주인공·귀신 그림 폭만큼 넓게 봄)
			if not on_ob and r.grow_individual(SIZE * 0.6, SIZE * 0.6, SIZE * 0.6, 0).has_point(p) and p.y < bottom.y - SIZE * 0.1:
				a = 0.45
		if obstacle_tex.has(ob["kind"]):
			draw_texture_rect(obstacle_tex[ob["kind"]], r, false, Color(1, 1, 1, a))
		else:
			draw_rect(r, Color(0.35, 0.3, 0.25, a))

func _spawn_minions() -> void:
	minions.clear()
	var n := randi_range(0, 2) if node_type == "ghost" else (randi_range(0, 1) if node_type == "pair" else 2)
	var spots: Array[Vector2i] = []
	for h in cells:
		if dist(h, player) >= 2 and _foe_dist(h) >= 2:
			spots.append(h)
	spots.shuffle()
	for i in mini(n, spots.size()):
		minions.append({"pos": spots[i], "hp": MINION_HP})

func _minion_at(h: Vector2i) -> int:
	for i in minions.size():
		if minions[i]["pos"] == h:
			return i
	return -1

func _hit_minion(i: int, dmg: float) -> void:
	var pos: Vector2i = minions[i]["pos"]
	minions[i]["hp"] = float(minions[i]["hp"]) - dmg
	_float("-%s" % str(snappedf(dmg, 0.1)), hex_to_pixel(pos) + Vector2(-10, -30), Color(0.85, 0.8, 1))
	_fx("spark", hex_to_pixel(pos) + Vector2(-12, 6), 1.0)
	if float(minions[i]["hp"]) <= 0.0:
		minions.remove_at(i)
		next_turn_han += 1
		_fx("poof", hex_to_pixel(pos) + Vector2(0, 14), 1.0)
		message = "잡귀를 잡았어요! 다음 턴 한 +1"
		battle_log.append("%d턴 나: 잡귀를 잡음 (%s)" % [turn, tile_name(pos)])
	else:
		message = "잡귀 공격 (피해 %s, 남은 체력 %s)" % [str(snappedf(dmg, 0.1)), str(snappedf(float(minions[i]["hp"]), 0.1))]

# 잡귀: 반은 나에게 다가오고 반은 아무렇게나 떠돌다, 내 옆이면 닿음
func _minions_turn() -> void:
	for mm in minions:
		var pos: Vector2i = mm["pos"]
		var opts: Array[Vector2i] = []
		for d in DIRS:
			var h: Vector2i = pos + d
			if h in cells and h != player and _foe_at(h) < 0 and _minion_at(h) < 0 and not ropes.has(h):
				opts.append(h)
		if not opts.is_empty():
			var to: Vector2i = opts.pick_random()
			if randf() < 0.5:
				for h in opts:
					if dist(h, player) < dist(to, player):
						to = h
			mm["pos"] = to
		if dist(mm["pos"], player) == 1 and not blocking and not reflecting:
			if HAN_BASE + next_turn_han > 0:
				next_turn_han -= 1
				_float("잡귀 -1 한", hex_to_pixel(player) + Vector2(-30, -48), Color(0.8, 0.6, 1))
				battle_log.append("%d턴 잡귀가 닿음 (%s) → 다음 턴 한 -1" % [turn, tile_name(mm["pos"])])
			else:
				player_hp -= 1
				_float("잡귀 -1", hex_to_pixel(player) + Vector2(-24, -48), Color(1, 0.3, 0.3))
				battle_log.append("%d턴 잡귀가 닿음 (%s) → 체력 -1" % [turn, tile_name(mm["pos"])])
				if player_hp <= 0:
					_lose()
					return

func _ghost_can_enter(h: Vector2i) -> bool:
	return (not ropes.has(h) or bool(g.get("cut", false))) and _minion_at(h) < 0 and _foe_at(h) < 0

# 공격 카드 피해에 따라붙기(+1)·기 모으기(2배)를 붙임
func _boost_base(base: float) -> float:
	var b := base + follow_bonus
	follow_bonus = 0.0
	if charge_ready:
		b *= 2.0
		charge_ready = false
	return b

# 내가 서 있는 곳에서 h 쪽으로 곧은 줄이면 그 방향 번호, 아니면 -1
func _axis_dir(h: Vector2i) -> int:
	for i in 6:
		for k in range(1, 5):
			if player + DIRS[i] * k == h:
				return i
	return -1

func _update_chase() -> void:
	# 범위가 줄어든 턴에는 따라오지 않음 (사라진 칸은 정말 안전)
	if not chase_on or shrink or player in danger:
		return
	var old := _chase_area()
	var best := chase_center
	for d in DIRS:
		var h: Vector2i = chase_center + d
		if h in cells and dist(h, player) < dist(best, player):
			best = h
	chase_center = best
	var rest_tiles: Array[Vector2i] = []
	for h in danger:
		if not (h in old):
			rest_tiles.append(h)
	# 따라온 뒤에는 가운데 칸만 (화났으면 가운데+주변) 공격
	for h in cells:
		if dist(h, chase_center) <= (1 if angry else 0) and not (h in rest_tiles):
			rest_tiles.append(h)
	danger = rest_tiles
	chase_followed = true
	if player in danger:
		message = "추적 공격이 따라왔어요! "

# 귀신들 차례: 모두 공격 → 얼룩·금줄 정리 → 모두 이동 → 잡귀 → 다음 공격 정하기
func _ghost_turn() -> void:
	var notes := []
	_check_march()
	march_done = false
	var got_hit := false
	var dodged := false
	for i in _foe_ids():
		if march_on and i != march_lead:
			continue   # 나란히 걷기는 둘이 한 번에 함
		_use_foe(i)
		var n0 := battle_log.size()
		var res := _foe_attack(got_hit)
		_name_logs(n0)
		if res == "hit":
			got_hit = true
		elif res == "dodge":
			dodged = true
		notes.append((("짚신" if march_on else _who()) + ": " + message) if _is_pair() else message)
		if mode != "battle" or game_over:
			return
	message = " / ".join(PackedStringArray(notes))
	# 붉은 칸에서 빠져나온 보상은 한 턴에 한 번, 아무한테도 안 맞았을 때만
	if dodged and not got_hit:
		next_turn_han += 1
		if _is_pair():
			message += " / 모두 피해서 다음 턴 한 토큰 +1"
	_field_tick()
	if game_over:
		return
	if march_on:
		_march_apart()
	for i in _foe_ids():
		if march_done:
			break
		_use_foe(i)
		var n1 := battle_log.size()
		_foe_move()
		_name_logs(n1)
		if mode != "battle" or game_over:
			return
	_fix_active()
	_minions_turn()
	if mode != "battle" or game_over:
		return
	_plan_all()

# 둘일 때 기록의 "귀신:"을 그 귀신 이름으로
func _name_logs(from: int) -> void:
	if _is_pair():
		for k in range(from, battle_log.size()):
			battle_log[k] = String(battle_log[k]).replace("귀신:", _who() + ":")

# 지금 귀신의 공격. "hit" 맞음 / "dodge" 붉은 칸에서 피함 / "" 그 밖
func _foe_attack(already_hit: bool) -> String:
	var res := ""
	message = ""
	_update_chase()
	var atk_names := []
	for pn in cur_pattern.split("+"):
		atk_names.append(PAT_NAME.get(pn, pn))
	var atk_line := "%d턴 귀신: %s 공격 [%s]" % [turn, "+".join(PackedStringArray(atk_names)), tiles_text(danger)]
	if "fan" in cur_pattern.split("+") and danger.size() > 0:
				# 부채 한 번 휘두르기: 반달 모양 불길 (정한 자리·방향 그대로)
		var fa := hex_to_pixel(fan_from)
		var fb := hex_to_pixel(fan_from + fan_dir)
		_fx("fanslash", fa, 3.0 if angry else 2.4, 1.0, (fb - fa).angle() + deg_to_rad(50.0))
	if player in danger:
		if reflecting:
			message = "팔괘 거울로 막고 되돌렸어요!"
			hit_ghost("근", 2.0)
			if not _alive():
				return res
		elif blocking:
			message = "막았어요!"
		elif already_hit:
			# 한 턴에 맞는 건 한 번까지 (칸이 겹쳐도 두 번 안 아픔)
			res = "hit"
			message = "겹친 칸이라 더 다치지는 않았어요"
		else:
			res = "hit"
			var pain := MARCH_DMG if march_on else 1
			player_hp -= pain
			_float("-%d" % pain, hex_to_pixel(player) + Vector2(-8, -30), Color(1, 0.3, 0.3))
			_fx("hurt", hex_to_pixel(player) + Vector2(-12, 6), 1.36)
			if "거울" in str(g["name"]):
				# 거울 귀신: 유리가 와장창 깨지는 느낌 (얼음 상자가 보이는 앞부분은 건너뜀)
				_fx("shatter", hex_to_pixel(player) + Vector2(0, 14), 1.6, 1.3, 0.0, hex_to_pixel(ghost).x > hex_to_pixel(player).x)
				if not fx_list.is_empty():
					fx_list[-1]["t"] = 0.62
			elif node_type == "elite":
				_fx("hands", hex_to_pixel(player) + Vector2(0, 16), 1.36)
			elif node_type == "boss":
				_fx("tendrils", hex_to_pixel(player) + Vector2(0, 16), 1.36)
			message = "나란히 걷기에 밟혔어요! 체력 -%d" % pain if march_on else "공격을 맞았어요..."
			if counter and player_hp > 0:
				hit_ghost("되비춤", 3.0)
				message = "공격을 맞았지만 되비추기로 되돌렸어요! " + message
				if not _alive():
					battle_log.append(atk_line + " → " + message)
					return res
	elif was_in_danger and danger.size() > 0 and not chase_on:
		res = "dodge"
		message = "피했어요" if _is_pair() else "붉은 칸에서 빠져나와 피했어요! 다음 턴 한 토큰 +1"
	elif resting:
		message = "귀신이 제물상 앞에서 쉬었어요"
	else:
		message = "귀신이 기를 모으고 있어요 (노란 칸이 다음 턴에 터져요)" if cur_pattern == "charge" else "피했어요"
	battle_log.append(atk_line + " → " + message)
	if player_hp <= 0:
		_lose()
	angry = false
	shrink = false
	resting = false
	return res

# 얼룩·금줄 시간 줄이기 (한 턴에 한 번)
func _field_tick() -> void:
	# 한 얼룩: 시간 줄이기 (새 얼룩은 귀신이 지나간 자리에 남음)
	for k in stains.keys():
		stains[k] = int(stains[k]) - 1
		if stains[k] <= 0:
			stains.erase(k)
	# 얼룩 위에 서 있으면 벌칙
	if stains.has(player):
		_stain_penalty()
		if game_over:
			return
	if player_hp <= 0:
		_lose()
		return
	# 금줄 시간 줄이기
	for k in ropes.keys():
		ropes[k] = int(ropes[k]) - 1
		if ropes[k] <= 0:
			ropes.erase(k)

func _foe_move() -> void:
	var g_from := ghost
	if rooted:
		rooted = false
		battle_log.append("%d턴 귀신: 묶여서 못 움직임 (%s)" % [turn, tile_name(ghost)])
	else:
		var mate := _mate()
		for step in int(g["speed"]):
			var best := ghost
			if mate >= 0:
				# 짚신: 나 대신 짝에게 다가감. 붙으면 둘이 떨어지지 않게 나에게 옴
				var mpos: Vector2i = _foe(mate, "ghost")
				var together := dist(ghost, mpos) <= 1
				for d in DIRS:
					var h: Vector2i = ghost + d
					if not (h in cells) or h == player or not _ghost_can_enter(h):
						continue
					if together:
						if dist(h, mpos) == 1 and dist(h, player) < dist(best, player) and dist(ghost, player) > 1:
							best = h
					elif dist(h, mpos) < dist(best, mpos):
						best = h
			elif dist(player, ghost) <= int(g.get("keep", 2)):
				# 가까이 왔으면 멈추지 않고 옆으로 한 칸 돌기 (첫 걸음만)
				if step > 0:
					break
				var side := []
				for d in DIRS:
					var h: Vector2i = ghost + d
					if h in cells and h != player and _ghost_can_enter(h) and dist(h, player) == dist(ghost, player):
						side.append(h)
				if side.is_empty():
					break
				best = side.pick_random()
			else:
				for d in DIRS:
					var h: Vector2i = ghost + d
					if h in cells and h != player and _ghost_can_enter(h) and dist(h, player) < dist(best, player):
						best = h
			if best == ghost:
				break
			var left := ghost
			ghost = best
			if ropes.has(ghost) and bool(g.get("cut", false)):
				ropes.erase(ghost)
				message += "  가위가 금줄을 끊었어요! "
				battle_log.append("%d턴 귀신: 금줄을 끊음 (%s)" % [turn, tile_name(ghost)])
			# 얼룩 남기는 귀신은 지나간 자리에 남김
			if int(g.get("stain", 0)) > 0:
				stains[left] = int(g["stain"])
				battle_log.append("%d턴 귀신: 지나간 자리에 한 얼룩 (%s, %d턴)" % [turn, tile_name(left), int(g["stain"])])
			if ghost in my_stains:
				my_stains.erase(ghost)
				var keep_s := message
				hit_ghost("진", 1.5)
				if not _alive():
					return
				message = keep_s + "  귀신이 내 얼룩을 지나갔어요! " + message
				battle_log.append("%d턴 귀신: 내 얼룩을 지나감 (%s)" % [turn, tile_name(ghost)])
			if ghost in talismans:
				talismans.erase(ghost)
				_fx("burst", hex_to_pixel(ghost) + Vector2(0, 14), 1.36)
				var keep_msg := message
				hit_ghost("진", 2.0)
				if not _alive():
					return
				message = keep_msg + "  귀신이 부적을 밟았어요! " + message
				battle_log.append("%d턴 귀신: 부적을 밟음 (%s)" % [turn, tile_name(ghost)])
		if ghost != g_from:
			battle_log.append("%d턴 귀신: %s → %s 이동" % [turn, tile_name(g_from), tile_name(ghost)])

# ================= 카드 쓰기 =================
func card_range(id: String, h: Vector2i) -> bool:
	if not (h in cells) or h == player:
		return false
	var d := dist(h, player)
	match id:
		"salt":
			return d >= 2 and d <= 3
		"pat", "water", "lullaby", "soulbell", "altar":
			return d <= 2
		"arrow":
			return on_straight_line(player, h, 4)
		"peach", "silver", "scissors", "c_fan":
			return d == 1
		"talisman", "rope":
			return d <= 2 and _foe_at(h) < 0 and not (h in talismans) and not ropes.has(h) and _minion_at(h) < 0
		"incense", "cup":
			return d <= 3
		"g_sweep":
			return d == 1
		"g_thrust", "g_fork":
			return on_straight_line(player, h, 3)
		"g_flame", "g_rain":
			return d <= 2
		"g_star", "g_far":
			return d == 2
		"g_stain":
			return d <= 2 and _foe_at(h) < 0 and not (h in talismans) and not (h in my_stains) and not ropes.has(h) and _minion_at(h) < 0
		"g_follow":
			return d <= 3 and _foe_at(h) < 0 and _near_foe(h) and _minion_at(h) < 0
		"g_brush":
			return on_straight_line(player, h, 3)
	return false

func needs_ghost(id: String) -> bool:
	return not (id in ["talisman", "rope", "g_stain", "g_follow"])

func can_afford(id: String) -> bool:
	if action_tokens < 1:
		return false
	if hold_attack and CARDS[id]["type"] == "attack":
		return false
	if CARDS[id].has("act"):
		return action_tokens >= int(CARDS[id]["act"]) and han_tokens >= int(CARDS[id]["han"])
	if CARDS[id]["type"] == "attack":
		return han_tokens >= 1
	return true

func _play_card(idx: int, h: Vector2i) -> void:
	var id: String = hand[idx]
	if _foe_at(h) >= 0:
		_use_foe(_foe_at(h))   # 누른 칸의 귀신에게 씀
	if not can_afford(id):
		message = "토큰이 모자라요"
		return
	if CARDS[id]["type"] == "attack":
		# 공격 동작 (Gemini 4장): 겨누는 칸 쪽을 보게 좌우를 뒤집음
		atk_anim_t = 0.0
		atk_flip = hex_to_pixel(h).x < hex_to_pixel(player).x
	var used := true
	match id:
		"bell":
			_pay_attack()
			var near := []
			for i in _foe_ids():
				if dist(player, _foe(i, "ghost")) == 1:
					near.append(i)
			if near.is_empty():
				message = "방울을 울렸지만 주변에 귀신이 없어요"
			else:
				var bell_dmg := _boost_base(1.0)
				var bells := []
				for i in near:
					_use_foe(i)
					var away: Vector2i = ghost + (ghost - player)
					hit_ghost("근", bell_dmg)
					if game_over or mode != "battle":
						break
					if _alive():
						if _foe_at(away) >= 0:
							_bump(away)
						elif away in cells and _minion_at(away) < 0:
							ghost = away
							message += " 귀신을 밀어냈어요"
					bells.append(message)
				if mode == "battle" and not game_over:
					message = " / ".join(PackedStringArray(bells))
		"mirror":
			_pay_attack()
			reflecting = true
			message = "팔괘 거울: 이번 턴 공격을 막고 되돌려요"
		"g_reflect":
			_pay_card(id)
			counter = true
			message = "되비추기: 이번 턴 공격을 맞으면 귀신에게 피해 3을 되돌려요"
		"g_charge":
			_pay_card(id)
			hold_attack = true
			charge_next = true
			message = "기를 모아요. 이번 턴엔 공격 못 하고, 다음 턴 첫 공격 피해 2배"
		"g_quick":
			_pay_card(id)
			free_move += 2
			message = "잰걸음: 이번 턴 공짜 이동 +2"
		"breath":
			action_tokens -= 1
			han_tokens += 2
			message = "숨을 고르고 마음을 모았어요. 이번 턴 한 토큰 +2"
		"c_doll":
			action_tokens -= 1
			han_tokens -= 2
			blocking = true
			message = "인형이 이번 턴 공격을 대신 맞아 줘요"
		"c_umbrella":
			action_tokens -= 1
			han_tokens -= 1
			var n := 0
			for k in stains.keys():
				if dist(k, player) <= 1:
					stains.erase(k)
					n += 1
			message = "우산이 빗물을 받아 한 얼룩 %d개를 지웠어요" % n
		"c_mirror":
			var unknown := []
			for mm in ["달래기", "사연 묻기", "타이르기", "아이템 주기"]:
				if known_react(mm) == "?":
					unknown.append(mm)
			if unknown.is_empty():
				message = "이 귀신의 반응은 이미 다 알아요 (카드는 그대로)"
				used = false
			else:
				action_tokens -= 1
				han_tokens -= 1
				var pick: String = unknown.pick_random()
				if not mugarok.has(g["name"]):
					mugarok[g["name"]] = {}
				mugarok[g["name"]][pick] = g["react"][pick]
				_save_mugarok()
				message = "거울에 비친 마음: %s → %s" % [pick, g["react"][pick]]
		_:
			if not card_range(id, h):
				message = "범위 밖이에요. 색칠된 칸을 클릭하세요"
				return
			var mi := _minion_at(h)
			var on_minion := mi >= 0 and needs_ghost(id) and CARD_BASE.has(id) and not (id in ["g_fork", "g_brush"])
			if needs_ghost(id) and h != ghost and mi < 0:
				message = "귀신이나 잡귀가 있는 칸을 클릭하세요"
				return
			if mi >= 0 and needs_ghost(id) and not on_minion and not (id in ["g_fork", "g_brush"]):
				message = "이 카드는 잡귀에게 못 써요"
				return
			if on_minion:
				if CARDS[id].has("act"):
					_pay_card(id)
				else:
					_pay_attack()
				battle_log.append("%d턴 나: %s → 잡귀 (%s)" % [turn, CARDS[id]["name"], tile_name(h)])
				_hit_minion(mi, _boost_base(float(CARD_BASE[id])))
			elif id == "c_fan":
				action_tokens -= 1
				han_tokens -= 1
				var away: Vector2i = ghost + (ghost - player)
				_fx_toward("gust", hex_to_pixel(player), hex_to_pixel(ghost), 1.4)
				if _foe_at(away) >= 0:
					_bump(away)
				elif away in cells and away != player and not ropes.has(away) and _minion_at(away) < 0:
					ghost = away
					message = "부채질로 귀신을 1칸 밀어냈어요"
					# 밀린 칸에 부적이나 내 얼룩이 있으면 바로 발동
					if ghost in talismans:
						talismans.erase(ghost)
						_fx("burst", hex_to_pixel(ghost) + Vector2(0, 14), 1.36)
						var km := message
						hit_ghost("진", 2.0)
						message = km + " 부적 위로 밀려나 발동! " + message
					elif ghost in my_stains:
						my_stains.erase(ghost)
						var km2 := message
						hit_ghost("진", 1.5)
						message = km2 + " 내 얼룩 위로 밀려나 발동! " + message
				else:
					# 벽이나 금줄에 막히면 부딪혀서 피해
					_fx("crit", hex_to_pixel(ghost) + Vector2(-6, 10), 1.0)
					var km3 := "부채질로 밀었지만 막혀서 부딪혔어요!"
					hit_ghost("부딪힘", 1.5)
					message = km3 + " " + message
			elif id.begins_with("g_"):
				_play_ghost_card(id, h)
			elif CARDS[id]["type"] == "soothe":
				used = _soothe(id)
			else:
				_pay_attack()
				match id:
					"salt", "arrow":
						_fx("splash", hex_to_pixel(ghost) + Vector2(0, 14), 1.36)
						_atk("원", 2.0)
					"water":
						var cleaned := 0
						for k in stains.keys():
							if dist(k, h) <= 1:
								stains.erase(k)
								cleaned += 1
						_fx("splash", hex_to_pixel(ghost) + Vector2(0, 14), 1.36)
						_atk("원", 2.0)
						if cleaned > 0 and mode == "battle":
							message += " 한 얼룩 %d개를 씻어 냈어요" % cleaned
					"pat":
						rooted = true
						_fx("snare", hex_to_pixel(ghost) + Vector2(0, 14), 1.53)
						_atk("원", 1.0)
						message += " 한 턴 못 움직여요"
					"peach":
						_fx_toward("slash", hex_to_pixel(player), hex_to_pixel(ghost), 1.7)
						_atk("근", 3.0)
					"silver":
						_fx_toward("slash", hex_to_pixel(player), hex_to_pixel(ghost), 1.7)
						_atk("근", 1.0)
						vulnerable = true
						message += " 다음 피해 1.5배!"
					"talisman":
						if talismans.size() >= TALISMAN_MAX:
							talismans.pop_front()
						talismans.append(h)
						_fx("sigil", hex_to_pixel(h) + Vector2(0, 12), 1.02, 2.0)
						message = "부적을 놓았어요. 귀신이 밟으면 발동해요"
					"rope":
						ropes[h] = 3
						message = "금줄을 쳤어요. 3턴 동안 귀신이 못 지나가요"
	if used:
		run["card_use"][id] = int(run["card_use"].get(id, 0)) + 1
		if CARDS[id].get("grapple", false):
			grappling = true
		var where := "" if CARDS[id].get("instant", false) else " (%s)" % tile_name(h)
		battle_log.append("%d턴 나: %s%s → %s" % [turn, CARDS[id]["name"], where, message])
	if used and mode == "battle" and idx < hand.size() and hand[idx] == id:
		hand.remove_at(idx)
		discard.append(id)

func _pay_card(id: String) -> void:
	action_tokens -= int(CARDS[id].get("act", 1))
	han_tokens -= int(CARDS[id].get("han", 1))

# 내 공격 (따라붙기 보너스를 여기서 씀)
func _atk(kind: String, base: float) -> void:
	hit_ghost(kind, _boost_base(base))

func _alive() -> bool:
	return mode == "battle" and not game_over and foe_end == ""

# 나에게서 가장 멀어지는 방향
func _push_dir() -> Vector2i:
	var best: Vector2i = DIRS[0]
	for d in DIRS:
		if (hex_to_pixel(ghost + d) - hex_to_pixel(player)).length() > (hex_to_pixel(ghost + best) - hex_to_pixel(player)).length():
			best = d
	return best

func _play_ghost_card(id: String, h: Vector2i) -> void:
	_pay_card(id)
	var gpx := hex_to_pixel(ghost)
	var ppx := hex_to_pixel(player)
	match id:
		"g_sweep":
			_fx_toward("slash", ppx, gpx, 1.7)
			_atk("근", 1.5)
		"g_thrust":
			_fx("splash", gpx + Vector2(0, 14), 1.36)
			_atk("원", 2.0)
		"g_fork":
			# 양쪽 두 줄: 겨눈 쪽 줄과 반대쪽 줄에 있는 귀신·잡귀를 모두 침
			var ai := _axis_dir(h)
			var lines: Array[Vector2i] = []
			for k in range(1, 4):
				lines.append(player + DIRS[ai] * k)
				lines.append(player + DIRS[(ai + 3) % 6] * k)
			var bonus := _boost_base(1.5)
			var hits := 0
			for i in range(minions.size() - 1, -1, -1):
				if minions[i]["pos"] in lines:
					_hit_minion(i, bonus)
					hits += 1
			var forks := []
			for i in _foe_ids():
				if _foe(i, "ghost") in lines and mode == "battle" and not game_over:
					_use_foe(i)
					hit_ghost("원", bonus)
					forks.append(message)
					hits += 1
			if forks.size() > 1 and not game_over:
				message = " / ".join(PackedStringArray(forks))
			if hits == 0:
				message = "두 갈래: 맞은 게 없어요"
		"g_flame":
			_fx("fanslash", ppx, 2.0, 1.0, (gpx - ppx).angle() + deg_to_rad(50.0))
			_atk("원", 2.0 if dist(player, ghost) == 1 else 1.5)
		"g_rain":
			_fx("splash", gpx + Vector2(0, 14), 1.36)
			_atk("원", 1.0)
			if _alive():
				var m1 := message
				_atk("원", 1.0)
				message = m1 + " / " + message
		"g_brush":
			var bi := _axis_dir(h)
			var bmi := _minion_at(h)
			if bmi >= 0:
				_hit_minion(bmi, _boost_base(1.5))
			else:
				_fx("splash", gpx + Vector2(0, 14), 1.36)
				_atk("원", 1.5)
			brush_lines.clear()
			for sd in [(bi + 1) % 6, (bi + 4) % 6]:
				for k in range(0, 4):
					var bh: Vector2i = player + DIRS[sd] + DIRS[bi] * k
					if bh in cells:
						brush_lines.append(bh)
			message += "  다음 턴 시작에 옆 두 줄을 한 번 더 쓸어요"
		"g_star":
			_fx("burst", gpx + Vector2(0, 14), 1.1)
			_atk("원", 2.5)
		"g_far":
			_fx("spark", gpx + Vector2(-12, 6), 1.36)
			_atk("진", 1.5)
			if _alive() and _foe_at(ghost + _push_dir()) >= 0:
				_bump(ghost + _push_dir())
			elif _alive():
				var away := ghost
				for dv in DIRS:
					var hh: Vector2i = ghost + dv
					if hh in cells and hh != player and not ropes.has(hh) and _minion_at(hh) < 0 and _foe_at(hh) < 0 and dist(hh, player) > dist(away, player):
						away = hh
				if away != ghost:
					ghost = away
					message += " 귀신을 1칸 밀어냈어요"
		"g_stain":
			if my_stains.size() >= 2:
				my_stains.pop_front()
			my_stains.append(h)
			message = "내 얼룩을 심었어요. 귀신이 지나가면 피해 1.5"
		"g_follow":
			player = h
			follow_bonus = 1.0
			message = "귀신 옆으로 따라붙었어요! 다음 공격 피해 +1"

func _pay_attack() -> void:
	action_tokens -= 1
	han_tokens -= 1

# ================= 싸움 버튼 =================
func _build_battle_ui() -> void:
	_fix_active()
	_check_march()
	_push_log()
	if mode != "battle":
		queue_redraw()
		return
	_clear_ui()
	card_btns.clear()
	hover_card = -1
	for i in hand.size():
		var id: String = hand[i]
		var c: Dictionary = CARDS[id]
		var line2 := ""
		if c["type"] in ["ally", "skill"]:
			line2 = "기술"
		elif c["type"] == "soothe":
			var k := known_react(c["method"])
			line2 = "%s · 행동1%s · %s" % [c["method"], " 한1" if boost else "", ("%s 운%d%%" % [k, chance_for(id)]) if k != "?" else "반응 ?"]
		else:
			line2 = "%s · 행동1 한1" % KIND_LABEL.get(c["kind"], c["kind"])
		var b := _btn("%s\n%s\n(꾹 누르면 설명)" % [c["name"], line2], card_rect(i).position, CARD_SZ,
			_on_card.bind(i), game_over or not can_afford(id))
		b.toggle_mode = true
		b.set_pressed_no_signal(aim == i)
		b.add_theme_font_size_override("font_size", 13)
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.custom_minimum_size = Vector2.ZERO
		b.size = CARD_SZ
		b.gui_input.connect(_on_card_input.bind(i))
		card_btns.append(b)
		b.text = ""
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
	var bw := 110.0 if not phone else floorf((230.0 + ox) / 2.0)
	var by := 588.0 if not phone else 592.0
	var bh := 78.0 if not phone else 116.0
	var tw := 280.0 if not phone else 286.0 + ox
	var tx := 20.0 if not phone else 12.0 - ox
	_btn("막기\n(행동1 + 한1)" if not phone else "막기\n행동1 한1", Vector2(1030, by), Vector2(bw, bh), _on_block,
		game_over or blocking or action_tokens < 1 or han_tokens < 1)
	_btn(("뽑을 덱\n%d" if not phone else "덱\n%d") % draw_pile.size(), Vector2(308, 618), Vector2(64, 92), _on_pile.bind("draw"))
	_btn("버린\n카드\n%d" % discard.size(), Vector2(958, 618), Vector2(64, 92), _on_pile.bind("discard"))
	_btn("턴 끝", Vector2(1030 + bw + 10, by), Vector2(bw, bh), _on_end_turn, game_over)
	_btn("아이템: " + (current_item() if current_item() != "" else "없음"), Vector2(tx, 636 if not phone else 592), Vector2(tw, 34 if not phone else 56), _on_pick,
		game_over or items_left.size() < 2)
	if game_over and not winning:
		var gy := 676.0 if not phone else 530.0
		_btn("전투 기록", Vector2(1030, gy), Vector2(bw, 36 if not phone else 54), _show_records)
		_btn("다시 시작", Vector2(1030 + bw + 10, gy), Vector2(bw, 36 if not phone else 54), _restart)
	var bb := _btn("한 풀기 +20% (한 토큰 1)", Vector2(tx, 676 if not phone else 654), Vector2(tw, 34 if not phone else 56), _on_boost, game_over or (han_tokens < 1 and not boost))
	bb.toggle_mode = true
	bb.set_pressed_no_signal(boost)
	queue_redraw()

func _on_pile(which: String) -> void:
	pile_view = "" if pile_view == which else which
	queue_redraw()

func _draw_pile_view(f: Font) -> void:
	if pile_view == "":
		return
	var src: Array = draw_pile if pile_view == "draw" else discard
	var cnt := {}
	for id in src:
		cnt[id] = int(cnt.get(id, 0)) + 1
	var ids := cnt.keys()
	ids.sort_custom(func(a, b): return CARDS[a]["name"] < CARDS[b]["name"])
	var h := 70.0 + maxf(1, ids.size()) * (32.0 if phone else 26.0)
	var r := Rect2(470, 300 - h / 2.0, 340, h)
	draw_rect(r, Color(0.08, 0.08, 0.12, 0.94))
	draw_rect(r, Color(0.7, 0.7, 0.8), false, 2.0)
	var title := ("뽑을 덱 %d장 (순서는 비밀)" if pile_view == "draw" else "버린 카드 %d장") % src.size()
	draw_string(f, r.position + Vector2(16, 30), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs(18))
	if ids.is_empty():
		draw_string(f, r.position + Vector2(16, 62), "비어 있어요", HORIZONTAL_ALIGNMENT_LEFT, -1, fs(16), Color(0.7, 0.7, 0.75))
	var y := r.position.y + 62
	for id in ids:
		var kc: Color = KIND_COLOR.get(CARDS[id].get("kind", ""), Color(0.9, 0.9, 0.9))
		draw_string(f, Vector2(r.position.x + 16, y), "%s × %d" % [CARDS[id]["name"], cnt[id]], HORIZONTAL_ALIGNMENT_LEFT, -1, fs(16), kc)
		y += 32 if phone else 26
	draw_string(f, Vector2(r.position.x + 16, r.end.y - 10), "아무 데나 누르면 닫혀요", HORIZONTAL_ALIGNMENT_LEFT, -1, fs(12), Color(0.6, 0.6, 0.65))

func _on_card(i: int) -> void:
	if suppress_click:
		suppress_click = false
		_build_battle_ui()
		return
	if game_over:
		return
	var id: String = hand[i]
	if CARDS[id].get("instant", false) and (not phone or aim == i):
		aim = -1
		_play_card(i, player)
	elif aim == i:
		aim = -1
		message = "카드 고르기를 그만뒀어요"
	else:
		aim = i
		message = "%s: %s. %s" % [CARDS[id]["name"], CARDS[id]["desc"], "색칠된 칸을 누르세요" if phone else "색칠된 칸을 클릭하세요 (오른쪽 클릭: 취소)"]
	_build_battle_ui()

func _on_block() -> void:
	aim = -1
	action_tokens -= 1
	han_tokens -= 1
	blocking = true
	message = "이번 턴 공격을 막아요"
	battle_log.append("%d턴 나: 막기" % turn)
	_build_battle_ui()

func _on_end_turn() -> void:
	aim = -1
	_ghost_turn()
	if mode == "battle" and not game_over:
		blocking = false
		reflecting = false
		grappling = false
		counter = false
		free_move = 1
		hold_attack = false
		charge_ready = charge_next
		charge_next = false
		turn += 1
		# 슬더스 방식: 매 턴 꽉 채우고, 남은 건 사라짐
		var bt := turn - battle_turn0 + 1
		action_tokens = action_max + (1 if "방울 끈" in relics and bt % 2 == 0 else 0)
		han_tokens = HAN_BASE + next_turn_han + (1 if "향 주머니" in relics and bt % 2 == 1 else 0)
		next_turn_han = 0
		# 남은 패는 전부 버리고 새로 뽑기
		discard.append_array(hand)
		hand.clear()
		_draw_cards(DRAW_PER_TURN)
		# 쓸어내기: 옆 두 줄에 있으면 피해 1
		if not brush_lines.is_empty():
			var bl := brush_lines.duplicate()
			brush_lines.clear()
			for i in range(minions.size() - 1, -1, -1):
				if minions[i]["pos"] in bl:
					_hit_minion(i, 1.0)
			for i in _foe_ids():
				if _foe(i, "ghost") in bl and mode == "battle" and not game_over:
					_use_foe(i)
					hit_ghost("원", 1.0)
					message = "쓸어내기가 한 번 더! " + message
	_build_battle_ui()

func _on_pick() -> void:
	if not items_left.is_empty():
		item_pick = (item_pick + 1) % items_left.size()
		message = "제물상에 올릴 아이템: " + current_item()
	_build_battle_ui()

func _on_boost() -> void:
	boost = not boost and han_tokens >= 1
	message = "다음 한 풀기에 한 토큰을 써서 +20%" if boost else "+20%를 껐어요"
	_build_battle_ui()

# ================= 입력 =================
func _unhandled_input(event: InputEvent) -> void:
	if tall:
		return
	if event is InputEventMouse:
		event = make_input_local(event)
	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		get_tree().reload_current_scene()
		return
	if mode != "battle" or game_over:
		return
	if event is InputEventMouseMotion:
		var hh := pixel_to_hex(event.position)
		if hh != hover_hex:
			hover_hex = hh
			queue_redraw()
		return
	if event is InputEventMouseButton and event.pressed:
		if pile_view != "":
			pile_view = ""
			queue_redraw()
			return
		if event.button_index == MOUSE_BUTTON_RIGHT and aim >= 0:
			aim = -1
			message = "카드 고르기를 그만뒀어요"
			_build_battle_ui()
			return
		if event.button_index != MOUSE_BUTTON_LEFT:
			return
		var h := pixel_to_hex(event.position)
		if aim < 0 and (_foe_at(h) >= 0 or _minion_at(h) >= 0):
			var hf := _foe_at(h)
			var want := "ghost" if hf >= 0 else "minion"
			var wi := hf if hf >= 0 else _minion_at(h)
			if hf >= 0 and hf != cur:
				_use_foe(hf)
				_build_battle_ui()   # 한 풀기 카드의 점사 표시도 고른 귀신 것으로
			if info_on == want and info_idx == wi:
				info_on = ""
			else:
				info_on = want
				info_idx = wi
			queue_redraw()
			return
		info_on = ""
		if aim >= 0:
			var idx := aim
			aim = -1
			if CARDS[hand[idx]].get("instant", false):
				message = "카드 고르기를 그만뒀어요"
				_build_battle_ui()
				return
			_play_card(idx, h)
		elif h in cells and _foe_at(h) < 0 and _minion_at(h) < 0 and dist(h, player) == 1 and can_move():
			battle_log.append("%d턴 나: %s → %s 이동" % [turn, tile_name(player), tile_name(h)])
			player = h
			if free_move > 0:
				free_move -= 1
			else:
				action_tokens -= 1
			message = "이동했어요"
			if stains.has(player):
				_stain_penalty()
		_build_battle_ui()

# ================= 그리기 =================
func _draw() -> void:
	var f := KFONT
	if phone:
		var vs := get_viewport_rect().size
		draw_rect(Rect2(-position, vs), Color(0.11, 0.09, 0.12) if mode in PAPER_MODES or tall else Color(0.2, 0.2, 0.22))
		if tall:
			draw_string(f, Vector2(0, 300), "폰을 옆으로 눕혀 주세요", HORIZONTAL_ALIGNMENT_CENTER, 1280, 88, Color(0.99, 0.95, 0.82))
			draw_string(f, Vector2(0, 420), "안 돌아가면 화면 회전 잠금을 꺼 주세요", HORIZONTAL_ALIGNMENT_CENTER, 1280, 54, Color(0.8, 0.75, 0.65))
			return
	if mode == "deck":
		_draw_deck_screen(f)
		return
	if mode == "map":
		_draw_map(f)
		_draw_fx_list(false)
		return
	if mode == "bag":
		_draw_bag(f)
		return
	if mode == "records":
		_draw_scroll()
		_draw_records(f)
		return
	if mode == "reward":
		_draw_scroll()
		_draw_land()
		draw_string(f, Vector2(80, 76), "한이 풀렸어요 — 카드 한 장을 고르세요", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, INK)
		draw_string(f, Vector2(80, 108), "%s의 능력과 동료 카드 중에서 나왔어요" % reward_from, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK2)
		for i in reward_opts.size():
			_draw_big_card(f, reward_opts[i], Rect2(200 + i * 300, 140, 260, 266))
		return
	if mode in ["shop", "event", "rest"]:
		_draw_room(f)
		return
	if mode == "result":
		_draw_scroll()
		_draw_land()
		draw_string(f, Vector2(440, 220), "결과 — 우두머리를 넘었어요!", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, INK)
		draw_string(f, Vector2(440, 280), "동료가 된 귀신: %d" % companions.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, INK)
		var y := 315.0
		for c in companions:
			draw_string(f, Vector2(470, y), "- " + c, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, INK)
			y += 30
		draw_string(f, Vector2(440, y + 20), "얻은 재료: %d" % materials, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, INK)
		draw_string(f, Vector2(60, 670), message, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, INK)
		return
	var aim_id: String = hand[aim] if aim >= 0 and aim < hand.size() else ""
	var aim_col := Color(1.0, 0.6, 0.25)
	if aim_id != "" and CARDS[aim_id]["type"] == "attack" and KIND_COLOR.has(CARDS[aim_id].get("kind", "")):
		aim_col = KIND_COLOR[CARDS[aim_id]["kind"]]
	elif aim_id != "" and CARDS[aim_id]["type"] == "ally":
		aim_col = Color(0.3, 0.85, 0.65)
	elif aim_id != "" and CARDS[aim_id]["type"] == "soothe":
		aim_col = Color(0.75, 0.55, 1.0)
	var sweep_rot := 0.0
	if not sweep_next.is_empty() and not danger.is_empty():
		var a := Vector2.ZERO
		var b := Vector2.ZERO
		for sh in sweep_next:
			a += hex_to_pixel(sh)
		for dh in danger:
			b += hex_to_pixel(dh)
		sweep_rot = (a / sweep_next.size() - b / danger.size()).angle()
	# 모든 귀신의 공격 칸을 모음
	var dz := {}
	var cz := {}
	var wz := {}
	var nz := {}
	for fi in _foe_ids():
		for dh in _foe(fi, "danger"):
			dz[dh] = true
			var ang: bool = _foe(fi, "angry")
			if _foe(fi, "chase_on") and dist(dh, _foe(fi, "chase_center")) <= ((1 if ang else 0) if _foe(fi, "chase_followed") else (2 if ang else 1)):
				cz[dh] = true
		for dh in _foe(fi, "charge_warn"):
			wz[dh] = true
		for dh in _foe(fi, "sweep_next"):
			nz[dh] = true
	var lane := {}
	if march_on:
		for mh in _foe(march_lead, "danger"):
			lane[mh] = true
	for h in all_cells:
		var pts := hex_points(h)
		var fill := Color(0.16, 0.18, 0.22)
		var tint := Color(0, 0, 0, 0)
		var mks: Array[String] = []   # 한 칸에 겹친 표식들 (여러 개면 작게 나란히)
		if wz.has(h) and not dz.has(h):
			fill = Color(0.5, 0.42, 0.1)
			tint = Color(0.95, 0.8, 0.15, 0.35)
		if dz.has(h):
			fill = Color(0.55, 0.15, 0.15)
			tint = Color(0.85, 0.1, 0.1, 0.38)
			if cz.has(h):
				fill = Color(0.6, 0.3, 0.1)
				tint = Color(0.95, 0.45, 0.1, 0.38)
				mks.append("mark_chase")
			else:
				mks.append("mark_danger")
		if h in inks and not game_over:
			mks.append("mark_ink")
		if wz.has(h):
			mks.append("mark_charge")
		if nz.has(h):
			mks.append("mark_arrow")
		if floor_tex != null:
			# 칸마다 바닥 그림 한 장을 육각형으로 오려서 씌우고, 공격 칸은 색을 덮음
			var uvs := PackedVector2Array()
			var hc := hex_to_pixel(h).round()
			for pt in pts:
				# 도트 1칸 = 2px 고정. 칸이 그림(64px)보다 넓은 가장자리는 거울처럼 이어 붙임
				uvs.append(Vector2((pt.x - hc.x) / (32.0 * PX) + 0.5, (pt.y - hc.y) / (32.0 * PX) + 0.5))
			var ft := floor_tex
			if floor_tex2 != null and posmod(h.x * 7 + h.y * 13 + h.x * h.y * 3 + floor_seed, 10) < 3:
				ft = floor_tex2
			draw_colored_polygon(pts, Color(0.72, 0.72, 0.72), uvs, ft)
			if tint.a > 0:
				draw_colored_polygon(pts, tint)
		else:
			draw_colored_polygon(pts, fill)
		if stains.has(h) and _stain_fx() == "" and _mark("item_stain", hex_to_pixel(h).round(), 0.9):
			pass
		elif stains.has(h) and _stain_fx() == "":
			var sc := hex_to_pixel(h)
			draw_circle(sc + Vector2(-6, 4), 11, Color(0.55, 0.25, 0.75, 0.75))
			draw_circle(sc + Vector2(7, -3), 8, Color(0.55, 0.25, 0.75, 0.75))
			draw_circle(sc + Vector2(3, 9), 6, Color(0.55, 0.25, 0.75, 0.75))
		var edge := pts.duplicate()
		edge.append(pts[0])
		draw_polyline(edge, Color(0.4, 0.45, 0.55), 2.0)
		var inner := hex_points(h, 7.0)
		inner.append(inner[0])
		if lane.has(h):
			draw_polyline(inner, Color(1.0, 0.75, 0.2, 0.65 + 0.35 * sin(fx_clock * 5.0)), 4.0)
		if nz.has(h):
			draw_polyline(inner, Color(1.0, 0.6, 0.2, 0.8), 2.0)
		if mks.size() == 1:
			_mark(mks[0], hex_to_pixel(h).round(), 0.85, sweep_rot if mks[0] == "mark_arrow" else 0.0)
		elif mks.size() > 1:
			# 표식 크기는 그대로 두고 자리만 나눔: 2개면 옆으로, 3개면 위 2개 + 아래 1개
			var spots: Array[Vector2] = [Vector2(-16, 0), Vector2(16, 0)]
			if mks.size() > 2:
				spots = [Vector2(-16, -14), Vector2(16, -14), Vector2(0, 18)]
			for mi in mini(mks.size(), spots.size()):
				var mn: String = mks[mi]
				_mark(mn, hex_to_pixel(h).round() + spots[mi], 0.9, sweep_rot if mn == "mark_arrow" else 0.0)
		if aim_id != "" and card_range(aim_id, h):
			draw_colored_polygon(hex_points(h, 7.0), Color(aim_col.r, aim_col.g, aim_col.b, 0.25))
			draw_polyline(inner, aim_col, 4.0)
		elif aim_id == "" and dist(h, player) == 1 and can_move() and _foe_at(h) < 0 and h in cells and not game_over:
			draw_polyline(inner, Color(0.3, 0.95, 0.5), 4.0)
			_mark("mark_move", hex_to_pixel(h).round(), 0.7)
		if ropes.has(h):
			if not _mark("item_rope", hex_to_pixel(h).round()):
				draw_polyline(inner, Color(0.95, 0.95, 0.8), 2.0)
			draw_string(f, hex_to_pixel(h) + Vector2(-6, 6), str(ropes[h]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
	var sfx := _stain_fx()
	if sfx != "":
		for k in stains.keys():
			var kv: Vector2i = k
			_draw_fx_at(sfx, hex_to_pixel(kv) + Vector2(0, 8), fx_clock + kv.x * 0.37 + kv.y * 0.71, 0.95)
	if aim_id != "" and needs_ghost(aim_id):
		for fi in _foe_ids():
			if card_range(aim_id, _foe(fi, "ghost")):
				draw_arc(hex_to_pixel(_foe(fi, "ghost")), 24, 0, TAU, 32, Color(1, 1, 1), 3.0)
	for mm in minions:
		var mc2 := hex_to_pixel(mm["pos"])
		if minion_tex == null and ResourceLoader.exists("res://art/ghosts/minion.png"):
			minion_tex = load("res://art/ghosts/minion.png")
		if minion_tex != null:
			var msz := minion_tex.get_size() * PX
			var mb := sin(fx_clock * 3.0 + mc2.x * 0.05) * 1.5
			draw_texture_rect(minion_tex, Rect2((mc2 + Vector2(-msz.x / 2.0, 10 * SIZE / 36.0 - msz.y + mb)).round(), msz), false)
		else:
			var tri := PackedVector2Array([mc2 + Vector2(0, -12), mc2 + Vector2(11, 9), mc2 + Vector2(-11, 9)])
			draw_colored_polygon(tri, Color(0.62, 0.55, 0.78))
			draw_circle(mc2 + Vector2(-3, 1), 1.8, Color(0.1, 0.1, 0.15))
			draw_circle(mc2 + Vector2(3, 1), 1.8, Color(0.1, 0.1, 0.15))
		draw_string(KFONT, mc2 + Vector2(10, -8), str(snappedf(float(mm["hp"]), 0.1)), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.85, 0.8, 1))
	for ms in my_stains:
		var mc := hex_to_pixel(ms)
		draw_circle(mc, 13, Color(0.95, 0.75, 0.3, 0.55))
		draw_arc(mc, 13, 0, TAU, 24, Color(1, 0.85, 0.4), 2.0)
	for t in talismans:
		var tc := hex_to_pixel(t)
		if _mark("item_talisman", tc.round()):
			continue
		draw_rect(Rect2(tc - Vector2(7, 12), Vector2(14, 24)), Color(0.95, 0.9, 0.6))
		draw_line(tc + Vector2(0, -8), tc + Vector2(0, 8), Color(0.8, 0.1, 0.1), 2.0)
	var sel := cur
	var order: Array = range(foes.size())
	order.sort_custom(func(a, b): return hex_to_pixel(_foe(a, "ghost")).y < hex_to_pixel(_foe(b, "ghost")).y)
	for fi in order:
		_use_foe(fi)
		if foe_end == "" or (winning and fi == sel and fx_clock - win_start < 0.3):
			_draw_foe(f, fi == sel)
	_use_foe(sel)
	var p := hex_to_pixel(player)
	_draw_player_shape(p)
	_draw_obstacles()
	if blocking or reflecting:
		draw_arc(p, 21, 0, TAU, 32, Color(0.5, 0.8, 1.0), 3.0)
		if USE_FX:
			_draw_fx_at("shield", p + Vector2(0, 22), fx_clock, 1.3)
	_draw_fx_list(true)
	if phone:
		_draw_phone_battle(f, sel, aim_id)
		_draw_floats(f)
		_draw_info_popup(f)
		_draw_pile_view(f)
		_paint_cards(f)
		_draw_tip(f)
		return
	# 왼쪽 정보
	draw_string(f, Vector2(20, 30), "턴 %d   (지도 %d / %d층)" % [turn, cur_floor + 1, FLOORS], HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
	draw_string(f, Vector2(20, 58), "내 체력 %d / 5" % player_hp, HORIZONTAL_ALIGNMENT_LEFT, -1, 17)
	_draw_bar(Vector2(130, 49), 150, player_hp / 5.0, Color(0.9, 0.4, 0.4))
	_draw_tokens(f, Vector2(20, 82), "행동 토큰", action_tokens, action_max, Color(0.4, 0.9, 0.5))
	draw_string(f, Vector2(200, 88), "공짜 이동 %d" % free_move, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.6, 0.9, 1.0))
	_draw_tokens(f, Vector2(20, 106), "한 토큰", han_tokens, 0, Color(0.75, 0.5, 1.0))
	draw_string(f, Vector2(20, 136), "덱 %d장 · 버린 카드 %d장" % [draw_pile.size(), discard.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
	draw_string(f, Vector2(20, 158), "동료 %d · 재료 %d · 운 +%d%%" % [companions.size(), materials, luck_bonus()], HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
	draw_string(f, Vector2(20, 180), "운 물건: " + ", ".join(PackedStringArray(luck_objects)), HORIZONTAL_ALIGNMENT_LEFT, 330, 14, Color(0.8, 0.8, 0.8))
	if relics.size() > 0:
		draw_string(f, Vector2(20, 198), "유물: " + ", ".join(PackedStringArray(relics)), HORIZONTAL_ALIGNMENT_LEFT, 330, 14, Color(0.95, 0.85, 0.5))
	if next_turn_han > 0:
		draw_string(f, Vector2(200, 112), "다음 턴 +%d" % next_turn_han, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.8, 0.6, 1.0))
	# 기록창
	draw_string(f, Vector2(20, 222), "기록", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.7, 0.7, 0.7))
	var ly := 244.0
	for i in log_lines.size():
		var a := 0.45 + 0.55 * float(i + 1) / log_lines.size()
		draw_multiline_string(f, Vector2(20, ly), "· " + log_lines[i], HORIZONTAL_ALIGNMENT_LEFT, 290, 14, 2, Color(1, 1, 1, a))
		ly += 44
	# 미리 보기
	if aim_id != "" and needs_ghost(aim_id) and _foe_at(hover_hex) >= 0 and card_range(aim_id, hover_hex):
		_use_foe(_foe_at(hover_hex))
		var pt := predict_text(aim_id)
		if pt != "":
			var gp2 := hex_to_pixel(ghost) + Vector2(26, -6)
			draw_rect(Rect2(gp2 + Vector2(-4, -18), Vector2(300, 26)), Color(0, 0, 0, 0.7))
			draw_string(f, gp2, pt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 0.7))
		_use_foe(sel)
	_draw_floats(f)
	var hy := 34.0
	for fi in foes.size():
		_use_foe(fi)
		_draw_foe_bars(f, hy, fi == sel)
		hy += 74.0 if foes.size() > 1 else 62.0
	_use_foe(sel)
	draw_string(f, Vector2(968, hy), "귀신·잡귀를 누르면 정보가 떠요", HORIZONTAL_ALIGNMENT_LEFT, 300, 14, Color(0.65, 0.65, 0.7))
	_draw_info_popup(f)
	_draw_pile_view(f)
	# 판이 커져서 귀신 말과 알림은 왼쪽 아래로
	var my := _wrap(f, 20, 420, 290, _who() + ": \"" + g["hint"] + "\"", 15, Color(0.8, 0.8, 0.95))
	_wrap(f, 20, my + 4, 290, message, 16, Color(1, 1, 1))
	_paint_cards(f)
	_draw_tip(f)

func _draw_floats(f: Font) -> void:
	# 떠오르는 글자
	for fl in floats:
		var tt: float = fl["t"]
		var fc: Color = fl["color"]
		fc.a = 1.0 - tt / 1.4
		draw_string(f, fl["pos"] + Vector2(0, -30 * tt), fl["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs(20), fc)

# 귀신 하나와 그 아래 공격 이름
func _draw_foe(f: Font, picked: bool) -> void:
	var gp := hex_to_pixel(ghost)
	if _is_pair() and picked and _foe_ids().size() > 1:
		draw_arc(gp + Vector2(0, 12), 26, 0, TAU, 32, Color(1, 0.95, 0.6, 0.8), 2.0)
	_draw_ghost_shape(gp, g["grade"], node_type == "boss")
	# 등급은 오른쪽 위 체력 바 이름 옆에만 보여 줌 (【縛】 이름)
	var sl := []
	for pn in cur_pattern.split("+"):
		sl.append(PAT_NAME.get(pn, ""))
	draw_string(f, gp + Vector2(-20, 34), "+".join(PackedStringArray(sl)), HORIZONTAL_ALIGNMENT_LEFT, -1, fs(14), Color(1, 0.7, 0.7))
	if chase_on:
		draw_arc(hex_to_pixel(chase_center), 12, 0, TAU, 20, Color(1, 0.6, 0.2), 3.0)

# 오른쪽 위: 이름, 체력, 한
func _draw_foe_bars(f: Font, y: float, picked: bool) -> void:
	var gone := foe_end != ""
	var col := Color(0.5, 0.5, 0.55) if gone else Color(1, 1, 1)
	var head := "【%s】 %s" % [g["grade"], g["name"]]
	if _is_pair():
		head = ("▶ " if picked and not gone else "") + head + ((" · " + foe_end) if gone else "")
	draw_string(f, Vector2(968, y), head, HORIZONTAL_ALIGNMENT_LEFT, 300, 20 if not _is_pair() else 17, col)
	if gone:
		return
	_draw_bar(Vector2(968, y + 14), 220, ghost_hp / float(g["hp"]), Color(0.9, 0.4, 0.4))
	_draw_bar(Vector2(968, y + 32), 220, float(han_gauge) / han_max, Color(0.7, 0.4, 0.9))
	draw_string(f, Vector2(1194, y + 24), "체력 %s/%s" % [str(snappedf(ghost_hp, 0.1)), str(g["hp"])], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 0.75, 0.75))
	draw_string(f, Vector2(1194, y + 42), "한 %d/%d" % [han_gauge, han_max], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.85, 0.7, 1.0))

func _next_names() -> String:
	var out := []
	for fd in foe_defs:
		out.append("【%s】 %s (%s)" % [fd["grade"], fd["name"], fd["han"]])
	return " + ".join(PackedStringArray(out))

func _draw_deck_screen(f: Font) -> void:
	_draw_scroll()
	draw_string(f, Vector2(60, 66), "덱 짜기 — 다음 귀신: " + _next_names(), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, INK)
	draw_string(f, Vector2(60, 92), "카드 %d / %d장 (한 종류 최대 %d장, 가진 만큼만)" % [deck_total(), deck_max, COPY_MAX], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK2)
	var deck_list: Array = _deck_list()
	if phone:
		for i in mini(10, deck_list.size() - deck_page * 10):
			var pid: String = deck_list[deck_page * 10 + i]
			var pc: Dictionary = CARDS[pid]
			var pp := _deck_spot(i)
			var have: int = owned.get(pid, 0)
			var pa := 1.0 if have > 0 else 0.35
			if card_icons.has(pid):
				draw_texture_rect(card_icons[pid], Rect2(pp + Vector2(69, 4), card_icons[pid].get_size() * PX), false, Color(1, 1, 1, pa))
			draw_rect(Rect2(pp + Vector2(68, 3), Vector2(104, 74)), Color(_card_type_color(pc), pa), false, 2.0)
			draw_string(f, pp + Vector2(250, 24), "%s  %d/%d장" % [pc["name"], int(deck_counts.get(pid, 0)), have], HORIZONTAL_ALIGNMENT_LEFT, 334, 22, Color(_card_type_color(pc), pa))
			draw_multiline_string(f, pp + Vector2(250, 48), pc["desc"], HORIZONTAL_ALIGNMENT_LEFT, 334, 18, 2, Color(INK, pa))
		_wrap(f, 60, 604, 480, message, 19, INK_RED)
		return
	var per := _deck_rows(deck_list.size())
	for i in deck_list.size():
		var id: String = deck_list[i]
		var c: Dictionary = CARDS[id]
		var col := floori(float(i) / per)
		var row := i % per
		var x := 54.0 + col * 596.0
		var y := 108.0 + row * _deck_step(per)
		var cnt: int = deck_counts.get(id, 0)
		var tag: String = KIND_LABEL.get(c["kind"], "") if c["type"] == "attack" else (c["method"] if c["type"] == "soothe" else ("동료" if c["type"] == "ally" else "기술"))
		var color := _card_type_color(c)
		var own: int = owned.get(id, 0)
		if own == 0:
			color = Color(INK2, 0.45)
		draw_string(f, Vector2(x + 86, y + 24), "%d/%d장  %s [%s] %s" % [cnt, own, c["name"], tag, c["desc"]], HORIZONTAL_ALIGNMENT_LEFT, 505, 15, color)
	if message != "":
		draw_string(f, Vector2(60, 640), message, HORIZONTAL_ALIGNMENT_LEFT, 940, 17, INK_RED)


# ================= 지도 =================
const NODE_NAMES := {"ghost": "귀신", "pair": "귀신 둘", "elite": "강한 귀신", "shop": "상점", "event": "이벤트", "rest": "쉼터", "boss": "우두머리"}
const NODE_COLORS := {"ghost": Color(0.85, 0.85, 0.95), "pair": Color(0.55, 0.7, 1.0), "elite": Color(0.95, 0.35, 0.35), "shop": Color(0.95, 0.8, 0.3),
	"event": Color(0.7, 0.5, 1.0), "rest": Color(0.4, 0.9, 0.5), "boss": Color(1.0, 0.2, 0.2)}

const PAIR_CHANCE := 0.3
var map_path: Array = []        # 지나온 칸 (도장 찍을 곳)
func _make_map() -> void:
	map_nodes.clear()
	map_path.clear()
	var has_pair := false
	for fl in FLOORS:
		var row: Array = []
		var n := 1 if fl == FLOORS - 1 else randi_range(2, 3)
		for i in n:
			var t := "ghost"
			if fl == FLOORS - 1:
				t = "boss"
			elif fl == FLOORS - 2:
				t = "rest"
			elif fl > 0:
				var r := randi() % 100
				if r < 40: 
					t = "ghost"
					# 귀신 둘은 지도 중간부터, 한 지도에 많아야 하나
					if fl >= 2 and not has_pair and randf() < PAIR_CHANCE:
						t = "pair"
						has_pair = true
				elif r < 60: t = "event"
				elif r < 72: t = "shop"
				elif r < 84: t = "rest"
				else: t = "elite"
			var x := 640.0 if n == 1 else 340.0 + i * (600.0 / (n - 1))
			row.append({"type": t, "x": x, "links": []})
		map_nodes.append(row)
	# 길 잇기
	for fl in FLOORS - 1:
		var a: Array = map_nodes[fl]
		var b: Array = map_nodes[fl + 1]
		for i in a.size():
			var j := 0 if b.size() == 1 else roundi(float(i) * (b.size() - 1) / maxf(1.0, a.size() - 1))
			a[i]["links"].append(j)
			if b.size() > 1 and randf() < 0.4:
				var j2 := clampi(j + (1 if randf() < 0.5 else -1), 0, b.size() - 1)
				if not (j2 in a[i]["links"]):
					a[i]["links"].append(j2)
		for j in b.size():
			var has := false
			for i in a.size():
				if j in a[i]["links"]:
					has = true
			if not has:
				var near := clampi(roundi(float(j) * (a.size() - 1) / maxf(1.0, b.size() - 1)), 0, a.size() - 1)
				a[near]["links"].append(j)

func node_pos(fl: int, i: int) -> Vector2:
	return Vector2(map_nodes[fl][i]["x"], 612.0 - fl * 86.0)

func available(fl: int, i: int) -> bool:
	if fl != cur_floor + 1:
		return false
	if cur_floor < 0:
		return true
	return i in map_nodes[cur_floor][cur_node]["links"]

func _show_map() -> void:
	mode = "map"
	aim = -1
	_clear_ui()
	for fl in FLOORS:
		for i in map_nodes[fl].size():
			if available(fl, i):
				_ghost_btn(Rect2(node_pos(fl, i) - Vector2(36, 36), Vector2(130, 72)), _enter_node.bind(fl, i))
	_ghost_btn(Rect2(1100, 44, 112, 104), _show_bag)
	_btn("전투 기록", Vector2(1086, 160), Vector2(140, 42), _show_records)
	if _can_go_wide():
		_btn("화면 크게", Vector2(1086, 210), Vector2(140, 42), _go_wide)
	queue_redraw()

func _enter_node(fl: int, i: int) -> void:
	cur_floor = fl
	cur_node = i
	map_path.append(Vector2i(fl, i))
	node_type = map_nodes[fl][i]["type"]
	match node_type:
		"ghost":
			g = [GHOSTS[0], GHOSTS[1], GHOSTS[3], GHOSTS[4]].pick_random()
			foe_defs = [g]
			_show_deck_screen()
		"pair":
			foe_defs = []
			for k in PAIRS.pick_random():
				var fd: Dictionary = GHOSTS[k].duplicate(true)
				fd["hp"] = float(fd["hp"]) * PAIR_RATE
				fd["han_max"] = roundi(int(fd["han_max"]) * PAIR_RATE)
				foe_defs.append(fd)
			g = foe_defs[0]
			_show_deck_screen()
		"elite":
			g = [GHOSTS[2], GHOSTS[5]].pick_random()
			foe_defs = [g]
			_show_deck_screen()
		"boss":
			g = GHOSTS[2].duplicate(true)
			g["name"] = "깨진 거울 (우두머리)"
			g["hp"] = 24.0
			g["han_max"] = 18
			foe_defs = [g]
			_show_deck_screen()
		"shop":
			_open_shop()
		"event":
			_open_event()
		"rest":
			_open_rest()

func _draw_map(f: Font) -> void:
	_draw_scroll()
	_draw_land()
	_txt(f, Vector2(60, 82), "지도", fs(34))
	_txt(f, Vector2(60, 110), "빛나는 곳을 골라요", fs(17), INK2)
	_txt(f, Vector2(60, 146), "체력 %d · 재료 %d" % [player_hp, materials], fs(18))
	_txt(f, Vector2(60, 172), "덱 최대 %d장" % deck_max, fs(16), INK2)
	_txt(f, Vector2(60, 196), "매 턴 행동 %d · 한 %d" % [action_max, HAN_BASE], fs(16), INK2)
	_draw_dot("bundle", Vector2(1156, 90))
	_txt(f, Vector2(1086, 146), "보따리", fs(17), INK, 140, HORIZONTAL_ALIGNMENT_CENTER)
	_txt(f, Vector2(1050, 678), "버전 " + VERSION, fs(12), INK2, 180, HORIZONTAL_ALIGNMENT_RIGHT)
	# 길: 먹으로 찍은 점선. 지나온 길은 붉게
	for fl in FLOORS - 1:
		for i in map_nodes[fl].size():
			for j in map_nodes[fl][i]["links"]:
				var walked := Vector2i(fl, i) in map_path and Vector2i(fl + 1, j) in map_path
				var open: bool = fl == cur_floor and i == cur_node
				_draw_path(node_pos(fl, i), node_pos(fl + 1, j), INK_RED if walked else (INK if open else Color(INK2, 0.85)))
	for fl in FLOORS:
		for i in map_nodes[fl].size():
			var t: String = map_nodes[fl][i]["type"]
			var p := node_pos(fl, i)
			var been := Vector2i(fl, i) in map_path
			var can := available(fl, i)
			if can:
				var a := 0.3 + 0.18 * sin(fx_clock * 3.0)
				for k in 3:
					draw_circle(p, 46.0 - k * 6.0, Color(1.0, 0.72, 0.2, a * 0.6))
			if been:
				_draw_dot("stamp", p)
				continue
			var lost := fl <= cur_floor and not been
			_draw_dot("node_" + t, p, Color(1, 1, 1, 0.3 if lost else 1.0))
			if not lost:
				var np := p + Vector2(38, 6)
				draw_string_outline(f, np, NODE_NAMES[t], HORIZONTAL_ALIGNMENT_LEFT, -1, fs(16), 6, Color(0.99, 0.95, 0.82))
				_txt(f, np, NODE_NAMES[t], fs(16), INK if can else INK2)
	if cur_floor >= 0:
		_draw_map_player(node_pos(cur_floor, cur_node) + Vector2(0, 28))
	if message != "":
		draw_string_outline(f, Vector2(290, 676), message, HORIZONTAL_ALIGNMENT_CENTER, 700, fs(16), 6, Color(0.99, 0.95, 0.82))
		_txt(f, Vector2(290, 676), message, fs(16), INK, 700, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_map_player(feet: Vector2) -> void:
	if player_tex == null:
		_draw_player_shape(feet - Vector2(0, 14))
		return
	var sz := player_tex.get_size() * PX
	draw_texture_rect(player_tex, Rect2((feet - Vector2(sz.x / 2.0, sz.y)).round(), sz), false)

func _draw_path(a: Vector2, b: Vector2, col: Color) -> void:
	var d := a.distance_to(b)
	var u := (b - a) / d
	var x := 36.0
	while x < d - 34.0:
		draw_rect(Rect2(((a + u * x) / PX).round() * PX - Vector2(2, 2), Vector2(4, 4)), col)
		x += 10.0

# ================= 보따리 (가진 것 보기) =================
const BAG_TABS := ["카드", "물건", "유물", "동료"]
const BAG_COLS := 6
const BAG_ROWS := 4
var bag_tab := 0
var bag_sel := 0
var bag_page := 0
const THING_ART := {"실과 바늘": "needle", "새 옷": "clothes", "천 조각": "cloth", "한지": "hanji", "맑은 물": "water",
	"숫돌": "whetstone", "볏짚": "straw", "새끼줄": "rope", "벼루": "inkstone", "인주": "seal",
	"복주머니": "pouch", "명주실 타래": "silk", "녹슨 열쇠": "key", "끊어진 끈": "cord", "제삿밥 그릇": "rice",
	"방울 끈": "bell", "향 주머니": "incense", "낡은 염주": "beads", "무당 부채": "shaman_fan", "재료": "material"}

func _show_bag() -> void:
	mode = "bag"
	_clear_ui()
	for i in BAG_TABS.size():
		var tb := _btn(BAG_TABS[i], Vector2(200 + i * 128, 44), Vector2(120, 46), _bag_go.bind(i, 0))
		if i == bag_tab:   # 지금 보는 칸은 밝은 붉은 명패
			tb.add_theme_stylebox_override("normal", _plank_box(Color(1.35, 0.92, 0.8)))
			tb.add_theme_stylebox_override("hover", _plank_box(Color(1.35, 0.92, 0.8)))
	_btn("지도로", Vector2(1076, 44), Vector2(140, 46), _show_map)
	var n := _bag_list().size()
	var per := BAG_COLS * BAG_ROWS
	for i in mini(per, n - bag_page * per):
		_ghost_btn(_bag_slot(i), _bag_pick.bind(bag_page * per + i))
	if n > per:
		_btn("◀", Vector2(720, 44), Vector2(52, 46), _bag_go.bind(bag_tab, bag_page - 1), bag_page <= 0)
		_btn("▶", Vector2(778, 44), Vector2(52, 46), _bag_go.bind(bag_tab, bag_page + 1), (bag_page + 1) * per >= n)
	queue_redraw()

func _bag_go(tab: int, page: int) -> void:
	bag_tab = tab
	bag_page = page
	bag_sel = page * BAG_COLS * BAG_ROWS
	_show_bag()

func _bag_pick(i: int) -> void:
	bag_sel = i
	queue_redraw()

func _bag_slot(i: int) -> Rect2:
	return Rect2(66 + (i % BAG_COLS) * 128, 112 + floori(float(i) / BAG_COLS) * 138, 120, 120)

func _bag_list() -> Array:
	match bag_tab:
		0:
			var out := []
			for id in _deck_list():
				if int(owned.get(id, 0)) > 0:
					out.append(id)
			return out
		1:
			return ITEMS.duplicate()
		2:
			return relics + luck_objects
	return companions.duplicate()

func _bag_text(k: String) -> String:
	if bag_tab == 1:
		return "「제물상」 카드로 귀신에게 바치는 물건이에요. 귀신이 바라는 물건이면 더 잘 통해요.\n\n싸움이 시작될 때마다 다시 채워져요."
	if bag_tab == 2:
		if RELICS.has(k):
			return "유물\n\n" + RELICS[k]
		var o: Dictionary = LUCK_OBJECTS[k]
		return "운 물건\n\n%s 운이 %d%% 올라가요." % ["어떤 귀신에게든" if o["han"] == "all" else "「%s」의 한을 풀 때" % o["han"], int(o["bonus"])]
	for gg in GHOSTS:
		if String(gg["name"]) in k:
			return "「%s」의 한을 품었던 귀신이에요. 한을 풀어 줘서 동료가 됐어요.\n\n%s" % [gg["han"], gg["hint"]]
	return "한을 풀어 줘서 동료가 됐어요."

func _card_type_color(c: Dictionary) -> Color:
	return {"attack": Color(0.72, 0.33, 0.12), "soothe": Color(0.42, 0.28, 0.66), "ally": Color(0.12, 0.45, 0.33)}.get(c["type"], Color(0.14, 0.36, 0.56))

func _draw_bag(f: Font) -> void:
	_draw_scroll()
	_draw_dot("bundle", Vector2(116, 70))
	var list := _bag_list()
	var per := BAG_COLS * BAG_ROWS
	for i in per:
		var r := _bag_slot(i)
		var n := bag_page * per + i
		var t := _mtex("slot")
		if t != null:
			draw_texture_rect(t, r, false, Color(1, 1, 1, 1.0 if n < list.size() else 0.45))
		if n >= list.size():
			continue
		var k: String = list[n]
		if n == bag_sel:
			draw_rect(r.grow(1), INK_RED, false, 4.0)
		var mid := r.position + Vector2(60, 60)
		var label := k
		if bag_tab == 0:
			var c: Dictionary = CARDS[k]
			label = c["name"]
			var col := _card_type_color(c)
			if card_icons.has(k):
				var isz: Vector2 = card_icons[k].get_size() * PX
				var ir := Rect2((r.position + Vector2(60 - isz.x / 2.0, 10)).round(), isz)
				draw_texture_rect(card_icons[k], ir, false)
				draw_rect(ir.grow(1), col, false, 2.0)
				_txt(f, r.position + Vector2(10, 102), "%d장" % int(owned[k]), fs(15), INK2, 100, HORIZONTAL_ALIGNMENT_CENTER)
				_txt(f, Vector2(r.position.x - 4, r.end.y + 16), label, fs(14), INK, 128, HORIZONTAL_ALIGNMENT_CENTER)
				continue
			draw_rect(Rect2(r.position + Vector2(14, 14), Vector2(92, 8)), col)
			var tag: String = KIND_LABEL.get(c.get("kind", ""), "공격") if c["type"] == "attack" else {"soothe": "한 풀기", "ally": "동료"}.get(c["type"], "기술")
			_txt(f, r.position + Vector2(10, 46), tag, fs(14), col, 100, HORIZONTAL_ALIGNMENT_CENTER)
			_txt(f, r.position + Vector2(10, 74), label, 17 if label.length() <= 5 else 14, INK, 100, HORIZONTAL_ALIGNMENT_CENTER)
			_txt(f, r.position + Vector2(10, 100), "%d장" % int(owned[k]), fs(15), INK2, 100, HORIZONTAL_ALIGNMENT_CENTER)
			continue
		if bag_tab == 3:
			_draw_face(k, r.grow(-14))
		else:
			_draw_dot("item_" + String(THING_ART.get(k, "")), mid)
		_txt(f, Vector2(r.position.x - 4, r.end.y + 16), label, fs(14), INK, 128, HORIZONTAL_ALIGNMENT_CENTER)
	# 오른쪽: 고른 것 설명
	var box := Rect2(860, 112, 350, 534)
	draw_rect(box, Color(1, 0.98, 0.9, 0.55))
	draw_rect(box, INK2, false, 2.0)
	if list.is_empty():
		_txt(f, box.position + Vector2(24, 48), "아직 비어 있어요", fs(20), INK2)
		return
	var sel: String = list[clampi(bag_sel, 0, list.size() - 1)]
	if bag_tab == 0:
		_draw_big_card(f, sel, Rect2(box.position + Vector2(30, 30), Vector2(290, 290)))
		_txt(f, box.position + Vector2(30, 356), "덱에 넣은 장수: %d" % int(deck_counts.get(sel, 0)), fs(17))
		return
	if bag_tab == 3:
		var gt := _art_of(sel)
		if gt != null:
			var sz := gt.get_size() * PX
			draw_texture_rect(gt, Rect2((box.position + Vector2(175 - sz.x / 2.0, 140 - sz.y)).round(), sz), false)
	else:
		_draw_dot("item_" + String(THING_ART.get(sel, "")), box.position + Vector2(175, 84))
	_txt(f, box.position + Vector2(20, 184), sel, fs(24), INK, 310, HORIZONTAL_ALIGNMENT_CENTER)
	draw_multiline_string(f, box.position + Vector2(28, 226), _bag_text(sel), HORIZONTAL_ALIGNMENT_LEFT, 296, fs(18), 12, INK)

# 동료 얼굴: 그림 위쪽 가운데만 잘라서
func _draw_face(who: String, r: Rect2) -> void:
	var t := _art_of(who)
	if t == null:
		return
	var w := minf(t.get_width(), r.size.x / PX)
	var h := minf(t.get_height(), r.size.y / PX)
	var src := Rect2(floorf((t.get_width() - w) / 2.0), 0, w, h)
	draw_texture_rect_region(t, Rect2(r.position + ((r.size - src.size * PX) / 2.0).round(), src.size * PX), src)

# ================= 상점 / 이벤트 / 쉼터 =================
var room_title := ""
var room_text := ""
var discard_mode := false        # 상점에서 버릴 카드 고르는 중
var event_card := ""             # 여우 가면 행상이 파는 카드

func _room_buttons(list: Array, y0 := 360.0) -> void:
	_clear_ui()
	var y := y0
	for item in list:
		_btn(item[0], Vector2(684, y), Vector2(520, 46), item[1], item.size() > 2 and item[2])
		y += 56
	queue_redraw()

func owned_total() -> int:
	var t := 0
	for k in owned:
		t += int(owned[k])
	return t

func _fix_deck() -> void:
	for k in deck_counts.keys():
		deck_counts[k] = mini(int(deck_counts[k]), int(owned.get(k, 0)))

# ---------- 상점 ----------
func _open_shop() -> void:
	mode = "shop"
	room_title = "상점"
	room_text = "떠돌이 상인이 보따리를 풀었어요."
	discard_mode = false
	_new_offer()
	shop_relic = _random_relic()
	_shop_ui()

func _new_offer() -> void:
	var pool: Array = CARD_ORDER.duplicate()
	pool.shuffle()
	shop_offer = pool.slice(0, 3)

func _shop_ui() -> void:
	_clear_ui()
	if discard_mode:
		var y := 160.0
		var x := 80.0
		for id in CARD_ORDER:
			if int(owned.get(id, 0)) <= 0:
				continue
			_btn("%s (%d장)" % [CARDS[id]["name"], int(owned[id])], Vector2(x, y), Vector2(260, 40), _discard_card.bind(id), owned_total() <= 5)
			y += 48
			if y > 600:
				y = 160.0
				x += 290.0
		_btn("그만두기", Vector2(1026, 624), Vector2(200, 46), _shop_cancel_discard)
		queue_redraw()
		return
	for i in shop_offer.size():
		var id: String = shop_offer[i]
		_btn("사기 (재료 2)", Vector2(414 + i * 270, 410), Vector2(260, 44), _buy_card.bind(id), materials < 2)
	_btn("덱 최대 장수 +2 (재료 3)", Vector2(414, 474), Vector2(260, 44), _buy_deck, materials < 3 or deck_max >= 14)
	_btn("카드 1장 버리기 (재료 1)", Vector2(684, 474), Vector2(260, 44), _shop_start_discard, materials < 1 or owned_total() <= 5)
	_btn("새로 고침 (재료 1)", Vector2(954, 474), Vector2(260, 44), _shop_refresh, materials < 1)
	if shop_relic != "":
		_btn("유물 「%s」: %s (재료 5)" % [shop_relic, RELICS[shop_relic]], Vector2(414, 526), Vector2(800, 44), _buy_relic, materials < 5)
	_btn("나가기", Vector2(684, 594), Vector2(260, 48), _show_map)
	queue_redraw()

func _buy_card(id: String) -> void:
	materials -= 2
	owned[id] = int(owned.get(id, 0)) + 1
	shop_offer.erase(id)
	room_text = "%s을(를) 샀어요. 덱 짜기 화면에서 넣을 수 있어요." % CARDS[id]["name"]
	_shop_ui()

func _buy_deck() -> void:
	materials -= 3
	deck_max += 2
	room_text = "덱 최대 장수가 %d장이 됐어요." % deck_max
	_shop_ui()

var shop_relic := ""

func _buy_relic() -> void:
	materials -= 5
	relics.append(shop_relic)
	room_text = "유물 「%s」을(를) 샀어요: %s" % [shop_relic, RELICS[shop_relic]]
	shop_relic = ""
	_shop_ui()

func _random_relic() -> String:
	var left := []
	for k in RELICS.keys():
		if not (k in relics):
			left.append(k)
	return "" if left.is_empty() else left.pick_random()

func _shop_refresh() -> void:
	materials -= 1
	_new_offer()
	room_text = "상인이 다른 물건을 꺼냈어요."
	_shop_ui()

func _shop_start_discard() -> void:
	discard_mode = true
	room_text = "버릴 카드를 고르세요 (재료 1). 카드는 5장 넘게 남아 있어야 해요."
	_shop_ui()

func _shop_cancel_discard() -> void:
	discard_mode = false
	room_text = "떠돌이 상인이 보따리를 풀었어요."
	_shop_ui()

func _discard_card(id: String) -> void:
	materials -= 1
	owned[id] = int(owned[id]) - 1
	if int(owned[id]) <= 0:
		owned.erase(id)
	_fix_deck()
	discard_mode = false
	room_text = "%s 한 장을 버렸어요." % CARDS[id]["name"]
	_shop_ui()

# ---------- 쉼터 ----------
func _open_rest() -> void:
	mode = "rest"
	room_title = "쉼터"
	room_text = "조용한 정자예요. 한 가지만 할 수 있어요."
	_room_buttons([
		["쉬기: 체력 +2 (최대 5)", _rest_choice.bind("hp")],
		["명상: 다음 싸움 첫 턴 한 토큰 +2", _rest_choice.bind("han")],
	])

func _rest_choice(c: String) -> void:
	if c == "hp":
		player_hp = mini(player_hp + 2, 5)
		message = "푹 쉬었어요. 체력 %d" % player_hp
	else:
		first_turn_han_mod += 2
		message = "마음을 가다듬었어요. 다음 싸움 첫 턴 한 토큰 +2"
	_show_map()

# ---------- 이벤트 ----------
const EVENTS := ["shrine", "omikuji", "mahjong", "chapel", "gut", "fox", "taoist", "exorcist", "mountain"]

func _random_card(kind := "") -> String:
	var pool := []
	for id in CARD_ORDER:
		if kind == "" or CARDS[id]["type"] == kind:
			pool.append(id)
	return pool.pick_random()

func _open_event() -> void:
	mode = "event"
	event_id = EVENTS.pick_random()
	event_done = false
	match event_id:
		"shrine":
			room_title = "서낭당"
			room_text = "고갯마루에 돌무더기와 오색 천이 걸린 나무가 있어요."
			_room_buttons([["돌을 하나 얹고 소원을 빈다", _event_choice.bind(1)], ["그냥 지나간다", _show_map]])
		"omikuji":
			room_title = "신사의 제비뽑기"
			room_text = "작은 신사에 제비뽑기 통이 놓여 있어요."
			_room_buttons([["제비를 뽑는다", _event_choice.bind(1)], ["그냥 지나간다", _show_map]])
		"mahjong":
			room_title = "마작 내기"
			room_text = "노름꾼 귀신이 한 판 하자고 손짓해요. 재료 2개를 걸어야 해요."
			_room_buttons([["재료 2개를 건다", _event_choice.bind(1), materials < 2], ["그냥 지나간다", _show_map]])
		"chapel":
			room_title = "버려진 예배당"
			room_text = "부서진 스테인드글라스 사이로 빛이 들어와요."
			_room_buttons([["기도한다: 체력 +2", _event_choice.bind(1)], ["제단을 뒤진다: 성수 카드 1장", _event_choice.bind(2)], ["그냥 지나간다", _show_map]])
		"gut":
			room_title = "굿판"
			room_text = "마을 공터에서 무당이 굿을 하고 있어요. 재료를 보태면 넋을 달래는 법을 하나 알려 준대요."
			_room_buttons([["재료 2개를 보탠다: 한 풀기 카드 1장", _event_choice.bind(1), materials < 2], ["그냥 지나간다", _show_map]])
		"fox":
			room_title = "여우 가면 행상"
			event_card = _random_card()
			room_text = "여우 가면을 쓴 장사꾼이 「%s」을(를) 재료 1개에 팔겠대요. 어딘가 수상해요." % CARDS[event_card]["name"]
			_room_buttons([["산다 (재료 1)", _event_choice.bind(1), materials < 1], ["그냥 지나간다", _show_map]])
		"taoist":
			room_title = "도사의 부적 가게"
			room_text = "수염 긴 도사가 직접 쓴 부적을 팔고 있어요."
			_room_buttons([["부적 카드 사기 (재료 1)", _event_choice.bind(1), materials < 1], ["금줄 카드 사기 (재료 2)", _event_choice.bind(2), materials < 2], ["그냥 지나간다", _show_map]])
		"mountain":
			room_title = "산신각의 시험"
			room_text = "산신령이 시험을 내요. 대가를 치르면 힘을 하나 주겠대요."
			_room_buttons([["체력 2를 바친다: 유물 「방울 끈」", _event_choice.bind(1), "방울 끈" in relics or player_hp <= 2], ["재료를 모두 바친다: 유물 「향 주머니」", _event_choice.bind(2), "향 주머니" in relics or materials < 1], ["그냥 지나간다", _show_map]])
		"exorcist":
			room_title = "떠돌이 퇴마사"
			room_text = "낡은 외투의 퇴마사가 카드 한 장을 다른 것으로 바꿔 주겠대요. 무엇이 나올지는 몰라요."
			_room_buttons([["카드 한 장을 맡긴다 (랜덤으로 바뀜)", _event_choice.bind(1), owned_total() <= 0], ["그냥 지나간다", _show_map]])

func _event_choice(c: int) -> void:
	var r := randi() % 100
	match event_id:
		"shrine":
			if r < 50:
				var not_owned := []
				for k in LUCK_OBJECTS.keys():
					if not (k in luck_objects):
						not_owned.append(k)
				if not_owned.size() > 0:
					var got: String = not_owned.pick_random()
					luck_objects.append(got)
					room_text = "바람에 오색 천이 흔들려요. 「%s」을(를) 얻었어요!" % got
				else:
					materials += 2
					room_text = "돌무더기 밑에서 재료 2개를 찾았어요."
			else:
				room_text = "아무 일도 일어나지 않았어요."
		"omikuji":
			if r < 30:
				deck_max = mini(deck_max + 2, 14)
				room_text = "대길(大吉)! 덱 최대 장수 +2 (지금 %d장)" % deck_max
			elif r < 70:
				materials += 2
				room_text = "길(吉). 재료 +2"
			else:
				player_hp = maxi(player_hp - 1, 1)
				room_text = "흉(凶)... 체력 -1"
		"mahjong":
			if r < 50:
				materials += 2
				room_text = "이겼어요! 재료 +2"
			else:
				materials -= 2
				room_text = "졌어요... 재료 -2"
		"chapel":
			if c == 1:
				player_hp = mini(player_hp + 2, 5)
				room_text = "따뜻한 빛이 감싸요. 체력 %d" % player_hp
			else:
				owned["water"] = int(owned.get("water", 0)) + 1
				room_text = "제단 밑에서 성수병을 찾았어요. 성수 카드 +1"
		"gut":
			materials -= 2
			var id := _random_card("soothe")
			owned[id] = int(owned.get(id, 0)) + 1
			room_text = "무당이 「%s」을(를) 가르쳐 줬어요. 한 풀기 카드 +1" % CARDS[id]["name"]
		"fox":
			materials -= 1
			owned[event_card] = int(owned.get(event_card, 0)) + 1
			room_text = "「%s」을(를) 샀어요." % CARDS[event_card]["name"]
			if r < 30:
				first_turn_han_mod -= 1
				room_text += " 그런데 손이 서늘해져요... 저주받은 물건이었어요. 다음 싸움 첫 턴 한 토큰 -1"
		"taoist":
			var id := "talisman" if c == 1 else "rope"
			materials -= 1 if c == 1 else 2
			owned[id] = int(owned.get(id, 0)) + 1
			room_text = "%s 카드를 샀어요." % CARDS[id]["name"]
		"mountain":
			if c == 1:
				player_hp -= 2
				relics.append("방울 끈")
				room_text = "체력 -2. 유물 「방울 끈」을 얻었어요: " + RELICS["방울 끈"]
			else:
				materials = 0
				relics.append("향 주머니")
				room_text = "재료를 모두 바쳤어요. 유물 「향 주머니」를 얻었어요: " + RELICS["향 주머니"]
		"exorcist":
			var mine := []
			for k in owned:
				if int(owned[k]) > 0:
					mine.append(k)
			var old: String = mine.pick_random()
			var nw := _random_card()
			owned[old] = int(owned[old]) - 1
			if int(owned[old]) <= 0:
				owned.erase(old)
			owned[nw] = int(owned.get(nw, 0)) + 1
			_fix_deck()
			room_text = "「%s」이(가) 「%s」(으)로 바뀌었어요." % [CARDS[old]["name"], CARDS[nw]["name"]]
	_room_buttons([["지도로 돌아가기", _show_map]])

func _draw_room(f: Font) -> void:
	_draw_scroll()
	var info := "체력 %d · 한 토큰 %d · 재료 %d · 가진 카드 %d장 · 덱 최대 %d장" % [player_hp, han_tokens, materials, owned_total(), deck_max]
	if mode == "shop":
		if not discard_mode:
			_draw_place("shop")
			_draw_note(Rect2(414, 40, 800, 88))
		var x := 80.0 if discard_mode else 434.0
		draw_string(f, Vector2(x, 78), room_title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs(30), INK)
		draw_string(f, Vector2(x + 90, 76), info, HORIZONTAL_ALIGNMENT_LEFT, -1, fs(16), INK2)
		draw_string(f, Vector2(x, 110), room_text, HORIZONTAL_ALIGNMENT_LEFT, 770 if not discard_mode else 1100, fs(17), INK_RED)
		if discard_mode:
			return
		for i in shop_offer.size():
			_draw_big_card(f, shop_offer[i], Rect2(414 + i * 270, 140, 260, 264))
		return
	# 이벤트·쉼터: 그림은 왼쪽이 주인공, 글은 오른쪽 쪽지에
	_draw_place("rest" if mode == "rest" else event_id)
	_draw_note(Rect2(664, 110, 560, 230))
	_draw_dot("node_rest" if mode == "rest" else "node_event", Vector2(1176, 154))
	draw_string(f, Vector2(690, 160), room_title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs(30), INK)
	draw_multiline_string(f, Vector2(690, 214), room_text, HORIZONTAL_ALIGNMENT_LEFT, 510, fs(19), 4, INK)
	draw_string(f, Vector2(690, 322), info, HORIZONTAL_ALIGNMENT_LEFT, 520, fs(15), INK2)

func _draw_big_card(f: Font, id: String, r: Rect2) -> void:
	var c: Dictionary = CARDS[id]
	var attack: bool = c["type"] == "attack"
	var strip := _card_type_color(c)
	draw_rect(r, Color(0.99, 0.96, 0.86))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 10)), strip)
	draw_rect(r, INK, false, 2.0)
	# 그림: 위쪽 가운데, 1칸 = 화면 2칸
	var top := 16.0
	if card_bigs.has(id):
		var sz: Vector2 = card_bigs[id].get_size() * PX
		var pr := Rect2((r.position + Vector2((r.size.x - sz.x) / 2.0, 18)).round(), sz)
		draw_texture_rect(card_bigs[id], pr, false)
		draw_rect(pr.grow(1), INK, false, 2.0)
		top = 18.0 + sz.y
	draw_string(f, r.position + Vector2(14, top + 28), c["name"], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 28, 24 if phone else 22, INK)
	var cost := "행동%d 한%d" % [int(c.get("act", 1)), int(c.get("han", 1 if attack else 0))]
	var sub: String = ("공격 · " + KIND_LABEL.get(c["kind"], "") + " · " + cost) if attack else (("한 풀기 · " + c["method"] + " · 행동1") if c["type"] == "soothe" else (("동료 카드 · " if c["type"] == "ally" else "기술 · ") + cost))
	if c.has("pat") or c.has("trait"):
		sub = "귀신 능력 · " + (KIND_LABEL.get(c["kind"], "") + " · " if attack else "") + cost
	draw_string(f, r.position + Vector2(14, top + (50 if phone else 48)), sub, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 28, fs(14), strip)
	draw_multiline_string(f, r.position + Vector2(14, top + 72), c["desc"], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 28, fs(15), 3, INK)
	draw_string(f, r.position + Vector2(14, r.size.y - 10), "가진 장수: %d" % int(owned.get(id, 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, fs(14), INK2)

# ================= 보이게 하기 =================
func _float(text: String, at: Vector2, col: Color) -> void:
	floats.append({"text": text, "pos": at, "color": col, "t": 0.0})

func _fx(id: String, at: Vector2, sc := 1.0, speed := 1.0, rot := 0.0, flip := false, life := -1.0, any := false) -> void:
	if not USE_FX:
		return
	fx_list.append({"id": id, "pos": at, "t": 0.0, "sc": sc, "speed": speed, "rot": rot, "flip": flip, "life": life, "any": any})

func _fx_toward(id: String, from: Vector2, to: Vector2, sc := 1.0) -> void:
	# 오른쪽으로 나가는 효과를 목표 쪽으로 돌려서
	var a := (to - from).angle()
	if absf(a) > PI / 2.0:
		_fx(id, from, sc, 1.0, a - PI if a > 0 else a + PI, true)
	else:
		_fx(id, from, sc, 1.0, a, false)

func _fx_texture(id: String) -> Texture2D:
	if not fx_tex.has(id):
		fx_tex[id] = load("res://fx/%s.png" % id)
	return fx_tex[id]

func _fx_done(e: Dictionary) -> bool:
	var m: Dictionary = FX[e["id"]]
	if float(e["life"]) > 0.0:
		return float(e["t"]) >= float(e["life"])
	if bool(m["loop"]):
		return float(e["t"]) >= float(m["n"]) / float(m["fps"])
	return float(e["t"]) * float(m["fps"]) >= float(m["n"])

func _draw_fx_at(id: String, at: Vector2, time: float, sc: float, rot := 0.0, flip := false, alpha := 1.0) -> void:
	var m: Dictionary = FX[id]
	var n := int(m["n"])
	var fr := int(time * float(m["fps"]))
	if bool(m["loop"]):
		fr = fr % n
	elif fr >= n:
		return
	var w := float(m["w"])
	var h := float(m["h"])
	var cols := int(m["cols"])
	var src := Rect2(float(fr % cols) * w, float(floori(float(fr) / float(cols))) * h, w, h)
	var piv := Vector2(float(m["px"]), float(m["py"]))
	draw_set_transform(at, rot, Vector2(-sc if flip else sc, sc))
	draw_texture_rect_region(_fx_texture(id), Rect2(-piv, Vector2(w, h)), src, Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_fx_list(battle: bool) -> void:
	for e in fx_list:
		if battle or bool(e["any"]):
			var al := 1.0
			if e.get("fade", false):
				var tt := float(e["t"])
				var lf := float(e["life"])
				al = clampf(tt / 0.1, 0.0, 1.0) * clampf((lf - tt) / 0.35, 0.0, 1.0)
			_draw_fx_at(e["id"], e["pos"], float(e["t"]), float(e["sc"]), float(e["rot"]), bool(e["flip"]), al)

func _stain_fx() -> String:
	if not USE_FX:
		return ""
	var nm: String = g.get("name", "")
	if "우산" in nm or "항아리" in nm:
		return "rain"
	if "부채" in nm:
		return "ember"
	return ""

func _process(delta: float) -> void:
	fx_clock += delta
	if not fx_list.is_empty():
		for e in fx_list:
			e["t"] = float(e["t"]) + delta * float(e["speed"])
		fx_list = fx_list.filter(func(e): return not _fx_done(e))
		queue_redraw()
	elif mode == "map":
		queue_redraw()   # 갈 수 있는 곳이 은은하게 빛나게
	elif mode == "battle" and (blocking or reflecting or (not stains.is_empty() and _stain_fx() != "")):
		queue_redraw()
	if mode == "battle" and not phone and not card_btns.is_empty():
		var mp := get_local_mouse_position()
		var hv := -1
		if hover_card >= 0 and hover_card < hand.size() and card_rect(hover_card).has_point(mp):
			hv = hover_card
		else:
			for ci in hand.size():
				if card_rect_at(ci, CARD_Y_LOW).has_point(mp):
					hv = ci
		if hv != hover_card:
			hover_card = hv
			for ci in card_btns.size():
				if is_instance_valid(card_btns[ci]):
					card_btns[ci].position = card_rect(ci).position
			queue_redraw()
	if hold_idx >= 0 and tip_idx < 0:
		hold_time += delta
		if hold_time >= HOLD_SEC:
			tip_idx = hold_idx
			suppress_click = true
			queue_redraw()
	if atk_anim_t >= 0.0:
		atk_anim_t += delta
		if atk_anim_t > ATK_FRAME_TIME * 4.5:
			atk_anim_t = -1.0
		queue_redraw()
	if mode == "battle" and not game_over:
		queue_redraw()   # 귀신 그림이 둥둥 떠 있게
	if floats.is_empty():
		return
	for fl in floats:
		fl["t"] += delta
	floats = floats.filter(func(fl): return fl["t"] < 1.4)
	queue_redraw()

func _push_log() -> void:
	if message == "" or (not log_lines.is_empty() and log_lines[-1] == message):
		return
	log_lines.append(message)
	while log_lines.size() > 4:
		log_lines.pop_front()

func predict_text(id: String) -> String:
	var c: Dictionary = CARDS[id]
	if c["type"] in ["ally", "skill"]:
		return ""
	if c["type"] == "soothe":
		var k := known_react(c["method"])
		if k == "?":
			return "반응 ? (처음 써 봄)"
		var rr := reaction_for(id)
		return "%s · %s · 운 +%d%%" % [rr, OUTCOME_HINT[rr], chance_for(id)]
	if not CARD_BASE.has(id):
		return ""
	var mult: float = g["resist"].get(c["kind"], 1.0)
	var dmg: float = (CARD_BASE[id] + follow_bonus) * mult * (1.5 if vulnerable else 1.0)
	var word := "보통"
	if mult > 1.0:
		word = "약점"
	elif mult < 1.0:
		word = "강함"
	var warn := ""
	if g["reflect"] and c["kind"] == "원":
		warn = " · 반사! 내 체력 -1"
	return "피해 %s (%s)%s" % [str(snappedf(dmg, 0.1)), word, warn]

func _draw_tokens(f: Font, pos: Vector2, label: String, n: int, full: int, col: Color) -> void:
	draw_string(f, pos + Vector2(0, 6), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17)
	var shown := maxi(n, full)
	for i in mini(shown, 12):
		var c := pos + Vector2(110 + i * 20, 0)
		if i < n:
			draw_circle(c, 7, col)
		else:
			draw_arc(c, 7, 0, TAU, 16, col.darkened(0.4), 2.0)

func _draw_bar(pos: Vector2, w: float, ratio: float, col: Color) -> void:
	draw_rect(Rect2(pos, Vector2(w, 10)), Color(0.25, 0.25, 0.3))
	draw_rect(Rect2(pos, Vector2(w * clampf(ratio, 0.0, 1.0), 10)), col)


# ================= 전투 기록 =================
func _load_runs() -> void:
	if FileAccess.file_exists(RUNS_PATH):
		var fa := FileAccess.open(RUNS_PATH, FileAccess.READ)
		var data = JSON.parse_string(fa.get_as_text())
		if data is Array:
			runs = data

func _save_runs() -> void:
	var fa := FileAccess.open(RUNS_PATH, FileAccess.WRITE)
	fa.store_string(JSON.stringify(runs))

func _record_battle(how: String) -> void:
	var names := []
	for i in foes.size():
		names.append(_foe(i, "g")["name"])
	run["battles"].append({"ghost": " + ".join(PackedStringArray(names)), "grade": g["grade"], "end": how,
		"turns": turn - battle_turn0 + 1, "hurt": maxi(battle_hp0 - player_hp, 0), "floor": cur_floor + 1, "log": battle_log})
	# 싸움이 끝날 때마다 바로 저장 (판이 안 끝나도 남음)
	run["deck"] = deck_counts.duplicate()
	run["luck"] = luck_objects.duplicate()
	run["companions"] = companions.size()
	if not runs.has(run):
		runs.append(run)
		while runs.size() > 30:
			runs.pop_front()
	_save_runs()

func _finish_run(result: String) -> void:
	if run.get("result", "") != "":
		return
	run["result"] = result
	run["deck"] = deck_counts.duplicate()
	run["luck"] = luck_objects.duplicate()
	run["companions"] = companions.size()
	if not runs.has(run):
		runs.append(run)
	while runs.size() > 30:
		runs.pop_front()
	_save_runs()

func run_text(r: Dictionary, detail := false) -> String:
	var lines := []
	var res: String = r.get("result", "")
	lines.append("[%s] %s" % [r.get("date", ""), res if res != "" else "진행 중 (끝나지 않은 판)"])
	var bs := []
	for b in r.get("battles", []):
		bs.append("%d층 %s【%s】 %s (%d턴, 받은 피해 %d)" % [int(b["floor"]), b["ghost"], b["grade"], b["end"], int(b["turns"]), int(b["hurt"])])
	lines.append("싸움: " + (" / ".join(PackedStringArray(bs)) if bs.size() > 0 else "없음"))
	var dk := []
	var deck: Dictionary = r.get("deck", {})
	for id in deck:
		if int(deck[id]) > 0:
			dk.append("%s %d" % [CARDS[id]["name"], int(deck[id])])
	lines.append("덱: " + ", ".join(PackedStringArray(dk)))
	lines.append("운 물건: " + ", ".join(PackedStringArray(r.get("luck", []))) + "   동료 %d" % int(r.get("companions", 0)))
	var use: Dictionary = r.get("card_use", {})
	var keys := use.keys()
	keys.sort_custom(func(a, b): return int(use[a]) > int(use[b]))
	var top := []
	for k in keys.slice(0, 5):
		top.append("%s %d번" % [CARDS[k]["name"], int(use[k])])
	lines.append("많이 쓴 카드: " + ", ".join(PackedStringArray(top)))
	if detail:
		for b in r.get("battles", []):
			lines.append("")
			lines.append("== %d층 %s 턴별 기록 ==" % [int(b["floor"]), b["ghost"]])
			for l in b.get("log", []):
				lines.append("  " + str(l))
	return "\n".join(PackedStringArray(lines))

func _show_records() -> void:
	if mode != "records":
		prev_mode = mode
	mode = "records"
	_clear_ui()
	var pages := maxi(1, ceili(runs.size() / 3.0))
	rec_page = clampi(rec_page, 0, pages - 1)
	_btn("돌아가기", Vector2(1080, 40), Vector2(140, 42), _close_records)
	_btn("◀ 최근", Vector2(60, 636), Vector2(120, 42), _rec_turn.bind(-1), rec_page <= 0)
	_btn("이전 ▶", Vector2(190, 636), Vector2(120, 42), _rec_turn.bind(1), rec_page >= pages - 1)
	_btn("전부 복사하기", Vector2(330, 636), Vector2(180, 42), _copy_records, runs.is_empty())
	queue_redraw()

func _rec_turn(d: int) -> void:
	rec_page += d
	_show_records()

func _copy_records() -> void:
	var all := []
	for i in range(runs.size() - 1, -1, -1):
		all.append(run_text(runs[i], true))
	DisplayServer.clipboard_set("\n\n".join(PackedStringArray(all)))
	message = "기록을 복사했어요. Claude에게 붙여 넣어 보세요."
	queue_redraw()

func _close_records() -> void:
	mode = prev_mode
	match prev_mode:
		"map":
			_show_map()
		"result":
			_show_result()
		_:
			_build_battle_ui()

func _show_result() -> void:
	mode = "result"
	_clear_ui()
	_btn("전투 기록 보기", Vector2(440, 600), Vector2(200, 50), _show_records)
	_btn("다시 시작", Vector2(660, 600), Vector2(200, 50), _restart)
	queue_redraw()

func _draw_records(f: Font) -> void:
	draw_string(f, Vector2(60, 72), "전투 기록 (최근 판부터, 모두 %d판)" % runs.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, INK)
	if runs.is_empty():
		draw_string(f, Vector2(60, 130), "아직 끝난 판이 없어요. 우두머리를 넘거나 쓰러지면 기록돼요.", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK)
	var y := 122.0
	for n in 3:
		var i := runs.size() - 1 - (rec_page * 3 + n)
		if i < 0:
			break
		draw_rect(Rect2(50, y - 22, 1180, 164), Color(0.45, 0.3, 0.2, 0.1))
		draw_multiline_string(f, Vector2(64, y), run_text(runs[i]), HORIZONTAL_ALIGNMENT_LEFT, 1150, 16, 8, INK)
		y += 174
	if message != "" and message.begins_with("기록을"):
		draw_string(f, Vector2(560, 664), message, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK_RED)


# ================= 칸 이름 (A1 ~ I5) =================
const ROW_LETTERS := "ABCDEFGHI"

func tile_name(h: Vector2i) -> String:
	var r := h.y
	if r < -RADIUS or r > RADIUS:
		return "?"
	var q_min := maxi(-RADIUS, -r - RADIUS)
	return "%s%d" % [ROW_LETTERS[r + RADIUS], h.x - q_min + 1]

func tiles_text(list: Array) -> String:
	var names := []
	for h in list:
		names.append(tile_name(h))
	names.sort()
	return " ".join(PackedStringArray(names))


func can_move() -> bool:
	return free_move > 0 or action_tokens >= 1


# ================= 꾹 눌러서 설명 보기 =================
const HOLD_SEC := 0.4
var hold_idx := -1
var hold_time := 0.0
var tip_idx := -1
var suppress_click := false

func _on_card_input(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			hold_idx = i
			hold_time = 0.0
			tip_idx = -1
		else:
			hold_idx = -1
			if tip_idx >= 0:
				tip_idx = -1
				queue_redraw()

func card_tip(id: String) -> String:
	var c: Dictionary = CARDS[id]
	var lines := []
	lines.append(c["name"])
	if c["type"] == "skill":
		lines.append("기술 카드 · 행동 토큰 %d" % int(c["act"]))
		lines.append(c["desc"])
		return "\n".join(PackedStringArray(lines))
	if c["type"] == "ally":
		lines.append("동료 카드 (%s) · 행동 토큰 %d + 한 토큰 %d" % [c["from"], int(c["act"]), int(c["han"])])
		lines.append(c["desc"])
		return "\n".join(PackedStringArray(lines))
	if c["type"] == "attack":
		lines.append("공격 카드 · %s · 행동 토큰 1 + 한 토큰 1" % KIND_LABEL.get(c["kind"], c["kind"]))
	else:
		lines.append("한 풀기 카드 · %s · 행동 토큰 1%s" % [c["method"], " + 한 토큰 1 (+20% 켜짐)" if boost else ""])
	lines.append(c["desc"])
	if c["type"] == "soothe":
		var k := known_react(c["method"])
		if k == "?":
			lines.append("이 귀신의 반응: ? (한 번 써 보면 점사로 알게 돼요)")
		else:
			lines.append("이 귀신의 반응: %s (%s) · 운 +%d%% (결과가 한 단계 좋아질 확률)" % [k, OUTCOME_HINT[k], chance_for(id)])
		lines.append("결과: -2 크게 풀림 / -1 풀림 / 0 없음 / +2 쌓임 / +3 쌓이고 화남")
	else:
		var mult: float = g["resist"][c["kind"]]
		var word := "보통"
		if mult > 1.0:
			word = "약점 (1.5배)"
		elif mult < 1.0:
			word = "강함 (절반)"
		lines.append("이 귀신에게: %s" % word)
		if g["reflect"] and c["kind"] == "원":
			lines.append("주의: 이 귀신은 원(遠) 공격을 되돌려요 (내 체력 -1)")
	return "\n".join(PackedStringArray(lines))

func _draw_tip(f: Font) -> void:
	if tip_idx < 0 or tip_idx >= hand.size():
		return
	var text := card_tip(hand[tip_idx])
	var x := clampf(card_rect(tip_idx).position.x - 180, 20, 1280 - 520)
	var r := Rect2(x, 300 if not phone else 250, 500, 200 if not phone else 290)
	draw_rect(r, Color(0.08, 0.08, 0.12, 0.95))
	draw_rect(r, Color(0.7, 0.6, 1.0), false, 2.0)
	draw_multiline_string(f, r.position + Vector2(14, 30), text, HORIZONTAL_ALIGNMENT_LEFT, 472, fs(16), 8)


func _stain_penalty() -> void:
	if han_tokens > 0:
		han_tokens -= 1
		_float("얼룩! 한 토큰 -1", hex_to_pixel(player) + Vector2(-40, -30), Color(0.8, 0.5, 1.0))
		battle_log.append("%d턴 나: 한 얼룩을 밟아 한 토큰 -1 (%s)" % [turn, tile_name(player)])
	else:
		player_hp -= 1
		_float("얼룩! 체력 -1", hex_to_pixel(player) + Vector2(-40, -30), Color(1, 0.4, 0.6))
		_fx("hurt", hex_to_pixel(player) + Vector2(-12, 6), 1.36)
		battle_log.append("%d턴 나: 한 얼룩을 밟아 체력 -1 (%s)" % [turn, tile_name(player)])
		if player_hp <= 0:
			_lose()


# ================= 모양 그리기 =================
const GRADE_COLORS := {"念": Color(0.75, 0.75, 0.78), "縛": Color(0.85, 0.9, 1.0), "怨": Color(1.0, 0.78, 0.78), "惡": Color(0.85, 0.5, 0.5), "神": Color(1.0, 0.9, 0.5)}

# 귀신 그림 (Gemini). 이름에 들어간 말로 찾음
const GHOST_ART := [["우산", "umbrella"], ["인형", "doll"], ["부채", "fan"], ["항아리", "jar"], ["가위", "scissors"], ["거울", "mirror"], ["왼짝", "shoe_left"], ["오른짝", "shoe_right"], ["붓", "brush"], ["문서", "paper"]]
var ghost_tex_cache := {}
var minion_tex: Texture2D = null

func _ghost_tex(boss: bool) -> Texture2D:
	return _art_of(String(g["name"]), boss)

func _art_of(who: String, boss := false) -> Texture2D:
	var key := ""
	for pair in GHOST_ART:
		if pair[0] in who:
			key = pair[1]
			break
	if boss and key == "mirror":
		key = "mirror_boss"
	if key == "":
		return null
	if not ghost_tex_cache.has(key):
		var path := "res://art/ghosts/%s.png" % key
		ghost_tex_cache[key] = load(path) if ResourceLoader.exists(path) else null
	return ghost_tex_cache[key]

func _draw_ghost_shape(c: Vector2, grade: String, boss: bool) -> void:
	var gt := _ghost_tex(boss)
	if gt != null:
		# 도트 1칸 = 2px (우두머리도 같음, 크게 하려면 그림 칸수를 늘림), 둥둥 떠 있게 살짝 위아래로
		var sz := gt.get_size() * PX
		var bob := sin(fx_clock * 2.2) * 2.0
		var foot := c + Vector2(0, 14 * SIZE / 36.0 + bob)
		draw_texture_rect(gt, Rect2((foot - Vector2(sz.x / 2.0, sz.y)).round(), sz), false)
		return
	var col: Color = GRADE_COLORS.get(grade, Color(0.85, 0.85, 0.95))
	if boss:
		col = Color(1.0, 0.55, 0.55)
	var sc := (1.25 if boss else 1.0) * SIZE / 36.0
	var pts := PackedVector2Array()
	# 머리 반원
	for i in 13:
		var a := PI + PI * i / 12.0
		pts.append(c + Vector2(cos(a), sin(a)) * 15 * sc + Vector2(0, -2) * sc)
	# 물결 꼬리
	pts.append(c + Vector2(15, 10) * sc)
	pts.append(c + Vector2(9, 16) * sc)
	pts.append(c + Vector2(4, 10) * sc)
	pts.append(c + Vector2(-1, 17) * sc)
	pts.append(c + Vector2(-6, 10) * sc)
	pts.append(c + Vector2(-11, 16) * sc)
	pts.append(c + Vector2(-15, 10) * sc)
	draw_colored_polygon(pts, col)
	# 눈
	draw_circle(c + Vector2(-5, -4) * sc, 2.5 * sc, Color(0.1, 0.1, 0.15))
	draw_circle(c + Vector2(5, -4) * sc, 2.5 * sc, Color(0.1, 0.1, 0.15))

func _draw_player_shape(c: Vector2) -> void:
	# Gemini가 그린 주인공 그림이 있으면 2배로, 발끝이 칸 가운데보다 살짝 아래에 오게
	if player_atk_tex != null and atk_anim_t >= 0.0:
		var fi := mini(int(atk_anim_t / ATK_FRAME_TIME), 3)
		var fw := player_atk_tex.get_width() / 4.0
		var fh := float(player_atk_tex.get_height())
		var ka := SIZE / 36.0
		var asz := Vector2(fw, fh) * PX
		var afeet := (c + Vector2(0, 16 * ka)).round()
		var src := Rect2(fw * fi, 0, fw, fh)
		# 왼쪽을 볼 때는 발 위치를 기준으로 좌우를 뒤집어 그림
		draw_set_transform(afeet, 0.0, Vector2(-1.0 if atk_flip else 1.0, 1.0))
		draw_texture_rect_region(player_atk_tex, Rect2(Vector2(-asz.x / 2.0, -asz.y).round(), asz), src)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if player_tex != null:
		var k := SIZE / 36.0
		var sz := player_tex.get_size() * PX
		var feet := c + Vector2(0, 16 * k)
		draw_texture_rect(player_tex, Rect2((feet - Vector2(sz.x / 2.0, sz.y)).round(), sz), false)
		return
	# 몸 (도포)
	var body := PackedVector2Array([c + Vector2(-9, 14), c + Vector2(9, 14), c + Vector2(6, -2), c + Vector2(-6, -2)])
	draw_colored_polygon(body, Color(0.95, 0.85, 0.4))
	# 얼굴
	draw_circle(c + Vector2(0, -5), 6, Color(1.0, 0.88, 0.75))
	# 삿갓
	var hat := PackedVector2Array([c + Vector2(-16, -7), c + Vector2(16, -7), c + Vector2(0, -19)])
	draw_colored_polygon(hat, Color(0.55, 0.38, 0.2))
	draw_line(c + Vector2(-16, -7), c + Vector2(16, -7), Color(0.35, 0.22, 0.1), 2.0)


# ================= 카드 그리기 =================
# 세로 카드: 아래에 반쯤 숨어 있다가 마우스를 올리면 위로 올라옴
const CARD_SZ := Vector2(136, 196)
const CARD_Y_LOW := 598.0
const CARD_Y_AIM := 560.0
const CARD_Y_HOVER := 516.0
var hover_card := -1
var card_btns: Array = []

func card_rect_at(i: int, y: float) -> Rect2:
	var n := hand.size()
	var gap := 10.0
	var total := n * CARD_SZ.x + (n - 1) * gap
	var x0 := 665.0 - total / 2.0
	return Rect2(x0 + i * (CARD_SZ.x + gap), y, CARD_SZ.x, CARD_SZ.y)

func card_rect(i: int) -> Rect2:
	var y := CARD_Y_LOW
	if aim == i:
		y = CARD_Y_AIM
	if hover_card == i and not phone:
		y = CARD_Y_HOVER
	return card_rect_at(i, y)

func _paint_cards(f: Font) -> void:
	if mode != "battle":
		return
	var order := []
	for i in hand.size():
		if i != hover_card:
			order.append(i)
	if hover_card >= 0 and hover_card < hand.size():
		order.append(hover_card)   # 올라온 카드는 맨 위에
	for i in order:
		_paint_one_card(f, i)

func _paint_one_card(f: Font, i: int) -> void:
	var id: String = hand[i]
	var c: Dictionary = CARDS[id]
	var r := card_rect(i)
	var attack: bool = c["type"] == "attack"
	var frame := Color(0.95, 0.55, 0.2) if attack else (Color(0.3, 0.85, 0.65) if c["type"] == "ally" else (Color(0.45, 0.75, 1.0) if c["type"] == "skill" else Color(0.6, 0.45, 0.95)))
	var ink := Color(0.18, 0.13, 0.18)
	# 테두리와 한지 바탕
	var ftex: Texture2D = card_frames.get(c["type"], null)
	var inner := r.grow(-5)
	if ftex != null:
		draw_rect(r.grow(-6), Color(0.96, 0.91, 0.77))
		inner = r.grow(-13)
	else:
		draw_rect(r, frame.darkened(0.35))
		draw_rect(inner, Color(0.96, 0.91, 0.77))
	# 그림 칸
	var art := Rect2(inner.position + Vector2(4, 4), Vector2(inner.size.x - 8, 72 if ftex != null else 84))
	draw_rect(art, Color(0.2, 0.17, 0.22))
	if card_icons.has(id):
		var isz: Vector2 = card_icons[id].get_size() * PX
		draw_texture_rect(card_icons[id], Rect2((art.get_center() - isz / 2.0).round(), isz), false)
	else:
		draw_string(f, art.position + Vector2(0, 58), String(c["name"]).left(1), HORIZONTAL_ALIGNMENT_CENTER, art.size.x, 40, frame.lightened(0.2))
	draw_rect(art, frame.darkened(0.2), false, 2.0)
	# 이름 띠
	var nb := Rect2(inner.position.x, art.end.y + 4, inner.size.x, 22)
	draw_rect(nb, frame)
	draw_string(f, nb.position + Vector2(0, 17), c["name"], HORIZONTAL_ALIGNMENT_CENTER, nb.size.x, (18 if String(c["name"]).length() <= 5 else (15 if String(c["name"]).length() <= 6 else 13)) if phone else (15 if String(c["name"]).length() <= 6 else 13), ink)
	# 속성 / 종류 표
	var tag := ""
	var tag_col := Color(0.85, 0.8, 0.7)
	if attack and KIND_LABEL.has(c["kind"]):
		tag = KIND_LABEL[c["kind"]]
		tag_col = KIND_COLOR[c["kind"]]
	elif c["type"] == "soothe":
		var k := known_react(c["method"])
		tag = "%s %s" % [c["method"], k if k != "?" else "?"]
	elif c["type"] == "ally":
		tag = "동료"
	else:
		tag = "기술"
	var tw := f.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 12
	var tr := Rect2(nb.get_center().x - tw / 2.0, nb.end.y + 3, tw, 17)
	draw_rect(tr, tag_col)
	draw_rect(tr, ink, false, 1.0)
	draw_string(f, tr.position + Vector2(6, 13), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ink)
	# 설명
	draw_multiline_string(f, Vector2(inner.position.x + 3, tr.end.y + 14), c["desc"], HORIZONTAL_ALIGNMENT_LEFT, inner.size.x - 6, 12, 3 if ftex == null else 2, Color(0.28, 0.22, 0.2))
	if ftex != null:
		draw_texture_rect(ftex, r, false)
	# 왼쪽 위 비용 (초록 = 행동, 보라 = 한)
	var act_cost := int(c.get("act", 1))
	var han_cost := 1 if (attack or (boost and c["type"] == "soothe")) else 0
	if c.has("han"):
		han_cost = int(c["han"])
	var cc := r.position + Vector2(4, 4)
	draw_circle(cc, 15, ink)
	draw_circle(cc, 13, Color(0.35, 0.85, 0.45))
	draw_string(f, cc + Vector2(-13, 7), str(act_cost), HORIZONTAL_ALIGNMENT_CENTER, 26, 18, ink)
	if han_cost > 0:
		var hc := cc + Vector2(0, 30)
		draw_circle(hc, 15, ink)
		draw_circle(hc, 13, Color(0.72, 0.48, 1.0))
		draw_string(f, hc + Vector2(-13, 7), str(han_cost), HORIZONTAL_ALIGNMENT_CENTER, 26, 18, Color(1, 1, 1))
	if aim == i:
		draw_rect(r, Color(1, 0.8, 0.1), false, 4.0)
	if game_over or not can_afford(id):
		draw_rect(r, Color(0, 0, 0, 0.5))


# 귀신이나 잡귀를 눌렀을 때 옆에 뜨는 작은 정보 창
func _draw_info_popup(f: Font) -> void:
	if info_on == "":
		return
	var lines := []   # [글, 색, 크기]
	var at := hex_to_pixel(ghost)
	if info_on == "minion":
		if info_idx < 0 or info_idx >= minions.size():
			info_on = ""
			return
		var mm: Dictionary = minions[info_idx]
		at = hex_to_pixel(mm["pos"])
		lines.append(["잡귀 【念】", Color(0.85, 0.8, 1), 17])
		lines.append(["체력 %s / %s" % [str(snappedf(float(mm["hp"]), 0.1)), str(MINION_HP)], Color(1, 1, 1), 14])
		lines.append(["떠돌다 내 옆에 오면 닿아서 다음 턴 한 -1", Color(0.85, 0.85, 0.85), 13])
		lines.append(["잡으면 다음 턴 한 +1", Color(0.7, 1, 0.7), 13])
	else:
		lines.append(["【%s】 %s (%s)" % [g["grade"], g["name"], g["han"]], Color(1, 1, 1), 17])
		lines.append(["체력 %s / %s · 한 %d / %d" % [str(snappedf(ghost_hp, 0.1)), str(g["hp"]), han_gauge, han_max], Color(1, 1, 1), 14])
		var nn := []
		for pn in cur_pattern.split("+"):
			nn.append(PAT_NAME.get(pn, pn))
		var nxt := "쉬는 중" if cur_pattern == "rest" else " + ".join(PackedStringArray(nn))
		if angry:
			nxt += " (화남: 넓게)"
		if shrink:
			nxt += " (범위 줄어듦)"
		lines.append(["다음 공격: " + nxt, Color(1, 0.6, 0.6), 14])
		var weak := []
		var strong := []
		for k in ["원", "근", "진"]:
			var m: float = g["resist"][k]
			if m > 1.0:
				weak.append(KIND_LABEL[k])
			elif m < 1.0:
				strong.append(KIND_LABEL[k])
		lines.append(["약함: %s   강함: %s" % [", ".join(PackedStringArray(weak)) if weak.size() > 0 else "없음", ", ".join(PackedStringArray(strong)) if strong.size() > 0 else "없음"], Color(0.95, 0.9, 0.6), 14])
		var rs := []
		for m in ["달래기", "사연 묻기", "타이르기", "아이템 주기"]:
			rs.append("%s %s" % [m, known_react(m)])
		lines.append(["점사: " + " · ".join(PackedStringArray(rs)), Color(0.85, 0.8, 1), 13])
		if int(g.get("stain", 0)) > 0:
			lines.append(["지나간 자리에 한 얼룩", Color(0.8, 0.55, 1.0), 13])
		if g["reflect"]:
			lines.append(["원(遠) 공격을 되돌림 (내 체력 -1)", Color(1, 0.5, 0.5), 13])
		if bool(g.get("crack", false)):
			lines.append(["세 번 맞으면 깨져서 주변에 얼룩", Color(0.7, 0.85, 1), 13])
		if g.get("mate", false):
			lines.append(["짝에게 다가감. 붙으면 나란히 걷기 (피해 2, 떼어 놓으면 취소)" + (" (지금 붙어 있음!)" if _bonded() else ""), Color(1, 0.8, 0.55), 13])
		if g.get("ink", false):
			lines.append(["먹물을 남김. 다음 턴에 문서가 그 칸을 침", Color(0.75, 0.75, 1), 13])
		if g.get("stamp", false):
			lines.append(["먹물 칸을 침. 붓이 없으면 약해짐", Color(0.75, 0.75, 1), 13])
		if bool(g.get("cut", false)):
			lines.append(["금줄을 끊고 지나감", Color(1, 0.75, 0.5), 13])
		if rooted:
			lines.append(["묶임: 한 턴 못 움직임", Color(1, 0.9, 0.5), 13])
	var w := 300.0 if not phone else 400.0
	var h := 14.0
	for ln in lines:
		h += f.get_multiline_string_size(ln[0], HORIZONTAL_ALIGNMENT_LEFT, w - 20, fs(ln[2])).y + 4
	var pos := at + Vector2(40, -h / 2.0)
	if pos.x + w > 1270 + ox:
		pos.x = at.x - 40 - w
	pos.y = clampf(pos.y, 6, 580 - h)
	draw_rect(Rect2(pos, Vector2(w, h)), Color(0.08, 0.09, 0.12, 0.95))
	draw_rect(Rect2(pos, Vector2(w, h)), Color(0.55, 0.6, 0.75), false, 1.5)
	var yy := pos.y + 8
	for ln in lines:
		yy = _wrap(f, pos.x + 10, yy, w - 20, ln[0], fs(ln[2]), ln[1])

func _wrap(f: Font, x: float, y: float, w: float, text: String, size: int, col: Color) -> float:
	var h := f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, w, size).y
	draw_multiline_string(f, Vector2(x, y + size), text, HORIZONTAL_ALIGNMENT_LEFT, w, size, -1, col)
	return y + h + 4
