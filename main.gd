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
const OUTCOMES := [-10, -5, 0, 10, 15]
const OUTCOME_DIST := {"좋음": [50, 30, 15, 5, 0], "보통": [15, 35, 30, 15, 5], "나쁨": [5, 15, 30, 30, 20]}
const OUTCOME_HINT := {"좋음": "주로 -10~-5", "보통": "주로 -5~0", "나쁨": "주로 0~+10"}
const TALISMAN_MAX := 2
const STEP_UP := {"나쁨": "보통", "보통": "좋음", "좋음": "좋음"}
const LUCK_OBJECTS := {
	"복주머니": {"han": "all", "bonus": 10},
	"명주실 타래": {"han": "슬픔", "bonus": 20},
	"녹슨 열쇠": {"han": "억울", "bonus": 20},
	"끊어진 끈": {"han": "집착", "bonus": 20},
	"제삿밥 그릇": {"han": "분노", "bonus": 20},
}
const VERSION := "12-26 상태 이상 50"
const SAVE_PATH := "user://mugarok.json"
const RUNS_PATH := "user://runs.json"

# ---------- 카드 ----------
# type: attack / soothe, kind: 공격 속성, method: 한 풀기 방법
const BASE_CARDS := {
	"salt":     {"name": "소금", "type": "attack", "kind": "원", "desc": "사거리 2~3에 있는 귀신 하나에게 7의 피해를 입힙니다.", "short": "2~3칸 떨어진 귀신"},
	"pat":      {"name": "팥 뿌리기", "type": "attack", "kind": "원", "desc": "사거리 1~2에 있는 귀신 하나에게 3의 피해를 입힙니다. 그 귀신은 한 턴 동안 움직이지 못합니다.", "short": "2칸 안, 한 턴 못 움직이게"},
	"water":    {"name": "성수", "type": "attack", "kind": "원", "desc": "사거리 1~2에 있는 귀신 하나에게 7의 피해를 입힙니다. 귀신 둘레의 한 얼룩을 지웁니다.", "short": "2칸 안, 한 얼룩 지움"},
	"arrow":    {"name": "하마야 화살", "type": "attack", "kind": "원", "desc": "곧은 한 줄로 사거리 1~4에 있는 귀신 하나에게 7의 피해를 입힙니다.", "short": "한 줄로 4칸 안"},
	"peach":    {"name": "복숭아나무 가지", "type": "attack", "kind": "근", "desc": "사거리 1에 있는 귀신 하나에게 10의 피해를 입힙니다.", "short": "바로 옆 귀신"},
	"bell":     {"name": "방울", "type": "attack", "kind": "근", "desc": "나를 둘러싼 6칸의 모든 귀신에게 3의 피해를 입히고 밀어냅니다.", "short": "내 둘레 6칸, 밀어냄", "instant": true},
	# 방어 카드: guard 만큼 이번 턴에 맞는 피해를 줄임
	"mirror":   {"name": "팔괘 거울", "type": "guard", "guard": 5, "desc": "방어를 5 얻습니다. 이번 턴 공격을 다 막으면 귀신에게 7의 피해를 입힙니다.", "short": "다 막으면 피해 7 되돌림", "instant": true, "act": 1, "han": 1},
	"d_hat":    {"name": "고깔 쓰기", "type": "guard", "guard": 5, "desc": "방어를 5 얻습니다. 이번 턴에 받는 피해가 5 줄어듭니다.", "short": "맞는 피해 5 줄임", "instant": true, "act": 1, "han": 0},
	"d_screen": {"name": "병풍 치기", "type": "guard", "guard": 10, "desc": "방어를 10 얻습니다. 이번 턴에 받는 피해가 10 줄어듭니다.", "short": "맞는 피해 10 줄임", "instant": true, "act": 1, "han": 2},
	"d_totem":  {"name": "장승 세우기", "type": "guard", "guard": 5, "desc": "방어를 5 얻습니다. 이번 턴에는 맞아도 나에게 감정이 쌓이지 않습니다.", "short": "맞아도 감정이 안 쌓임", "instant": true, "act": 1, "han": 1},
	"d_mask":   {"name": "탈 쓰기", "type": "guard", "guard": 3, "desc": "방어를 3 얻습니다. 넋이 4 올라갑니다.", "short": "넋 +4", "instant": true, "act": 1, "han": 0},
	"silver":   {"name": "은 단검", "type": "attack", "kind": "근", "desc": "사거리 1에 있는 귀신 하나에게 3의 피해를 입힙니다. 그 귀신이 다음에 받는 피해가 1.5배가 됩니다.", "short": "바로 옆, 다음 피해 1.5배"},
	"talisman": {"name": "부적", "type": "attack", "kind": "진", "desc": "사거리 1~2의 빈칸에 붙입니다. 밟은 귀신에게 7의 피해를 입힙니다. 판에 2장까지 붙일 수 있습니다.", "short": "2칸 안, 밟으면 피해"},
	"rope":     {"name": "금줄", "type": "attack", "kind": "진", "desc": "사거리 1~2의 빈칸에 묶습니다. 3턴 동안 귀신이 지나가지 못합니다.", "short": "2칸 안, 3턴 동안 길 막기"},
	"incense":  {"name": "향로", "type": "soothe", "method": "달래기", "desc": "사거리 1~3에 있는 귀신 하나의 한을 풉니다. 슬픔 귀신이면 운이 20% 올라갑니다.", "short": "3칸 안, 슬픔에 운 +20%"},
	"lullaby":  {"name": "자장가", "type": "soothe", "method": "달래기", "desc": "사거리 1~2에 있는 귀신 하나의 한을 풉니다. 어떤 귀신이든 운이 10% 올라갑니다.", "short": "2칸 안, 운 +10%"},
	"soulbell": {"name": "넋 부르는 방울", "type": "soothe", "method": "사연 묻기", "desc": "사거리 1~2에 있는 귀신 하나의 한을 풉니다. 억울 귀신이면 이번 공격 칸이 줄어듭니다.", "short": "2칸 안, 억울을 약하게"},
	"scissors": {"name": "무녀의 가위", "type": "soothe", "method": "타이르기", "desc": "사거리 1에 있는 귀신 하나의 한을 풉니다. 집착 귀신이면 운이 20% 올라가고 한 턴 못 쫓아옵니다.", "short": "바로 옆, 집착에 운 +20%"},
	"altar":    {"name": "제물상", "type": "soothe", "method": "아이템 주기", "desc": "사거리 1~2의 귀신에게 아이템을 바쳐 한을 풉니다. 찾던 물건이면 한 -10, 분노 귀신이면 한 턴 쉽니다.", "short": "2칸 안, 아이템 바치기"},
	"breath":   {"name": "숨 고르기", "type": "skill", "desc": "이번 턴에 쓸 한 토큰을 2개 얻습니다.", "short": "한 토큰 +2", "instant": true, "act": 1, "han": 0},
	"cup":      {"name": "술잔", "type": "soothe", "method": "아이템 주기", "desc": "사거리 1~3에 있는 귀신 하나의 한을 풉니다. 한이 줄어들면 이번 턴에 쓸 한 토큰을 1개 얻습니다.", "short": "3칸 안, 되면 한 토큰 +1"},
}
# 귀신 카드: role 쌓기 / 터뜨리기 / 특수 (특수는 넋을 씀)
const GHOST_CARDS := {
	"g_flame":    {"name": "불길 부채", "role": "쌓기", "from": "불탄 부채", "type": "attack", "kind": "원", "desc": "사거리 1~2에 있는 귀신 하나에게 3의 피해를 입힙니다. 분노를 2 쌓습니다.", "short": "2칸 안, 분노 2"},
	"b_ember":    {"name": "불씨 날리기", "role": "터뜨리기", "from": "불탄 부채", "type": "attack", "kind": "원", "desc": "사거리 1~3에 있는 귀신 하나의 분노를 모두 터뜨려 화상으로 바꿉니다.", "short": "3칸 안, 분노를 화상으로"},
	"s_firewind": {"name": "불바람", "role": "특수", "from": "불탄 부채", "type": "attack", "kind": "원", "desc": "사거리 1~2에 있는 귀신 하나를 2칸 밀어냅니다. 지나간 칸에 남은 불은 밟으면 3의 피해를 입힙니다.", "short": "2칸 밀고 지나간 칸에 불", "act": 1, "han": 0, "mind": 6},
	"s_ash":      {"name": "잿더미", "role": "특수", "from": "불탄 부채", "type": "attack", "kind": "원", "desc": "사거리 1~2에 있는 귀신 하나에게 10의 피해를 입힙니다. 화상이 있으면 16의 피해를 입힙니다.", "short": "2칸 안, 화상이면 16", "act": 1, "han": 0, "mind": 8},
	"a_rust":     {"name": "녹슨 날", "role": "쌓기", "from": "녹슨 가위", "type": "attack", "kind": "근", "desc": "사거리 1에 있는 귀신 하나에게 6의 피해를 입힙니다. 분노를 1 쌓습니다.", "short": "바로 옆, 분노 1"},
	"g_fork":     {"name": "두 갈래", "role": "쌓기", "from": "녹슨 가위", "type": "attack", "kind": "원", "desc": "나를 사이에 둔 두 줄로 3칸씩, 모든 귀신에게 6의 피해를 입힙니다. 분노를 1 쌓습니다.", "short": "두 줄 3칸씩, 분노 1"},
	"b_snip":     {"name": "싹뚝", "role": "터뜨리기", "from": "녹슨 가위", "type": "attack", "kind": "근", "desc": "사거리 1에 있는 귀신 하나에게 3의 피해를 입힙니다. 분노를 모두 터뜨려 화상으로 바꿉니다.", "short": "바로 옆, 분노를 화상으로"},
	"s_finish":   {"name": "마저 자르기", "role": "특수", "from": "녹슨 가위", "type": "attack", "kind": "근", "desc": "사거리 1에 있는 귀신 하나에게 10의 피해를 입힙니다. 체력이 절반 아래면 16의 피해를 입힙니다.", "short": "바로 옆, 체력 절반 아래 16", "act": 1, "han": 0, "mind": 8},
	"s_cutoff":   {"name": "잘라 내기", "role": "특수", "from": "녹슨 가위", "type": "skill", "desc": "사거리 1~3에 있는 귀신 하나가 이번 턴에 치는 칸을 절반으로 줄입니다.", "short": "3칸 안, 치는 칸 절반", "act": 1, "han": 0, "mind": 6},
	"g_rain":     {"name": "빗방울", "role": "쌓기", "from": "찢어진 우산", "type": "attack", "kind": "원", "desc": "사거리 1~2에 있는 귀신 하나에게 3의 피해를 두 번 입힙니다. 슬픔을 2 쌓습니다.", "short": "2칸 안, 슬픔 2"},
	"b_umbrella": {"name": "우산 펼치기", "role": "터뜨리기", "from": "찢어진 우산", "type": "skill", "desc": "나를 둘러싼 6칸의 모든 귀신을 1칸 밀어냅니다. 슬픔을 모두 터뜨려 눈물로 바꿉니다.", "short": "내 둘레, 슬픔을 눈물로", "instant": true, "act": 1, "han": 1},
	"s_shower":   {"name": "소나기", "role": "특수", "from": "찢어진 우산", "type": "attack", "kind": "원", "desc": "사거리 1~3에 있는 귀신 하나에게 3의 피해를 세 번 입힙니다.", "short": "3칸 안, 세 번 때림", "act": 1, "han": 0, "mind": 8},
	"s_cover":    {"name": "비 가리기", "role": "특수", "from": "찢어진 우산", "type": "guard", "guard": 10, "desc": "방어를 10 얻습니다. 이번 턴에 받는 피해가 10 줄어듭니다.", "short": "맞는 피해 10 줄임", "instant": true, "act": 1, "han": 0, "mind": 6},
	"a_leak":     {"name": "새는 물", "role": "쌓기", "from": "금 간 항아리", "type": "attack", "kind": "진", "desc": "사거리 1~2의 빈칸에 물웅덩이를 만듭니다. 밟은 귀신에게 3의 피해를 입히고 슬픔을 2 쌓습니다.", "short": "2칸 안, 밟으면 슬픔 2"},
	"b_pour":     {"name": "물동이 쏟기", "role": "터뜨리기", "from": "금 간 항아리", "type": "attack", "kind": "진", "desc": "한 줄로 사거리 1~3에 있는 모든 귀신에게 3의 피해를 입힙니다. 슬픔을 모두 터뜨려 눈물로 바꿉니다.", "short": "한 줄 3칸, 슬픔을 눈물로"},
	"s_clear":    {"name": "맑은 물", "role": "특수", "from": "금 간 항아리", "type": "skill", "desc": "나에게 쌓인 감정을 모두 없앱니다.", "short": "내 감정을 모두 없앰", "instant": true, "act": 1, "han": 0, "mind": 6},
	"s_fill":     {"name": "가득 채우기", "role": "특수", "from": "금 간 항아리", "type": "skill", "desc": "다음에 쓰는 공격 카드의 피해가 2배가 됩니다.", "short": "다음 공격 피해 2배", "instant": true, "act": 1, "han": 0, "mind": 8},
	"a_thread":   {"name": "실 감기", "role": "쌓기", "from": "버려진 인형", "type": "attack", "kind": "원", "desc": "사거리 1~3에 있는 귀신 하나에게 3의 피해를 입힙니다. 집착을 2 쌓습니다.", "short": "3칸 안, 집착 2"},
	"b_knot":     {"name": "매듭 조이기", "role": "터뜨리기", "from": "버려진 인형", "type": "attack", "kind": "진", "desc": "사거리 1~3에 있는 귀신 하나를 1칸 끌어옵니다. 집착을 모두 터뜨려 얽힘으로 바꿉니다.", "short": "3칸 안, 집착을 얽힘으로"},
	"s_swap":     {"name": "바꿔치기", "role": "특수", "from": "버려진 인형", "type": "skill", "desc": "사거리 1~4에 있는 귀신 하나와 자리를 바꿉니다. 귀신이 자기가 칠 칸에 서면 7의 피해를 입습니다.", "short": "4칸 안, 자리 바꾸기", "act": 1, "han": 0, "mind": 6},
	"s_play":     {"name": "같이 놀자", "role": "특수", "from": "버려진 인형", "type": "attack", "kind": "진", "desc": "사거리 1~4에 있는 귀신 하나를 내 바로 옆까지 끌어옵니다. 끌려온 칸마다 3의 피해를 입힙니다.", "short": "4칸 안, 옆까지 끌어옴", "act": 1, "han": 0, "mind": 8},
	"g_star":     {"name": "별 찌르기", "role": "쌓기", "from": "깨진 거울", "type": "attack", "kind": "원", "desc": "사거리 2에 있는 귀신 하나에게 7의 피해를 입힙니다. 억울을 1 쌓습니다.", "short": "딱 2칸, 억울 1"},
	"g_far":      {"name": "바깥 고리", "role": "쌓기", "from": "깨진 거울", "type": "attack", "kind": "진", "desc": "사거리 2에 있는 귀신 하나에게 3의 피해를 입히고 1칸 밀어냅니다. 억울을 2 쌓습니다.", "short": "딱 2칸, 밀고 억울 2"},
	"b_mirror":   {"name": "거울 깨기", "role": "터뜨리기", "from": "깨진 거울", "type": "attack", "kind": "원", "desc": "사거리 1~3에 있는 귀신 하나에게 3의 피해를 입힙니다. 억울을 모두 터뜨려 업보로 바꿉니다.", "short": "3칸 안, 억울을 업보로"},
	"g_reflect":  {"name": "되비추기", "role": "특수", "from": "깨진 거울", "type": "skill", "desc": "이번 턴에 내가 맞으면, 때린 귀신에게 10의 피해를 입힙니다.", "short": "맞으면 피해 10 돌려줌", "instant": true, "act": 1, "han": 0, "mind": 8},
	"s_look":     {"name": "비춰 보기", "role": "특수", "from": "깨진 거울", "type": "skill", "desc": "이 귀신에게 잘 통하는 한 풀기 방법을 하나 알려 줍니다.", "short": "한 풀기 반응 하나 알기", "instant": true, "act": 1, "han": 0, "mind": 6},
}
const GHOST_CARD_ORDER := ["g_flame", "b_ember", "s_firewind", "s_ash", "a_rust", "g_fork", "b_snip", "s_finish", "s_cutoff", "g_rain", "b_umbrella", "s_shower", "s_cover",
	"a_leak", "b_pour", "s_clear", "s_fill", "a_thread", "b_knot", "s_swap", "s_play", "g_star", "g_far", "b_mirror", "g_reflect", "s_look"]
# 예전 기록에만 남아 있는 카드 이름
const OLD_CARDS := {"c_doll": "대신 맞기", "c_umbrella": "빗물 받기", "c_mirror": "비춰 보기", "c_fan": "부채질", "g_sweep": "주변 휩쓸기", "g_thrust": "찌르기",
	"g_follow": "따라붙기", "g_stain": "얼룩 심기", "g_quick": "잰걸음", "g_charge": "기 모으기", "g_brush": "쓸어내기"}
const KIND_LABEL := {"원": "원(遠)", "근": "근(近)", "진": "진(陣)"}
const KIND_COLOR := {"원": Color(0.45, 0.8, 1.0), "근": Color(1.0, 0.6, 0.3), "진": Color(0.95, 0.82, 0.3)}
const PAT_NAME := {"ring": "주변", "line": "한 줄", "double": "두 줄", "chase": "추적", "fan": "부채꼴", "drop": "빗방울", "star": "별", "far": "바깥 고리", "charge": "모으기", "blast": "터뜨리기", "sweep": "쓸기", "rest": "쉼", "stamp": "먹물", "march": "나란히 걷기!"}
var CARDS := {}
const CARD_ORDER := ["salt", "pat", "water", "arrow", "peach", "bell", "silver", "talisman", "rope",
	"incense", "lullaby", "soulbell", "scissors", "altar", "cup", "breath",
	"d_hat", "d_screen", "d_totem", "d_mask", "mirror"]

# ---------- 귀신 ----------
const GHOSTS := [
	{"name": "찢어진 우산", "grade": "縛", "han": "슬픔", "hp": 50.0, "han_max": 35,
	 "resist": {"원": 1.25, "근": 1.0, "진": 0.75},
	 "patterns": ["ring", "line", "chase", "drop"], "speed": 1, "stain": 4, "reflect": false,
	 "react": {"달래기": "좋음", "사연 묻기": "보통", "타이르기": "나쁨", "아이템 주기": "보통"}, "item": "실과 바늘",
	 "hint": "...비가 그치질 않아... 아무도 날 다시 펴 주지 않아..."},
	{"name": "버려진 인형", "grade": "縛", "han": "집착", "hp": 50.0, "han_max": 35,
	 "resist": {"원": 1.0, "근": 0.75, "진": 1.25},
	 "patterns": ["ring", "chase", "line"], "speed": 2, "keep": 1, "reflect": false,
	 "react": {"달래기": "나쁨", "사연 묻기": "보통", "타이르기": "좋음", "아이템 주기": "보통"}, "item": "새 옷",
	 "hint": "...안 놓을 거야... 넌 계속 나랑 놀아야 해... 이 옷은 너무 더러워..."},
	{"name": "깨진 거울", "grade": "怨", "han": "억울", "hp": 70.0, "han_max": 50,
	 "resist": {"원": 0.75, "근": 1.25, "진": 1.0},
	 "patterns": ["double", "chase", "ring", "line", "star", "far"], "speed": 1, "reflect": true,
	 "react": {"달래기": "보통", "사연 묻기": "좋음", "타이르기": "나쁨", "아이템 주기": "나쁨"}, "item": "천 조각",
	 "hint": "...내가 깬 게 아니야... 아무도 내 말을 안 들어... 금이 간 얼굴을 가리고 싶어..."},
	{"name": "불탄 부채", "grade": "縛", "han": "분노", "hp": 50.0, "han_max": 35,
	 "resist": {"원": 1.0, "근": 0.75, "진": 1.25},
	 "patterns": ["fan", "ring", "line"], "speed": 1, "reflect": false, "stain": 2,
	 "react": {"달래기": "나쁨", "사연 묻기": "나쁨", "타이르기": "보통", "아이템 주기": "좋음"}, "item": "한지",
	 "hint": "...다 타 버려라... 시원한 바람 같은 건 이제 없어... 찢긴 종이라도 다시 붙일 수 있다면..."},
	{"name": "금 간 항아리", "grade": "縛", "han": "슬픔", "hp": 50.0, "han_max": 35,
	 "resist": {"원": 1.0, "근": 1.25, "진": 0.75},
	 "patterns": ["ring", "charge", "drop"], "speed": 1, "reflect": false, "crack": true,
	 "react": {"달래기": "좋음", "사연 묻기": "보통", "타이르기": "나쁨", "아이템 주기": "보통"}, "item": "맑은 물",
	 "hint": "...눈물이 자꾸 새어 나가... 아무리 담아도 채워지지 않아... 맑은 물이라도 한 번 담아 봤으면..."},
	{"name": "녹슨 가위", "grade": "怨", "han": "분노", "hp": 70.0, "han_max": 50,
	 "resist": {"원": 1.0, "근": 0.75, "진": 1.25},
	 "patterns": ["sweep", "line", "double", "chase", "charge"], "speed": 1, "reflect": false, "cut": true,
	 "react": {"달래기": "나쁨", "사연 묻기": "보통", "타이르기": "좋음", "아이템 주기": "보통"}, "item": "숫돌",
	 "hint": "...다 잘라 버릴 거야... 아무도 날 쓰지 않아... 녹만 슬어 가... 날만 다시 세울 수 있다면..."},
	# --- 둘이 같이 다니는 귀신 (PAIRS). 체력·한은 PAIR_RATE 만큼 줄어서 나옴 ---
	# 짚신: 서로에게 다가가고, 붙으면 공격 칸이 늘어남. 한쪽의 한을 풀면 다른 쪽도 한이 줄어듦
	{"name": "짚신 왼짝", "grade": "縛", "han": "집착", "hp": 50.0, "han_max": 35,
	 "resist": {"원": 1.25, "근": 1.0, "진": 0.75},
	 "patterns": ["ring", "line", "drop"], "speed": 2, "reflect": false, "mate": true,
	 "react": {"달래기": "보통", "사연 묻기": "나쁨", "타이르기": "좋음", "아이템 주기": "보통"}, "item": "볏짚",
	 "hint": "...내 짝은 어디 있어... 혼자서는 걸을 수가 없어... 밑이 다 해졌어, 볏짚이라도 덧대면..."},
	{"name": "짚신 오른짝", "grade": "縛", "han": "집착", "hp": 50.0, "han_max": 35,
	 "resist": {"원": 0.75, "근": 1.25, "진": 1.0},
	 "patterns": ["ring", "drop", "line"], "speed": 2, "reflect": false, "mate": true,
	 "react": {"달래기": "보통", "사연 묻기": "좋음", "타이르기": "보통", "아이템 주기": "나쁨"}, "item": "새끼줄",
	 "hint": "...왼짝아, 거기 있니... 끈이 끊어져서 못 가겠어... 다시 묶을 줄만 있으면..."},
	# 붓과 문서: 붓이 먹물을 남기고, 문서가 다음 턴에 그 칸을 침
	{"name": "거짓을 쓴 붓", "grade": "縛", "han": "억울", "hp": 50.0, "han_max": 35,
	 "resist": {"원": 1.0, "근": 1.25, "진": 0.75},
	 "patterns": ["line", "ring", "drop"], "speed": 1, "reflect": false, "ink": true,
	 "react": {"달래기": "나쁨", "사연 묻기": "좋음", "타이르기": "보통", "아이템 주기": "보통"}, "item": "벼루",
	 "hint": "...내가 쓰고 싶어서 쓴 게 아니야... 시키는 대로 적었을 뿐인데... 먹을 새로 갈아 바르게 쓰고 싶어..."},
	{"name": "구겨진 문서", "grade": "縛", "han": "억울", "hp": 50.0, "han_max": 35,
	 "resist": {"원": 0.75, "근": 1.0, "진": 1.25},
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
var deck_counts := {"salt": 1, "peach": 2, "talisman": 1, "d_hat": 2, "incense": 1, "soulbell": 1, "scissors": 1, "altar": 1}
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
var player_hp := HP_MAX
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
var calm_han := 0                    # 명상으로 받은 한 (그 싸움에서 쓸 때까지 남음)
var items: Array = []             # 가진 물건 (제물상에 올림). 다음 싸움에도 갖고 있음
var things := {}                 # 싸움판에 놓인 물건: 칸 -> 이름
var item_pick := 0
var luck_objects: Array = ["복주머니"]
var boost := false
var angry := false
var shrink := false
var rooted := false
var resting := false
var reflecting := false
var vulnerable := false
var guard := 0                   # 방어: 이번 턴에 맞는 피해를 이만큼 줄임
var no_emo := false              # 장승: 이번 턴 감정이 안 쌓임
var free_move := 1               # 매 턴 공짜 이동 1칸
var was_in_danger := false       # 턴 시작 때 붉은 칸에 서 있었는지
var grappling := false          # 이번 턴 근 카드를 씀 (닿음 피해 없음)
var mugarok := {}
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
var battle_hp0 := HP_MAX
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
var log_open := false            # 기록 보기를 눌러 펼쳤는지
var hover_hex := Vector2i(99, 99)
const CARD_BASE := {"salt": 7.0, "pat": 3.0, "water": 7.0, "arrow": 7.0, "peach": 10.0, "silver": 3.0, "talisman": 7.0,
	"g_flame": 3.0, "s_ash": 10.0, "a_rust": 6.0, "g_fork": 6.0, "b_snip": 3.0, "s_finish": 10.0, "g_rain": 6.0, "s_shower": 9.0, "b_pour": 3.0, "a_thread": 3.0,
	"g_star": 7.0, "g_far": 3.0, "b_mirror": 3.0}
# 공격마다 어디를 어떻게 치는지
const PATTERN_TEXT := {"ring": "귀신을 둘러싼 6칸을 침", "line": "귀신 앞에서 나를 향해 곧게 3칸을 침", "double": "나를 향해 3칸, 그 반대쪽으로도 3칸을 침",
	"chase": "나와 내 둘레 6칸을 노림. 1칸 도망가면 따라와서 그 칸만 침. 2칸 도망가면 안 맞음", "fan": "나를 향해 부채처럼 퍼지는 6칸을 침", "drop": "내가 있는 칸과 그 옆 2칸을 침",
	"star": "귀신한테서 여섯 방향으로 딱 2칸 떨어진 칸을 침. 귀신 바로 옆은 안 맞음", "far": "귀신한테서 딱 2칸 떨어진 칸 가운데 나와 가까운 6칸을 침. 귀신 바로 옆은 안 맞음",
	"charge": "이번 턴은 안 치고 힘을 모음. 노란 칸이 다음 턴에 모두 터짐", "blast": "지난 턴에 힘을 모은 칸이 모두 터짐. 맞으면 나한테 쌓인 감정도 같이 터짐",
	"sweep": "긴 한 줄을 침. 3턴 동안 그 줄이 한 칸씩 옆으로 움직임", "stamp": "붓이 먹물을 남긴 칸을 침. 맞으면 나한테 쌓인 감정도 같이 터짐",
	"march": "두 귀신이 나란히 걸으며 2칸 넓이의 길을 침. 둘을 떼어 놓거나 묶으면 안 함. 맞으면 나한테 쌓인 감정도 같이 터짐", "rest": "이번 턴은 공격하지 않음"}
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
const MINION_HP := 10.0
var charge_ready := false         # 다음 공격 2배
var ghost_skill := 1              # 0 서툼, 1 보통, 2 잘함 (안 보임)
var pat_hist := {}                # 공격 번호 -> 고른 패턴 (무작위, 같은 턴 다시 짜도 그대로)
var counter := false             # 되비추기
var reward_opts: Array = []      # 한 풀기 보상 카드 3장
var reward_queue: Array = []     # 아직 안 고른 보상 {opts, from} (귀신 둘을 다 풀면 두 번 고름)
var reward_from := ""

# 귀신 여러 마리: 아래 이름의 변수들은 "지금 고른 귀신"의 것이고, 나머지 귀신 것은 foes 에 넣어 둠
const FOE_VARS := ["g", "ghost", "ghost_hp", "han_gauge", "han_max", "danger", "pending_blast", "charge_warn",
	"sweep_left", "sweep_t", "sweep_base", "sweep_ai", "sweep_si", "sweep_next", "plan_start", "plan_snap",
	"crack_hits", "pat_hist", "pattern", "cur_pattern", "last_step", "chase_on", "chase_followed", "chase_center",
	"angry", "shrink", "rooted", "resting", "vulnerable", "fan_from", "fan_dir", "ghost_skill", "foe_end",
	"emo", "st", "tangled", "swapped", "no_follow", "blast_now", "big_t"]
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
const MARCH_DMG := 10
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
	# 본문 글꼴에 없는 한자와 기호 (웹에는 대신 쓸 글꼴이 없어서 네모로 깨짐)
	var kf: Font = KFONT
	kf.fallbacks = [load("res://HanjaFont.otf")]
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # 픽셀 그림이 번지지 않게
	texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR   # 바닥 그림을 이음매 없이 이어 붙이기
	if ResourceLoader.exists("res://art/player.png"):
		player_tex = load("res://art/player.png")
	if ResourceLoader.exists("res://art/player_attack.png"):
		player_atk_tex = load("res://art/player_attack.png")
	for fk in ["attack", "soothe", "guard", "skill"]:
		var fp := "res://art/cards/frame_%s.png" % (fk if fk != "guard" else "ally")
		if ResourceLoader.exists(fp):
			card_frames[fk] = load(fp)
	for mk in ["mark_danger", "mark_charge", "mark_chase", "mark_arrow", "mark_move", "mark_ink", "item_stain", "item_talisman", "item_rope", "item_fire", "item_water"] + THING_ART.values().map(func(a): return "thing_" + a):
		var mp := "res://art/marks/%s.png" % mk
		if ResourceLoader.exists(mp):
			marks[mk] = load(mp)
	for cid in CARD_ORDER + GHOST_CARD_ORDER:
		var ip := "res://art/cards/%s.png" % cid
		if ResourceLoader.exists(ip):
			card_icons[cid] = load(ip)
		var bp := "res://art/cards/%s_big.png" % cid
		if ResourceLoader.exists(bp):
			card_bigs[cid] = load(bp)
	CARDS = BASE_CARDS.duplicate(true)
	for ok in OLD_CARDS:
		CARDS[ok] = {"name": OLD_CARDS[ok], "type": "skill", "desc": ""}
	CARDS.merge(GHOST_CARDS.duplicate(true))
	for q in range(-RADIUS, RADIUS + 1):
		for r in range(max(-RADIUS, -q - RADIUS), min(RADIUS, -q + RADIUS) + 1):
			cells.append(Vector2i(q, r))
	all_cells = cells.duplicate()
	for ob in OBSTACLE_SHAPE.keys():
		var op := "res://art/obstacles/%s.png" % ob
		if ResourceLoader.exists(op):
			obstacle_tex[ob] = load(op)
	_load_mugarok()
	ui = Control.new()
	add_child(ui)
	help_node = Node2D.new()
	help_node.z_index = 50
	help_node.draw.connect(_draw_help)
	add_child(help_node)
	phone = _check_phone()
	if phone:
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		get_window().size_changed.connect(_fit)
		_fit.call_deferred()
	_load_runs()
	run = {"date": Time.get_datetime_string_from_system(false, true), "result": "", "battles": [], "card_use": {}}
	items = _some_things(2)
	if not _load_game():
		_make_map()
	_show_map()

# ================= 폰 가로 화면 =================
# 폰이면 화면을 옆으로 끝까지 쓰고(남는 폭은 양옆 판에 줌), 글씨와 단추를 키움. 도트 크기는 그대로
var phone := false
var ox := 0.0                     # 1280 바깥으로 남는 왼쪽·오른쪽 폭
var tall := false                 # 폰을 세워 들고 있음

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

const FOE_TRAIT_PHONE := 24.0
func fs(n: int) -> int:
	return n if not phone or n >= 26 else roundi(n * 1.25)

func _go_wide() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("(function(){var e=document.documentElement;if(document.fullscreenElement){document.exitFullscreen();return;}if(e.requestFullscreen){e.requestFullscreen().then(function(){try{screen.orientation.lock('landscape').catch(function(){});}catch(x){}}).catch(function(){});}})()", true)

func _can_go_wide() -> bool:
	return phone and OS.has_feature("web") and bool(JavaScriptBridge.eval("!!document.fullscreenEnabled", true))

func _restart() -> void:
	_clear_game()
	get_tree().reload_current_scene()

# ================= 이어 하기 (지도에 있을 때마다 저장) =================
const GAME_PATH := "user://game.save"
const GAME_VARS := ["deck_counts", "owned", "deck_max", "map_nodes", "map_path", "cur_floor", "cur_node", "turn", "player_hp", "action_max",
	"relics", "first_turn_han_mod", "luck_objects", "materials", "empty_jars", "shards", "jars", "items", "run"]
var new_ask := false             # 「처음부터」를 한 번 누름

func _save_game() -> void:
	var d := {}
	for k in GAME_VARS:
		d[k] = get(k)
	var fa := FileAccess.open(GAME_PATH, FileAccess.WRITE)
	if fa != null:
		fa.store_string(var_to_str(d))

func _clear_game() -> void:
	if FileAccess.file_exists(GAME_PATH):
		DirAccess.remove_absolute(GAME_PATH)

func _load_game() -> bool:
	if not FileAccess.file_exists(GAME_PATH):
		return false
	var d = str_to_var(FileAccess.get_file_as_string(GAME_PATH))
	if not (d is Dictionary) or not (d.get("map_nodes") is Array) or d["map_nodes"].size() != FLOORS:
		return false
	for k in GAME_VARS:
		# 업데이트로 새로 생긴 값은 처음 값 그대로 둠
		if d.has(k) and typeof(d[k]) == typeof(get(k)):
			set(k, d[k])
	# 업데이트로 없어진 카드는 뺌
	for dk in [owned, deck_counts]:
		for id in dk.keys():
			if not (CARDS.has(id) and not OLD_CARDS.has(id)):
				dk.erase(id)
	# 지난 판 기록에 있는 이번 판을 지금 것으로 바꿈
	for i in range(runs.size() - 1, -1, -1):
		if runs[i].get("date", "") == run.get("date", "-") and runs[i].get("result", "") == "":
			runs.remove_at(i)
	if not run["battles"].is_empty():
		runs.append(run)
	return true

func _ask_new() -> void:
	if new_ask:
		_restart()
		return
	new_ask = true
	_show_map()

# 폰에서 싸울 때 왼쪽·오른쪽 정보 (큰 글씨)
func _draw_phone_battle(f: Font, sel: int, aim_id: String) -> void:
	# 왼쪽 위: 층과 넋 (누르면 나한테 걸린 것)
	var x := 14.0 - ox
	var w := 306.0 + ox
	_draw_panel(Rect2(4 - ox, 4, 314 + ox, 104))
	draw_string(f, Vector2(24 - ox, 46), "턴 %d · 지도 %d/%d층" % [turn, cur_floor + 1, FLOORS], HORIZONTAL_ALIGNMENT_LEFT, 280 + ox, 25)
	_draw_mind(f, 24 - ox, 68, 278 + ox)
	_draw_orbs(f)
	_draw_life_bars(f, sel)
	if aim_id != "":
		# 고른 카드 설명
		var c: Dictionary = CARDS[aim_id]
		var r := Rect2(x - 8, 174, w, 348)
		draw_rect(r.grow(2), INK2)
		draw_rect(r, Color(0.95, 0.89, 0.73))
		draw_rect(Rect2(r.position, Vector2(r.size.x, 10)), _card_type_color(c))
		var yy := 192.0
		yy = _wrap(f, r.position.x + 14, yy, r.size.x - 28, c["name"], 26, INK)
		yy = _wrap(f, r.position.x + 14, yy, r.size.x - 28, c["desc"], _fit_size(f, c["desc"], r.size.x - 28, 130.0, 21), INK)
		if c["type"] in ["attack", "soothe"] and predict_text(aim_id) != "":
			yy = _wrap(f, r.position.x + 14, yy + 2, r.size.x - 28, predict_text(aim_id), 19, _card_type_color(c))
		if note_scene != aim_id:
			_wrap(f, r.position.x + 14, yy + 2, r.size.x - 28, "카드를 한 번 더 누르면 써요" if c.get("instant", false) else "색칠된 칸을 눌러요", 19, INK_RED)
		if note_scene == aim_id:
			_scene(self, f, aim_id, Rect2(r.position.x + 10, r.end.y - 128, r.size.x - 20, 120), cv_t0)
	else:
		var nr := Rect2(6 - ox, 174, 310 + ox, 348)
		draw_rect(nr, INK2)
		draw_rect(nr.grow(-2), Color(0.95, 0.89, 0.73))
		draw_rect(nr.grow(-6), Color(INK2, 0.35), false, 2.0)
		var my := _wrap(f, nr.position.x + 16, 190, nr.size.x - 32, message, 21, INK)
		_wrap(f, nr.position.x + 16, my + 8, nr.size.x - 32, _who() + ": \"" + g["hint"] + "\"", 19, INK2)
	# 오른쪽 위: 귀신 이름과 약점 (누르면 귀신 설명)
	_draw_panel(_name_panel())
	for fi in foes.size():
		_draw_foe_name(f, fi, fi == sel)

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
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	plank_boxes[tint] = sb
	return sb

# 싸움 화면 옆 옻칠 나무판: 귀퉁이 쇠 장식은 그대로 두고 가운데만 이어 붙임
var panel_box: StyleBoxTexture = null
func _ready_panel() -> void:
	var t := _mtex("panel")
	if t == null or panel_box != null:
		return
	var img := t.get_image()
	img.resize(int(img.get_width() * PX), int(img.get_height() * PX), Image.INTERPOLATE_NEAREST)
	panel_box = StyleBoxTexture.new()
	panel_box.texture = ImageTexture.create_from_image(img)
	panel_box.set_texture_margin_all(20)
	panel_box.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	panel_box.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE

func _draw_panel(r: Rect2) -> void:
	_ready_panel()
	if panel_box == null:
		draw_rect(r, Color(0.14, 0.1, 0.11))
		return
	draw_style_box(panel_box, r)

# 싸움 화면 왼쪽의 한지 쪽지
const TOP_R := Rect2(4, 6, 314, 116)
const NOTE_R := Rect2(6, 128, 310, 270)
func _draw_talk(f: Font) -> void:
	draw_rect(NOTE_R, INK2)
	draw_rect(NOTE_R.grow(-2), Color(0.95, 0.89, 0.73))
	draw_rect(NOTE_R.grow(-6), Color(INK2, 0.35), false, 2.0)
	var x := NOTE_R.position.x + 16
	var w := NOTE_R.size.x - 32
	var y := NOTE_R.position.y + 30
	if aim >= 0 and aim < hand.size():   # 고른 카드: 능력과 때리는 모습
		var id: String = hand[aim]
		y = _wrap(f, x, NOTE_R.position.y + 10, w, CARDS[id]["name"], 19, INK_RED)
		y = _wrap(f, x, y - 4, w, CARDS[id]["desc"], _fit_size(f, CARDS[id]["desc"], w, 88.0, 15), INK)
		if CARDS[id]["type"] in ["attack", "soothe"] and predict_text(id) != "":
			y = _wrap(f, x, y - 2, w, predict_text(id), 14, _card_type_color(CARDS[id]))
		if note_scene != id:
			_wrap(f, x, y - 2, w, "카드를 한 번 더 누르면 써요" if CARDS[id].get("instant", false) else "색칠된 칸을 클릭하면 써요", 14, INK_RED)
		if note_scene == id:
			_scene(self, f, id, Rect2(NOTE_R.position.x + 10, NOTE_R.end.y - 122, NOTE_R.size.x - 20, 112), cv_t0)
		return
	if log_open:
		draw_string(f, Vector2(x, y), "지나간 일", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, INK_RED)
		y += 26
		for i in log_lines.size():
			var ln := "· " + String(log_lines[i])
			draw_multiline_string(f, Vector2(x, y), ln, HORIZONTAL_ALIGNMENT_LEFT, w, 14, 2, INK if i == log_lines.size() - 1 else INK2)
			y += 52 if f.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > w else 31
		return
	y = _wrap(f, x, y, w, message, 17, INK)
	_wrap(f, x, y + 10, w, _who() + ": \"" + g["hint"] + "\"", 15, INK2)

func _on_log() -> void:
	log_open = not log_open
	_build_battle_ui()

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
	# 큰 구름은 산등성이 아래가 잘려 있어서 산 뒤에 있는 것처럼 보임. 폰은 아직 예전 구름
	var cl := ["cloud_back", Vector2(24, 32), 0.32] 
	for part in [cl, ["land_far", Vector2(24, 32), 0.3], ["land_near", Vector2(24, 32), 0.42]]:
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
# 왼쪽: 가진 카드(누르면 덱에 넣기), 오른쪽: 내 덱(누르면 빼기). 휠이나 손가락으로 위아래로 넘김
const DECK_COLS := 3
const DECK_STEP := Vector2(186, 214)
var deck_kind := "attack"   # attack(기술도 함께) / soothe / guard
var deck_scroll := [0.0, 0.0]
var deck_views: Array = []
var deck_press := Vector2(-1, -1)
var deck_drag := false
var deck_note := ""

func _show_deck_screen() -> void:
	mode = "deck"
	_clear_ui()
	var tabs := [["attack", "공격 카드"], ["soothe", "한 풀기 카드"], ["guard", "방어 카드"]]
	for ti in tabs.size():
		var on: bool = deck_kind == tabs[ti][0]
		var tb := _btn(tabs[ti][1], Vector2(56 + ti * 192, 102), Vector2(184, 50), _deck_tab.bind(tabs[ti][0]))
		if on:
			tb.add_theme_stylebox_override("normal", _plank_box(Color(1.35, 0.92, 0.8)))
			tb.add_theme_stylebox_override("hover", _plank_box(Color(1.35, 0.92, 0.8)))
	deck_views.clear()
	for side in 2:
		var v := Control.new()
		v.position = Vector2(46 + side * 602, 158)
		v.size = Vector2(586, 450)
		v.clip_contents = true
		v.draw.connect(_deck_paint.bind(v, side))
		v.gui_input.connect(_deck_input.bind(side))
		ui.add_child(v)
		deck_views.append(v)
		_deck_move(side, 0.0)
	_btn("싸우러 가기", Vector2(960, 616), Vector2(260, 56), _start_battle, deck_total() == 0)
	queue_redraw()

func _deck_tab(kind: String) -> void:
	deck_kind = kind
	deck_scroll[0] = 0.0
	_show_deck_screen()

# 가진 카드 목록
func _deck_list() -> Array:
	return (CARD_ORDER + GHOST_CARD_ORDER).filter(func(k): return int(owned.get(k, 0)) > 0)

func _deck_cards(side: int) -> Array:
	if side == 1:
		return _deck_list().filter(func(k): return int(deck_counts.get(k, 0)) > 0)
	return _deck_list().filter(func(k): return (CARDS[k]["type"] if CARDS[k]["type"] in ["soothe", "guard"] else "attack") == deck_kind)

func _deck_far(side: int) -> float:
	var rows := ceili(_deck_cards(side).size() / float(DECK_COLS))
	return maxf(0.0, 16.0 + rows * DECK_STEP.y - 450.0)

func _deck_move(side: int, d: float) -> void:
	deck_scroll[side] = clampf(deck_scroll[side] + d, 0.0, _deck_far(side))
	deck_views[side].queue_redraw()

func _deck_card_rect(side: int, i: int) -> Rect2:
	return Rect2(Vector2(20 + (i % DECK_COLS) * DECK_STEP.x, 16 + floori(i / float(DECK_COLS)) * DECK_STEP.y - roundf(deck_scroll[side])), CARD_SZ)

func _deck_at(side: int, at: Vector2) -> String:
	var list := _deck_cards(side)
	for i in list.size():
		if _deck_card_rect(side, i).has_point(at):
			return list[i]
	return ""

func _deck_input(e: InputEvent, side: int) -> void:
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if e.pressed:
				_deck_move(side, 72.0 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -72.0)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				deck_press = e.position
				deck_drag = false
			else:
				if deck_press.x >= 0 and not deck_drag:
					_deck_tap(side, _deck_at(side, e.position))
				deck_press = Vector2(-1, -1)
	elif e is InputEventMouseMotion:
		if deck_press.x >= 0:
			if absf(e.position.y - deck_press.y) > 14.0:
				deck_drag = true
			if deck_drag:
				_deck_move(side, -e.relative.y)
		else:
			_deck_tell(_deck_at(side, e.position))

func _deck_tell(id: String) -> void:
	if id == "":
		return
	var t := "%s: %s" % [CARDS[id]["name"], CARDS[id]["desc"]]
	if t != deck_note:
		deck_note = t
		queue_redraw()

func _deck_tap(side: int, id: String) -> void:
	if id == "":
		return
	_deck_tell(id)
	var cnt := int(deck_counts.get(id, 0))
	if side == 1:
		_change_count(id, -1)
	elif cnt >= int(owned.get(id, 0)):
		deck_note = "%s: 가진 카드를 모두 넣었어요" % CARDS[id]["name"]
	elif cnt >= COPY_MAX:
		deck_note = "같은 카드는 %d장까지만 넣을 수 있어요" % COPY_MAX
	elif deck_total() >= deck_max:
		deck_note = "덱이 꽉 찼어요. 오른쪽에서 카드를 눌러 먼저 빼 주세요"
	else:
		_change_count(id, 1)
	queue_redraw()

# 카드 오른쪽 위 장수
func _count_badge(ci: CanvasItem, f: Font, r: Rect2, n: int) -> void:
	var c := Vector2(r.end.x - 4, r.position.y + 4)
	ci.draw_circle(c, 17, INK)
	ci.draw_circle(c, 15, Color(0.99, 0.95, 0.82) if n > 0 else Color(0.6, 0.56, 0.5))
	ci.draw_string(f, c + Vector2(-17, 7), "×%d" % n, HORIZONTAL_ALIGNMENT_CENTER, 34, 18, INK)

func _deck_paint(v: Control, side: int) -> void:
	var f := KFONT
	var list := _deck_cards(side)
	if list.is_empty():
		v.draw_string(f, Vector2(20, 60), "왼쪽 카드를 눌러 넣어요" if side == 1 else "가진 카드가 없어요", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INK2)
	for i in list.size():
		var r := _deck_card_rect(side, i)
		if r.end.y < -20 or r.position.y > 470:
			continue
		var id: String = list[i]
		var cnt := int(deck_counts.get(id, 0))
		var n := cnt if side == 1 else int(owned[id]) - cnt
		_paint_card(f, id, r, false, n <= 0, v)
		_count_badge(v, f, r, n)
	var far := _deck_far(side)
	if far > 0.0:   # 넘길 것이 더 있으면 옆에 막대
		var h := 450.0 * 450.0 / (450.0 + far)
		v.draw_rect(Rect2(578, 0, 6, 450), Color(INK2, 0.2))
		v.draw_rect(Rect2(578, (450.0 - h) * deck_scroll[side] / far, 6, h), Color(INK2, 0.8))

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
	if mt >= 0 and int(foes[mt]["han_gauge"]) > 5:
		foes[mt]["han_gauge"] = int(foes[mt]["han_gauge"]) - 5
		text += " 짝의 소식을 들은 다른 짚신도 한 -5."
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
	hit_ghost("부딪힘", 7.0)
	_use_foe(me)
	if _alive():
		hit_ghost("부딪힘", 7.0)
	if mode == "battle" and not game_over:
		message = "귀신 둘이 부딪혔어요! 둘 다 피해 7"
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
	_pick_possess()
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
		_tangle()
		if mode != "battle" or game_over:
			return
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
			"emo": {}, "st": {}, "tangled": false, "swapped": false, "no_follow": false, "blast_now": [] as Array[Vector2i], "big_t": -9,
			"ghost_skill": mini(randi_range(0, 2) + (1 if node_type in ["elite", "boss"] else 0), 2)})
	cur = 0
	for k in FOE_VARS:
		set(k, foes[0][k])
	talismans.clear()
	traps.clear()
	counter = false
	charge_ready = false
	my_emo.clear(); my_st.clear()
	mind = 0; trance = false; possess_dir = Vector2i.ZERO
	tangle_me = false; moved_now = false; attacked = false; fan_rage = false
	hit_set.clear(); hit_any = false
	extra_move = 0; mirror_curse = false
	st_view = ""; jar_sel = -1; jar_aim = -1
	bjars.clear()
	for j in jars:
		if j["carry"] and bjars.size() < JAR_CARRY:
			bjars.append({"who": j["who"], "used": false})
	stains.clear()
	fx_list.clear()
	floor_tex = _floor_for_ghost("")
	floor_tex2 = _floor_for_ghost("_2")
	floor_seed = randi() % 1000
	_place_obstacles()
	ropes.clear()
	reflecting = false; guard = 0; no_emo = false; boost = false; grappling = false
	free_move = 1
	action_tokens = action_max
	next_turn_han = 0
	han_tokens = HAN_BASE + first_turn_han_mod + (2 if "낡은 염주" in relics else 0)
	calm_han = maxi(0, first_turn_han_mod)
	redo = {}
	first_turn_han_mod = 0
	if "향 주머니" in relics:
		han_tokens += 1
	aim = -1
	draw_pile.clear(); discard.clear(); hand.clear()
	things.clear()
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
	_place_things()
	_plan_all()
	message = "【%s】 %s 등장! 카드를 눌러 범위를 보고, 칸을 클릭해 쓰세요" % [g["grade"], g["name"]]
	if _is_pair():
		message = "%s, %s 등장! 둘 다 공격해요. %s 정보가 보여요" % [foes[0]["g"]["name"], foes[1]["g"]["name"], "귀신을 누르면" if phone else "귀신에 마우스를 올리면"]
	for han in BONDS:
		if _bond(han):
			message += "  인연 「%s」 켜짐: %s" % [BONDS[han][0], BONDS[han][1]]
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

# 한 풀기 보상: 그 귀신의 카드를 한 장씩 뽑아 2장이나 3장을 다 줌 (반반)
const REWARD_ODDS := [50.0, 30.0, 20.0]   # 쌓기, 터뜨리기, 특수
const REWARD_AGAIN := 0.2                 # 앞에서 나온 종류·카드는 다음 장에서 나올 확률이 5분의 1
func _reward_pool() -> Array:
	var key := _ghost_key(g["name"])
	var n := randi_range(2, 3)
	var out := _reward_draw(FOE_CARDS[KIN.get(key, key)], true, n)
	return out if out.size() == n else _reward_draw(FOE_CARDS[KIN.get(key, key)], false, n)   # 거의 다 모았으면 3장 넘게도 나옴

func _reward_draw(groups: Array, cap: bool, count: int) -> Array:
	var out := []
	var odds := REWARD_ODDS.duplicate()
	for n in count:
		var ws := []   # [카드, 종류, 무게]
		var total := 0.0
		for k in groups.size():
			var ok: Array = groups[k].filter(func(id): return not cap or int(owned.get(id, 0)) + out.count(id) < COPY_MAX)
			var sum := 0.0
			for id in ok:
				sum += pow(REWARD_AGAIN, out.count(id))
			for id in ok:
				ws.append([id, k, odds[k] * pow(REWARD_AGAIN, out.count(id)) / sum])
				total += float(ws[-1][2])
		if ws.is_empty():
			return out
		var x := randf() * total
		var got: Array = ws[-1]
		for w in ws:
			x -= float(w[2])
			if x < 0.0:
				got = w
				break
		out.append(got[0])
		odds[got[1]] *= REWARD_AGAIN
	return out

func _show_reward(text: String) -> void:
	mode = "reward"
	reward_text = text
	var rw: Dictionary = reward_queue.pop_front()
	reward_opts = rw["opts"]
	reward_from = rw["from"]
	_clear_ui()
	_btn("카드 %d장 다 받기" % reward_opts.size(), Vector2(_reward_x(0), 416), Vector2(_reward_x(reward_opts.size() - 1) + 260 - _reward_x(0), 50), _pick_reward)
	if empty_jars > 0:
		_btn("항아리에 봉인하기", Vector2(_reward_x(reward_opts.size()), 416), Vector2(260, 50), _pick_seal)
	queue_redraw()

func _reward_x(i: int) -> float:
	var n := reward_opts.size() + (1 if empty_jars > 0 else 0)   # 카드(와 항아리)를 가운데로
	var step := 290.0 if n >= 4 else 300.0
	return roundf(640.0 - (n * step - (step - 260.0)) / 2.0 + i * step)

func _pick_reward() -> void:
	var got := []
	for id in reward_opts:
		owned[id] = int(owned.get(id, 0)) + 1
		got.append("「%s」" % CARDS[id]["name"])
	_reward_next(reward_text + " 카드 %d장을 얻었어요: %s" % [got.size(), ", ".join(PackedStringArray(got))])

func _pick_seal() -> void:
	var who := _ghost_key(reward_from)
	empty_jars -= 1
	jars.append({"who": who, "carry": _carried() < JAR_CARRY})
	_reward_next(reward_text + " 「%s」 귀신을 항아리에 봉인했어요! 다음 싸움부터 함께해요" % who)

func _reward_next(text: String) -> void:
	reward_opts = []
	if not reward_queue.is_empty():
		_show_reward(text)
		return
	mode = "battle"
	_finish_ghost(text)

func _draw_reward(f: Font) -> void:
	draw_string(f, Vector2(76, 76), "한이 풀렸어요. 카드 %d장을 받아요" % reward_opts.size() if empty_jars <= 0 else "한이 풀렸어요. 카드 %d장이나 봉인 중에 고르세요" % reward_opts.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 32, INK)
	draw_string(f, Vector2(76, 108), "「%s」의 카드예요. 카드를 누르면 자세히 볼 수 있어요" % reward_from + ("" if empty_jars > 0 else ". 빈 항아리가 있으면 귀신을 봉인할 수도 있어요"), HORIZONTAL_ALIGNMENT_LEFT, -1, fs(18), INK2)
	for i in reward_opts.size():
		_draw_big_card(f, reward_opts[i], Rect2(_reward_x(i), 140, 260, 266))
	if empty_jars <= 0 or reward_opts.is_empty():
		return
	var who := _ghost_key(reward_from)
	var r := Rect2(_reward_x(reward_opts.size()), 140, 260, 266)
	draw_rect(r, Color(0.93, 0.87, 0.72))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 10)), Color(0.45, 0.28, 0.2))
	draw_rect(r, INK, false, 2.0)
	_draw_jar(who, r.position + Vector2(130, 60))
	_txt(f, r.position + Vector2(14, 126), "넋항아리", 20)
	var jy := _wrap(f, r.position.x + 14, r.position.y + 130, 232, "평소: " + JARS[who][0], fs(15), INK)
	_wrap(f, r.position.x + 14, minf(maxf(jy, r.position.y + 170), r.position.y + 186), 232, "깨우면: " + JARS[who][1], fs(15), INK_RED)
	_txt(f, r.position + Vector2(14, 256), "빈 항아리 %d개" % empty_jars, fs(14), INK2)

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
	dmg = roundf(dmg)
	if _st("녹") > 0:
		dmg += _st("녹")
	ghost_hp -= dmg
	var word := "보통"
	var fcol := Color(1, 1, 1)
	if mult > 1.0:
		word = "약점!"
		fcol = Color(1, 0.45, 0.45)
	elif mult < 1.0:
		word = "강함..."
		fcol = Color(0.5, 0.65, 1)
	_float("-%d %s" % [int(dmg), word], hex_to_pixel(ghost) + Vector2(-30, -40), fcol)
	var lag := ATK_FRAME_TIME * 2.0 if atk_anim_t == 0.0 else 0.0   # 휘두르는 팔이 닿을 때까지
	floats[-1]["t"] = -lag
	_impact(cur, 2.0 if mult > 1.0 else 1.0, hex_to_pixel(ghost) - hex_to_pixel(player), _card_snd(kind), lag)
	if mult > 1.0:
		_impact(cur, 0.0, Vector2.ZERO, "weak_cut" if _card_snd(kind) in ["c_blade", "c_snip", "c_thread"] else "hit_weak", lag + 0.03)
	if mult > 1.0:
		_fx("crit", hex_to_pixel(ghost) + Vector2(-6, 10), 1.19)
	else:
		_fx("spark", hex_to_pixel(ghost) + Vector2(-12, 6), 1.36)
	message = "%s 공격! %s (피해 %d)" % [kind, word, int(dmg)]
	# 눈물: 맞을 때마다 한이 줄어듦 (인연 「장마」면 두 배)
	if _st("눈물") > 0:
		var tn := _st("눈물") * (2 if _bond("슬픔") else 1)
		han_gauge = maxi(han_gauge - tn, 0)
		_float("한 -%d 눈물" % tn, hex_to_pixel(ghost) + Vector2(6, -58), EMO_COL["눈물"])
		message += " 눈물로 한 -%d" % tn
	if g["reflect"] and kind == "원":
		message += "  거울이 던진 걸 되돌렸어요! 내 체력 -%d" % REFLECT_DMG
		_hurt_me(REFLECT_DMG, "반사")
		if game_over:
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
	if han_gauge <= 0:
		_foe_freed()
	elif ghost_hp <= 0:
		_foe_die()

# 쓰러트림: 재료와 항아리 조각
func _foe_die() -> void:
	_fx("poof", hex_to_pixel(ghost) + Vector2(0, 14), 2.04)
	materials += 1
	_add_shard()
	var text: String = _j(g["name"], "을", "를") + " 쓰러트려 재료와 항아리 조각을 얻었어요!"
	var not_owned := []
	for k in LUCK_OBJECTS.keys():
		if not (k in luck_objects):
			not_owned.append(k)
	if not_owned.size() > 0 and randf() < 0.5:
		var got: String = not_owned.pick_random()
		luck_objects.append(got)
		text += " 「%s」도 떨어졌어요!" % got
	_foe_done(text, "쓰러트림")

func _foe_freed() -> void:
	_fx("freed", hex_to_pixel(ghost) + Vector2(0, 16), 1.53, 2.4)
	reward_queue.append({"opts": _reward_pool(), "from": g["name"]})
	_foe_done(g["name"] + "의 한이 풀렸어요!", "한 풀기")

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
	var page: Dictionary = mugarok.get(g.get("name", ""), {})
	return page.get(m, "?")

func luck_bonus() -> int:
	var bonus := 0
	for o in luck_objects:
		var info: Dictionary = LUCK_OBJECTS[o]
		if info["han"] == "all" or info["han"] == g["han"]:
			bonus += int(info["bonus"])
	return bonus

func current_item() -> String:
	if items.is_empty():
		return ""
	return items[item_pick % items.size()]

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
	return clampi(luck_bonus() + card_bonus(id) + (20 if boost else 0) + mind + (20 if _st("눈물") > 0 and _jar_on("금 간 항아리") else 0), -20, 90)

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
	elif luck < 0 and idx < dist.size() - 1 and randi() % 100 < -luck:
		idx += 1   # 넋이 나가 있으면 한 단계 나빠질 수 있음
	return OUTCOMES[idx]

func _soothe(id: String) -> bool:
	var m: String = CARDS[id]["method"]
	if id == "altar" and items.is_empty():
		message = "제물상에 올릴 아이템이 없어요. 싸움판에서 주워 오세요"
		return false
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
	var wanted := false
	if id == "altar":
		it = current_item()
		wanted = it == String(g["item"])
		items.erase(it)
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
	var head := "%s(%s)%s 점사: %s, 운 %+d%% → " % [CARDS[id]["name"], m, (" [" + it + "]") if it != "" else "", r, c]
	var v := roll_outcome(r, c)
	if wanted:   # 귀신이 찾던 물건이면 언제나 크게 풀림
		v = OUTCOMES[0]
		head = "%s [%s] → 귀신이 찾던 물건이에요! " % [CARDS[id]["name"], it]
	elif id == "altar":
		head = "%s [%s] → 찾던 물건은 아니에요. " % [CARDS[id]["name"], it]
	redo = {}
	if v >= 0 and id != "altar":   # 잘 안 풀렸으면 한 번 다시 뽑을 수 있음. 되돌릴 수 있게 지금 모습을 적어 둠
		redo = {"id": id, "r": r, "c": c, "extra": extra, "mind": mind, "cur": cur, "snap": {}}
		for k in FOE_VARS:
			var val = get(k)
			redo["snap"][k] = val.duplicate(true) if k != "g" and (val is Array or val is Dictionary) else val
	_soothe_result(id, v, head, extra)
	if not redo.is_empty() and _can_redo():
		_teach("다시 뽑기", "한이 안 풀렸을 때 한 토큰 %d개와 넋 %d을(를) 바치면 한 번 다시 뽑을 수 있어요. 다른 행동을 하면 지금 결과로 정해져요" % [REDO_HAN, REDO_MIND])
	return true

const REDO_HAN := 1
const REDO_MIND := 4
var redo := {}                       # 다시 뽑을 수 있는 한 풀기 (없으면 빈칸)

func _can_redo() -> bool:
	return not redo.is_empty() and mode == "battle" and not game_over and han_tokens >= REDO_HAN and int(redo["mind"]) > -20

func _on_redo() -> void:
	if show_t >= 0.0 or not _can_redo():
		return
	var rd := redo
	redo = {}
	_use_foe(int(rd["cur"]))
	for k in FOE_VARS:
		set(k, rd["snap"][k])
	mind = int(rd["mind"])
	han_tokens -= REDO_HAN
	_mind_add(-REDO_MIND)
	_soothe_result(rd["id"], roll_outcome(rd["r"], int(rd["c"])), "다시 뽑기 → ", rd["extra"])
	battle_log.append("%d턴 나: %s %s" % [turn, CARDS[rd["id"]]["name"], message])
	if mode == "battle":
		_build_battle_ui()

func _soothe_result(id: String, v: int, head: String, extra: String) -> void:
	han_gauge = mini(han_gauge + v, han_max)
	var gp := hex_to_pixel(ghost) + Vector2(-34, -40)
	if v < 0:
		_fx("calm", hex_to_pixel(ghost) + Vector2(0, 10), 1.87)
	elif v == 15:
		_fx("rage", hex_to_pixel(ghost) + Vector2(0, 12), 1.7, 1.0, 0.0, false, 1.6)
	_mind_add({-10: 6, -5: 4, 0: 0, 10: -4, 15: -6}[v])
	match v:
		-10:
			_float("크게 풀림! 한 -10", gp, Color(0.5, 1, 0.5))
			message = head + "크게 풀렸어요! 한 -10." + extra
		-5:
			_float("풀림 한 -5", gp, Color(0.7, 1, 0.7))
			message = head + "조금 풀렸어요. 한 -5." + extra
		0:
			_float("반응 없음 0", gp, Color(0.85, 0.85, 0.85))
			message = head + "아무 반응이 없어요." + extra
		10:
			_float("한 +10", gp, Color(1, 0.7, 0.45))
			message = head + "한이 쌓였어요... 한 +10." + extra
		15:
			_float("한 +15 화남!", gp, Color(1, 0.35, 0.35))
			angry = true
			pattern -= last_step
			_plan_attack()
			_keep_safe_tile()
			message = head + "크게 쌓이고 귀신이 화났어요! 한 +15, 공격이 넓어져요." + extra
	if id == "cup" and v < 0:
		han_tokens += 1
		message += " 이번 턴 한 토큰 +1"
	if v < 0 and "무당 부채" in relics:
		next_turn_han += 1
		message += " (무당 부채: 다음 턴 한 +1)"
	if han_gauge <= 0:
		_foe_freed()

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
	blast_now.clear()
	no_follow = false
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
		blast_now.append_array(pending_blast)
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
	_cut_tiles(_st("먹물"))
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
	# 모든 귀신이 가끔 기를 모아 크게 공격함. 첫 싸움은 3턴째부터 (배울 시간)
	var pats: Array = g["patterns"].duplicate()
	var bt := turn - battle_turn0 + 1 + (0 if pattern == 0 else 1)
	var team: bool = _foe_ids().size() > 1 and (g.get("mate", false) or g.get("ink", false) or g.get("stamp", false))
	if not ("charge" in pats) and not team and bt - big_t >= 4:
		pats.append("charge")
	if bt < (3 if run.get("battles", []).is_empty() else 2):
		pats.erase("charge")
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
	if pick == "charge":
		big_t = bt
		_teach("모으기", "귀신이 기를 모아요. 노란 칸이 다음 턴에 터져요. 거기서 맞으면 나한테 쌓인 감정이 상태 이상이 돼요")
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
	dmg = roundf(dmg)
	minions[i]["hp"] = float(minions[i]["hp"]) - dmg
	_float("-%d" % int(dmg), hex_to_pixel(pos) + Vector2(-10, -30), Color(0.85, 0.8, 1))
	_fx("spark", hex_to_pixel(pos) + Vector2(-12, 6), 1.0)
	if float(minions[i]["hp"]) <= 0.0:
		minions.remove_at(i)
		next_turn_han += 1
		_fx("poof", hex_to_pixel(pos) + Vector2(0, 14), 1.0)
		message = "잡귀를 잡았어요! 다음 턴 한 +1"
		battle_log.append("%d턴 나: 잡귀를 잡음 (%s)" % [turn, tile_name(pos)])
	else:
		message = "잡귀 공격 (피해 %d, 남은 체력 %d)" % [int(dmg), int(minions[i]["hp"])]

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
		if dist(mm["pos"], player) == 1 and guard <= 0:
			if HAN_BASE + next_turn_han > 0:
				next_turn_han -= 1
				_float("잡귀 -1 한", hex_to_pixel(player) + Vector2(-30, -48), Color(0.8, 0.6, 1))
				battle_log.append("%d턴 잡귀가 닿음 (%s) → 다음 턴 한 -1" % [turn, tile_name(mm["pos"])])
			else:
				_hurt_me(HIT_DMG, "잡귀")
				if game_over:
					return

func _ghost_can_enter(h: Vector2i) -> bool:
	return (not ropes.has(h) or bool(g.get("cut", false))) and _minion_at(h) < 0 and _foe_at(h) < 0

# 내가 서 있는 곳에서 h 쪽으로 곧은 줄이면 그 방향 번호, 아니면 -1
func _axis_dir(h: Vector2i) -> int:
	for i in 6:
		for k in range(1, 5):
			if player + DIRS[i] * k == h:
				return i
	return -1

func _update_chase() -> void:
	# 범위가 줄어든 턴에는 따라오지 않음 (사라진 칸은 정말 안전)
	if not chase_on or chase_followed or shrink or no_follow or player in danger:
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
	if _ghost_hits():
		_ghost_moves()

# 모두 때리기. 싸움이 이어지면 true
func _ghost_hits() -> bool:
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
			return false
	message = " / ".join(PackedStringArray(notes))
	# 붉은 칸에서 빠져나온 보상은 한 턴에 한 번, 아무한테도 안 맞았을 때만
	if dodged and not got_hit:
		next_turn_han += 1
		if _is_pair():
			message += " / 모두 피해서 다음 턴 한 토큰 +1"
	return true

func _ghost_moves() -> void:
	_field_tick()
	if game_over:
		return
	if march_on:
		_march_apart()
		if mode != "battle" or game_over:
			return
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
	for i in _foe_ids():
		_fade_all(_foe(i, "st"))   # 다음 공격을 정하기 전에 줄여서 화면 숫자와 맞춤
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
		atk_names.append(_pat_name(g, pn))
	var atk_line := "%d턴 귀신: %s 공격 [%s]" % [turn, "+".join(PackedStringArray(atk_names)), tiles_text(danger)]
	if "fan" in cur_pattern.split("+") and danger.size() > 0:
				# 부채 한 번 휘두르기: 반달 모양 불길 (정한 자리·방향 그대로)
		var fa := hex_to_pixel(fan_from)
		var fb := hex_to_pixel(fan_from + fan_dir)
		_fx("fanslash", fa, 3.0 if angry else 2.4, 1.0, (fb - fa).angle() + deg_to_rad(50.0))
	if player in danger:
		var pain := MARCH_DMG if march_on else HIT_DMG
		var stop := mini(guard, pain)
		if already_hit:
			# 한 턴에 맞는 건 한 번까지 (칸이 겹쳐도 두 번 안 아픔)
			res = "hit"
			message = "겹친 칸이라 더 다치지는 않았어요"
		elif stop >= pain:
			guard -= stop
			message = "막았어요! 방어 -%d" % stop
			_float("막음 %d" % stop, hex_to_pixel(player) + Vector2(-20, -34), EMO_COL["방어"])
			_impact(-1, 0.7, hex_to_pixel(player) - hex_to_pixel(ghost), "block", 0.0, false)
			if _jar_on("깨진 거울"):
				_emo_add("억울", 2)
			if reflecting:
				hit_ghost("근", 7.0)
				if not _alive():
					return res
				message = "팔괘 거울로 막고 되돌렸어요! " + message
		else:
			res = "hit"
			guard -= stop
			pain -= stop
			if pain >= player_hp:
				battle_log.append(atk_line + " → 맞아서 쓰러짐")
			_hurt_me(pain)
			if game_over:
				return res
			_mind_add(-4)
			if int(my_st.get("눈물", 0)) > 0:
				_mind_add(-int(my_st["눈물"]))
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
			message = "나란히 걷기에 밟혔어요! 체력 -%d" % pain if march_on else "공격을 맞았어요... 체력 -%d" % pain
			if stop > 0:
				message += " (방어로 %d 줄임)" % stop
			# 맞으면 감정이 쌓이고, 기를 모은 큰 공격이면 터짐
			var han: String = g["han"]
			var big: bool = march_on or player in blast_now or (g.get("stamp", false) and player in ink_now)
			if not no_emo:
				_my_emo_add(han, 2 if big else 1)
				message += ", %s +%d" % [han, 2 if big else 1]
			if big:
				if _my_burst(han) > 0:
					message += ". 쌓인 %s 터져 %s %d!" % [_j(han, "이", "가"), EMO_ST[han], int(my_st[EMO_ST[han]])]
			if mirror_curse:
				_st_add("업보", 2)
			if counter and player_hp > 0:
				hit_ghost("되비춤", 10.0)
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
	angry = false
	shrink = false
	resting = false
	if game_over:
		return res
	# 바꿔치기 당한 귀신이 공격 칸에 서 있으면 맞음
	var me := cur
	for i in _foe_ids():
		if _foe(i, "swapped") and _foe(i, "ghost") in danger:
			var am := message
			_use_foe(i)
			_hurt_foe(7, "자기 공격")
			_use_foe(me)
			if mode != "battle" or game_over:
				return res
			message = am + " 귀신이 자기 공격에 맞았어요!"
	if danger.is_empty() or not _alive():
		return res
	var kn := _st("업보")
	if kn > 0:
		var km := message
		var at := ghost
		var spread := _bond("억울")
		_hurt_foe(kn, "업보")
		if spread and mode == "battle" and not game_over:
			for i in _foe_ids():
				if i != me and dist(_foe(i, "ghost"), at) == 1:
					_use_foe(i)
					_hurt_foe(kn, "업보")
			for i in range(minions.size() - 1, -1, -1):
				if dist(minions[i]["pos"], at) == 1:
					_hit_minion(i, kn)
			_use_foe(me)
		if _alive():
			message = km + " 업보로 귀신도 피해 %d!" % kn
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
		for step in int(g["speed"]) - (1 if _st("얽힘") > 0 and _bond("집착") else 0):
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
			if ropes.has(best) and bool(g.get("cut", false)):
				ropes.erase(best)
				message += "  가위가 금줄을 끊었어요! "
				battle_log.append("%d턴 귀신: 금줄을 끊음 (%s)" % [turn, tile_name(best)])
			# 얼룩 남기는 귀신은 지나간 자리에 남김
			if int(g.get("stain", 0)) > 0:
				stains[left] = int(g["stain"])
				battle_log.append("%d턴 귀신: 지나간 자리에 한 얼룩 (%s, %d턴)" % [turn, tile_name(left), int(g["stain"])])
			_foe_step(best, false)
			if not _alive():
				return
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
		"peach", "silver", "scissors", "a_rust", "b_snip", "s_finish":
			return d == 1
		"talisman", "rope":
			return d <= 2 and _foe_at(h) < 0 and not (h in talismans) and not ropes.has(h) and _minion_at(h) < 0
		"incense", "cup", "b_ember", "s_shower", "a_thread", "b_knot", "b_mirror", "s_cutoff":
			return d <= 3
		"g_fork", "b_pour":
			return on_straight_line(player, h, 3)
		"g_flame", "g_rain", "s_ash", "s_firewind":
			return d <= 2
		"s_swap", "s_play":
			return d <= 4
		"g_star", "g_far":
			return d == 2
		"a_leak":
			return d <= 2 and _foe_at(h) < 0 and not (h in talismans) and not traps.has(h) and not ropes.has(h) and _minion_at(h) < 0
	return false

func needs_ghost(id: String) -> bool:
	return not (id in ["talisman", "rope", "a_leak"])

func can_afford(id: String) -> bool:
	if action_tokens < 1:
		return false
	if CARDS[id].has("mind") and mind <= -20:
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
	redo = {}
	hit_card = id
	hit_card_f = Engine.get_process_frames()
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
				var bells := []
				for i in near:
					_use_foe(i)
					_atk("근", 3.0)
					if game_over or mode != "battle":
						break
					if _alive() and not _push(1).is_empty() and _alive():
						message += " 귀신을 밀어냈어요"
					bells.append(message)
				if mode == "battle" and not game_over:
					message = " / ".join(PackedStringArray(bells))
		"mirror", "d_hat", "d_screen", "d_totem", "d_mask", "s_cover":
			_pay_card(id)
			guard += int(CARDS[id]["guard"])
			if id == "mirror":
				reflecting = true
			elif id == "d_totem":
				no_emo = true
			elif id == "d_mask":
				_mind_add(4)
			message = "%s: 방어 %d" % [CARDS[id]["name"], guard]
			_teach("방어", "방어 숫자만큼 이번 턴에 맞는 피해가 줄어요. 다 막으면 감정도 안 쌓여요. 턴이 끝나면 방어는 사라져요")
		"b_umbrella", "s_clear", "s_fill", "g_reflect", "s_look":
			used = _play_instant(id)
		"breath":
			action_tokens -= 1
			han_tokens += 2
			message = "숨을 고르고 마음을 모았어요. 이번 턴 한 토큰 +2"
		_:
			if not card_range(id, h):
				message = "범위 밖이에요. 색칠된 칸을 클릭하세요"
				return
			var mi := _minion_at(h)
			var on_minion := mi >= 0 and needs_ghost(id) and CARD_BASE.has(id) and not (id in ["g_fork", "b_pour"])
			if needs_ghost(id) and h != ghost and mi < 0:
				message = "귀신이나 잡귀가 있는 칸을 클릭하세요"
				return
			if mi >= 0 and needs_ghost(id) and not on_minion and not (id in ["g_fork", "b_pour"]):
				message = "이 카드는 잡귀에게 못 써요"
				return
			if on_minion:
				if CARDS[id].has("act"):
					_pay_card(id)
				else:
					_pay_attack()
				battle_log.append("%d턴 나: %s → 잡귀 (%s)" % [turn, CARDS[id]["name"], tile_name(h)])
				_atk_minion(mi, float(CARD_BASE[id]))
			elif CARDS[id].has("role"):
				_play_ghost_card(id, h)
			elif CARDS[id]["type"] == "soothe":
				used = _soothe(id)
			else:
				_pay_attack()
				match id:
					"salt", "arrow":
						_fx("splash", hex_to_pixel(ghost) + Vector2(0, 14), 1.36)
						_atk("원", 7.0)
					"water":
						var cleaned := 0
						for k in stains.keys():
							if dist(k, h) <= 1:
								stains.erase(k)
								cleaned += 1
						_fx("splash", hex_to_pixel(ghost) + Vector2(0, 14), 1.36)
						_atk("원", 7.0)
						if cleaned > 0 and mode == "battle":
							message += " 한 얼룩 %d개를 씻어 냈어요" % cleaned
					"pat":
						rooted = true
						_fx("snare", hex_to_pixel(ghost) + Vector2(0, 14), 1.53)
						_atk("원", 3.0)
						message += " 한 턴 못 움직여요"
					"peach":
						_fx_toward("slash", hex_to_pixel(player), hex_to_pixel(ghost), 1.7)
						_atk("근", 10.0)
					"silver":
						_fx_toward("slash", hex_to_pixel(player), hex_to_pixel(ghost), 1.7)
						_atk("근", 3.0)
						if _alive():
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
		_after_card()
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
	if CARDS[id].has("mind"):
		_mind_add(-int(CARDS[id]["mind"]))

func _alive() -> bool:
	return mode == "battle" and not game_over and foe_end == ""

# 나에게서 가장 멀어지는 방향
func _push_dir() -> Vector2i:
	var best: Vector2i = DIRS[0]
	for d in DIRS:
		if (hex_to_pixel(ghost + d) - hex_to_pixel(player)).length() > (hex_to_pixel(ghost + best) - hex_to_pixel(player)).length():
			best = d
	return best

func _pay_attack() -> void:
	action_tokens -= 1
	han_tokens -= 1

# ================= 싸움 버튼 =================
func _build_battle_ui() -> void:
	hover_r = Rect2()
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
		if c["type"] in ["skill", "guard"]:
			line2 = "기술"
		elif c["type"] == "soothe":
			var k := known_react(c["method"])
			line2 = "%s · 행동1%s · %s" % [c["method"], " 한1" if boost else "", ("%s 운%+d%%" % [k, chance_for(id)]) if k != "?" else "반응 ?"]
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
	var first := ui.get_child_count()
	var bw := 110.0 if not phone else floorf((230.0 + ox) / 2.0)
	var by := 588.0 if not phone else 592.0
	var bh := 78.0 if not phone else 116.0
	var tw := 280.0 if not phone else 286.0 + ox
	var tx := 20.0 if not phone else 12.0 - ox
	_btn(("뽑을\n덱\n%d" if not phone else "덱\n%d") % draw_pile.size(), Vector2(308, 618), Vector2(64, 92), _on_pile.bind("draw"))
	_btn("버린\n카드\n%d" % discard.size(), Vector2(958, 618), Vector2(64, 92), _on_pile.bind("discard"))
	_btn("턴 끝", Vector2(1030, by), Vector2(bw * 2 + 10, bh), _on_end_turn, game_over)
	_btn("아이템: " + (current_item() if current_item() != "" else "없음"), Vector2(tx, 636 if not phone else 592), Vector2(tw, 34 if not phone else 56), _on_pile.bind("item"),
		game_over)
	if game_over and not winning:
		var gy := 676.0 if not phone else 530.0
		_btn("전투 기록", Vector2(1030, gy), Vector2(bw, 36 if not phone else 54), _show_records)
		_btn("다시 시작", Vector2(1030 + bw + 10, gy), Vector2(bw, 36 if not phone else 54), _restart)
	var bb := _btn("한 풀기 +20% (한 토큰 1)", Vector2(tx, 676 if not phone else 654), Vector2(tw, 34 if not phone else 56), _on_boost, game_over or (han_tokens < 1 and not boost))
	bb.toggle_mode = true
	bb.set_pressed_no_signal(boost)
	if mind >= 20 and not game_over:
		var tb := _btn("접신! (한 +2, 카드 1.5배)", Vector2(1030 if not phone else tx, by - 52 if not phone else 528), Vector2(bw * 2 + 10 if not phone else tw, 44 if not phone else 58), _on_trance)
		tb.modulate = Color(0.6, 1.0, 0.92)
	if aim >= 0 and aim < hand.size() and note_scene != hand[aim]:   # 때리는 모습은 한 번 더 눌러야 나옴
		_btn(_scene_word(hand[aim]), Vector2(14 - ox, 466) if phone else Vector2(NOTE_R.position.x + 16, NOTE_R.end.y - 58), Vector2(294 + ox, 48) if phone else Vector2(NOTE_R.size.x - 32, 40), _note_show.bind(hand[aim]))
	var can_redo := aim < 0 and _can_redo()
	if can_redo:
		_btn("다시 뽑기 (한 %d · 넋 %d)" % [REDO_HAN, REDO_MIND], Vector2(14 - ox, 466) if phone else Vector2(NOTE_R.position.x + 16, NOTE_R.end.y - 58), Vector2(294 + ox, 48) if phone else Vector2(NOTE_R.size.x - 32, 40), _on_redo).modulate = Color(1.2, 0.95, 1.3)
	if not phone and aim < 0 and not can_redo:
		_btn("접기" if log_open else "기록 보기", Vector2(NOTE_R.end.x - 116, NOTE_R.end.y - 48), Vector2(100, 34), _on_log)
	for bi in range(first, ui.get_child_count()):
		var pb: Button = ui.get_child(bi)
		_plank_style(pb)
		if pb.text == "턴 끝":
			pb.add_theme_font_size_override("font_size", 24 if not phone else 32)
	bb.add_theme_stylebox_override("normal", _plank_box(Color(1.35, 0.92, 0.8) if boost else Color(1.14, 1.14, 1.14)))
	bb.add_theme_stylebox_override("pressed", _plank_box(Color(1.35, 0.92, 0.8)))
	bb.add_theme_stylebox_override("hover_pressed", _plank_box(Color(1.35, 1.0, 0.85)))
	bb.add_theme_color_override("font_hover_pressed_color", INK)
	for ji in bjars.size():
		_ghost_btn(_jar_rect(ji), _on_jar.bind(ji))
	if phone:   # 컴퓨터는 마우스를 올려서 봄
		_ghost_btn(Rect2(4 - ox, 4, 314 + ox, 104), _on_st.bind("me"))
		for fi in _foe_ids():
			_ghost_btn(_name_row(fi), _on_name.bind(fi))
	var hb := _btn("도움말", Vector2(226, 18) if not phone else Vector2(206, 16), Vector2(78, 32) if not phone else Vector2(98, 44), _open_help)
	_plank_style(hb)
	hb.add_theme_font_size_override("font_size", 15 if not phone else 19)
	queue_redraw()

func _on_pile(which: String) -> void:
	pile_view = "" if pile_view == which else which
	queue_redraw()

func _draw_pile_view(f: Font) -> void:
	if pile_view == "":
		return
	draw_rect(Rect2(-position, get_viewport_rect().size), Color(0.05, 0.03, 0.05, 0.62))
	if pile_view == "item":
		var ir := _pile_rect(_item_cells().size())
		_draw_panel(ir.grow(8))
		draw_string(f, ir.position + Vector2(20, 32), "아이템 %d개 (제물상에 올릴 것 고르기)" % items.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, fs(20))
		draw_string(f, ir.position + Vector2(20, 32), "밖을 누르면 닫혀요", HORIZONTAL_ALIGNMENT_RIGHT, ir.size.x - 40, fs(13), Color(0.65, 0.65, 0.7))
		if items.is_empty():
			draw_string(f, ir.position + Vector2(20, 100), "아이템이 없어요. 싸움판에서 주울 수 있어요", HORIZONTAL_ALIGNMENT_LEFT, -1, fs(18), Color(0.7, 0.7, 0.75))
		for c in _item_cells():
			_paint_item(f, c[0], c[2], c[0] == current_item())
			_count_badge(self, f, c[2], int(c[1]))
		return
	var src: Array = draw_pile if pile_view == "draw" else discard
	var cnt := {}
	for id in src:
		cnt[id] = int(cnt.get(id, 0)) + 1
	var ids := cnt.keys()
	ids.sort_custom(func(a, b): return CARDS[a]["name"] < CARDS[b]["name"])
	var w := 860.0
	var r := _pile_rect(ids.size())
	_draw_panel(r.grow(8))
	var title := ("뽑을 덱 %d장 (순서는 비밀)" if pile_view == "draw" else "버린 카드 %d장") % src.size()
	draw_string(f, r.position + Vector2(20, 32), title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs(20))
	draw_string(f, r.position + Vector2(20, 32), "카드를 누르면 자세히, 밖을 누르면 닫혀요", HORIZONTAL_ALIGNMENT_RIGHT, w - 40, fs(13), Color(0.65, 0.65, 0.7))
	if ids.is_empty():
		draw_string(f, r.position + Vector2(20, 100), "비어 있어요", HORIZONTAL_ALIGNMENT_LEFT, -1, fs(18), Color(0.7, 0.7, 0.75))
	for c in _pile_cells():
		var cr: Rect2 = c[1]
		_paint_card(f, c[0], cr)
		if c[2]:   # 겹칠 때는 장수를 카드 왼쪽 아래에
			cr = Rect2(cr.position + Vector2(24 - CARD_SZ.x, CARD_SZ.y - 24), CARD_SZ)
		_count_badge(self, f, cr, int(cnt[c[0]]))

# 펼친 덱의 카드 자리: [카드, 자리, 겹쳤는지]
func _pile_cells() -> Array:
	var ids := []
	for id in (draw_pile if pile_view == "draw" else discard):
		if not (id in ids):
			ids.append(id)
	ids.sort_custom(func(a, b): return CARDS[a]["name"] < CARDS[b]["name"])
	var r := _pile_rect(ids.size())
	var cols := maxi(5, ceili(ids.size() / 2.0))
	# 종류가 많으면 카드를 조금씩 겹침
	var step := minf(CARD_SZ.x + 20.0, (r.size.x - 56.0 - CARD_SZ.x) / maxf(1.0, cols - 1))
	var out := []
	for i in ids.size():
		out.append([ids[i], Rect2(r.position + Vector2(24 + (i % cols) * step, 58 + floori(i / float(cols)) * (CARD_SZ.y + 12.0)), CARD_SZ), step < CARD_SZ.x])
	return out

func _on_card(i: int) -> void:
	if info_on == "ghost" and _sheet_click():
		_build_battle_ui()
		return
	if suppress_click:
		suppress_click = false
		_build_battle_ui()
		return
	if game_over:
		return
	jar_sel = -1
	jar_aim = -1
	note_scene = ""
	var id: String = hand[i]
	if CARDS[id].get("instant", false) and aim == i:
		aim = -1
		_play_card(i, player)
	elif aim == i:
		aim = -1
		message = "카드 고르기를 그만뒀어요"
	else:
		aim = i
		message = "%s: %s. %s" % [CARDS[id]["name"], CARDS[id]["desc"], "색칠된 칸을 누르세요" if phone else "색칠된 칸을 클릭하세요 (오른쪽 클릭: 취소)"]
	_build_battle_ui()

func _on_end_turn() -> void:
	if show_t >= 0.0:
		return
	redo = {}
	aim = -1
	info_on = ""
	jar_sel = -1
	jar_aim = -1
	# 턴을 끝내면: 빙의로 끌려감 → 화상 → 귀신 차례
	var pre := _do_possess()
	if mode == "battle" and not game_over:
		pre += _burn_all()
	if mode == "battle" and not game_over and _show_start(pre):
		return   # 때리는 모습을 보여 준 뒤 _show_step 이 이어서 함
	if mode == "battle" and not game_over:
		_ghost_turn()
	_end_turn_rest(pre)

func _end_turn_rest(pre: String) -> void:
	if mode == "battle" and not game_over:
		message = pre + message
	if mode == "battle" and not game_over:
		guard = 0
		no_emo = false
		reflecting = false
		grappling = false
		counter = false
		free_move = 1 + extra_move
		trance = false
		fan_rage = false
		attacked = false
		moved_now = false
		tangle_me = false
		var me := cur
		for i in _foe_ids():
			_use_foe(i)
			tangled = false
			swapped = false
			if _jar_on("버려진 인형") and dist(ghost, player) == 1:
				_emo_add("집착", 1)
		_use_foe(me)
		_fix_active()
		turn += 1
		# 슬더스 방식: 매 턴 꽉 채우고, 남은 건 사라짐
		var bt := turn - battle_turn0 + 1
		action_tokens = action_max + (1 if "방울 끈" in relics and bt % 2 == 0 else 0)
		# 매 턴 받는 한을 먼저 쓴 셈 치고, 남은 것 중 명상 한만 다음 턴으로 넘어감
		calm_han = clampi(han_tokens, 0, calm_han)
		han_tokens = HAN_BASE + calm_han + next_turn_han + (1 if "향 주머니" in relics and bt % 2 == 1 else 0)
		next_turn_han = 0
		# 남은 패는 전부 버리고 새로 뽑기
		discard.append_array(hand)
		hand.clear()
		_draw_cards(DRAW_PER_TURN)
	_build_battle_ui()

# 펼친 아이템 카드 자리: [이름, 개수, 자리]
func _item_cells() -> Array:
	var cnt := {}
	for it in items:
		cnt[it] = int(cnt.get(it, 0)) + 1
	var r := _pile_rect(cnt.size())
	var out := []
	for k in cnt:
		var i := out.size()
		out.append([k, cnt[k], Rect2(r.position + Vector2(32 + (i % 5) * (CARD_SZ.x + 28.0), 58 + floori(i / 5.0) * (CARD_SZ.y + 12.0)), CARD_SZ)])
	return out

func _pile_rect(kinds: int) -> Rect2:
	var cols := maxi(5, ceili(kinds / 2.0))
	var w := 860.0
	var h := 62.0 + (2 if kinds > cols else 1) * (CARD_SZ.y + 14.0)
	return Rect2(640 - w / 2.0, maxf(12.0, 262.0 - h / 2.0), w, h)

func _pick_item(at: Vector2) -> void:
	for c in _item_cells():
		if (c[2] as Rect2).has_point(at):
			item_pick = items.find(c[0])
			message = "제물상에 올릴 아이템: " + current_item()
			_build_battle_ui()
			return

func _paint_item(f: Font, k: String, r: Rect2, picked: bool) -> void:
	var col := Color(0.6, 0.45, 0.95)
	draw_rect(r.grow(-6), Color(0.96, 0.91, 0.77))
	var inner := r.grow(-13)
	var art := Rect2(inner.position + Vector2(4, 4), Vector2(inner.size.x - 8, 98))
	draw_rect(art, Color(0.2, 0.17, 0.22))
	_draw_dot("item_" + String(THING_ART.get(k, "")), art.get_center())
	draw_rect(art, col.darkened(0.2), false, 2.0)
	var nb := Rect2(inner.position.x, art.end.y + 4, inner.size.x, 24)
	draw_rect(nb, col)
	draw_string(f, nb.position + Vector2(0, 18), k, HORIZONTAL_ALIGNMENT_CENTER, nb.size.x, 15 if not phone else 18, INK)
	draw_string(f, Vector2(inner.position.x, nb.end.y + (22 if not phone else 23)), "올릴 것" if picked else "누르면 고름", HORIZONTAL_ALIGNMENT_CENTER, inner.size.x, 14 if not phone else 17, INK_RED if picked else INK2)
	var ftex: Texture2D = card_frames.get("soothe", null)
	if ftex != null:
		draw_texture_rect(ftex, r, false)
	if picked:
		draw_rect(r.grow(2), Color(1.0, 0.82, 0.25), false, 4.0)

func _on_boost() -> void:
	boost = not boost and han_tokens >= 1
	message = "다음 한 풀기에 한 토큰을 써서 +20%" if boost else "+20%를 껐어요"
	_build_battle_ui()

# ================= 입력 =================
func _unhandled_input(event: InputEvent) -> void:
	if tall or (show_t >= 0.0 and mode == "battle"):
		return
	if event is InputEventMouse:
		event = make_input_local(event)
	if event is InputEventKey and event.pressed and event.keycode == KEY_R and game_over:
		_restart()
		return
	if help_page >= 0:
		if event is InputEventMouseButton and event.pressed:
			_help_click(event.position)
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
		if info_on == "ghost":
			if sheet_tab.has_point(event.position):
				sheet_all = not sheet_all
			else:
				info_on = ""
				var wh := pixel_to_hex(event.position)
				if event.button_index == MOUSE_BUTTON_LEFT and not sheet_box.has_point(event.position) and _tile_lines(wh).is_empty() and _walkable(wh):
					_walk(wh)   # 창 밖의 칸을 누르면 닫히면서 바로 움직임
			queue_redraw()
			return
		if pile_view != "" or st_view != "":
			if pile_view == "item":
				_pick_item(event.position)
			pile_view = ""
			st_view = ""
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
		if jar_aim >= 0:
			_leap(h)
			_build_battle_ui()
			return
		jar_sel = -1
		var go := aim < 0 and _walkable(h)   # 이름표에 가려도, 움직일 수 있는 칸이면 움직이는 게 먼저
		if aim < 0 and not phone and not go:
			for ti in _foe_ids():   # 머리 위 이름표를 누르면 그 귀신 고르기
				if _intent_rect(ti).has_point(event.position):
					info_on = ""
					_use_foe(ti)
					_build_battle_ui()
					return
		if aim < 0 and phone and not go:
			for ti in _foe_ids():
				if _atk_tag_rect(ti).grow(5 if not phone else 9).has_point(event.position):
					var again: bool = info_on == "attack" and info_idx == ti
					info_on = "" if again else "attack"
					info_idx = ti
					queue_redraw()
					return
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
				sheet_all = false
				info_idx = wi
			queue_redraw()
			return
		if phone and aim < 0 and h == player and _tile_lines(h).is_empty():
			info_on = ""
			_on_st("me")
			return
		var was_tile := info_on == "tile"
		info_on = ""
		if aim >= 0:
			var idx := aim
			aim = -1
			if CARDS[hand[idx]].get("instant", false):
				message = "카드 고르기를 그만뒀어요"
				_build_battle_ui()
				return
			_play_card(idx, h)
		elif _walkable(h):
			# 바로 옆의 표시된 칸: 처음 누르면 설명, 한 번 더 누르면 이동
			if not _tile_lines(h).is_empty() and not (was_tile and info_hex == h):
				info_on = "tile"
				info_hex = h
				_build_battle_ui()
				return
			_walk(h)
			return
		elif not _tile_lines(h).is_empty() and not (was_tile and info_hex == h):
			info_on = "tile"
			info_hex = h
		_build_battle_ui()

func _walk(h: Vector2i) -> void:
	redo = {}
	battle_log.append("%d턴 나: %s → %s 이동" % [turn, tile_name(player), tile_name(h)])
	player = h
	if free_move > 0:
		free_move -= 1
	else:
		action_tokens -= 1
	message = "이동했어요"
	_i_moved()
	if stains.has(player) and not game_over:
		_stain_penalty()
	_build_battle_ui()

# ================= 칸 설명 =================
const NO_HEX := Vector2i(99, 99)
var info_hex := NO_HEX

# 이 칸에 있는 특별한 것들의 설명 [글, 색, 크기]. 아무것도 없으면 빈 목록
func _tile_lines(h: Vector2i) -> Array:
	var out := []
	var sub := Color(0.85, 0.85, 0.88)
	for i in _foe_ids():
		var gd: Dictionary = _foe(i, "g")
		var who: String = gd["name"]
		if h in _foe(i, "danger"):
			var lane: bool = march_on and i == march_lead
			var burst: bool = lane or h in _foe(i, "blast_now") or (gd.get("stamp", false) and h in ink_now)
			var pns := []
			for pn in String(_foe(i, "cur_pattern")).split("+"):
				if pn != "charge":
					pns.append(_pat_name(gd, pn))
			out.append(["위험한 칸 · %s의 %s" % ["짚신" if lane else who, "+".join(PackedStringArray(pns))], Color(1, 0.5, 0.5), 17])
			out.append(["턴을 끝낼 때 여기 있으면 체력 -%d, %s +%d" % [MARCH_DMG if lane else HIT_DMG, gd["han"], 2 if burst else 1], Color(1, 1, 1), 14])
			if burst:
				out.append(["큰 공격이라 쌓인 %s 터져서 %s 돼요" % [_j(gd["han"], "이", "가"), _j(EMO_ST[gd["han"]], "이", "가")], EMO_COL[EMO_ST[gd["han"]]], 14])
			var ang: bool = _foe(i, "angry")
			if _foe(i, "chase_on") and not _foe(i, "no_follow") and not _foe(i, "chase_followed") and dist(h, _foe(i, "chase_center")) <= (2 if ang else 1):
				out.append(["추적: 여기서 벗어나면 한 칸 따라와요. 두 칸 떨어지면 안전해요", Color(1, 0.72, 0.4), 14])
		if h in _foe(i, "charge_warn"):
			out.append(["기를 모으는 칸 · " + who, Color(1, 0.85, 0.35), 17])
			out.append(["이번 턴은 안전하고, 다음 턴에 터져요. 맞으면 체력 -%d, 쌓인 %s 터져요" % [HIT_DMG, _j(gd["han"], "이", "가")], Color(1, 1, 1), 14])
		if h in _foe(i, "sweep_next"):
			out.append(["쓸기가 올 칸 · " + who, Color(1, 0.65, 0.35), 17])
			out.append(["다음 턴에 공격이 이 줄로 옮겨 와요", Color(1, 1, 1), 14])
	if h in inks:
		out.append(["먹물", Color(0.75, 0.78, 0.95), 17])
		out.append(["다음 턴에 문서가 이 칸을 쳐요. 맞으면 쌓인 억울이 터져요", Color(1, 1, 1), 14])
	if possess_dir != Vector2i.ZERO and h == player + possess_dir:
		out.append(["끌려갈 칸", Color(0.8, 0.6, 1.0), 17])
		out.append(["턴을 끝내면 귀신이 나를 이쪽으로 1칸 움직여요", Color(1, 1, 1), 14])
	if stains.has(h):
		out.append(["한 얼룩 · %d턴 남음" % int(stains[h]), Color(0.8, 0.55, 1.0), 17])
		out.append(["밟거나 위에 서 있으면 한 토큰 -1. 한 토큰이 없으면 체력 -%d" % HIT_DMG, Color(1, 1, 1), 14])
	if things.has(h):
		out.append(["놓인 물건 · %s" % things[h], Color(1, 0.9, 0.55), 17])
		out.append(["이 칸을 밟으면 주워요. 「제물상」 카드로 귀신에게 줄 수 있어요", Color(1, 1, 1), 14])
	if h in talismans:
		out.append(["내 부적", Color(0.95, 0.82, 0.3), 17])
		out.append(["귀신이 밟으면 진(陣) 피해 7", Color(1, 1, 1), 14])
	if traps.has(h):
		var fire: bool = traps[h] == "불"
		out.append(["불" if fire else "물웅덩이", Color(1.0, 0.6, 0.3) if fire else Color(0.45, 0.75, 1.0), 17])
		out.append(["귀신이 밟으면 진(陣) 피해 3" + ("" if fire else ", 슬픔 +2") + ". 나는 괜찮아요", Color(1, 1, 1), 14])
	if ropes.has(h):
		out.append(["금줄 · %d턴 남음" % int(ropes[h]), Color(0.95, 0.95, 0.8), 17])
		out.append(["귀신이 못 지나가요 (녹슨 가위는 끊고 지나가요)", Color(1, 1, 1), 14])
	for ob in obstacles:
		if h in ob["cells"]:
			out.append(["막힌 칸", Color(0.8, 0.78, 0.75), 17])
			out.append(["나도 귀신도 못 지나가요. 공격은 지나가요", Color(1, 1, 1), 14])
	if not out.is_empty() and h != player and dist(h, player) == 1 and can_move() and show_t < 0.0 and h in cells:
		out.append(["짧게 누르면 이동해요", sub, 13])
	return out

# ================= 그리기 =================
func _draw() -> void:
	var f := KFONT
	kw_main = []
	if not phone:
		draw_rect(Rect2(-position, get_viewport_rect().size).grow(20), Color(0.11, 0.09, 0.12))
	else:
		var vs := get_viewport_rect().size
		draw_rect(Rect2(-position, vs).grow(20), Color(0.11, 0.09, 0.12))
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
		_draw_reward(f)
		return
	if mode in ["shop", "event", "rest"]:
		_draw_room(f)
		return
	if mode == "result":
		_draw_scroll()
		_draw_land()
		draw_string(f, Vector2(440, 220), "결과 — 우두머리를 넘었어요!", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, INK)
		draw_string(f, Vector2(440, 280), "항아리에 봉인한 귀신: %d" % jars.size(), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, INK)
		var y := 315.0
		for j in jars:
			draw_string(f, Vector2(470, y), "- " + String(j["who"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, INK)
			y += 30
		draw_string(f, Vector2(440, y + 20), "얻은 재료: %d" % materials, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, INK)
		draw_string(f, Vector2(60, 670), message, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, INK)
		return
	var aim_id: String = hand[aim] if aim >= 0 and aim < hand.size() else ""
	var aim_col := Color(1.0, 0.6, 0.25)
	if aim_id != "" and CARDS[aim_id]["type"] == "attack" and KIND_COLOR.has(CARDS[aim_id].get("kind", "")):
		aim_col = KIND_COLOR[CARDS[aim_id]["kind"]]
	elif aim_id != "" and CARDS[aim_id]["type"] == "skill":
		aim_col = Color(0.4, 0.9, 0.8)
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
	for fi in ([] if show_t >= 0.0 and show_hit else _foe_ids()):   # 친 뒤에는 빨간 칸을 지움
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
		if possess_dir != Vector2i.ZERO and h == player + possess_dir and not game_over:
			draw_colored_polygon(hex_points(h, 7.0), Color(0.5, 0.25, 0.8, 0.45))
			draw_string(f, hex_to_pixel(h) + Vector2(-SIZE, 30), "끌려갈 칸", HORIZONTAL_ALIGNMENT_CENTER, SIZE * 2, fs(13), Color(0.9, 0.8, 1.0))
		if jar_aim >= 0 and _leap_ok(h):
			draw_colored_polygon(hex_points(h, 7.0), Color(1.0, 0.82, 0.35, 0.25))
			draw_polyline(inner, Color(1.0, 0.82, 0.35), 4.0)
		elif aim_id != "" and card_range(aim_id, h):
			draw_colored_polygon(hex_points(h, 7.0), Color(aim_col.r, aim_col.g, aim_col.b, 0.25))
			draw_polyline(inner, aim_col, 4.0)
		elif aim_id == "" and jar_aim < 0 and dist(h, player) == 1 and can_move() and show_t < 0.0 and _foe_at(h) < 0 and h in cells and not game_over:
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
		_ground(mc2 + Vector2(0, 11), 20.0, Color(0.85, 0.65, 1.0))
		if minion_tex != null:
			var msz := minion_tex.get_size() * PX
			var mb := sin(fx_clock * 3.0 + mc2.x * 0.05) * 1.5
			draw_texture_rect(minion_tex, Rect2((mc2 + Vector2(-msz.x / 2.0, 10 * SIZE / 36.0 - msz.y + mb)).round(), msz), false)
		else:
			var tri := PackedVector2Array([mc2 + Vector2(0, -12), mc2 + Vector2(11, 9), mc2 + Vector2(-11, 9)])
			draw_colored_polygon(tri, Color(0.62, 0.55, 0.78))
			draw_circle(mc2 + Vector2(-3, 1), 1.8, Color(0.1, 0.1, 0.15))
			draw_circle(mc2 + Vector2(3, 1), 1.8, Color(0.1, 0.1, 0.15))
		draw_string(KFONT, mc2 + Vector2(10, -8), str(int(mm["hp"])), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.85, 0.8, 1))
	for tk in things:
		var tp := hex_to_pixel(tk).round()
		draw_circle(tp, 27, Color(1, 0.9, 0.55, 0.16 + 0.08 * sin(fx_clock * 3.0)))
		if not _mark("thing_" + String(THING_ART[things[tk]]), tp):
			draw_string(f, tp + Vector2(-SIZE, 6), things[tk], HORIZONTAL_ALIGNMENT_CENTER, SIZE * 2, fs(14), Color(1, 0.9, 0.55))
	for ts in traps:
		if _mark("item_fire" if traps[ts] == "불" else "item_water", hex_to_pixel(ts).round()):
			continue
		var mc := hex_to_pixel(ts)
		var tc2 := Color(1.0, 0.5, 0.2) if traps[ts] == "불" else Color(0.4, 0.7, 1.0)
		draw_circle(mc, 13, Color(tc2, 0.55))
		draw_arc(mc, 13, 0, TAU, 24, tc2.lightened(0.3), 2.0)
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
	_draw_burst()
	_draw_player_shape(p + _hit_shift(-1))
	_draw_obstacles()
	if guard > 0:
		draw_arc(p, 25, 0, TAU, 32, EMO_COL["방어"], 3.0)
		if USE_FX:
			_draw_fx_at("shield", p + Vector2(0, 22), fx_clock, 1.3)
	_draw_fx_list(true)
	_draw_show()
	if phone:
		_draw_phone_battle(f, sel, aim_id)
		_draw_floats(f)
		_draw_jars(f)
		if info_on != "ghost":
			_hide_under(Rect2())
			_draw_info_popup(f)
		_draw_pile_view(f)
		_paint_cards(f)
		if info_on == "ghost":
			_draw_info_popup(f)
		_draw_tip(f)
		_draw_st_view(f)
		_draw_teach(f)
		return
	# 왼쪽 위: 층과 가진 것, 넋
	_draw_panel(TOP_R)
	draw_string(f, Vector2(24, 40), "턴 %d · 지도 %d/%d층" % [turn, cur_floor + 1, FLOORS], HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
	draw_string(f, Vector2(24, 63), "재료 %d · 조각 %d · 운 %+d%%" % [materials, shards, luck_bonus() + mind], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.82, 0.8, 0.78))
	_draw_mind(f, 24, 74, 276)
	if relics.size() > 0:
		draw_string(f, Vector2(24, 105), "유물: " + ", ".join(PackedStringArray(relics)), HORIZONTAL_ALIGNMENT_LEFT, 276, 14, Color(0.95, 0.85, 0.5))
	_draw_talk(f)
	_draw_orbs(f)
	_draw_life_bars(f, sel)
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
	# 오른쪽 위: 귀신 이름과 약점만
	_draw_panel(_name_panel())
	for fi in foes.size():
		_draw_foe_name(f, fi, fi == sel)
	_draw_jars(f)
	_draw_info_popup(f)
	_paint_cards(f)
	_draw_pile_view(f)
	_draw_teach(f)
	_draw_hover(f)

func _draw_floats(f: Font) -> void:
	# 떠오르는 글자
	for fl in floats:
		var tt: float = fl["t"]
		if tt < 0.0:
			continue   # 아직 닿기 전
		var fc: Color = fl["color"]
		fc.a = 1.0 - tt / 1.4
		draw_string(f, fl["pos"] + Vector2(0, -30 * tt), fl["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, fs(20), fc)

# 귀신 아래 공격 이름표 자리 (누르면 공격 설명)
func _atk_tag_rect(i: int) -> Rect2:
	return _intent_rect(i)

# 귀신 하나와 그 아래 공격 이름
func _draw_foe(f: Font, picked: bool) -> void:
	var gp := hex_to_pixel(ghost)
	if _is_pair() and picked and _foe_ids().size() > 1:
		draw_arc(gp + Vector2(0, 12), 26, 0, TAU, 32, Color(1, 0.95, 0.6, 0.8), 2.0)
	_ground(gp + Vector2(0, 14), 31.0, Color(1.0, 0.52, 0.45))
	_draw_ghost_shape(gp + _hit_shift(cur) + _show_shift(cur), g["grade"], node_type == "boss")
	# 다음 공격은 머리 위에 따로 (_draw_intent)
	if chase_on and show_t < 0.0:
		draw_arc(hex_to_pixel(chase_center), 12, 0, TAU, 20, Color(1, 0.6, 0.2), 3.0)

# 이름 아래: 감정과 약점
func _draw_traits(f: Font, at: Vector2, size: int) -> void:
	var han: String = g["han"]
	draw_string(f, at, han, HORIZONTAL_ALIGNMENT_LEFT, -1, size, EMO_COL[han])
	var w := f.get_string_size(han, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 14
	draw_string(f, at + Vector2(w, 0), "약점", HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.75, 0.75, 0.8))
	w += f.get_string_size("약점 ", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	for k in ["원", "근", "진"]:
		if float(g["resist"][k]) > 1.0:
			draw_string(f, at + Vector2(w, 0), KIND_LABEL[k], HORIZONTAL_ALIGNMENT_LEFT, -1, size, KIND_COLOR[k])
			w += f.get_string_size(KIND_LABEL[k] + " ", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

func _next_names() -> String:
	var out := []
	for fd in foe_defs:
		out.append("【%s】 %s (%s)" % [fd["grade"], fd["name"], fd["han"]])
	return " + ".join(PackedStringArray(out))

func _draw_deck_screen(f: Font) -> void:
	_draw_scroll()
	draw_string(f, Vector2(60, 66), "덱 짜기 — 다음 귀신: " + _next_names(), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, INK)
	draw_string(f, Vector2(60, 92), "눌러서 넣고 빼요. 꾹 누르면 자세히 볼 수 있어요", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, INK2)
	draw_string(f, Vector2(666, 138), "내 덱 %d / %d장" % [deck_total(), deck_max], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, INK_RED if deck_total() >= deck_max else INK)
	draw_rect(Rect2(638, 108, 2, 500), Color(INK2, 0.5))
	var note := deck_note if deck_note != "" else message
	if note != "":
		_wrap(f, 60, 616, 880, note, fs(17), INK_RED)


# ================= 지도 =================
const NODE_NAMES := {"ghost": "귀신", "pair": "귀신 둘", "elite": "강한 귀신", "shop": "상점", "event": "이벤트", "house": "버려진 집", "smith": "대장간", "rest": "쉼터", "boss": "우두머리"}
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
				elif r < 52: t = "event"
				elif r < 61: t = "house"
				elif r < 70: t = "smith" if fl >= 3 else "house"   # 대장간은 바칠 것이 모일 때쯤부터
				elif r < 79: t = "shop"
				elif r < 87: t = "rest"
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
	if mode != "map":
		new_ask = false
	mode = "map"
	aim = -1
	_save_game()
	_clear_ui()
	for fl in FLOORS:
		for i in map_nodes[fl].size():
			if available(fl, i):
				_ghost_btn(Rect2(node_pos(fl, i) - Vector2(36, 36), Vector2(130, 72)), _enter_node.bind(fl, i))
	_ghost_btn(Rect2(1100, 44, 112, 104), _show_bag)
	_btn("전투 기록", Vector2(1086, 160), Vector2(140, 42), _show_records)
	_btn("도움말", Vector2(58, 234), Vector2(140, 42), _open_help)
	if cur_floor >= 0:
		_btn("정말요?" if new_ask else "처음부터", Vector2(1086, 260 if _can_go_wide() else 210), Vector2(140, 42), _ask_new)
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
			g["hp"] = 120.0
			g["han_max"] = 90
			foe_defs = [g]
			_show_deck_screen()
		"shop":
			_open_shop()
		"event":
			_open_event()
		"rest":
			_open_rest()
		"house":
			_open_house()
		"smith":
			_open_smith()

func _draw_map(f: Font) -> void:
	_draw_scroll()
	_draw_land()
	_txt(f, Vector2(60, 82), "지도", fs(34))
	_txt(f, Vector2(60, 110), "빛나는 곳을 골라요", fs(17), INK2)
	_txt(f, Vector2(60, 146), "체력 %d · 재료 %d" % [player_hp, materials], fs(18))
	_txt(f, Vector2(60, 172), "덱 최대 %d장" % deck_max, fs(16), INK2)
	_txt(f, Vector2(60, 196), "매 턴 행동 %d · 한 %d" % [action_max, HAN_BASE], fs(16), INK2)
	_txt(f, Vector2(60, 220), "빈 항아리 %d · 조각 %d" % [empty_jars, shards], fs(16), INK2)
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
const BAG_TABS := ["카드", "물건", "유물", "항아리"]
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
	if bag_tab == 0 and n > 0:
		_btn("때리는 모습 보기", Vector2(890, 500), Vector2(290, 50), func(): _open_scene(_bag_list()[clampi(bag_sel, 0, n - 1)]))
	if bag_tab == 3 and bag_sel < jars.size():
		var on: bool = jars[bag_sel]["carry"]
		_btn("두고 가기" if on else "싸움에 들고 가기 (%d/%d)" % [_carried(), JAR_CARRY], Vector2(890, 590), Vector2(290, 46), _toggle_carry.bind(bag_sel), not on and _carried() >= JAR_CARRY)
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
	if bag_tab == 3:
		_show_bag()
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
			return items
		2:
			return relics + luck_objects
	var jl := []
	for j in jars:
		jl.append(j["who"])
	for k in empty_jars:
		jl.append("빈 항아리")
	if shards > 0:
		jl.append("항아리 조각")
	return jl

func _bag_text(k: String) -> String:
	if bag_tab == 1:
		return "「제물상」 카드로 귀신에게 바치는 물건이에요. 귀신이 바라는 물건이면 더 잘 통해요.\n\n대장간에 바치면 그 물건 주인의 카드를 만들 수 있어요.\n\n싸움판에서 줍거나 버려진 집에서 얻고, 바치면 없어져요."
	if bag_tab == 2:
		if RELICS.has(k):
			return "유물\n\n" + RELICS[k]
		var o: Dictionary = LUCK_OBJECTS[k]
		return "운 물건\n\n%s 운이 %d%% 올라가요." % ["어떤 귀신에게든" if o["han"] == "all" else "「%s」의 한을 풀 때" % o["han"], int(o["bonus"])]
	if k == "빈 항아리":
		return "한을 푼 귀신을 봉인하는 항아리예요. 귀신 하나에 항아리 하나가 들어요.\n\n쓰러트린 귀신은 봉인할 수 없어요."
	if k == "항아리 조각":
		return "%d개 있어요. 쉼터에서 %d개를 구우면 빈 항아리가 돼요.\n\n귀신을 쓰러트리거나 이벤트에서 얻어요." % [shards, SHARD_NEED]
	var han: String = _ghost_def(k).get("han", "")
	return "평소: %s\n깨우면: %s (그 싸움 동안 쉼)\n\n인연 「%s」: %s 귀신이 적으로 나오면 %s" % [JARS[k][0], JARS[k][1], BONDS[han][0], han, BONDS[han][1]]

func _card_type_color(c: Dictionary) -> Color:
	return {"attack": Color(0.72, 0.33, 0.12), "soothe": Color(0.42, 0.28, 0.66), "guard": Color(0.12, 0.45, 0.33)}.get(c["type"], Color(0.14, 0.36, 0.56))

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
			var tag: String = KIND_LABEL.get(c.get("kind", ""), "공격") if c["type"] == "attack" else {"soothe": "한 풀기", "guard": "방어"}.get(c["type"], "기술")
			_txt(f, r.position + Vector2(10, 46), tag, fs(14), col, 100, HORIZONTAL_ALIGNMENT_CENTER)
			_txt(f, r.position + Vector2(10, 74), label, 17 if label.length() <= 5 else 14, INK, 100, HORIZONTAL_ALIGNMENT_CENTER)
			_txt(f, r.position + Vector2(10, 100), "%d장" % int(owned[k]), fs(15), INK2, 100, HORIZONTAL_ALIGNMENT_CENTER)
			continue
		if bag_tab == 3:
			if k == "항아리 조각":
				_draw_dot("item_shard", mid)
			else:
				_draw_jar("" if k == "빈 항아리" else k, mid)
		else:
			_draw_dot("item_" + String(THING_ART.get(k, "")), mid)
		var held: bool = bag_tab == 3 and n < jars.size() and jars[n]["carry"]   # 싸움에 들고 가는 항아리
		_txt(f, Vector2(r.position.x - 4, r.end.y + 16), ("▶ " if held else "") + label, fs(14), INK_RED if held else INK, 128, HORIZONTAL_ALIGNMENT_CENTER)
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
		if sel == "항아리 조각":
			_draw_dot("item_shard", box.position + Vector2(175, 84))
		else:
			_draw_jar("" if sel == "빈 항아리" else sel, box.position + Vector2(175, 84))
	else:
		_draw_dot("item_" + String(THING_ART.get(sel, "")), box.position + Vector2(175, 84))
	_txt(f, box.position + Vector2(20, 184), sel, fs(24), INK, 310, HORIZONTAL_ALIGNMENT_CENTER)
	_rich(self, f, box.position + Vector2(28, 226), _bag_text(sel), 296, fs(18), INK)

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
	room_text = "떠돌이 상인이 보따리를 풀었어요. 카드를 누르면 자세히 볼 수 있어요."
	discard_mode = false
	_new_offer()
	shop_relic = _random_relic()
	shop_jar = randf() < 0.5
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
	if shop_jar:
		_btn("빈 항아리 (재료 5)", Vector2(414, 594), Vector2(260, 48), _buy_jar, materials < 5)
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

func _buy_jar() -> void:
	materials -= 5
	empty_jars += 1
	shop_jar = false
	room_text = "빈 항아리를 샀어요. 한을 푼 귀신을 봉인할 수 있어요."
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
	room_text = "떠돌이 상인이 보따리를 풀었어요. 카드를 누르면 자세히 볼 수 있어요."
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
		["쉬기: 체력 +10 (최대 %d)" % HP_MAX, _rest_choice.bind("hp")],
		["명상: 다음 싸움에서 한 토큰 +2 (쓸 때까지 남음)", _rest_choice.bind("han")],
		["항아리 굽기: 조각 %d개로 빈 항아리 (지금 %d개)" % [SHARD_NEED, shards], _rest_choice.bind("jar"), shards < SHARD_NEED],
	])

func _rest_choice(c: String) -> void:
	if c == "hp":
		player_hp = mini(player_hp + 10, HP_MAX)
		message = "푹 쉬었어요. 체력 %d" % player_hp
	elif c == "jar":
		shards -= SHARD_NEED
		empty_jars += 1
		message = "조각을 이어 붙여 빈 항아리를 구웠어요"
	else:
		first_turn_han_mod += 2
		message = "마음을 가다듬었어요. 다음 싸움에서 한 토큰 2개를 더 써요 (쓸 때까지 남아요)"
	_show_map()

# ---------- 버려진 집 ----------
func _open_house() -> void:
	mode = "event"
	event_id = "house"
	room_title = "버려진 집"
	room_text = "먼지 쌓인 궤짝에 낡은 물건 세 개가 들어 있어요. 하나만 가져갈 수 있어요."
	_room_buttons(_some_things(3).map(func(nm): return ["「%s」 가져가기" % nm, _take_thing.bind(nm)]))

func _take_thing(nm: String) -> void:
	items.append(nm)
	message = "버려진 집에서 「%s」%s 챙겼어요" % [nm, _j(nm, "을", "를").trim_prefix(nm)]
	_show_map()

# ---------- 귀신 대장간 ----------
# 물건 하나와 같은 감정의 귀신 카드를 바치면, 그 물건 주인 귀신의 아직 없는 카드가 1장 나옴
const SMITH_NEED := {"念": 2, "縛": 2, "怨": 3, "惡": 4, "神": 5}
var smith_thing := ""            # 바치려고 고른 물건
var smith_put := {}              # 바치려고 고른 카드 -> 장수
var smith_got := ""              # 방금 만든 카드

func _open_smith() -> void:
	mode = "event"
	event_id = "smith"
	room_title = "귀신 대장간"
	_smith_list()

func _thing_owner(nm: String) -> Dictionary:
	for gg in GHOSTS:
		if gg["item"] == nm:
			return gg
	return {}

# 그 물건으로 나올 수 있는, 아직 없는 카드
func _smith_pool(nm: String) -> Array:
	var who: String = _thing_owner(nm)["name"]
	var out := []
	for group in FOE_CARDS[KIN.get(who, who)]:
		for id in group:
			if int(owned.get(id, 0)) <= 0:
				out.append(id)
	return out

# 가진 귀신 카드 중 이 감정인 것
func _han_cards(han: String) -> Array:
	return GHOST_CARD_ORDER.filter(func(id): return int(owned.get(id, 0)) > 0 and _ghost_def(CARDS[id]["from"]).get("han", "") == han)

func _han_count(han: String) -> int:
	var n := 0
	for id in _han_cards(han):
		n += int(owned[id])
	return n

# 두 줄로 늘어놓는 단추들과 맨 아래 단추
func _smith_buttons(list: Array, bottom: Array) -> void:
	_clear_ui()
	for i in list.size():
		var b: Array = list[i]
		_btn(b[0], Vector2(664 + (i % 2) * 284, 352 + floori(i / 2.0) * 52), Vector2(276, 46), b[1], b[2])
	for i in bottom.size():
		var b: Array = bottom[i]
		_btn(b[0], Vector2(664 + i * 284, 628), Vector2(276, 46), b[1], b[2])
	queue_redraw()

func _smith_list() -> void:
	smith_thing = ""
	smith_put = {}
	smith_got = ""
	var names := []
	for nm in items:
		if not (nm in names):
			names.append(nm)
	room_text = "푸른 도깨비불이 타오르는 대장간이에요. 물건 하나와 그 감정의 귀신 카드를 바치면 새 귀신 카드를 만들어 줘요." if not names.is_empty() else "바칠 물건이 없어요. 물건은 싸움판에서 줍거나 버려진 집에서 얻어요."
	var list := []
	for nm in names.slice(0, 10):
		var o := _thing_owner(nm)
		var need: int = SMITH_NEED[o["grade"]]
		var none := _smith_pool(nm).is_empty()
		list.append(["%s · %s" % [nm, "다 가졌어요" if none else "%s %d/%d장" % [o["han"], mini(_han_count(o["han"]), need), need]], _smith_pick.bind(nm), none or _han_count(o["han"]) < need])
	_smith_buttons(list, [["나가기", _show_map, false]])

func _smith_pick(nm: String) -> void:
	smith_thing = nm
	smith_put = {}
	_smith_cards()

func _smith_left() -> int:
	var n: int = SMITH_NEED[_thing_owner(smith_thing)["grade"]]
	for id in smith_put:
		n -= int(smith_put[id])
	return n

func _smith_cards() -> void:
	var han: String = _thing_owner(smith_thing)["han"]
	var left := _smith_left()
	var put := []
	for id in smith_put:
		put.append("%s %d장" % [CARDS[id]["name"], smith_put[id]])
	room_text = "「%s」%s 함께 바칠 %s 카드를 고르세요. " % [smith_thing, _j(smith_thing, "과", "와").trim_prefix(smith_thing), han] + ("%d장 남았어요." % left if left > 0 else "이제 만들 수 있어요!") + ("\n바칠 카드: " + ", ".join(PackedStringArray(put)) if not put.is_empty() else "")
	var list := []
	for id in _han_cards(han).slice(0, 10):
		var rest := int(owned[id]) - int(smith_put.get(id, 0))
		list.append(["%s (%d장)" % [CARDS[id]["name"], rest], _smith_add.bind(id), rest <= 0 or left <= 0])
	_smith_buttons(list, [["다시 고르기", _smith_list, false], ["바치고 만들기", _smith_make, left > 0]])

func _smith_add(id: String) -> void:
	smith_put[id] = int(smith_put.get(id, 0)) + 1
	_smith_cards()

func _smith_make() -> void:
	var pool := _smith_pool(smith_thing)
	if pool.is_empty() or _smith_left() > 0 or not (smith_thing in items):
		return
	smith_got = pool.pick_random()   # 바치기 전에 정해서, 방금 바친 카드가 도로 나오지 않음
	items.erase(smith_thing)
	for id in smith_put:
		owned[id] = int(owned[id]) - int(smith_put[id])
		if int(owned[id]) <= 0:
			owned.erase(id)
	_fix_deck()
	owned[smith_got] = int(owned.get(smith_got, 0)) + 1
	room_text = "도깨비불 속에서 「%s」 카드가 나왔어요! 덱 짜기에서 넣을 수 있어요." % CARDS[smith_got]["name"]
	_smith_buttons([], [["더 만들기", _smith_list, items.is_empty()], ["나가기", _show_map, false]])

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
			_room_buttons([["기도한다: 체력 +10", _event_choice.bind(1)], ["제단을 뒤진다: 성수 카드 1장", _event_choice.bind(2)], ["그냥 지나간다", _show_map]])
		"gut":
			room_title = "굿판"
			room_text = "마을 공터에서 무당이 굿을 하고 있어요. 재료를 보태면 넋을 달래는 법이나 넋을 담는 항아리를 준대요."
			_room_buttons([["재료 2개를 보탠다: 한 풀기 카드 1장", _event_choice.bind(1), materials < 2], ["재료 3개를 보탠다: 빈 항아리", _event_choice.bind(2), materials < 3], ["그냥 지나간다", _show_map]])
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
			_room_buttons([["체력 10을 바친다: 유물 「방울 끈」", _event_choice.bind(1), "방울 끈" in relics or player_hp <= 10], ["재료를 모두 바친다: 유물 「향 주머니」", _event_choice.bind(2), "향 주머니" in relics or materials < 1], ["체력 10을 바친다: 빈 항아리", _event_choice.bind(3), player_hp <= 10], ["그냥 지나간다", _show_map]])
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
				_add_shard()
				room_text = "돌무더기 사이에서 항아리 조각을 주웠어요."
		"omikuji":
			if r < 30:
				deck_max = mini(deck_max + 2, 14)
				room_text = "대길(大吉)! 덱 최대 장수 +2 (지금 %d장)" % deck_max
			elif r < 70:
				materials += 2
				_add_shard()
				room_text = "길(吉). 재료 +2, 항아리 조각 +1"
			else:
				player_hp = maxi(player_hp - 5, 1)
				room_text = "흉(凶)... 체력 -5"
		"mahjong":
			if r < 50:
				materials += 2
				_add_shard()
				room_text = "이겼어요! 재료 +2, 항아리 조각 +1"
			else:
				materials -= 2
				room_text = "졌어요... 재료 -2"
		"chapel":
			if c == 1:
				player_hp = mini(player_hp + 10, HP_MAX)
				room_text = "따뜻한 빛이 감싸요. 체력 %d" % player_hp
			else:
				owned["water"] = int(owned.get("water", 0)) + 1
				room_text = "제단 밑에서 성수병을 찾았어요. 성수 카드 +1"
		"gut":
			if c == 2:
				materials -= 3
				empty_jars += 1
				room_text = "무당이 넋을 담는 항아리를 내줬어요. 빈 항아리 +1"
			else:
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
				player_hp -= 10
				relics.append("방울 끈")
				room_text = "체력 -10. 유물 「방울 끈」을 얻었어요: " + RELICS["방울 끈"]
			elif c == 3:
				player_hp -= 10
				empty_jars += 1
				room_text = "체력 -10. 산신령이 묵은 항아리를 내줬어요. 빈 항아리 +1"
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
	_draw_dot("node_rest" if mode == "rest" else ("node_" + event_id if event_id in ["house", "smith"] else "node_event"), Vector2(1176, 154))
	draw_string(f, Vector2(690, 160), room_title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs(30), INK)
	draw_multiline_string(f, Vector2(690, 214), room_text, HORIZONTAL_ALIGNMENT_LEFT, 510, fs(19), 4, INK)
	if event_id == "smith" and mode == "event":
		info = "바친 물건과 카드는 돌아오지 않아요"
		if smith_got != "":
			_draw_big_card(f, smith_got, Rect2(814, 352, 260, 266))
	draw_string(f, Vector2(690, 322), info, HORIZONTAL_ALIGNMENT_LEFT, 520, fs(15), INK2)

# 정해진 높이에 다 들어가는 가장 큰 글자 (컴퓨터 13, 폰 16보다 작아지지 않음)
func _fit_size(f: Font, t: String, w: float, h: float, big: int) -> int:
	var z := big
	while z > (16 if phone else 13) and f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, w, z).y > h:
		z -= 1
	return z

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
	if c.has("mind"):
		cost = "행동%d 넋%d" % [int(c["act"]), int(c["mind"])]
	var sub: String = ("공격 · " + KIND_LABEL.get(c["kind"], "") + " · " + cost) if attack else (("한 풀기 · " + c["method"] + " · 행동1") if c["type"] == "soothe" else ("방어 · " if c["type"] == "guard" else "기술 · ") + cost)
	if c.has("role"):
		sub = c["role"] + " · " + (KIND_LABEL.get(c["kind"], "") + " · " if attack else "") + cost
	draw_string(f, r.position + Vector2(14, top + (50 if phone else 48)), sub, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 28, fs(14), strip)
	var ds := _fit_size(f, c["desc"], r.size.x - 28, r.size.y - top - 60.0, fs(15))
	_rich(self, f, r.position + Vector2(14, top + 72), c["desc"], r.size.x - 28, ds, INK)
	var dh := f.get_multiline_string_size(c["desc"], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 28, ds).y
	if top + 72.0 - fs(15) + dh < r.size.y - 10.0 - fs(14) + 4.0:   # 설명이 길면 글자가 겹치지 않게 뺌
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
	if card_view != "":
		help_node.queue_redraw()
	if cv_hold != "":
		cv_time += delta
		if cv_time >= HOLD_SEC:
			deck_press = Vector2(-1, -1)   # 손을 떼도 덱에 넣고 빼지 않게
			_open_card(cv_hold)
	delta = _hit_step(delta)
	fx_clock += delta
	if not fx_list.is_empty():
		for e in fx_list:
			e["t"] = float(e["t"]) + delta * float(e["speed"])
		fx_list = fx_list.filter(func(e): return not _fx_done(e))
		queue_redraw()
	elif mode == "map":
		queue_redraw()   # 갈 수 있는 곳이 은은하게 빛나게
	elif mode == "battle" and (guard > 0 or (not stains.is_empty() and _stain_fx() != "")):
		queue_redraw()
	if mode == "battle" and not phone and not card_btns.is_empty():
		var mp := get_local_mouse_position()
		var hv := -1
		if hover_card >= 0 and hover_card < hand.size() and card_rect(hover_card).has_point(mp) and (mp.y >= CARD_Y_LOW or not (pixel_to_hex(mp) in cells)):   # 올라온 카드가 칸을 가리지 않게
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
	ui.modulate = Color(0.42, 0.4, 0.42) if mode == "battle" and pile_view != "" else Color.WHITE
	if mode == "battle" and not phone:
		var hw := _hover_at(get_local_mouse_position())
		if hw != hover_who:
			hover_who = hw
			hover_t = 0.0
		elif hw != "":
			hover_t += delta
	if hold_idx >= 0 and tip_idx < 0:
		hold_time += delta
		if hold_time >= HOLD_SEC:
			suppress_click = true
			if hold_idx < hand.size():
				_open_card(hand[hold_idx])
			hold_idx = -1
			queue_redraw()
	if atk_anim_t >= 0.0:
		atk_anim_t += delta
		if atk_anim_t > ATK_FRAME_TIME * 4.5:
			atk_anim_t = -1.0
		queue_redraw()
	if mode == "battle" and not game_over:
		queue_redraw()   # 귀신 그림이 둥둥 떠 있게
	if not tips.is_empty() and mode == "battle":
		tip_t += delta
		if tip_t > 6.5:
			tip_t = 0.0
			tips.pop_front()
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
	if c["type"] in ["skill", "guard"]:
		return ""
	if c["type"] == "soothe":
		var k := known_react(c["method"])
		if k == "?":
			return "반응 ? (처음 써 봄)"
		var rr := reaction_for(id)
		return "%s · %s · 운 %+d%%" % [rr, OUTCOME_HINT[rr], chance_for(id)]
	if not CARD_BASE.has(id):
		return ""
	var mult: float = g["resist"].get(c["kind"], 1.0)
	var dmg: float = roundf(_my_dmg(CARD_BASE[id]) * mult * (1.5 if vulnerable else 1.0)) + _st("녹")
	var word := "보통"
	if mult > 1.0:
		word = "약점"
	elif mult < 1.0:
		word = "강함"
	var warn := ""
	if g["reflect"] and c["kind"] == "원":
		warn = " · 반사! 내 체력 -%d" % REFLECT_DMG
	return "피해 %d (%s)%s" % [int(dmg), word, warn]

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
	run["companions"] = jars.size()
	if not runs.has(run):
		runs.append(run)
		while runs.size() > 30:
			runs.pop_front()
	_save_runs()

func _finish_run(result: String) -> void:
	if run.get("result", "") != "":
		return
	_clear_game()
	run["result"] = result
	run["deck"] = deck_counts.duplicate()
	run["luck"] = luck_objects.duplicate()
	run["companions"] = jars.size()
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
	lines.append("운 물건: " + ", ".join(PackedStringArray(r.get("luck", []))) + "   봉인한 귀신 %d" % int(r.get("companions", 0)))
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


func _walkable(h: Vector2i) -> bool:
	return h in cells and _foe_at(h) < 0 and _minion_at(h) < 0 and dist(h, player) == 1 and can_move()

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
	if c["type"] in ["skill", "guard"]:
		lines.append("%s 카드 · 행동 토큰 %d%s%s" % [c.get("role", "방어" if c["type"] == "guard" else "기술"), int(c["act"]), " + 한 토큰 %d" % int(c["han"]) if int(c["han"]) > 0 else "", " + 넋 %d" % int(c["mind"]) if c.has("mind") else ""])
		lines.append(c["desc"])
		return "\n".join(PackedStringArray(lines))
	if c["type"] == "attack":
		lines.append("%s 카드 · %s · 행동 토큰 1 + %s" % [c.get("role", "공격"), KIND_LABEL.get(c["kind"], c["kind"]), "넋 %d" % int(c["mind"]) if c.has("mind") else "한 토큰 1"])
	else:
		lines.append("한 풀기 카드 · %s · 행동 토큰 1%s" % [c["method"], " + 한 토큰 1 (+20% 켜짐)" if boost else ""])
	lines.append(c["desc"])
	if g.is_empty():   # 아직 싸운 귀신이 없음 (게임을 새로 켠 때)
		return "\n".join(PackedStringArray(lines))
	if c["type"] == "soothe":
		var k := known_react(c["method"])
		if k == "?":
			lines.append("이 귀신의 반응: ? (한 번 써 보면 점사로 알게 돼요)")
		else:
			lines.append("이 귀신의 반응: %s (%s) · 운 %+d%% (결과가 한 단계 좋아질 확률)" % [k, OUTCOME_HINT[k], chance_for(id)])
		lines.append("결과: -10 크게 풀림 / -5 풀림 / 0 없음 / +10 쌓임 / +15 쌓이고 화남")
	else:
		var mult: float = g["resist"][c["kind"]]
		var word := "보통"
		if mult > 1.0:
			word = "약점 (1.25배)"
		elif mult < 1.0:
			word = "강함 (0.75배)"
		lines.append("이 귀신에게: %s" % word)
		if g["reflect"] and c["kind"] == "원":
			lines.append("주의: 이 귀신은 원(遠) 공격을 되돌려요 (내 체력 -%d)" % REFLECT_DMG)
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
		_hurt_me(HIT_DMG, "얼룩")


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
		draw_texture_rect(_white(gt) if _flashing(cur) else gt, Rect2((foot - Vector2(sz.x / 2.0, sz.y)).round(), sz), false)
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

# 발밑 그림자와 빛 고리: 어두운 바닥에서 누가 어디 서 있는지 한눈에
func _ground(c: Vector2, w: float, col: Color) -> void:
	draw_set_transform(c, 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, w, Color(col, 0.2))
	draw_circle(Vector2.ZERO, w * 0.8, Color(0.03, 0.02, 0.04, 0.6))
	draw_arc(Vector2.ZERO, w, 0, TAU, 36, Color(col, 0.85), 3.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_player_shape(c: Vector2) -> void:
	_ground(c + Vector2(0, 13), 29.0, Color(0.45, 0.95, 0.75))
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
		draw_texture_rect(_white(player_tex) if _flashing(-1) else player_tex, Rect2((feet - Vector2(sz.x / 2.0, sz.y)).round(), sz), false)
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
	_paint_card(f, hand[i], card_rect(i), aim == i, game_over or not can_afford(hand[i]))

# 카드 설명에서 피해만 뽑아 짧게 (숫자를 바꾸면 여기도 저절로 바뀜)
var power_cache := {}
func _power_text(c: Dictionary) -> String:
	var d: String = c["desc"]
	if power_cache.has(d):
		return power_cache[d]
	var out := "피해 0" if c["type"] == "attack" else ""
	var re := RegEx.create_from_string("(\\d+)의 피해")
	var m := re.search(d)
	if m != null:
		out = "피해 " + m.get_string(1)
		if "두 번" in d:
			out += "×2"
		elif "세 번" in d:
			out += "×3"
		var up := RegEx.create_from_string("(?:있으면|아래면) (\\d+)").search(d)
		if up != null:
			out += "~" + up.get_string(1)
		if "칸마다 " in d:
			out = "칸마다 " + m.get_string(1)
	power_cache[d] = out
	return out

# 카드 한 장 (싸움의 손패와 덱 짜기에서 같이 씀)
func _paint_card(f: Font, id: String, r: Rect2, picked := false, dim := false, ci: CanvasItem = self) -> void:
	var c: Dictionary = CARDS[id]
	var attack: bool = c["type"] == "attack"
	var frame: Color = Color(0.95, 0.55, 0.2) if attack else {"skill": Color(0.45, 0.75, 1.0), "guard": Color(0.35, 0.82, 0.68)}.get(c["type"], Color(0.6, 0.45, 0.95))
	var ink := Color(0.18, 0.13, 0.18)
	# 테두리와 한지 바탕
	var ftex: Texture2D = card_frames.get(c["type"], null)
	var inner := r.grow(-5)
	if ftex != null:
		ci.draw_rect(r.grow(-6), Color(0.96, 0.91, 0.77))
		inner = r.grow(-13)
	else:
		ci.draw_rect(r, frame.darkened(0.35))
		ci.draw_rect(inner, Color(0.96, 0.91, 0.77))
	# 그림 칸
	var art := Rect2(inner.position + Vector2(4, 4), Vector2(inner.size.x - 8, 72 if ftex != null else 84))
	ci.draw_rect(art, Color(0.2, 0.17, 0.22))
	if card_icons.has(id):
		var isz: Vector2 = card_icons[id].get_size() * PX
		ci.draw_texture_rect(card_icons[id], Rect2((art.get_center() - isz / 2.0).round(), isz), false)
	else:
		ci.draw_string(f, art.position + Vector2(0, 58), String(c["name"]).left(1), HORIZONTAL_ALIGNMENT_CENTER, art.size.x, 40, frame.lightened(0.2))
	ci.draw_rect(art, frame.darkened(0.2), false, 2.0)
	# 이름 띠
	var nb := Rect2(inner.position.x, art.end.y + 4, inner.size.x, 22)
	ci.draw_rect(nb, frame)
	ci.draw_string(f, nb.position + Vector2(0, 17), c["name"], HORIZONTAL_ALIGNMENT_CENTER, nb.size.x, (18 if String(c["name"]).length() <= 5 else (15 if String(c["name"]).length() <= 6 else 13)) if phone else (15 if String(c["name"]).length() <= 6 else 13), ink)
	# 속성 / 종류 표
	var tag := ""
	var tag_col := Color(0.85, 0.8, 0.7)
	if attack and KIND_LABEL.has(c["kind"]):
		tag = KIND_LABEL[c["kind"]]
		tag_col = KIND_COLOR[c["kind"]]
	elif c["type"] == "soothe":
		var k := known_react(c["method"])
		tag = "%s %s" % [c["method"], k if k != "?" else "?"]
	else:
		tag = "방어 %d" % int(c["guard"]) if c["type"] == "guard" else "기술"
		if c["type"] == "guard":
			tag_col = Color(0.6, 0.93, 0.82)
	if c.has("role"):
		tag = c["role"]
		tag_col = {"쌓기": Color(0.98, 0.8, 0.45), "터뜨리기": Color(1.0, 0.58, 0.4), "특수": Color(0.5, 0.92, 0.82)}[tag]
	# 속성표 옆에 피해 숫자표
	var pw := _power_text(c)
	var tw := f.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + (12 if pw == "" else 8)
	var pwid := 0.0 if pw == "" else f.get_string_size(pw, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 8
	var tr := Rect2(nb.get_center().x - (tw + pwid) / 2.0, nb.end.y + 3, tw, 17)
	ci.draw_rect(tr, tag_col)
	ci.draw_rect(tr, ink, false, 1.0)
	ci.draw_string(f, tr.position + Vector2(6 if pw == "" else 4, 13), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ink)
	if pw != "":
		var pr := Rect2(tr.end.x, tr.position.y, pwid, 17)
		ci.draw_rect(pr, Color(0.62, 0.16, 0.14))
		ci.draw_rect(pr, ink, false, 1.0)
		ci.draw_string(f, pr.position + Vector2(4, 13), pw, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0.95, 0.88))
	# 설명
	ci.draw_multiline_string(f, Vector2(inner.position.x + 8, tr.end.y + 14), c.get("short", c["desc"]), HORIZONTAL_ALIGNMENT_LEFT, inner.size.x - 14, 12, 3 if ftex == null else 2, Color(0.28, 0.22, 0.2))
	if ftex != null:
		ci.draw_texture_rect(ftex, r, false)
	# 왼쪽 위 비용 (초록 = 행동, 보라 = 한)
	var act_cost := int(c.get("act", 1))
	var han_cost := 1 if (attack or (boost and c["type"] == "soothe")) else 0
	if c.has("han"):
		han_cost = int(c["han"])
	var cc := r.position + Vector2(4, 4)
	_token(ci, f, "t_act", cc, str(act_cost), true)
	if han_cost > 0:
		var hc := cc + Vector2(0, 40)
		_token(ci, f, "t_han", hc, str(han_cost), true)
	if c.has("mind"):   # 청록 = 넋
		var hm := cc + Vector2(0, 36)
		ci.draw_circle(hm, 15, ink)
		ci.draw_circle(hm, 13, Color(0.45, 0.92, 0.82))
		ci.draw_string(f, hm + Vector2(-13, 7), str(int(c["mind"])), HORIZONTAL_ALIGNMENT_CENTER, 26, 18, ink)
	if picked:
		ci.draw_rect(r, Color(1, 0.8, 0.1), false, 4.0)
	if dim:
		ci.draw_rect(r, Color(0, 0, 0, 0.5))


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
		lines.append(["체력 %d / %d" % [int(mm["hp"]), int(MINION_HP)], Color(1, 1, 1), 14])
		lines.append(["떠돌다 내 옆에 오면 닿아서 다음 턴 한 -1", Color(0.85, 0.85, 0.85), 13])
		lines.append(["잡으면 다음 턴 한 +1", Color(0.7, 1, 0.7), 13])
	elif info_on == "tile":
		lines = _tile_lines(info_hex)
		at = hex_to_pixel(info_hex)
		if lines.is_empty():
			info_on = ""
			return
		if dist(info_hex, player) == 1 and can_move() and info_hex in cells and _foe_at(info_hex) < 0 and _minion_at(info_hex) < 0:
			lines.append(["한 번 더 누르면 여기로 움직여요", Color(0.6, 0.9, 1.0), 14])
	elif info_on == "attack":
		if info_idx < 0 or info_idx >= foes.size() or String(_foe(info_idx, "foe_end")) != "":
			info_on = ""
			return
		at = hex_to_pixel(_foe(info_idx, "ghost"))
		lines.append(["%s의 이번 공격" % String(_foe(info_idx, "g")["name"]), Color(1, 1, 1), 17])
		var pat := String(_foe(info_idx, "cur_pattern"))
		for pn in pat.split("+"):
			lines.append(["「%s」" % _pat_name(_foe(info_idx, "g"), pn).trim_suffix("!"), Color(1, 0.6, 0.6), 16])
			lines.append([PATTERN_TEXT.get(pn, ""), Color(1, 1, 1), 14])
		if pat != "rest" and pat != "charge":
			lines.append(["맞으면 체력 -%d, %s" % [MARCH_DMG if pat == "march" else HIT_DMG, _foe(info_idx, "g")["han"]] + " 쌓임", Color(1, 0.8, 0.5), 14])
		if _foe(info_idx, "angry"):
			lines.append(["화나서 더 넓게 침", Color(1, 0.5, 0.4), 14])
		if _foe(info_idx, "shrink") or _foe(info_idx, "no_follow"):
			lines.append(["공격 칸이 줄어 있음", Color(0.7, 1, 0.7), 14])
	else:
		if phone:
			_draw_foe_sheet(f)
		return   # 컴퓨터는 _draw_hover 가 맨 위에 그림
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
	return _rich(self, f, Vector2(x, y + size), text, w, size, col) + 4 - size

# ================= 상태 이상 낱말: 색을 넣고, 누르면 뜻이 나옴 =================
# 밝은 종이 위에서 쓰는 진한 색 (어두운 바탕에서는 EMO_COL)
const KW_PAPER := {"분노": Color(0.75, 0.16, 0.1), "집착": Color(0.5, 0.2, 0.72), "슬픔": Color(0.1, 0.36, 0.7), "억울": Color(0.45, 0.4, 0.2),
	"화상": Color(0.8, 0.32, 0.0), "얽힘": Color(0.6, 0.15, 0.65), "눈물": Color(0.0, 0.45, 0.72), "업보": Color(0.38, 0.35, 0.3),
	"녹": Color(0.55, 0.3, 0.08), "먹물": Color(0.25, 0.27, 0.45), "낙인": Color(0.62, 0.42, 0.0), "방어": Color(0.02, 0.45, 0.36)}
const KW_FROM := {"화상": "분노를 터뜨리면 생겨요", "얽힘": "집착을 터뜨리면 생겨요", "눈물": "슬픔을 터뜨리면 생겨요", "업보": "억울을 터뜨리면 생겨요",
	"녹": "녹슨 가위 항아리로 생겨요", "먹물": "거짓을 쓴 붓 항아리로 생겨요", "낙인": "구겨진 문서 항아리로 생겨요", "방어": "방어 카드를 쓰면 생기고, 턴이 끝나면 사라져요"}
const KW_CALM := {"분노": "분노가 쌓인 숫자예요", "집착": "집착이 쌓인 숫자예요", "슬픔": "슬픔이 쌓인 숫자예요", "억울": "억울이 쌓인 숫자예요"}
var kw_re: RegEx = null
var kw_cache := {}
var kw_main := []        # 화면에 그린 낱말 자리 [자리, 낱말]
var kw_help := []        # 맨 위 창에 그린 낱말 자리
var kw_on := ""          # 뜻을 보고 있는 낱말
var kw_box := Rect2()

# 줄바꿈은 draw_multiline_string 과 똑같고, 상태 이상 낱말만 색을 넣어 그림. 글의 아래쪽 y 를 돌려줌
func _rich(ci: CanvasItem, f: Font, at: Vector2, text: String, w: float, size: int, col: Color) -> float:
	var h := f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, w, size).y
	if kw_re == null:
		kw_re = RegEx.create_from_string("분노|집착|슬픔|억울|화상|얽힘|눈물|업보|먹물|낙인|방어|녹(?!슨)")
	if kw_re.search(text) == null:
		ci.draw_multiline_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, w, size, -1, col)
		return at.y + h
	var key := "%s|%d|%d" % [text, int(w), size]
	if not kw_cache.has(key):
		if kw_cache.size() > 300:
			kw_cache.clear()
		kw_cache[key] = _rich_parts(f, text, w, size)
	var paper := col.get_luminance() < 0.45
	var list: Array = kw_help if ci == help_node else kw_main
	for q in kw_cache[key]:   # [글, x, y, 낱말, 폭]
		var pos := at + Vector2(q[1], q[2])
		if q[3] == "":
			ci.draw_string(f, pos, q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
			continue
		var kc: Color = KW_PAPER[q[3]] if paper else EMO_COL[q[3]]
		ci.draw_string(f, pos, q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, size, kc)
		ci.draw_rect(Rect2(pos.x, roundf(pos.y + size * 0.18), q[4], 2), Color(kc, 0.75))   # 밑줄 = 누를 수 있음
		list.append([Rect2(pos.x, pos.y - size, q[4], size * 1.3).grow(4 if not phone else 9), q[3]])
	return at.y + h

func _rich_parts(f: Font, text: String, w: float, size: int) -> Array:
	var tp := TextParagraph.new()
	tp.width = w
	tp.add_string(text, f, size)
	var ts := TextServerManager.get_primary_interface()
	var out := []
	var y := 0.0
	for i in tp.get_line_count():
		var ra := tp.get_line_range(i)
		var line := text.substr(ra.x, ra.y - ra.x)
		var rid := tp.get_line_rid(i)
		var from := 0
		for m in kw_re.search_all(line) + [null]:
			var to: int = line.length() if m == null else m.get_start()
			if to > from:
				out.append([line.substr(from, to - from).replace("\n", ""), _sel_x(ts, rid, ra.x + from, ra.x + to).x, y, "", 0.0])
			if m != null:
				var sx := _sel_x(ts, rid, ra.x + m.get_start(), ra.x + m.get_end())
				out.append([m.get_string(), sx.x, y, m.get_string(), sx.y - sx.x])
				from = m.get_end()
		y += tp.get_line_size(i).y
	return out

func _sel_x(ts: TextServer, rid: RID, a: int, b: int) -> Vector2:
	var se := ts.shaped_text_get_selection(rid, a, b)
	return se[0] if not se.is_empty() else Vector2.ZERO

func _kw_at(list: Array, p: Vector2) -> String:
	for i in range(list.size() - 1, -1, -1):
		if (list[i][0] as Rect2).has_point(p):
			return list[i][1]
	return ""

func _kw_open(k: String, p: Vector2) -> void:
	kw_on = k
	kw_box = Rect2(p, Vector2.ZERO)
	help_node.queue_redraw()

func _draw_kw() -> void:
	var n := help_node
	var f := KFONT
	var k := kw_on
	var lines := []
	if EMO_ST.has(k):
		lines.append(["%s. %d까지 쌓여요" % [KW_CALM[k], EMO_MAX], Color(1, 1, 1)])
		lines.append(["터뜨리면 그 숫자만큼 %s 바뀌어요" % (EMO_ST[k] + ("로" if EMO_ST[k] in ["눈물", "업보"] else "으로")), EMO_COL[EMO_ST[k]]])
		lines.append(["%s: %s" % [EMO_ST[k], ST_FOE[EMO_ST[k]]], Color(0.85, 0.83, 0.8)])
	else:
		lines.append([KW_FROM[k], Color(0.85, 0.83, 0.8)])
		if ST_FOE.has(k):
			lines.append(["귀신에게 있으면: " + ST_FOE[k], Color(1, 1, 1)])
		if ST_ME.has(k):
			lines.append([("나에게 있으면: " if ST_FOE.has(k) else "") + ST_ME[k], Color(1, 1, 1)])
		if k != "방어":
			lines.append(["%d까지 쌓이고, 턴이 끝날 때마다 3분의 1씩 줄어요" % ST_MAX if k != "낙인" else "낙인이 있는 동안에는 낙인만 3분의 1씩 줄어요", Color(0.85, 0.83, 0.8)])
	var side := mode == "battle" and card_view == ""   # 싸움 중에는 판을 안 가리게 왼쪽 쪽지 폭에 맞춤
	var w := 380.0 if not phone else 470.0
	if side:
		w = 332.0 if not phone else 310.0 + ox
	var z := fs(16)
	var hh := 66.0
	for l in lines:
		hh += f.get_multiline_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, w - 40, z).y + 6
	if kw_box.size == Vector2.ZERO:   # 누른 낱말 바로 아래, 자리가 없으면 위
		var p := kw_box.position
		var y := p.y + 20
		if y + hh > 710:
			y = maxf(6.0, p.y - 26 - hh)
		kw_box = Rect2(6 - ox if side else clampf(p.x - 60, 8 - ox, 1272 + ox - w), y, w, hh)
	var r := kw_box
	n.draw_rect(r.grow(3), INK2)
	n.draw_rect(r, Color(0.13, 0.1, 0.12))
	n.draw_rect(r, EMO_COL[k], false, 2.0)
	var ic := _st_icon(k)
	if ic != null:
		n.draw_texture_rect(ic, Rect2((r.position + Vector2(18, 14)).round(), ic.get_size() * PX), false)
	n.draw_string(f, r.position + Vector2(56, 36), k, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, EMO_COL[k])
	var yy := r.position.y + 54
	for l in lines:
		n.draw_multiline_string(f, Vector2(r.position.x + 20, yy + z), l[0], HORIZONTAL_ALIGNMENT_LEFT, w - 40, z, -1, l[1])
		yy += f.get_multiline_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, w - 40, z).y + 6

# ================= 감정과 상태 이상 =================
# 감정은 쌓이기만 하고(50까지), 터뜨리면 상태 이상 숫자가 됨. 상태 이상은 턴이 끝날 때마다 3분의 1씩 줄어듦
const HP_MAX := 25
const HIT_DMG := 5
const REFLECT_DMG := 2      # 거울이 원(遠) 공격을 되돌릴 때
const EMO_MAX := 50         # 감정
const ST_MAX := 50          # 상태 이상
const EMO_ST := {"분노": "화상", "집착": "얽힘", "슬픔": "눈물", "억울": "업보"}
const EMO_COL := {"분노": Color(0.95, 0.42, 0.3), "집착": Color(0.78, 0.52, 1.0), "슬픔": Color(0.45, 0.72, 1.0), "억울": Color(0.95, 0.93, 0.85),
	"화상": Color(1.0, 0.5, 0.25), "얽힘": Color(0.78, 0.52, 1.0), "눈물": Color(0.45, 0.75, 1.0), "업보": Color(0.97, 0.95, 0.88),
	"녹": Color(0.85, 0.58, 0.35), "먹물": Color(0.62, 0.64, 0.75), "낙인": Color(1.0, 0.82, 0.3), "방어": Color(0.4, 0.9, 0.78)}
const ST_FOE := {"화상": "턴이 끝날 때 귀신이 숫자만큼 피해", "얽힘": "귀신이 움직이면 숫자만큼 피해 (한 턴에 한 번)", "눈물": "귀신이 맞을 때마다 한이 숫자만큼 줄어듦",
	"업보": "귀신이 공격하면 귀신도 숫자만큼 피해", "녹": "귀신이 맞는 피해가 숫자만큼 늘어남", "먹물": "귀신이 치는 칸이 숫자만큼 줄어듦", "낙인": "있는 동안 다른 상태 이상이 안 줄어듦"}
const ST_ME := {"화상": "턴이 끝날 때 내가 숫자만큼 피해", "얽힘": "내가 움직이면 숫자만큼 피해 (한 턴에 한 번)", "눈물": "내가 맞을 때 넋이 숫자만큼 줄어듦", "업보": "내가 공격 카드를 쓰면 나도 숫자만큼 피해", "방어": "이번 턴에 맞는 피해를 숫자만큼 줄임"}

# 지금 귀신
var emo := {}
var st := {}
var tangled := false             # 이번 턴에 얽힘 피해를 받음
var swapped := false             # 바꿔치기 당함: 자기 공격에 맞음
var no_follow := false           # 공격 칸이 깎여서 추적이 안 따라옴
var blast_now: Array[Vector2i] = []   # 이번에 터지는, 기를 모은 칸
var big_t := -9                  # 마지막으로 기를 모은 턴
# 나
var my_emo := {}
var my_st := {}
var tangle_me := false
var mind := 0                    # 넋 -20 ~ 20
var trance := false              # 접신: 이번 턴 카드 1.5배
var possess_dir := Vector2i.ZERO   # 빙의: 턴 끝에 끌려갈 방향
var moved_now := false           # 이번 턴에 움직임
var attacked := false            # 이번 턴에 공격 카드를 씀
var hit_set := {}                # 이번 카드로 맞힌 귀신 -> 공격 속성
var hit_any := false
var fan_rage := false            # 부채 항아리: 이번 턴 공격 2배
var extra_move := 0              # 왼짝 항아리: 공짜 이동 +
var mirror_curse := false        # 거울 항아리: 나를 때리면 업보
var traps := {}                  # 칸 -> "불" / "물"
var st_view := ""                # 상태 설명 창: "me" / "foe0" / ""

func _emo(k: String) -> int:
	return int(emo.get(k, 0))

func _st(k: String) -> int:
	return int(st.get(k, 0))

func _emo_add(k: String, n: int) -> void:
	if foe_end != "":
		return
	var was := _emo(k)
	emo[k] = mini(was + n, EMO_MAX)
	if emo[k] > was:
		_float("%s +%d" % [k, emo[k] - was], hex_to_pixel(ghost) + Vector2(-26, -66), EMO_COL[k])
	_teach("쌓기", "감정이 쌓였어요. 그대로는 안 아프고, 터뜨리기 카드로 터뜨리면 상태 이상이 돼요")

func _st_add(k: String, n: int) -> void:
	if foe_end != "" or n <= 0:
		return
	st[k] = mini(_st(k) + n, ST_MAX)
	_float("%s %d" % [k, st[k]], hex_to_pixel(ghost) + Vector2(-26, -66), EMO_COL[k])
	_teach("적" + k, "%s: %s. 턴이 끝날 때마다 3분의 1씩 줄어요" % [k, ST_FOE[k]])

# 턴이 끝날 때 3분의 1이 줄어듦 (반올림, 1은 없어짐)
func _fade(n: int) -> int:
	return 0 if n <= 1 else n - roundi(n / 3.0)

func _fade_all(d: Dictionary) -> void:
	for k in (["낙인"] if int(d.get("낙인", 0)) > 0 else d.keys()):   # 낙인이 있으면 낙인만 줄고 나머지는 그대로
		d[k] = _fade(int(d[k]))
		if d[k] <= 0:
			d.erase(k)

# 쌓인 감정을 모두 상태 이상으로
func _burst(k: String) -> int:
	var n := _emo(k)
	if n <= 0 or foe_end != "":
		return 0
	emo.erase(k)
	_st_add(EMO_ST[k], n)
	battle_log.append("%d턴 나: %s %d → %s %d (%s)" % [turn, k, n, EMO_ST[k], _st(EMO_ST[k]), _who()])
	return n

func _my_emo_add(k: String, n: int) -> void:
	var was := int(my_emo.get(k, 0))
	my_emo[k] = mini(was + n, EMO_MAX)
	_teach("나쌓", "귀신한테 맞아서 %s 나한테 쌓였어요. 기를 모은 큰 공격에 맞으면 터져요" % _j(k, "이", "가"))

func _my_burst(k: String) -> int:
	var n := int(my_emo.get(k, 0))
	if n <= 0:
		return 0
	my_emo.erase(k)
	var s: String = EMO_ST[k]
	my_st[s] = mini(int(my_st.get(s, 0)) + n, ST_MAX)
	_float("%s %d!" % [s, my_st[s]], hex_to_pixel(player) + Vector2(-26, -66), EMO_COL[s])
	_teach("나" + s, "쌓인 감정이 터져서 상태 이상 「%s」에 걸렸어요. %s" % [s, ST_ME[s]])
	return n

# 상태 이상 피해 (약점·녹·눈물과 상관없음)
func _hurt_foe(n: int, why: String) -> void:
	if foe_end != "" or n <= 0:
		return
	ghost_hp -= n
	_impact(cur, 0.0, Vector2.ZERO, "")
	_float("-%d %s" % [n, why], hex_to_pixel(ghost) + Vector2(-30, -40), EMO_COL.get(why, Color(1, 0.8, 0.5)))
	battle_log.append("%d턴 귀신: %s 피해 %d (%s)" % [turn, why, n, tile_name(ghost)])
	if ghost_hp <= 0:
		_foe_die()

func _hurt_me(n: int, why := "") -> void:
	if n <= 0 or game_over:
		return
	player_hp -= n
	_impact(-1, 3.0 if n >= 10 else (2.0 if why == "" else 0.8), hex_to_pixel(player) - hex_to_pixel(ghost), "" if why == "" and g["name"] in NO_THUD else "hit_me")
	_float(("-%d %s" % [n, why]).strip_edges(), hex_to_pixel(player) + Vector2(-16, -34), Color(1, 0.35, 0.35))
	if why != "":
		battle_log.append("%d턴 나: %s 피해 %d" % [turn, why, n])
	if player_hp <= 0:
		_lose()

# ---------- 넋 ----------
func _mind_add(d: int) -> void:
	var was := mind
	mind = clampi(mind + d, -20, 20)
	if mind != was:
		_float("넋 %+d" % (mind - was), hex_to_pixel(player) + Vector2(18, -58), Color(0.55, 0.95, 0.85) if d > 0 else Color(0.6, 0.65, 0.8))
	if mind == 20:
		_teach("접신", "넋이 가득 찼어요! 「접신」 단추를 누르면 이번 턴 한 토큰 +2, 카드 피해 1.5배예요")
	elif mind == -20:
		_teach("빙의", "넋이 바닥났어요. 다음 턴이 끝날 때 귀신이 나를 1칸 움직여요. 보라색 칸이 끌려갈 칸이에요")

func _on_trance() -> void:
	if mind < 20:
		return
	redo = {}
	han_tokens += 2
	trance = true
	mind = 5
	message = "접신! 이번 턴 한 토큰 +2, 카드 피해 1.5배"
	battle_log.append("%d턴 나: 접신" % turn)
	_build_battle_ui()

func _can_stand(h: Vector2i) -> bool:
	return h in cells and h != player and _foe_at(h) < 0 and _minion_at(h) < 0

# 빙의: 다음 턴 끝에 끌려갈 방향을 미리 정함 (붉은 칸 쪽부터)
func _pick_possess() -> void:
	if mind > -20 or possess_dir != Vector2i.ZERO:
		return
	var opts := []
	var bad := []
	for d in DIRS:
		if _can_stand(player + d):
			opts.append(d)
			if _in_danger(player + d):
				bad.append(d)
	if not opts.is_empty():
		possess_dir = bad.pick_random() if not bad.is_empty() else opts.pick_random()

func _do_possess() -> String:
	if possess_dir == Vector2i.ZERO:
		return ""
	var to := player + possess_dir
	possess_dir = Vector2i.ZERO
	mind = -10
	if not _can_stand(to):
		return "빙의됐지만 막혀서 안 움직였어요. "
	battle_log.append("%d턴 나: 빙의되어 %s → %s" % [turn, tile_name(player), tile_name(to)])
	player = to
	_i_moved()
	return "빙의! 귀신이 나를 끌고 갔어요. "

# ---------- 물건 줍기 ----------
func _some_things(n: int) -> Array:
	var l := ITEMS.duplicate()
	l.shuffle()
	return l.slice(0, n)

# 귀신이 바라는 물건 하나와 다른 물건 하나. 어느 쪽이 진짜인지는 안 알려 줌
func _place_things() -> void:
	things.clear()
	var wants := []
	for fo in foes:
		wants.append(fo["g"].get("item", ""))
	var names := [wants.pick_random(), ITEMS.filter(func(k): return not (k in wants)).pick_random()]
	# 걸어서 갈 수 있는 칸 중에서
	var seen := {player: 0}
	var line := [player]
	while not line.is_empty():
		var at: Vector2i = line.pop_front()
		for d in DIRS:
			var h: Vector2i = at + d
			if h in cells and not seen.has(h):
				seen[h] = int(seen[at]) + 1
				line.append(h)
	var spots := seen.keys().filter(func(h): return int(seen[h]) >= 2 and _foe_at(h) < 0 and _minion_at(h) < 0)
	spots.shuffle()
	for nm in names:
		for h in spots:
			if not things.has(h) and things.keys().all(func(o): return dist(o, h) >= 3):
				things[h] = nm
				break

func _pick_thing() -> void:
	if not things.has(player) or game_over:
		return
	var nm: String = things[player]
	things.erase(player)
	items.append(nm)
	item_pick = items.size() - 1   # 방금 주운 것이 제물상에 올릴 것이 됨
	message += "  「%s」%s 주웠어요!" % [nm, _j(nm, "을", "를").trim_prefix(nm)]
	_float("%s 주움" % nm, hex_to_pixel(player) + Vector2(-34, -58), Color(1, 0.9, 0.55))
	battle_log.append("%d턴 나: 물건 「%s」 주움 (%s)" % [turn, nm, tile_name(player)])

func _i_moved() -> void:
	_pick_thing()
	moved_now = true
	var n := int(my_st.get("얽힘", 0))
	if n > 0 and not tangle_me:
		tangle_me = true
		_hurt_me(n, "얽힘")

# 턴을 끝낼 때 화상
func _burn_all() -> String:
	var out := ""
	var me := cur
	for i in _foe_ids():
		_use_foe(i)
		var n := _st("화상")
		if n <= 0:
			continue
		if _bond("분노"):
			_st_add("녹", 1)
		_hurt_foe(n, "화상")
		out += "%s 화상 피해 %d. " % [_who(), n]
		if mode != "battle" or game_over:
			return out
	if foe_end == "" and String(_foe(me, "foe_end")) == "":
		_use_foe(me)
	_fix_active()
	var mn := int(my_st.get("화상", 0))
	if mn > 0:
		_hurt_me(mn, "화상")
		out += "나도 화상 피해 %d. " % mn
	_fade_all(my_st)
	return out

# ---------- 귀신이 움직였을 때 ----------
func _foe_step(to: Vector2i, pushed: bool) -> void:
	ghost = to
	if ghost in talismans:
		talismans.erase(ghost)
		_fx("burst", hex_to_pixel(ghost) + Vector2(0, 14), 1.36)
		var km := message
		hit_ghost("진", 7.0)
		if not _alive():
			return
		message = km + "  귀신이 부적을 밟았어요! " + message
		battle_log.append("%d턴 귀신: 부적을 밟음 (%s)" % [turn, tile_name(ghost)])
		if _jar_on("거짓을 쓴 붓"):
			_emo_add("억울", 2)
	if traps.has(ghost):
		var kind: String = traps[ghost]
		traps.erase(ghost)
		var km2 := message
		hit_ghost("진", 3.0)
		if not _alive():
			return
		message = km2 + ("  귀신이 불을 밟았어요! " if kind == "불" else "  귀신이 물웅덩이를 밟았어요! ") + message
		battle_log.append("%d턴 귀신: %s 밟음 (%s)" % [turn, "불을" if kind == "불" else "물웅덩이를", tile_name(ghost)])
		if kind == "물":
			_emo_add("슬픔", 2)
	_tangle()
	if pushed and _alive() and _jar_on("짚신 오른짝"):
		_st_add("얽힘", 1)

func _tangle() -> void:
	var n := _st("얽힘")
	if n <= 0 or tangled or not _alive():
		return
	tangled = true
	_hurt_foe(n, "얽힘")

func _open_for_foe(h: Vector2i) -> bool:
	return h in cells and h != player and not ropes.has(h) and _minion_at(h) < 0

# 지금 귀신을 나한테서 멀리 밀기. 지나간 칸들을 돌려줌
func _push(n: int) -> Array[Vector2i]:
	var left: Array[Vector2i] = []
	for k in n:
		var to := ghost + _push_dir()
		if _foe_at(to) >= 0:
			_bump(to)
			break
		if not _open_for_foe(to):
			break
		left.append(ghost)
		_foe_step(to, true)
		if not _alive():
			break
	return left

# 지금 귀신을 내 쪽으로 끌기. 끌려온 칸 수
func _pull(n: int, hurt := 0.0) -> int:
	var done := 0
	for k in n:
		var best := ghost
		for d in DIRS:
			var h: Vector2i = ghost + d
			if _open_for_foe(h) and _foe_at(h) < 0 and dist(h, player) < dist(best, player):
				best = h
		if best == ghost or dist(best, player) < 1:
			break
		_foe_step(best, true)
		done += 1
		if not _alive():
			break
		if hurt > 0.0:
			_atk("진", hurt)
			if not _alive():
				break
	return done

# 공격 칸 줄이기: 나한테 가까운 칸부터 지움
func _cut_tiles(n: int) -> void:
	if n <= 0 or danger.is_empty():
		return
	var ds := danger.duplicate()
	ds.sort_custom(func(a, b): return dist(a, player) < dist(b, player))
	for h in ds.slice(0, n):
		danger.erase(h)
	no_follow = true

# ---------- 내 공격 ----------
func _my_dmg(base: float, foe := true) -> float:
	var b := base
	if foe and _jar_on("불탄 부채") and _emo("분노") > 0:
		b += 3.0
	if foe and _jar_on("구겨진 문서") and _st("업보") > 0:
		b += 3.0
	if moved_now and not attacked and _jar_on("짚신 왼짝"):
		b += 3.0
	if charge_ready:
		b *= 2.0
	if fan_rage:
		b *= 2.0
	if trance:
		b *= 1.5
	return b

func _atk(kind: String, base: float) -> void:
	hit_set[cur] = kind
	hit_any = true
	hit_ghost(kind, _my_dmg(base))

func _atk_minion(i: int, base: float) -> void:
	hit_any = true
	_hit_minion(i, _my_dmg(base, false))

# 카드 한 장을 다 쓴 뒤
func _after_card() -> void:
	if not hit_any:
		return
	hit_any = false
	charge_ready = false
	if mode == "battle" and not game_over:
		var me := cur
		for i in hit_set:
			if String(_foe(i, "foe_end")) != "":
				continue
			_use_foe(i)
			if not attacked and _jar_on("찢어진 우산"):
				_emo_add("슬픔", 1)
			if hit_set[i] == "근" and _jar_on("녹슨 가위"):
				_emo_add("분노", 1)
		_use_foe(me)
		var n := int(my_st.get("업보", 0))
		if n > 0:
			_hurt_me(n, "업보")
	attacked = true
	hit_set.clear()

# ================= 귀신 카드: 쌓기 / 터뜨리기 / 특수 =================
# 한을 풀면 그 귀신의 쌓기·터뜨리기·특수가 1장씩 나오고 하나를 고름
const FOE_CARDS := {
	"불탄 부채": [["g_flame"], ["b_ember"], ["s_firewind", "s_ash"]],
	"녹슨 가위": [["a_rust", "g_fork"], ["b_snip"], ["s_finish", "s_cutoff"]],
	"찢어진 우산": [["g_rain"], ["b_umbrella"], ["s_shower", "s_cover"]],
	"금 간 항아리": [["a_leak"], ["b_pour"], ["s_clear", "s_fill"]],
	"버려진 인형": [["a_thread"], ["b_knot"], ["s_swap", "s_play"]],
	"깨진 거울": [["g_star", "g_far"], ["b_mirror"], ["g_reflect", "s_look"]],
}
# 아직 자기 카드가 없는 귀신은 같은 감정 귀신의 카드가 나옴
const KIN := {"짚신 왼짝": "버려진 인형", "짚신 오른짝": "버려진 인형", "거짓을 쓴 붓": "깨진 거울", "구겨진 문서": "깨진 거울"}

func _ghost_key(nm: String) -> String:
	for gg in GHOSTS:
		if String(gg["name"]) in nm:
			return gg["name"]
	return nm

func _ghost_def(nm: String) -> Dictionary:
	for gg in GHOSTS:
		if String(gg["name"]) in nm:
			return gg
	return {}

func _play_ghost_card(id: String, h: Vector2i) -> void:
	_pay_card(id)
	match id:
		"g_flame":
			_atk("원", 3.0)
			_emo_add("분노", 2)
		"b_ember":
			message = _burst_text("분노")
		"s_firewind":
			for l in _push(2):
				if l != ghost and l != player:
					traps[l] = "불"
			if _alive():
				message = "불바람! 귀신이 밀려난 자리에 불이 남았어요"
		"s_ash":
			_atk("원", 16.0 if _st("화상") > 0 else 10.0)
		"a_rust":
			_atk("근", 6.0)
			_emo_add("분노", 1)
		"g_fork", "b_pour":
			# 겨눈 줄(두 갈래는 반대쪽 줄도)에 있는 귀신·잡귀를 모두 침
			var ai := _axis_dir(h)
			var lines: Array[Vector2i] = []
			for k in range(1, 4):
				lines.append(player + DIRS[ai] * k)
				if id == "g_fork":
					lines.append(player + DIRS[(ai + 3) % 6] * k)
			var base := 6.0 if id == "g_fork" else 3.0
			var notes := []
			for i in range(minions.size() - 1, -1, -1):
				if minions[i]["pos"] in lines:
					_atk_minion(i, base)
					notes.append(message)
			for i in _foe_ids():
				if _foe(i, "ghost") in lines and mode == "battle" and not game_over:
					_use_foe(i)
					_atk("원" if id == "g_fork" else "진", base)
					notes.append(message)
					if _alive():
						if id == "g_fork":
							_emo_add("분노", 1)
						else:
							notes.append(_burst_text("슬픔"))
			if not game_over:
				message = " / ".join(PackedStringArray(notes)) if not notes.is_empty() else "맞은 게 없어요"
		"b_snip":
			_atk("근", 3.0)
			if _alive():
				message += "  " + _burst_text("분노")
		"s_finish":
			_atk("근", 16.0 if ghost_hp <= float(g["hp"]) / 2.0 else 10.0)
		"s_cutoff":
			var had := danger.size()
			_cut_tiles(ceili(had / 2.0))
			message = "잘라 냈어요! 귀신의 공격 칸이 %d칸에서 %d칸으로 줄었어요" % [had, danger.size()]
		"g_rain":
			_multi("원", 3.0, 2)
			_emo_add("슬픔", 2)
		"s_shower":
			_multi("원", 3.0, 3)
		"a_leak":
			traps[h] = "물"
			message = "물웅덩이를 놓았어요. 귀신이 밟으면 피해 3, 슬픔 2"
		"a_thread":
			_atk("원", 3.0)
			_emo_add("집착", 2)
		"b_knot":
			var bt := _burst_text("집착")
			var k2 := _pull(1)
			if _alive():
				message = bt + (" 귀신을 1칸 끌어왔어요" if k2 > 0 else "")
		"s_swap":
			var mine := player
			player = ghost
			swapped = true
			_foe_step(mine, true)
			if _alive():
				message = "귀신과 자리를 바꿨어요! 공격 칸에 선 귀신은 자기 공격에 맞아요"
			if not game_over:
				_i_moved()
			if stains.has(player) and not game_over:
				_stain_penalty()
		"s_play":
			var kp := _pull(4, 3.0)
			if _alive():
				message = "귀신을 %d칸 끌어왔어요" % kp + (". 칸마다 피해!" if kp > 0 else "")
		"g_star":
			_atk("원", 7.0)
			_emo_add("억울", 1)
		"g_far":
			_atk("진", 3.0)
			if _alive():
				_emo_add("억울", 2)
				_push(1)
		"b_mirror":
			_atk("원", 3.0)
			if _alive():
				message += "  " + _burst_text("억울")

func _multi(kind: String, base: float, n: int) -> void:
	var notes := []
	for k in n:
		if not _alive():
			return
		_atk(kind, base)
		notes.append(message)
	if _alive():
		message = " / ".join(PackedStringArray(notes))

func _burst_text(k: String) -> String:
	var n := _burst(k)
	return "%s %d만큼 터뜨려 %s %d!" % [k, n, EMO_ST[k], _st(EMO_ST[k])] if n > 0 else "쌓인 %s 없어요" % _j(k, "이", "가")

# 누르면 바로 쓰는 귀신 카드
func _play_instant(id: String) -> bool:
	match id:
		"b_umbrella":
			_pay_card(id)
			var notes := []
			for i in _foe_ids():
				if dist(_foe(i, "ghost"), player) == 1 and mode == "battle" and not game_over:
					_use_foe(i)
					var t := _burst_text("슬픔")
					_push(1)
					notes.append(t)
			if not game_over:
				message = "우산을 펼쳤어요. " + (" / ".join(PackedStringArray(notes)) if not notes.is_empty() else "주변에 귀신이 없어요")
		"s_clear":
			_pay_card(id)
			my_emo.clear()
			message = "맑은 물로 나한테 쌓인 감정을 씻어 냈어요"
		"s_fill":
			_pay_card(id)
			charge_ready = true
			message = "가득 채웠어요. 다음 공격 피해 2배"
		"g_reflect":
			_pay_card(id)
			counter = true
			message = "되비추기: 이번 턴에 맞으면 귀신에게 피해 10"
		"s_look":
			var unknown := []
			for mm in ["달래기", "사연 묻기", "타이르기", "아이템 주기"]:
				if known_react(mm) == "?":
					unknown.append(mm)
			if unknown.is_empty():
				message = "이 귀신의 반응은 이미 다 알아요 (카드는 그대로)"
				return false
			_pay_card(id)
			var pick: String = unknown.pick_random()
			if not mugarok.has(g["name"]):
				mugarok[g["name"]] = {}
			mugarok[g["name"]][pick] = g["react"][pick]
			_save_mugarok()
			message = "거울에 비친 마음: %s → %s" % [pick, g["react"][pick]]
	return true

# ================= 넋항아리 =================
# 빈 항아리로 한을 푼 귀신을 봉인. 평소엔 늘 켜져 있고, 깨우면 센 효과를 한 번 내고 그 싸움 동안 쉼
const JAR_CARRY := 3
const SHARD_NEED := 3
const JARS := {
	"찢어진 우산": ["턴마다 첫 공격에 슬픔 +1", "모든 귀신의 슬픔을 눈물로 터뜨림"],
	"금 간 항아리": ["눈물 있는 귀신은 한 풀기 +20%", "2칸 안 귀신에게 눈물 3"],
	"불탄 부채": ["분노가 쌓인 귀신에게 피해 +3", "이번 턴 공격 피해 2배"],
	"녹슨 가위": ["근(近) 공격에 분노 +1", "고른 귀신에게 녹 4"],
	"버려진 인형": ["턴마다 내 옆 귀신에게 집착 +1", "고른 귀신에게 얽힘 3, 내 쪽으로 2칸 끌기"],
	"짚신 왼짝": ["움직인 뒤 첫 공격 피해 +3", "이번 싸움 동안 공짜 이동 +1"],
	"짚신 오른짝": ["귀신을 밀거나 끌면 얽힘 1", "2칸을 뛰고 옆 귀신에게 얽힘 2"],
	"깨진 거울": ["공격을 막으면 억울 +2", "이번 싸움 동안 나를 때린 귀신에게 업보 2"],
	"거짓을 쓴 붓": ["부적을 밟은 귀신에게 억울 +2", "고른 귀신에게 먹물 3"],
	"구겨진 문서": ["업보 있는 귀신에게 피해 +3", "고른 귀신에게 낙인 3"],
}
const BONDS := {"슬픔": ["장마", "눈물이 한을 두 배로 줄임"], "분노": ["쇳물", "화상 피해마다 녹 1"], "집착": ["동여맴", "얽힌 귀신은 1칸 덜 움직임"], "억울": ["누명", "업보 피해가 옆의 다른 적에게도 감"]}
var empty_jars := 1
var shards := 0
var jars: Array = []             # 봉인한 귀신 {who, carry}
var bjars: Array = []            # 이번 싸움에 든 항아리 {who, used}
var jar_sel := -1
var jar_aim := -1                # 짚신 오른짝: 뛸 칸 고르는 중
var shop_jar := false

func _carried() -> int:
	var n := 0
	for j in jars:
		if j["carry"]:
			n += 1
	return n

func _jar_on(who: String) -> bool:
	for j in bjars:
		if j["who"] == who and not j["used"]:
			return true
	return false

# 인연: 든 항아리와 같은 감정의 귀신이 적으로 있으면 켜짐 (항아리를 깨워도 이어짐)
func _bond(han: String) -> bool:
	var mine := false
	for j in bjars:
		if _ghost_def(j["who"]).get("han", "") == han:
			mine = true
	if not mine:
		return false
	for i in _foe_ids():
		if String(_foe(i, "g")["han"]) == han:
			return true
	return false

func _jar_rect(i: int) -> Rect2:
	return Rect2(964, int(_name_panel().end.y) + 8 + i * 80, 304 + ox, 74)

func _on_jar(i: int) -> void:
	if _sheet_click():
		return
	if game_over or i >= bjars.size():
		return
	redo = {}
	aim = -1
	var j: Dictionary = bjars[i]
	if j["used"]:
		message = "「%s」 항아리는 이번 싸움에서 이미 깨웠어요" % j["who"]
	elif jar_sel == i:
		jar_sel = -1
		_wake_jar(i)
	else:
		jar_sel = i
		jar_aim = -1
		message = "「%s」 항아리: %s. 한 번 더 누르면 깨워요" % [j["who"], JARS[j["who"]][1]]
	_build_battle_ui()

func _wake_jar(i: int) -> void:
	var who: String = bjars[i]["who"]
	if who == "짚신 오른짝":
		jar_aim = i
		message = "뛸 칸을 누르세요 (2칸 떨어진 빈칸)"
		return
	var me := cur
	var out := ""
	match who:
		"찢어진 우산", "금 간 항아리":
			var n := 0
			for f in _foe_ids():
				_use_foe(f)
				if who == "찢어진 우산":
					n += _burst("슬픔")
				elif dist(ghost, player) <= 2:
					_st_add("눈물", 3)
					n += 1
			_use_foe(me)
			if n == 0:
				message = "쌓인 슬픔이 없어요" if who == "찢어진 우산" else "2칸 안에 귀신이 없어요"
				return
			out = "슬픔이 모두 눈물이 됐어요!" if who == "찢어진 우산" else "눈물 3!"
		"불탄 부채":
			fan_rage = true
			out = "이번 턴 공격 피해 2배!"
		"녹슨 가위":
			_st_add("녹", 4)
			out = "%s에게 녹 4!" % _who()
		"버려진 인형":
			_st_add("얽힘", 3)
			var k := _pull(2)
			out = "얽힘 3!" + (" %d칸 끌어왔어요" % k if k > 0 else "")
		"짚신 왼짝":
			extra_move += 1
			free_move += 1
			out = "이번 싸움 동안 공짜 이동 +1!"
		"깨진 거울":
			mirror_curse = true
			out = "이제 나를 때리는 귀신은 업보 2를 받아요!"
		"거짓을 쓴 붓":
			_st_add("먹물", 3)
			_cut_tiles(3)
			out = "먹물 3! %s의 공격 칸이 줄었어요" % _who()
		"구겨진 문서":
			_st_add("낙인", 3)
			out = "%s에게 낙인 3!" % _who()
	bjars[i]["used"] = true
	battle_log.append("%d턴 나: 항아리 「%s」 깨움" % [turn, who])
	if _alive():
		message = "「%s」 항아리를 깨웠어요. %s" % [who, out]

func _leap_ok(h: Vector2i) -> bool:
	return dist(h, player) == 2 and _can_stand(h)

func _leap(h: Vector2i) -> void:
	var i := jar_aim
	jar_aim = -1
	if not _leap_ok(h):
		message = "2칸 떨어진 빈칸으로만 뛸 수 있어요"
		return
	bjars[i]["used"] = true
	battle_log.append("%d턴 나: 항아리 「짚신 오른짝」 깨워 %s로 뜀" % [turn, tile_name(h)])
	player = h
	message = "훌쩍 뛰었어요!"
	var me := cur
	for f in _foe_ids():
		_use_foe(f)
		if dist(ghost, player) == 1:
			_st_add("얽힘", 2)
	_use_foe(me)
	_i_moved()
	if stains.has(player) and not game_over:
		_stain_penalty()

func _add_shard(n := 1) -> void:
	shards += n

func _toggle_carry(i: int) -> void:
	if jars[i]["carry"]:
		jars[i]["carry"] = false
	elif _carried() < JAR_CARRY:
		jars[i]["carry"] = true
	_show_bag()

# ================= 상태 표시 그리기 =================
# 문양 + 숫자. 감정은 속이 빈 문양, 터진 상태 이상은 같은 모양의 꽉 찬 문양. 누르면 이름과 설명이 나옴
const CHIP_H := 36.0
func _draw_chips(f: Font, x: float, y: float, w: float, em: Dictionary, stt: Dictionary) -> void:
	var cx := x
	for part in [em, stt]:
		for k in part:
			var n := int(part[k])
			if n <= 0:
				continue
			var tw := 62.0 if not phone else 68.0
			if cx + tw > x + w and cx > x:
				return
			_draw_emblem(k, Vector2(cx + 20, y + CHIP_H / 2.0))
			var at := Vector2(cx + 38, y + 33)
			draw_string_outline(f, at, str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 22 if not phone else 25, 8, Color(0.08, 0.07, 0.1))
			draw_string(f, at, str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 22 if not phone else 25, Color(1, 1, 1))
			cx += tw

func _draw_emblem(k: String, mid: Vector2) -> void:
	var t := _st_icon(k)
	if t == null:
		draw_circle(mid, 14, EMO_COL[k])
		return
	var sz := t.get_size() * PX
	# 아직 안 터진 감정은 흐리게
	draw_texture_rect(t, Rect2((mid - sz / 2.0).round(), sz), false, Color(1, 1, 1, 0.55 if EMO_ST.has(k) else 1.0))

func _my_chips() -> Dictionary:
	var out := {}
	if guard > 0:
		out["방어"] = guard
	out.merge(my_st)
	return out

const ST_ART := {"분노": "rage", "집착": "cling", "슬픔": "sorrow", "억울": "wrong", "화상": "burn", "얽힘": "tangle", "눈물": "tears", "업보": "karma", "녹": "rust", "먹물": "ink", "낙인": "brand", "방어": "guard"}
var st_icons := {}
func _st_icon(k: String) -> Texture2D:
	if not st_icons.has(k):
		var path := "res://art/status/%s.png" % ST_ART[k]
		st_icons[k] = load(path) if ResourceLoader.exists(path) else null
	return st_icons[k]

# 설명 창이 떠 있으면 뒤에 숨은 단추 대신 창이 눌리게
func _sheet_click() -> bool:
	if pile_view != "" or st_view != "":
		if pile_view == "item":
			_pick_item(get_local_mouse_position())
		pile_view = ""
		st_view = ""
		queue_redraw()
		return true
	if info_on != "ghost":
		return false
	if sheet_tab.has_point(get_local_mouse_position()):
		sheet_all = not sheet_all
	else:
		info_on = ""
	queue_redraw()
	return true

func _on_name(i: int) -> void:
	if _sheet_click() or game_over:
		return
	_use_foe(i)
	_build_battle_ui()
	info_on = "ghost"
	info_idx = i
	sheet_all = false

func _on_st(which: String) -> void:
	if _sheet_click():
		return
	st_view = "" if st_view == which else which
	queue_redraw()

func _draw_st_view(f: Font) -> void:
	if st_view == "":
		return
	var em := my_emo
	var ss := _my_chips()
	var info := ST_ME
	var head := "나한테 있는 것"
	if st_view != "me":
		var i := int(st_view.trim_prefix("foe"))
		if i >= foes.size():
			return
		em = _foe(i, "emo")
		ss = _foe(i, "st")
		info = ST_FOE
		head = String(_foe(i, "g")["name"])
	var lines := [[head, Color(1, 1, 1), 18]]
	if st_view == "me":
		lines.append(["넋 %d: 1마다 한 풀기 운이 1%% 바뀌어요. +20이면 접신, -20이면 빙의" % mind, Color(0.6, 0.95, 0.88), 14])
	for k in em:
		lines.append(["%s %d: 쌓인 감정. 터지면 %s 돼요" % [k, int(em[k]), _j(EMO_ST[k], "이", "가")], EMO_COL[k], 14, k])
	for k in ss:
		lines.append(["%s %d: %s" % [k, int(ss[k]), info[k]], EMO_COL[k], 14, k])
	if lines.size() == 1:
		lines.append(["아무것도 없어요", Color(0.7, 0.7, 0.75), 14])
	var w := 420.0 if not phone else 540.0
	var h := 16.0
	for ln in lines:
		var th := f.get_multiline_string_size(ln[0], HORIZONTAL_ALIGNMENT_LEFT, w - (76 if ln.size() > 3 else 32), fs(ln[2])).y + 6
		h += maxf(th, 42.0) if ln.size() > 3 else th
	var r := Rect2(640 - w / 2.0, 260 - h / 2.0, w, h)
	_draw_panel(r.grow(8))
	var yy := r.position.y + 8
	for ln in lines:
		if ln.size() > 3:
			_draw_emblem(ln[3], Vector2(r.position.x + 32, yy + 20))
			var oy := yy
			yy = maxf(_wrap(f, r.position.x + 60, yy + 8, w - 76, ln[0], fs(ln[2]), ln[1]) + 2, oy + 42.0)
		else:
			yy = _wrap(f, r.position.x + 16, yy, w - 32, ln[0], fs(ln[2]), ln[1]) + 2

func _draw_mind(f: Font, x: float, y: float, w: float) -> void:
	var n := fs(16)
	var lx := 46.0 if not phone else 52.0
	draw_string(f, Vector2(x, y + 11), "넋", HORIZONTAL_ALIGNMENT_LEFT, -1, n if not phone else 23)
	var bx := x + (110.0 if not phone else lx + 24)
	var bw := w - (bx - x) - (46 if not phone else 66)
	draw_rect(Rect2(bx, y, bw, 10), Color(0.25, 0.25, 0.3))
	var mid := bx + bw / 2.0
	var len_ := bw / 2.0 * mind / 20.0
	draw_rect(Rect2(minf(mid, mid + len_), y, absf(len_), 10), Color(0.4, 0.9, 0.8) if mind > 0 else Color(0.55, 0.45, 0.85))
	draw_rect(Rect2(mid - 1, y - 3, 2, 16), Color(0.8, 0.8, 0.85))
	draw_string(f, Vector2(bx + bw + 8, y + 11), "%+d" % mind if mind != 0 else "0", HORIZONTAL_ALIGNMENT_LEFT, -1, n)

func _draw_jars(f: Font) -> void:
	for i in bjars.size():
		var j: Dictionary = bjars[i]
		var who: String = j["who"]
		var r := _jar_rect(i)
		var used: bool = j["used"]
		var on := jar_sel == i or jar_aim == i
		var han: String = _ghost_def(who).get("han", "")
		draw_rect(r, (Color(0.14, 0.13, 0.17) if phone else Color(0.14, 0.1, 0.106)) if not on else Color(0.25, 0.2, 0.12))
		draw_rect(r, Color(1.0, 0.82, 0.35) if on else Color(EMO_COL.get(han, Color.WHITE), 0.25 if used else 0.8), false, 2.0)
		_draw_jar(who, r.position + Vector2(40, 37), 0.4 if used else 1.0, true)
		var tx := r.position.x + 80
		var tw := r.size.x - 86
		var bond := _bond(han)
		draw_string(f, Vector2(tx, r.position.y + 20), who + (" · 쉬는 중" if used else ""), HORIZONTAL_ALIGNMENT_LEFT, tw, fs(15), Color(1, 1, 1, 0.5 if used else 1.0))
		var body: String = JARS[who][1 if on else 0]
		if used:
			body = "이번 싸움에서는 깨웠어요"
		if bond and not on:
			body = "인연 「%s」 %s" % [BONDS[han][0], BONDS[han][1]] if used else body + " · 인연 「%s」" % BONDS[han][0]
		draw_multiline_string(f, Vector2(tx, r.position.y + (40 if not phone else 42)), ("깨우면: " if on else "") + body, HORIZONTAL_ALIGNMENT_LEFT, tw, 13 if not phone else 17, 2, Color(1, 0.9, 0.55) if on or bond else Color(0.82, 0.82, 0.86, 0.6 if used else 1.0))

# 항아리 그림: 귀신마다 하나, 없으면 빈 항아리
func _draw_jar(who: String, mid: Vector2, a := 1.0, small := false) -> void:
	var id := "jar_empty"
	if who != "":
		for pair in GHOST_ART:
			if pair[0] in who:
				id = "jar_" + String(pair[1])
				break
	if small:   # 싸움 화면 옆 줄에 들어가는 작은 그림
		id += "_s"
	if _mtex(id) == null:
		id = "jar_empty"
	if _mtex(id) == null:
		draw_circle(mid + Vector2(0, 4), 20, Color(0.45, 0.28, 0.2, a))
		draw_rect(Rect2(mid + Vector2(-12, -24), Vector2(24, 10)), Color(0.55, 0.36, 0.25, a))
		return
	_draw_dot(id, mid, Color(1, 1, 1, a))

# ---------- 처음 생긴 일 알려 주기 ----------
var tips: Array = []
var tip_t := 0.0
func _teach(key: String, text: String) -> void:
	var seen: Dictionary = mugarok.get("_배움", {})
	if seen.has(key):
		return
	seen[key] = 1
	mugarok["_배움"] = seen
	_save_mugarok()
	tips.append(text)

func _draw_teach(f: Font) -> void:
	if tips.is_empty():
		return
	var w := 560.0
	var sz := fs(16)
	var h := f.get_multiline_string_size(tips[0], HORIZONTAL_ALIGNMENT_LEFT, w - 32, sz).y + 20
	var r := Rect2(640 - w / 2.0, 6, w, h)
	draw_rect(r, Color(0.99, 0.95, 0.82, 0.97))
	draw_rect(r, INK_RED, false, 3.0)
	_wrap(f, r.position.x + 16, r.position.y + 5, w - 32, tips[0], sz, INK)

# 받침이 있으면 앞말, 없으면 뒷말: _j("눈물", "이", "가") = "눈물이"
func _j(word: String, with_end: String, no_end: String) -> String:
	var c := word.unicode_at(word.length() - 1) if word != "" else 0
	if c < 0xAC00 or c > 0xD7A3:
		return word + no_end
	return word + (with_end if (c - 0xAC00) % 28 > 0 else no_end)

# ================= 귀신 정보 (귀신을 누르면) =================
# 첫 쪽: 꼭 필요한 것만 네 묶음. 둘째 쪽: 쓰는 기술 전부
var sheet_all := false           # 둘째 쪽을 보는 중
var sheet_box := Rect2()         # 귀신 정보 창 자리
var sheet_tab := Rect2()         # 쪽 넘기는 단추 자리

# 묶음 [제목, 색, [글, ...]]
func _sheet_blocks() -> Array:
	var out := []
	var now := []
	for pn in cur_pattern.split("+"):
		now.append("%s: %s" % [_pat_name(g, pn).trim_suffix("!"), PATTERN_TEXT.get(pn, "")])
	out.append(["이번 공격", Color(1, 0.55, 0.5), now])
	var hit := []
	for part in [["약점", 1, "1.25배"], ["강함", -1, "0.75배"]]:
		var ks := []
		for k in ["원", "근", "진"]:
			var m: float = g["resist"][k]
			if (m > 1.0 and part[1] > 0) or (m < 1.0 and part[1] < 0):
				ks.append(KIND_LABEL[k])
		if not ks.is_empty():
			hit.append("%s %s 카드는 피해 %s" % [part[0], ", ".join(PackedStringArray(ks)), part[2]])
	if g["reflect"]:
		hit.append("원(遠) 카드로 때리면 나도 체력 -%d" % REFLECT_DMG)
	out.append(["때릴 때", Color(1, 0.8, 0.45), hit])
	var by := {}
	for m in ["달래기", "사연 묻기", "타이르기", "아이템 주기"]:
		var k := known_react(m)
		by[k] = by.get(k, []) + [m]
	var calm := []
	for k in ["좋음", "보통", "나쁨", "?"]:
		if by.has(k):
			calm.append("%s: %s" % [k if k != "?" else "아직 모름", ", ".join(PackedStringArray(by[k]))])
	out.append(["한 풀 때", Color(0.8, 0.65, 1.0), calm])
	return out

func _sheet_right() -> Array:
	var out := []
	out.append(["쓰는 기술 (▶ 이번 공격). 하늘색 점이 귀신, 초록 점이 나, 빨간 칸이 맞는 칸", Color(0.75, 0.85, 1.0), 15])
	var now := cur_pattern.split("+")
	var pats: Array = g["patterns"].duplicate()
	if g.get("stamp", false):
		pats.append("stamp")
	if g.get("mate", false):
		pats.append("march")
	if not ("charge" in pats) and not (g.get("mate", false) or g.get("ink", false) or g.get("stamp", false)):
		pats.append("charge")
	for pn in pats:
		var on: bool = pn in now or (pn == "charge" and "blast" in now)
		out.append([PATTERN_TEXT[pn], Color(1, 0.85, 0.82) if on else Color(0.9, 0.9, 0.92), 14, ("▶" if on else "") + _pat_name(g, pn).trim_suffix("!"), Color(1, 0.5, 0.45) if on else Color(1, 0.8, 0.6), pn])
	var tr := []
	if _is_pair():
		tr.append("둘이 같이 있으면 한 번에 치는 칸이 그림보다 적음")
	if is_double():
		tr.append("한 턴에 공격 두 가지를 함께 씀")
	if int(g.get("stain", 0)) > 0:
		tr.append("지나간 자리에 한 얼룩을 남김")
	if g["reflect"]:
		tr.append("원(遠) 공격을 되돌림 (내 체력 -%d)" % REFLECT_DMG)
	if bool(g.get("crack", false)):
		tr.append("세 번 맞으면 깨져서 주변에 얼룩")
	if g.get("mate", false):
		tr.append("짝에게 다가감. 붙으면 나란히 걷기를 씀")
	if g.get("ink", false):
		tr.append("먹물을 남김. 다음 턴에 문서가 그 칸을 침")
	if g.get("stamp", false):
		tr.append("붓이 없으면 약해짐")
	if bool(g.get("cut", false)):
		tr.append("금줄을 끊고 지나감")
	if not tr.is_empty():
		out.append(["특징", Color(0.75, 0.85, 1.0), 15])
		for t in tr:
			out.append(["· " + t, Color(0.9, 0.9, 0.92), 13])
	return out

func _draw_foe_sheet(f: Font) -> void:
	var w := 760.0 if not phone else 900.0
	var x0 := 640 - w / 2.0 if phone else 376.0
	var tw := 118.0 if not phone else 140.0   # 묶음 제목 자리
	var big := fs(18)
	var cw := w - 56.0 - tw
	# 높이 재기
	var rows := []
	if sheet_all:
		for ln in _sheet_right():
			var nm: String = ln[3] if ln.size() > 3 else ""
			rows.append([ln, nm, f.get_multiline_string_size(ln[0], HORIZONTAL_ALIGNMENT_LEFT, cw - PIC_W if nm != "" else w - 48.0, fs(15)).y + 5.0])
			if nm != "":
				rows[-1][2] = maxf(rows[-1][2], PIC_H)
	else:
		for b in _sheet_blocks():
			var bh := 12.0
			for t in b[2]:
				bh += f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, cw, big).y + 4.0
			rows.append([b, "", bh])
	var chips := not sheet_all and not (emo.is_empty() and st.is_empty())
	var hh := 104.0 + (52.0 if chips else 0.0) + (10.0 if sheet_all else 0.0)
	for r0 in rows:
		hh += r0[2] + (0.0 if sheet_all else 8.0)
	var r := Rect2(x0, maxf(6.0, (290.0 if not phone else 246.0) - hh / 2.0), w, hh)
	sheet_box = r.grow(8)
	_hide_under(r.grow(8))
	_draw_panel(r.grow(8))
	draw_string(f, r.position + Vector2(24, 38), "【%s】 %s" % [g["grade"], g["name"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 1, 1))
	# 오른쪽 위: 쪽 넘기기
	var tt := "◀ 처음으로" if sheet_all else "쓰는 기술 모두 보기 ▶"
	var ttw := f.get_string_size(tt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs(15)).x + 24
	sheet_tab = Rect2(r.end.x - ttw - 16, r.position.y + 12, ttw, 34 if not phone else 42)
	draw_rect(sheet_tab, Color(0.25, 0.22, 0.32))
	draw_rect(sheet_tab, Color(0.7, 0.65, 0.85), false, 1.0)
	draw_string(f, sheet_tab.position + Vector2(12, sheet_tab.size.y / 2.0 + fs(15) * 0.36), tt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs(15), Color(1, 1, 1))
	# 숫자 한 줄
	var sx := r.position.x + 24
	for part in [["%s 귀신" % g["han"], EMO_COL[g["han"]]], ["공격력 %d" % HIT_DMG, Color(1, 0.6, 0.5)], ["체력 %d/%d" % [ceili(ghost_hp), int(g["hp"])], Color(1, 0.8, 0.8)], ["한 %d/%d" % [han_gauge, han_max], Color(0.85, 0.7, 1.0)], ["묶임" if rooted else "%d칸 이동" % int(g["speed"]), Color(0.85, 0.85, 0.9)]]:
		draw_string(f, Vector2(sx, r.position.y + 78), part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, big, part[1])
		sx += f.get_string_size(part[0], HORIZONTAL_ALIGNMENT_LEFT, -1, big).x + 26
	var y := r.position.y + 98
	for r0 in rows:
		var ln: Array = r0[0]
		if sheet_all:
			var nx := 0.0
			if r0[1] != "":
				nx = tw
				draw_string(f, Vector2(r.position.x + 24, y + fs(15)), r0[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs(15), ln[4])
			if nx > 0.0:
				_pat_pic(ln[5], Vector2(r.position.x + 24 + nx - 8, y))
				nx += PIC_W
			_wrap(f, r.position.x + 24 + nx, y, cw - PIC_W if nx > 0.0 else w - 48.0, ln[0], fs(15), ln[1])
			y += r0[2]
			continue
		draw_rect(Rect2(r.position.x + 12, y, w - 24, r0[2]), Color(1, 1, 1, 0.05))
		draw_rect(Rect2(r.position.x + 12, y, 5, r0[2]), ln[1])
		draw_string(f, Vector2(r.position.x + 28, y + 6 + big), ln[0], HORIZONTAL_ALIGNMENT_LEFT, -1, big, ln[1])
		var ty := y + 6
		for t in ln[2]:
			ty = _wrap(f, r.position.x + 28 + tw, ty, cw, t, big, Color(1, 1, 1))
		y += r0[2] + 8
	if chips:   # 걸린 감정·상태: 문양과 이름, 숫자만
		var cx := r.position.x + 24
		for part in [emo, st]:
			for k in part:
				if int(part[k]) <= 0:
					continue
				_draw_emblem(k, Vector2(cx + 18, y + 20))
				var ct := "%s %d" % [k, int(part[k])]
				draw_string(f, Vector2(cx + 42, y + 20 + big * 0.36), ct, HORIZONTAL_ALIGNMENT_LEFT, -1, big, EMO_COL[k])
				cx += 42 + f.get_string_size(ct, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x + 20

# ================= 슬더스처럼 캐릭터에 붙여 보기 (컴퓨터) =================
# 체력은 발밑, 다음 공격은 머리 위, 마우스를 올리면 설명
func _bar_w() -> float:
	return 68.0 if not phone else 82.0
var hover_who := ""       # "" / "me" / "foe0" / "foe1"
var hover_t := 0.0
var hover_r := Rect2()    # 떠 있는 설명 창 자리 (겹치는 단추는 잠깐 숨김)

func _name_panel() -> Rect2:
	return Rect2(962, 6, 314 + ox, 28 + _name_h() * maxi(1, foes.size()))

func _name_h() -> int:
	return 30 if not phone else 38

func _name_row(i: int) -> Rect2:
	return Rect2(976, 20 + i * _name_h(), 286 + ox, _name_h())

func _draw_foe_name(f: Font, i: int, picked: bool) -> void:
	var gd: Dictionary = _foe(i, "g")
	var r := _name_row(i)
	var end := String(_foe(i, "foe_end"))
	var nm := "【%s】 %s" % [gd["grade"], gd["name"]]
	var pair := foes.size() > 1
	if pair and picked and end == "":
		nm = "▶" + nm
	draw_string(f, Vector2(r.position.x, r.position.y + (21 if not phone else 27)), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 17 if not phone else 22 if ox > 40 else 19, Color(1, 1, 1) if end == "" else Color(0.5, 0.5, 0.55))
	var tail := end
	var col := Color(0.6, 0.6, 0.65)
	if end == "":
		var ks := []
		for k in ["원", "근", "진"]:
			if float(gd["resist"][k]) > 1.0:
				ks.append(KIND_LABEL[k])
				col = KIND_COLOR[k]
		tail = "약점 " + " ".join(PackedStringArray(ks)) if not ks.is_empty() else ""
	draw_string(f, Vector2(r.position.x, r.position.y + (21 if not phone else 27)), tail, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 4, 15 if not phone else 20 if ox > 40 else 17, col)

# 글자가 가운데 들어간 막대
func _num_bar(f: Font, r: Rect2, ratio: float, col: Color, text: String) -> void:
	draw_rect(r.grow(2), Color(0.08, 0.06, 0.08))
	draw_rect(r, Color(0.26, 0.22, 0.25))
	draw_rect(Rect2(r.position, Vector2(roundf(r.size.x * clampf(ratio, 0.0, 1.0) / PX) * PX, r.size.y)), col)
	if text != "":
		var at := Vector2(r.position.x, r.end.y - 1)
		draw_string_outline(f, at, text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13 if not phone else 17, 5, Color(0.08, 0.06, 0.08))
		draw_string(f, at, text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13 if not phone else 17, Color(1, 1, 1))

var small_tex := {}
func _small(id: String) -> Texture2D:
	if not small_tex.has(id):
		var path := "res://art/small/%s.png" % id
		small_tex[id] = load(path) if ResourceLoader.exists(path) else null
	return small_tex[id]

func _draw_small(id: String, mid: Vector2, a := 1.0) -> void:
	var t := _small(id)
	if t == null:
		draw_circle(mid, 9, Color(0.8, 0.8, 0.85, a))
		return
	var sz := t.get_size() * PX
	draw_texture_rect(t, Rect2((mid - sz / 2.0).round(), sz), false, Color(1, 1, 1, a))

# 발밑에 상태 아이콘. 3개가 넘으면 +몇 개
func _small_chips(f: Font, mid_x: float, y: float, em: Dictionary, stt: Dictionary) -> void:
	var ks := []
	for part in [stt, em]:
		for k in part:
			if int(part[k]) > 0:
				ks.append([k, int(part[k])])
	# 숫자가 두 자리면 자리를 넓게 잡고, 칸 폭을 넘으면 +몇 개로 줄임
	var z := 15 if not phone else 19
	var base := 30.0 if not phone else 34.0
	var steps := []
	var wide := 0.0
	for k in ks:
		var one := maxf(base, 17.0 + f.get_string_size(str(k[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, z).x + 1.0)
		if steps.size() == 3 or wide + one > base * 3.0:
			break
		steps.append(one)
		wide += one
	var more := ks.size() - steps.size()
	ks = ks.slice(0, steps.size())
	var x := mid_x - (wide + (base if more > 0 else 0.0)) / 2.0
	for i in ks.size():
		var k: Array = ks[i]
		_draw_small(String(ST_ART[k[0]]), Vector2(x + 13, y + 12), 0.85 if EMO_ST.has(k[0]) else 1.0)
		var at := Vector2(x + 17, y + 25)
		draw_string_outline(f, at, str(k[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, z, 6, Color(0.08, 0.06, 0.08))
		draw_string(f, at, str(k[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, z, Color(1, 1, 1))
		x += steps[i]
	if more > 0:
		var at2 := Vector2(x + 2, y + 18)
		draw_string_outline(f, at2, "+%d" % more, HORIZONTAL_ALIGNMENT_LEFT, -1, 15 if not phone else 19, 6, Color(0.08, 0.06, 0.08))
		draw_string(f, at2, "+%d" % more, HORIZONTAL_ALIGNMENT_LEFT, -1, 15 if not phone else 19, Color(1, 0.95, 0.7))

func _draw_life_bars(f: Font, sel: int) -> void:
	var bw := _bar_w()
	var bh := 12.0 if not phone else 16.0
	var p := hex_to_pixel(player).round()
	_num_bar(f, Rect2(p.x - bw / 2.0, p.y + 24, bw, bh), float(player_hp) / HP_MAX, Color(0.82, 0.27, 0.27), "%d/%d" % [player_hp, HP_MAX])
	_small_chips(f, p.x, p.y + 26 + bh, my_emo, _my_chips())
	for fi in foes.size():
		if String(_foe(fi, "foe_end")) != "":
			continue
		_use_foe(fi)
		var c := hex_to_pixel(ghost).round()
		_num_bar(f, Rect2(c.x - bw / 2.0, c.y + 22, bw, bh), ghost_hp / float(g["hp"]), Color(0.82, 0.27, 0.27), "%d/%d" % [ceili(ghost_hp), int(g["hp"])])
		_num_bar(f, Rect2(c.x - bw / 2.0, c.y + 26 + bh, bw, bh), float(han_gauge) / han_max, Color(0.56, 0.34, 0.8), "%d/%d" % [han_gauge, han_max])
		_small_chips(f, c.x, c.y + 28 + bh * 2.0, emo, st)
		_draw_intent(f, fi)
	_use_foe(sel)

# 다음 공격: 아이콘, 피해, 이름
func _intent(i: int) -> Array:
	var pat := String(_foe(i, "cur_pattern"))
	var nm := []
	for pn in pat.split("+"):
		nm.append(_pat_name(_foe(i, "g"), pn).trim_suffix("!"))
	var t := "+".join(PackedStringArray(nm))
	if pat == "rest" or pat == "":
		return ["i_rest", "", t]
	if pat == "charge":
		return ["i_charge", "", t]
	return ["i_blast" if "blast" in pat else "i_hit", str(MARCH_DMG if "march" in pat else HIT_DMG), t]

func _i1() -> int:
	return 19 if not phone else 25

func _i2() -> int:
	return 14 if not phone else 18

func _intent_rect(i: int) -> Rect2:
	var it := _intent(i)
	var w: float = 30.0 + KFONT.get_string_size(it[1], HORIZONTAL_ALIGNMENT_LEFT, -1, _i1()).x + 5 + KFONT.get_string_size(it[2], HORIZONTAL_ALIGNMENT_LEFT, -1, _i2()).x + 7
	var gd: Dictionary = _foe(i, "g")
	var t := _art_of(String(gd["name"]), node_type == "boss")
	var tall_ := t.get_size().y * PX if t != null else 50.0
	var c := hex_to_pixel(_foe(i, "ghost"))
	return Rect2(Vector2(c.x - w / 2.0, maxf(4.0, c.y + 14 * SIZE / 36.0 - tall_ - (32 if not phone else 38))).round(), Vector2(w, 26 if not phone else 32))

func _draw_intent(f: Font, i: int) -> void:
	var it := _intent(i)
	var r := _intent_rect(i)
	draw_rect(r, Color(0.12, 0.07, 0.09, 0.88))
	draw_rect(r, Color(0.85, 0.4, 0.38) if it[1] != "" else Color(0.6, 0.6, 0.7), false, 2.0)
	_draw_small(it[0], r.position + Vector2(15, r.size.y / 2.0))
	var x := r.position.x + 30
	if it[1] != "":
		draw_string(f, Vector2(x, r.end.y - 6), it[1], HORIZONTAL_ALIGNMENT_LEFT, -1, _i1(), Color(1, 0.62, 0.55))
		x += f.get_string_size(it[1], HORIZONTAL_ALIGNMENT_LEFT, -1, _i1()).x + 5
	draw_string(f, Vector2(x, r.end.y - 8), it[2], HORIZONTAL_ALIGNMENT_LEFT, -1, _i2(), Color(1, 0.86, 0.82))

# 손패 왼쪽: 토큰 (카드 왼쪽 위 숫자와 같은 색)
# 토큰 하나: 그림 위에 숫자. 큰 것은 손패 옆, 작은 것(_s)은 카드 왼쪽 위
func _token(ci: CanvasItem, f: Font, id: String, c: Vector2, tx: String, small: bool) -> void:
	var t := _small(id + ("_s" if small else ""))
	var col := Color(0.36, 0.85, 0.46) if id == "t_act" else Color(0.72, 0.48, 1.0)
	var fz := 18 if small else 27
	if t == null:
		ci.draw_circle(c, 15 if small else 23, Color(0.08, 0.06, 0.08))
		ci.draw_circle(c, 13 if small else 20, col)
	else:
		var sz := t.get_size() * PX
		ci.draw_texture_rect(t, Rect2((c - sz / 2.0).round(), sz), false)
	var at: Vector2 = (c + Vector2(-20, fz * 0.37) + TOKEN_NUM[id] * (0.62 if small else 1.0)).round()
	ci.draw_string_outline(f, at, tx, HORIZONTAL_ALIGNMENT_CENTER, 40, fz, 5 if small else 7, Color(0.08, 0.06, 0.08))
	ci.draw_string(f, at, tx, HORIZONTAL_ALIGNMENT_CENTER, 40, fz, Color(1, 1, 1))
const TOKEN_NUM := {"t_act": Vector2(0, 7), "t_han": Vector2(0, 11)}   # 숫자를 그림의 가운데 빈 곳으로 옮기는 값

func _han_note() -> String:
	var out := []
	if mini(calm_han, han_tokens) > 0:
		out.append("명상 %d" % mini(calm_han, han_tokens))
	if next_turn_han > 0:
		out.append("다음 턴 +%d" % next_turn_han)
	return " · ".join(PackedStringArray(out))

func _draw_orbs(f: Font) -> void:
	var y := 596.0 if not phone else 141.0
	var x := 42.0 if not phone else 38.0 - ox
	for o in [[str(action_tokens), "행동", Color(0.36, 0.85, 0.46), "공짜 이동 %d" % free_move if free_move > 0 else ""], [str(han_tokens), "한", Color(0.72, 0.48, 1.0), _han_note()]]:
		_token(self, f, "t_act" if o[1] == "행동" else "t_han", Vector2(x, y), o[0], false)
		draw_string(f, Vector2(x + 36, y + (-1 if o[3] != "" else 7)), o[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 18 if not phone else 22, Color(1, 1, 1))
		if o[3] != "":
			draw_string(f, Vector2(x + 36, y + 17), o[3], HORIZONTAL_ALIGNMENT_LEFT, -1, 13 if not phone else 17, Color(0.7, 0.9, 1.0))
		x += 146 if not phone else 164

# 마우스가 누구 위에 있는지
func _hover_at(mp: Vector2) -> String:
	if help_page >= 0 or info_on != "" or pile_view != "" or hover_card >= 0 or aim >= 0 or jar_aim >= 0 or winning or game_over:
		return ""
	for i in _foe_ids():
		if _name_row(i).has_point(mp) or _intent_rect(i).has_point(mp):
			return "foe%d" % i
	if Rect2(320, 0, 640, 580).has_point(mp):
		var h := pixel_to_hex(mp)
		if _foe_at(h) >= 0:
			return "foe%d" % _foe_at(h)
		if h == player:
			return "me"
	return ""

func _hide_under(r: Rect2) -> void:
	if r == hover_r:
		return
	hover_r = r
	for b in ui.get_children():
		if b is Button and not b.flat:
			b.visible = not r.intersects(Rect2(b.position, b.size))

func _draw_hover(f: Font) -> void:
	var detail: bool = info_on == "ghost" and not phone   # 눌러서 기술 설명까지 펼침
	if pile_view != "":
		_hide_under(_pile_rect(20).grow(8))
		return
	if not detail and (hover_who == "" or hover_t < 0.15):
		_hide_under(Rect2())
		return
	var who := "foe%d" % info_idx if detail else hover_who
	var rows := []   # [왼쪽 말, 글, 왼쪽 색, 글 색, 아이콘]
	var head := "나"
	var sub := "체력 %d/%d · 넋 %+d" % [player_hp, HP_MAX, mind]
	var at := hex_to_pixel(player)
	var white := Color(0.95, 0.93, 0.9)
	var keep := cur
	if who == "me":
		rows.append(["넋", "1마다 한 풀기 운이 1% 바뀌어요. +20이면 접신, -20이면 빙의", Color(0.5, 0.92, 0.82), white, ""])
	else:
		var i := int(who.trim_prefix("foe"))
		if i >= foes.size():
			return
		_use_foe(i)
		at = hex_to_pixel(ghost)
		head = "【%s】 %s" % [g["grade"], g["name"]]
		sub = "%s 귀신 · 공격력 %d · %s" % [g["han"], HIT_DMG, "묶임" if rooted else "%d칸 이동" % int(g["speed"])]
		for b in _sheet_blocks():
			if not b[2].is_empty() and not detail:
				rows.append([b[0], "\n".join(PackedStringArray(b[2])), b[1], white, ""])
	var em := my_emo if who == "me" else emo
	var ss := _my_chips() if who == "me" else st
	var info: Dictionary = ST_ME if who == "me" else ST_FOE
	for k in ss:
		if int(ss[k]) > 0 and not detail:
			rows.append(["%s %d" % [k, int(ss[k])], info.get(k, ""), EMO_COL[k], white, ST_ART[k]])
	for k in em:
		if int(em[k]) > 0 and not detail:
			rows.append(["%s %d" % [k, int(em[k])], "쌓인 감정. 터지면 %s 돼요" % _j(EMO_ST[k], "이", "가"), EMO_COL[k], white, ST_ART[k]])
	if who != "me":
		var names := []
		for ln in _sheet_right():
			if ln.size() > 3:
				if detail:
					rows.append([ln[3], ln[0], ln[4], white, "", ln[5]])
				names.append(ln[3])
			elif detail and String(ln[0]).begins_with("·"):
				rows.append(["특징", String(ln[0]).trim_prefix("· "), Color(0.75, 0.85, 1.0), white, ""])
		if not detail:
			rows.append(["쓰는 기술", ", ".join(PackedStringArray(names)) + "\n누르면 기술 설명이 나와요", Color(0.75, 0.85, 1.0), Color(0.8, 0.78, 0.76), "-"])
		else:
			sub = "하늘색 점이 귀신, 초록 점이 나, 빨간 칸이 맞는 칸 (▶ 이번 공격)"
	_use_foe(keep)
	var w := 480.0 if not detail else 580.0
	var lw := 104.0
	var hh := 80.0
	var line := false
	for ro in rows:
		if ro[4] == "-" and not line:
			line = true
			hh += 10.0
		var pic := PIC_W if ro.size() > 5 else 0.0
		hh += maxf(f.get_multiline_string_size(ro[1], HORIZONTAL_ALIGNMENT_LEFT, w - 48 - lw - pic, 16).y + 8, PIC_H if pic > 0.0 else (28.0 if ro[4] not in ["", "-"] else 0.0))
	hh += 16.0
	var x := at.x + 62 if at.x < 640 else at.x - 62 - w
	var r := Rect2(Vector2(clampf(x, 6, 1274 - w), clampf(at.y - hh / 2.0, 6, maxf(6.0, 714 - hh))).round(), Vector2(w, hh))
	_hide_under(r)
	_draw_panel(r)
	var px := r.position.x + 24
	draw_string(f, Vector2(px, r.position.y + 42), head, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color(1, 1, 1))
	draw_string(f, Vector2(px, r.position.y + 65), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.95, 0.8, 0.6))
	var y := r.position.y + 76
	line = false
	for ro in rows:
		if ro[4] == "-" and not line:
			line = true
			draw_rect(Rect2(px, y + 4, w - 48, 2), Color(1, 1, 1, 0.15))
			y += 10
		var lx := px
		if ro[4] not in ["", "-"]:
			_draw_small(ro[4], Vector2(px + 12, y + 13))
			lx += 28
		draw_string(f, Vector2(lx, y + 17), ro[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ro[2])
		if ro.size() > 5:
			_pat_pic(ro[5], Vector2(px + lw - 14, y))
			var th := f.get_multiline_string_size(ro[1], HORIZONTAL_ALIGNMENT_LEFT, w - 48 - lw - PIC_W, 16).y
			_wrap(f, px + lw + PIC_W, y + maxf(0.0, (PIC_H - 8 - th) / 2.0), w - 48 - lw - PIC_W, ro[1], 16, ro[3])
			y += maxf(PIC_H, th + 8)
			continue
		y = maxf(_wrap(f, px + lw, y, w - 48 - lw, ro[1], 16, ro[3]) + 4, y + (28.0 if ro[4] not in ["", "-"] else 0.0))

# ================= 도움말 =================
var help_node: Node2D = null
var help_page := -1       # -1 = 닫힘
const HELP_R := Rect2(170, 40, 940, 640)
# [제목, [[그림, 작은 제목, 설명] ...]]
const HELP := [
	["이기는 법", [
		["bar_hp", "쓰러트리기", "공격 카드로 귀신의 체력(빨간 막대)을 0으로 만들어요.\n항아리 조각을 얻어요."],
		["bar_han", "한 풀기", "한 풀기 카드로 귀신의 한(보라 막대)을 0으로 만들어요.\n그 귀신의 카드 2~3장을 얻거나, 빈 항아리에 봉인해서 데리고 다녀요."],
		["me", "지는 때", "내 체력이 0이 되면 져요. 그러면 지도 맨 아래부터 다시 시작해요."],
		["node_boss", "끝", "지도를 한 층씩 올라가서 맨 위 우두머리를 이기면 끝나요."],
	]],
	["한 턴에 하는 일", [
		["orb_act", "행동 토큰", "카드를 한 장 쓰거나 1칸 움직일 때 1개 써요. 턴마다 첫 이동 1칸은 공짜예요."],
		["orb_han", "한 토큰", "공격 카드를 쓸 때 1개 더 써요. 카드 왼쪽 위 숫자가 드는 토큰이에요. 남은 한은 턴이 끝나면 사라지지만, 명상으로 받은 한은 쓸 때까지 남아요."],
		["mark_danger", "빨간 칸", "내가 턴을 끝내면 귀신이 치는 칸이에요. 그 칸에서 벗어나면 안 맞아요."],
		["deck", "턴 끝", "귀신이 움직이고 공격해요. 그다음 토큰이 다시 차고, 손패는 새로 4장을 뽑아요. 안 쓴 토큰과 카드는 사라져요."],
	]],
	["감정과 상태 이상", [
		["emo", "감정", "쌓기 카드로 귀신에게 감정을 쌓아요. 쌓여 있기만 하면 아프지 않아요."],
		["burst", "터뜨리기", "터뜨리기 카드를 쓰면 쌓인 감정이 상태 이상으로 바뀌어요.\n분노 → 화상,  집착 → 얽힘,  슬픔 → 눈물,  억울 → 업보"],
		["burn", "상태 이상", "숫자만큼 효과가 나고, 턴이 끝날 때마다 3분의 1씩 줄어요. 아이콘에 마우스를 올리거나 누르면 뜻이 나와요."],
		["i_charge", "나도 조심", "귀신한테 맞으면 나한테도 감정이 쌓여요. 노란 칸이 터질 때 맞으면 내 감정도 상태 이상이 돼요."],
	]],
	["한 풀기와 약점", [
		["soothe", "한 풀기", "달래기, 사연 묻기, 타이르기, 아이템 주기가 있어요. 귀신마다 잘 통하는 방법이 달라요. 한 번 써 보면 좋음, 보통, 나쁨을 알 수 있어요."],
		["luck", "운", "한 풀기 결과는 한 -10, -5, 0, +10, +15 가운데 하나예요. 운 +20%는 결과가 한 단계 좋아질 확률이 20%라는 뜻이에요. 안 풀렸을 때 한 1개와 넋 4를 바치면 한 번 다시 뽑아요."],
		["kind", "원 · 근 · 진", "원(遠)은 멀리서, 근(近)은 가까이서, 진(陣)은 칸을 이용하는 공격이에요. 약점이면 피해 1.25배, 강하면 0.75배예요."],
		["mind", "넋", "한이 잘 풀리면 오르고, 거꾸로 쌓이면 내려가요. +20이면 한 토큰과 공격이 세지는 접신, -20이면 귀신이 나를 1칸 끌고 가는 빙의예요."],
	]],
]

func _open_help() -> void:
	if _sheet_click():
		return
	help_page = 0
	ui.visible = false
	help_node.queue_redraw()

func _help_click(at: Vector2) -> void:
	var r := HELP_R
	if Rect2(r.position.x + 24, r.end.y - 72, 200, 56).has_point(at):
		help_page = maxi(0, help_page - 1)
	elif Rect2(r.end.x - 224, r.end.y - 72, 200, 56).has_point(at) and help_page < HELP.size() - 1:
		help_page += 1
	elif Rect2(r.end.x - 224, r.end.y - 72, 200, 56).has_point(at) or Rect2(r.end.x - 150, r.position.y + 10, 140, 60).has_point(at) or not r.has_point(at):
		help_page = -1
		ui.visible = true
	help_node.queue_redraw()

func _help_icon(n: Node2D, f: Font, id: String, c: Vector2) -> void:
	var dot := func(t: Texture2D, at: Vector2) -> void:
		if t != null:
			var sz := t.get_size() * PX
			n.draw_texture_rect(t, Rect2(((at - sz / 2.0) / PX).round() * PX, sz), false)
	var bar := func(at: Vector2, col: Color, k: float, tx: String) -> void:
		n.draw_rect(Rect2(at - Vector2(42, 9), Vector2(84, 18)), Color(0.08, 0.06, 0.08))
		n.draw_rect(Rect2(at - Vector2(40, 7), Vector2(80, 14)), Color(0.26, 0.22, 0.25))
		n.draw_rect(Rect2(at - Vector2(40, 7), Vector2(80 * k, 14)), col)
		n.draw_string_outline(f, at + Vector2(-40, 6), tx, HORIZONTAL_ALIGNMENT_CENTER, 80, 15, 5, Color(0.08, 0.06, 0.08))
		n.draw_string(f, at + Vector2(-40, 6), tx, HORIZONTAL_ALIGNMENT_CENTER, 80, 15, Color(1, 1, 1))
	match id:
		"bar_hp", "bar_han":
			dot.call(_art_of("찢어진 우산", false), c + Vector2(0, -12))
			bar.call(c + Vector2(0, 40), Color(0.82, 0.27, 0.27) if id == "bar_hp" else Color(0.56, 0.34, 0.8), 0.45, "23/50" if id == "bar_hp" else "16/35")
		"me":
			dot.call(player_tex, c + Vector2(0, -10))
			bar.call(c + Vector2(0, 42), Color(0.82, 0.27, 0.27), 0.0, "0/25")
		"node_boss":
			dot.call(_mtex("node_boss"), c)
		"orb_act":
			_token(n, f, "t_act", c, "2", false)
		"orb_han":
			_token(n, f, "t_han", c, "2", false)
		"mark_danger":
			var pts := PackedVector2Array()
			for i in 7:
				pts.append(c + Vector2(0, -42).rotated(i * PI / 3.0))
			n.draw_colored_polygon(pts.slice(0, 6), Color(0.55, 0.1, 0.1))
			n.draw_polyline(pts, Color(0.75, 0.7, 0.75), 3.0)
			dot.call(marks.get("mark_danger", null), c)
		"deck":
			dot.call(card_icons.get("peach", null), c)
		"emo":
			for i in 4:
				dot.call(_st_icon(["분노", "집착", "슬픔", "억울"][i]), c + Vector2(-22 + (i % 2) * 44, -20 + floori(i / 2.0) * 40))
		"burst":
			dot.call(_st_icon("분노"), c + Vector2(-34, 0))
			n.draw_string(f, c + Vector2(-14, 9), "→", HORIZONTAL_ALIGNMENT_CENTER, 28, 24, Color(1, 0.9, 0.6))
			dot.call(_st_icon("화상"), c + Vector2(34, 0))
		"burn":
			dot.call(_st_icon("화상"), c)
			n.draw_string_outline(f, c + Vector2(8, 24), "3", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 8, Color(0.08, 0.06, 0.08))
			n.draw_string(f, c + Vector2(8, 24), "3", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(1, 1, 1))
		"i_charge":
			dot.call(_small("i_charge"), c + Vector2(-20, 0))
			dot.call(_small("i_blast"), c + Vector2(20, 0))
		"soothe":
			dot.call(card_icons.get("soulbell", null), c)
		"luck":
			n.draw_string(f, c + Vector2(-50, 10), "+20%", HORIZONTAL_ALIGNMENT_CENTER, 100, 30, Color(0.6, 1.0, 0.7))
		"kind":
			for i in 3:
				var k: String = ["원", "근", "진"][i]
				n.draw_string(f, c + Vector2(-50, -20 + i * 30), KIND_LABEL[k], HORIZONTAL_ALIGNMENT_CENTER, 100, 22, KIND_COLOR[k])
		"mind":
			bar.call(c, Color(0.4, 0.85, 0.75), 1.0, "+20")

func _draw_help() -> void:
	kw_help = []
	if card_view != "":
		_draw_card_view()
	if kw_on != "":
		_draw_kw()
	if help_page < 0:
		return
	var n := help_node
	var f := KFONT
	var r := HELP_R
	n.draw_rect(Rect2(-position, get_viewport_rect().size), Color(0.05, 0.03, 0.05, 0.75))
	_ready_panel()
	if panel_box != null:
		n.draw_style_box(panel_box, r)
	else:
		n.draw_rect(r, Color(0.14, 0.1, 0.11))
	n.draw_string(f, r.position + Vector2(36, 54), HELP[help_page][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color(1, 0.9, 0.6))
	n.draw_string(f, Vector2(r.position.x, r.end.y - 34), "%d / %d" % [help_page + 1, HELP.size()], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, Color(0.8, 0.78, 0.76))
	n.draw_string(f, Vector2(r.end.x - 150, r.position.y + 48), "닫기 ✕" if f.has_char(0x2715) else "닫기", HORIZONTAL_ALIGNMENT_CENTER, 130, 22, Color(0.8, 0.78, 0.76))
	var y := r.position.y + 78
	for row in HELP[help_page][1]:
		n.draw_rect(Rect2(r.position.x + 24, y, r.size.x - 48, 114), Color(1, 1, 1, 0.045))
		_help_icon(n, f, row[0], Vector2(r.position.x + 94, y + 57))
		n.draw_string(f, Vector2(r.position.x + 170, y + 34), row[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(1, 1, 1))
		n.draw_multiline_string(f, Vector2(r.position.x + 170, y + 62), row[2], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 210, 20, 3, Color(0.88, 0.86, 0.83))
		y += 120
	for b in [[help_page > 0, Rect2(r.position.x + 24, r.end.y - 72, 200, 56), "◀ 앞"], [true, Rect2(r.end.x - 224, r.end.y - 72, 200, 56), "다음 ▶" if help_page < HELP.size() - 1 else "다 봤어요"]]:
		if b[0]:
			n.draw_style_box(_plank_box(Color(1.14, 1.14, 1.14)), b[1])
			n.draw_string(f, b[1].position + Vector2(0, 36), b[2], HORIZONTAL_ALIGNMENT_CENTER, 200, 22, INK)

# ================= 기술 범위를 작은 육각형 그림으로 =================
const PIC_W := 92.0
const PIC_H := 66.0
# 귀신은 (0,0), 나는 보통 오른쪽 2칸
func _pat_cells(p: String) -> Array:
	var me := Vector2i(2, 0)
	var hit := []
	var warn := []
	match p:
		"ring":
			me = Vector2i(1, 0)
			hit = DIRS.duplicate()
		"line":
			hit = [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]
		"double":
			for k in [1, 2, 3]:
				hit.append(Vector2i(k, 0))
				hit.append(Vector2i(-k, 0))
		"chase":
			hit = [me] + DIRS.map(func(d): return me + d).filter(func(h): return h != Vector2i.ZERO)
		"fan":
			for k in [1, 2]:
				hit.append_array([DIRS[0] * k, DIRS[1] * k, DIRS[5] * k])
		"drop":
			hit = [me, me + DIRS[1], me + DIRS[4]]
		"star":
			hit = DIRS.map(func(d): return d * 2)
		"far":
			hit = [Vector2i(2, 0), Vector2i(2, -1), Vector2i(1, 1), Vector2i(2, -2), Vector2i(0, 2), Vector2i(1, -2)]
		"charge", "blast":
			me = Vector2i(1, 0)
			for q in range(-3, 4):
				for t in range(-3, 4):
					var h := Vector2i(q, t)
					if dist(h, Vector2i.ZERO) <= 3 and dist(h, me) <= 2 and h != Vector2i.ZERO:
						(warn if p == "charge" else hit).append(h)
		"sweep":
			me = Vector2i(1, 0)
			for k in range(-3, 4):
				if dist(me + DIRS[5] * k, Vector2i.ZERO) <= 3:
					hit.append(me + DIRS[5] * k)
				if dist(me + DIRS[5] * k + DIRS[0], Vector2i.ZERO) <= 3:
					warn.append(me + DIRS[5] * k + DIRS[0])
		"stamp":
			hit = [me, me + DIRS[1], me + DIRS[2], me + DIRS[4], me + DIRS[5]]
		"march":
			for k in [1, 2, 3]:
				hit.append(Vector2i(k, 0))
				hit.append(Vector2i(k - 1, 1))
	return [me, hit, warn]

func _pat_pic(p: String, at: Vector2) -> void:
	var pc := _pat_cells(p)
	var s := 5.4
	var mid := at + Vector2(40, PIC_H / 2.0 - 3)
	for q in range(-3, 4):
		for t in range(-3, 4):
			var h := Vector2i(q, t)
			if dist(h, Vector2i.ZERO) > 3:
				continue
			var c := mid + Vector2(s * sqrt(3.0) * (q + t * 0.5), s * 1.5 * t)
			var pts := PackedVector2Array()
			for i in 6:
				pts.append(c + Vector2(0, -s + 0.6).rotated(i * PI / 3.0))
			var col := Color(0.32, 0.26, 0.25)
			if h in pc[1]:
				col = Color(0.86, 0.2, 0.18)
			elif h in pc[2]:
				col = Color(0.93, 0.75, 0.25)
			draw_colored_polygon(pts, col)
			if h == Vector2i.ZERO:
				draw_circle(c, 3.6, Color(0.08, 0.06, 0.08))
				draw_circle(c, 2.8, Color(0.8, 0.88, 1.0))
			elif h == pc[0]:
				draw_circle(c, 3.6, Color(0.08, 0.06, 0.08))
				draw_circle(c, 2.8, Color(0.4, 0.95, 0.55))


# ================= 타격 (준비 → 기술 그림 → 멈춤·번쩍·밀림·흔들림) =================
# 귀신마다 기술 이름과 그림. 아직 없는 귀신은 PAT_NAME 이름을 쓰고, 움츠렸다 치는 동작만 나옴
const SKILL := {
	"찢어진 우산": {"ring": ["우산 돌리기", "umb_spin", 0.3], "line": ["우산살 찌르기", "umb_stab", 0.3], "chase": ["따라오는 비", "umb_cloud", 0.3], "drop": ["장대비", "umb_rain", 0.3], "blast": ["쏟아지는 큰비", "umb_rain", 0.3]},
	"버려진 인형": {"ring": ["떼쓰기", "doll_ring", 0.3], "line": ["실 던지기", "doll_line", 0.3], "chase": ["어디 가", "doll_chase", 0.3], "blast": ["놓지 마", "doll_blast", 0.3]},
	"불탄 부채": {"ring": ["불티 날리기", "fan_ring", 0.3], "line": ["불길 뻗기", "fan_line", 0.3], "fan": ["불부채질", "fan_fan", 0.3], "blast": ["활활 타오르기", "fan_blast", 0.3]},
	"금 간 항아리": {"ring": ["쿵 찧기", "jar_ring", 0.3], "drop": ["새는 눈물", "jar_drop", 0.3], "blast": ["넘치는 눈물", "jar_blast", 0.3]},
	"녹슨 가위": {"line": ["찌르기", "sci_line", 0.3], "double": ["양날 벌리기", "sci_line", 0.3], "chase": ["쫓아가 싹둑", "sci_chase", 0.3], "sweep": ["길게 자르기", "sci_sweep", 0.3], "blast": ["한 번에 싹둑", "sci_blast", 0.3]},
	"짚신 왼짝": {"ring": ["발 구르기", "shoe_ring", 0.3], "line": ["걷어차기", "shoe_line", 0.3], "drop": ["밟기", "shoe_drop", 0.3], "march": ["짓밟고 가기", "shoe_drop", 0.3]},
	"짚신 오른짝": {"ring": ["발 구르기", "shoe_ring", 0.3], "line": ["걷어차기", "shoe_line", 0.3], "drop": ["밟기", "shoe_drop", 0.3], "march": ["짓밟고 가기", "shoe_drop", 0.3]},
	"거짓을 쓴 붓": {"ring": ["먹물 튀기기", "brush_ring", 0.3], "line": ["한 획 긋기", "brush_line", 0.3], "drop": ["먹물 떨구기", "brush_drop", 0.3]},
	"구겨진 문서": {"ring": ["종이 베기", "paper_ring", 0.3], "line": ["종이 날리기", "paper_line", 0.3], "stamp": ["거짓 도장", "paper_stamp", 0.3]},
	"깨진 거울": {"ring": ["유리 튀기기", "mir_ring", 0.3], "line": ["조각 쏘기", "mir_line", 0.3], "double": ["앞뒤로 비추기", "mir_line", 0.3], "chase": ["쫓는 얼굴", "mir_chase", 0.3], "star": ["금 가기", "mir_crack", 0.3], "far": ["깨진 테두리", "mir_crack", 0.3], "blast": ["산산조각", "mir_crack", 0.3]},
}   # 이름, 그림·소리 파일, 소리에서 가장 센 순간(초)
const SPIN := ["umb_spin", "doll_ring", "paper_ring"]        # 빙글빙글 도는 그림 (나머지는 1→4 차례로)
const FALL := ["umb_rain", "jar_drop", "shoe_drop", "brush_drop", "paper_stamp"]   # 위에서 떨어지는 그림
const HIT_AT := 0.52      # 치는 순간
const SHOW_END := 0.95    # 귀신이 움직이기 시작
var show_t := -1.0
var show_hit := false     # 치는 순간이 지났는지
var show_go := false      # 때린 뒤에도 싸움이 이어지는지
var show_pre := ""
var shows: Array = []     # {foe, id, pat, from, to, cells, snd_at}
var burst_cells: Array = []
var burst_t := 9.0
var burst_col := Color.WHITE
var stop_t := 0.0         # 멈춤이 남은 시간
var shake_t := 9.0
var shake_p := 0.0
var hits := {}            # 누구(-1 = 나) -> {t, dir, flash}
var hits_wait: Array = []
var white_tex := {}
var show_tex := {}
var snd_list: Array = []
var snd_res := {}

func _pat_name(gd: Dictionary, pn: String) -> String:
	var sk := _skills(gd)
	return sk[pn][0] if sk.has(pn) else String(PAT_NAME.get(pn, pn))

func _skills(gd: Dictionary) -> Dictionary:
	return SKILL.get(String(gd["name"]).split(" (")[0], {})   # "깨진 거울 (우두머리)" 도 같은 기술

# 카드마다 때리는 소리 (재질)
const CARD_SND := {"salt": "c_grain", "pat": "c_grain", "peach": "c_wood", "bell": "c_bell", "arrow": "c_arrow", "talisman": "c_paper", "silver": "c_blade", "a_rust": "c_blade", "g_fork": "c_blade", "s_finish": "c_snip", "b_snip": "c_snip",
	"water": "c_water", "g_rain": "c_water", "s_shower": "c_water", "b_pour": "c_water", "g_flame": "c_fire", "b_ember": "c_fire", "s_firewind": "c_fire", "s_ash": "c_fire",
	"a_thread": "c_thread", "b_knot": "c_thread", "s_play": "c_thread", "g_star": "c_glass", "g_far": "c_glass", "b_mirror": "c_glass"}
const NO_THUD := ["녹슨 가위", "버려진 인형"]   # 날붙이와 솜은 맞을 때 퍽 소리 없음
const SND_VOL := {"hit_me": -7.0, "hit_weak": -8.0, "weak_cut": -8.0}   # 다른 소리에 겹쳐 나는 것은 작게
var hit_card := ""
var hit_card_f := -1

func _card_snd(kind: String) -> String:
	if hit_card_f == Engine.get_process_frames():
		return CARD_SND.get(hit_card, "hit_foe")
	return "c_paper" if kind == "진" else ("c_glass" if kind == "되비춤" else "hit_foe")

func _headless() -> bool:
	return DisplayServer.get_name() == "headless"

func _play(id: String, vol := -3.0) -> void:
	if id == "" or _headless():
		return
	if not snd_res.has(id):
		var pth := "res://art/sfx/%s.wav" % id
		snd_res[id] = load(pth) if ResourceLoader.exists(pth) else null
	if snd_res[id] == null:
		return
	if snd_list.is_empty():
		for i in 8:
			var np := AudioStreamPlayer.new()
			add_child(np)
			snd_list.append(np)
	var pl: AudioStreamPlayer = snd_list.pop_front()
	snd_list.append(pl)
	pl.stream = snd_res[id]
	pl.volume_db = SND_VOL.get(id, vol)
	pl.pitch_scale = randf_range(0.95, 1.05)
	pl.play()

# 맞는 순간. power 0 = 번쩍이기만
func _impact(who: int, power: float, dir: Vector2, snd: String, lag := 0.0, flash := true) -> void:
	if _headless():
		return
	hits_wait.append({"who": who, "p": power, "dir": dir.normalized(), "snd": snd, "lag": lag, "flash": flash})

func _hit_step(delta: float) -> float:
	shake_t += delta
	var off := Vector2.ZERO
	if shake_t < 0.26 and shake_p > 0.0:
		var a := shake_p * 3.5 * (1.0 - shake_t / 0.26)
		off = (Vector2(sin(shake_t * 95.0), cos(shake_t * 78.0) * 0.7) * a / PX).round() * PX
	get_viewport().canvas_transform.origin = off
	if stop_t > 0.0:
		stop_t -= delta
		queue_redraw()
		return 0.0
	for w in hits_wait.duplicate():
		w["lag"] = float(w["lag"]) - delta
		if float(w["lag"]) <= 0.0:
			hits_wait.erase(w)
			if float(w["p"]) > 0.0 or not hits.has(w["who"]):   # 소리만 겹칠 때는 밀림을 지우지 않음
				hits[w["who"]] = {"t": 0.0, "dir": w["dir"], "p": w["p"], "flash": w["flash"]}
			if float(w["p"]) > 0.0:
				shake_t = 0.0
				shake_p = w["p"]
				stop_t = 0.05 + 0.02 * float(w["p"])
			_play(w["snd"])
	for k in hits.keys():
		hits[k]["t"] = float(hits[k]["t"]) + delta
		if float(hits[k]["t"]) > 0.3:
			hits.erase(k)
	burst_t += delta
	if show_t >= 0.0:
		_show_step(delta)
	return delta

func _flashing(who: int) -> bool:
	return hits.has(who) and hits[who]["flash"] and float(hits[who]["t"]) < 0.09

func _hit_shift(who: int) -> Vector2:
	if not hits.has(who) or float(hits[who]["p"]) <= 0.0:
		return Vector2.ZERO
	var t: float = float(hits[who]["t"]) / 0.3
	return ((hits[who]["dir"] as Vector2) * sin(PI * sqrt(t)) * (6.0 + 3.0 * float(hits[who]["p"])) / PX).round() * PX

# 그림을 하얗게
func _white(t: Texture2D) -> Texture2D:
	if not white_tex.has(t):
		var im := t.get_image()
		if im.is_compressed():
			im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		for y in im.get_height():
			for x in im.get_width():
				im.set_pixel(x, y, Color(1, 1, 1, im.get_pixel(x, y).a))
		white_tex[t] = ImageTexture.create_from_image(im)
	return white_tex[t]

# 귀신한테서 그 방향으로 빨간 칸이 몇 개 이어졌는지
func _run_len(d: Vector2i) -> int:
	var k := 0
	while (ghost + d * (k + 1)) in danger:
		k += 1
	return k

# 귀신 차례 보여 주기 시작. 보여 줄 공격이 없으면 false
func _show_start(pre: String) -> bool:
	if _headless():
		return false
	_check_march()
	shows.clear()
	burst_cells.clear()
	var keep := cur
	for i in _foe_ids():
		if march_on and i != march_lead:
			continue
		_use_foe(i)
		_update_chase()
		if danger.is_empty() or resting:
			continue
		burst_col = EMO_COL[g["han"]]
		burst_cells.append_array(danger)
		var left: Array = danger.duplicate()
		var pats := cur_pattern.split("+")
		var sk := _skills(g)
		var from := hex_to_pixel(ghost)
		for pn in ["chase", "stamp", "blast", "line", "double", "ring", "fan", "star", "far", "sweep", "march", "drop"]:
			if not (pn in pats) or not sk.has(pn):
				continue
			var e := {"foe": i, "id": sk[pn][1], "pat": pn, "kind": "cell", "from": from, "to": from, "cells": [], "snd": HIT_AT - float(sk[pn][2])}
			var use: Array = []
			match pn:
				"chase":
					e["kind"] = "over"
					e["to"] = hex_to_pixel(player if player in danger else chase_center)
					left.erase(chase_center)
				"line", "double":
					# 빨간 칸이 가장 길게 이어진 쪽으로 (두 줄이면 반대쪽도)
					e["kind"] = "dart"
					var best := 0
					var bd := Vector2i.ZERO
					for d in DIRS:
						var k := _run_len(d)
						if k > best or (k == best and k > 0 and dist(ghost + d, player) < dist(ghost + bd, player)):
							best = k
							bd = d
					if best == 0:
						continue
					for d in ([bd, -bd] if pn == "double" else [bd]):
						var k := _run_len(d)
						if k == 0:
							continue
						var e2 := e.duplicate()
						e2["to"] = hex_to_pixel(ghost + d * k)
						for q in range(1, k + 1):
							left.erase(ghost + d * q)
							if ghost + d * q == player:
								e2["to"] = hex_to_pixel(player)
						if d != bd:
							e2["snd"] = 99.0
						shows.append(e2)
					continue
				"ring":
					e["kind"] = "ring"
					for d in DIRS:
						left.erase(ghost + d)
				"fan":
					e["kind"] = "fan"
					e["to"] = hex_to_pixel(fan_from + fan_dir)
					e["from"] = hex_to_pixel(fan_from)
					left.clear()
				"stamp":
					use = left.filter(func(h): return h in ink_now)
				"blast":
					use = left.filter(func(h): return h in blast_now)
				"star", "far":
					use = left.filter(func(h): return dist(h, ghost) == 2)
				_:
					use = left.duplicate()
			for h in use:
				left.erase(h)
				e["cells"].append(hex_to_pixel(h))
			if pn == "sweep" or pn == "march":
				e["cells"].sort_custom(func(a, b): return a.distance_to(e["from"]) < b.distance_to(e["from"]))
			elif pn != "drop":
				e["cells"].sort_custom(func(a, b): return a.y < b.y)
			if e["kind"] == "cell" and e["cells"].is_empty():
				continue
			shows.append(e)
		if shows.is_empty() or shows[-1]["foe"] != i:
			shows.append({"foe": i, "id": "", "pat": "", "kind": "", "from": from, "to": hex_to_pixel(player), "cells": [], "snd": 9.0})
	_use_foe(keep)
	if shows.is_empty():
		return false
	show_pre = pre
	show_t = 0.0
	show_hit = false
	show_go = false
	message = ""
	# 보여 주는 동안 단추가 안 눌리게
	var wall := Control.new()
	wall.position = Vector2(-600, -300)
	wall.size = Vector2(2600, 1500)
	wall.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(wall)
	queue_redraw()
	return true

func _show_step(delta: float) -> void:
	show_t += delta
	for e in shows:
		if show_t >= float(e["snd"]):
			e["snd"] = 99.0
			_play(e["id"], -6.0)
	if not show_hit and show_t >= HIT_AT:
		show_hit = true
		burst_t = 0.0
		show_go = mode == "battle" and not game_over and _ghost_hits()
		if not show_go:
			show_t = -1.0
			_end_turn_rest(show_pre)
			return
	if show_hit and show_t >= SHOW_END:
		show_t = -1.0
		if mode == "battle" and not game_over:
			_ghost_moves()
		_end_turn_rest(show_pre)

# 치기 전에 움츠렸다가 앞으로
func _show_shift(who: int) -> Vector2:
	if show_t < 0.0:
		return Vector2.ZERO
	for e in shows:
		if e["foe"] == who:
			var dir: Vector2 = (e["to"] - e["from"]).normalized()
			if e["kind"] in ["ring", "cell"] or dir == Vector2.ZERO:
				dir = Vector2(0, 1)
			var k := 0.0
			if show_t < 0.3:
				k = -8.0 * sin(PI / 2.0 * show_t / 0.3)
			elif show_t < HIT_AT:
				k = lerpf(-8.0, 12.0, pow((show_t - 0.3) / (HIT_AT - 0.3), 2.0))
			else:
				k = 12.0 * maxf(0.0, 1.0 - (show_t - HIT_AT) / 0.25)
			return (dir * k / PX).round() * PX
	return Vector2.ZERO

# 맞는 칸이 번쩍
func _draw_burst() -> void:
	if burst_t > 0.28:
		return
	var a := 0.6 * (1.0 - burst_t / 0.28)
	for h in burst_cells:
		draw_colored_polygon(hex_points(h, 3.0), Color(burst_col.lightened(0.45), a))

# 기술 그림 4장 가운데 하나. at = 그림 가운데
func _frame(id: String, fi: int, at: Vector2, flip_x := false, flip_y := false) -> void:
	if not show_tex.has(id):
		var pth := "res://art/fx/%s.png" % id
		show_tex[id] = load(pth) if ResourceLoader.exists(pth) else null
	var t: Texture2D = show_tex[id]
	if t == null:
		return
	var w := t.get_width() / 4.0
	var sz := Vector2(w, t.get_height()) * PX
	draw_set_transform(at.round(), 0.0, Vector2(-1.0 if flip_x else 1.0, -1.0 if flip_y else 1.0))
	draw_texture_rect_region(t, Rect2(-sz / 2.0, sz), Rect2(w * fi, 0, w, t.get_height()))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_show() -> void:
	if show_t < 0.0:
		return
	var t := show_t
	for e in shows:
		var id: String = e["id"]
		match e["kind"]:
			"ring":
				if t > 0.16 and t < 0.86:
					var fr := 3
					if t < HIT_AT + 0.04 and id in SPIN:
						fr = int(t / 0.05) % 3
					elif t < 0.68 and not (id in SPIN):
						fr = 0 if t < 0.32 else (1 if t < 0.46 else 2)
					_frame(id, fr, e["from"])
			"dart":
				var dv: Vector2 = (e["to"] - e["from"]).normalized()
				var slant := absf(dv.y) > 0.3
				var tip: Vector2 = e["to"] - dv * 40.0
				var back: Vector2 = e["from"] - dv * 18.0
				if t > 0.12 and t < 0.86:
					var at := tip
					var fi := 3
					if t < 0.3:
						at = back + dv * 14.0 * (1.0 - (t - 0.12) / 0.18)
						fi = 0
					elif t < HIT_AT:
						at = back.lerp(tip, pow((t - 0.3) / (HIT_AT - 0.3), 2.0))
						fi = 1
					elif t < 0.68:
						fi = 2
					_frame(id + "60" if slant else id, fi, at, dv.x < 0.0, slant and dv.y < 0.0)
			"fan":
				var fd: Vector2 = (e["to"] - e["from"]).normalized()
				var sl := absf(fd.y) > 0.3
				if t > 0.2 and t < 0.88:
					var ff := 0 if t < 0.34 else (1 if t < 0.46 else (2 if t < 0.7 else 3))
					_frame(id + "60" if sl else id, ff, e["from"] + fd * (64.0 + 24.0 * minf(t / HIT_AT, 1.2)), fd.x < 0.0, sl and fd.y < 0.0)
			"over":
				if t > 0.06 and t < 0.9:
					_frame(id, 0 if t < 0.2 else (1 if t < 0.38 else (2 if t < 0.72 else 3)), e["to"] + Vector2(0, -46 if id == "umb_cloud" else -10))
			"cell":
				var n := 0
				var gap := minf(0.05, (0.08 if e["pat"] == "blast" else 0.16) / maxf(1.0, e["cells"].size()))
				for c in e["cells"]:
					var lt := t - n * gap
					n += 1
					if lt < 0.26 or lt > 0.9:
						continue
					var fi := 0 if lt < 0.42 else (1 if lt < HIT_AT - 0.02 else (2 if lt < 0.7 else 3))
					var up := -90.0 * (0.42 - lt) / 0.16 if lt < 0.42 and id in FALL else 0.0
					if id == "sci_blast" and n % 3 != 1:   # 큰 가위는 세 칸에 하나만, 나머지는 붉은 금
						if fi > 1:
							continue
						fi = 0
					_frame(id, fi, c + Vector2(0, -46 + up))


# ================= 카드 자세히 (능력과 때리는 모습) =================
var card_view := ""       # 자세히 보는 카드
var cv_hold := ""         # 덱 짜기에서 꾹 누르고 있는 카드
var cv_time := 0.0
var cv_from := Vector2.ZERO
var cv_t0 := 0.0
const CV_R := Rect2(290, 66, 700, 588)          # 때리는 모습까지 펼친 창
const CV_SMALL := Rect2(290, 170, 700, 350)      # 능력만 보이는 창
const CV_BTN := Rect2(490, 432, 300, 54)
var cv_show := false      # 때리는 모습을 펼쳤나
# 나는 (0,0), 귀신은 오른쪽으로 g칸. r 쓸 수 있는 거리, ln 곧은 줄, d 피해, n 몇 번, mv 귀신이 옮겨 갈 칸, me 내가 옮겨 갈 칸, put 놓는 것, say 귀신 위 글, my 내 위 글
const SCENE := {
	"salt": {"g": 2, "r": [2, 3], "d": 7}, "pat": {"g": 2, "r": [1, 2], "d": 3, "say": "못 움직임"}, "water": {"g": 2, "r": [1, 2], "d": 7},
	"arrow": {"g": 3, "ln": 4, "d": 7}, "peach": {"g": 1, "r": [1, 1], "d": 10}, "bell": {"g": 1, "r": [1, 1], "d": 3, "mv": 2, "say": "밀림"},
	"silver": {"g": 1, "r": [1, 1], "d": 3, "say": "다음 피해 1.5배"}, "talisman": {"g": 2, "r": [1, 2], "put": "item_talisman", "at": 1, "mv": 1, "d": 7}, "rope": {"g": 2, "r": [1, 2], "put": "item_rope", "at": 1, "say": "못 지나감"},
	"incense": {"g": 2, "r": [1, 3], "say": "한이 풀림"}, "lullaby": {"g": 2, "r": [1, 2], "say": "한이 풀림"}, "soulbell": {"g": 2, "r": [1, 2], "say": "한이 풀림"}, "scissors": {"g": 1, "r": [1, 1], "say": "한이 풀림"},
	"altar": {"g": 2, "r": [1, 2], "say": "한이 풀림", "my": "아이템 바침"}, "cup": {"g": 2, "r": [1, 3], "say": "한이 풀림", "my": "한 토큰 +1"}, "breath": {"my": "한 토큰 +2"},
	"d_hat": {"g": 1, "guard": 5}, "d_screen": {"g": 1, "guard": 10}, "d_totem": {"g": 1, "guard": 5, "my": "감정 안 쌓임"}, "d_mask": {"g": 1, "guard": 3, "my": "넋 +4"}, "mirror": {"g": 1, "guard": 5, "back": 7}, "s_cover": {"g": 1, "guard": 10},
	"g_flame": {"g": 2, "r": [1, 2], "d": 3, "say": "분노 +2"}, "b_ember": {"g": 2, "r": [1, 3], "say": "분노 → 화상"}, "s_firewind": {"g": 1, "r": [1, 2], "mv": 3, "fire": [1, 2], "say": "밀림"}, "s_ash": {"g": 2, "r": [1, 2], "d": 10},
	"a_rust": {"g": 1, "r": [1, 1], "d": 6, "say": "분노 +1"}, "g_fork": {"g": 2, "ln": 3, "two": true, "d": 6, "say": "분노 +1"}, "b_snip": {"g": 1, "r": [1, 1], "d": 3, "say": "분노 → 화상"}, "s_finish": {"g": 1, "r": [1, 1], "d": 10},
	"s_cutoff": {"g": 2, "r": [1, 3], "say": "치는 칸 절반"}, "g_rain": {"g": 2, "r": [1, 2], "d": 3, "n": 2, "say": "슬픔 +2"}, "b_umbrella": {"g": 1, "r": [1, 1], "mv": 2, "say": "슬픔 → 눈물"}, "s_shower": {"g": 2, "r": [1, 3], "d": 3, "n": 3},
	"a_leak": {"g": 2, "r": [1, 2], "put": "item_water", "at": 1, "mv": 1, "d": 3, "say": "슬픔 +2"}, "b_pour": {"g": 2, "ln": 3, "two": true, "d": 3, "say": "슬픔 → 눈물"}, "s_clear": {"my": "내 감정 0"}, "s_fill": {"my": "다음 피해 2배"},
	"a_thread": {"g": 2, "r": [1, 3], "d": 3, "say": "집착 +2"}, "b_knot": {"g": 2, "r": [1, 3], "mv": 1, "say": "집착 → 얽힘"}, "s_swap": {"g": 3, "r": [1, 4], "mv": 0, "me": 3, "say": "자리 바꿈"}, "s_play": {"g": 3, "r": [1, 4], "mv": 1, "d": 3, "n": 2},
	"g_star": {"g": 2, "r": [2, 2], "d": 7, "say": "억울 +1"}, "g_far": {"g": 2, "r": [2, 2], "d": 3, "mv": 3, "say": "억울 +2"}, "b_mirror": {"g": 2, "r": [1, 3], "d": 3, "say": "억울 → 업보"},
	"g_reflect": {"g": 1, "guard": 0, "back": 10}, "s_look": {"g": 2, "say": "잘 통하는 방법?"}}

func _scene_word(id: String) -> String:
	return "때리는 모습 보기" if CARDS[id]["type"] == "attack" else "쓰는 모습 보기"

# 능력은 이미 보고 있을 때: 때리는 모습을 바로 펼침 (고른 카드는 그대로)
func _open_scene(id: String) -> void:
	card_view = id
	cv_show = true
	cv_t0 = fx_clock
	help_node.queue_redraw()

# 싸움 중: 판을 가리지 않게 왼쪽 쪽지 안에서 보여 줌
var note_scene := ""
func _note_show(id: String) -> void:
	note_scene = id
	cv_t0 = fx_clock
	_build_battle_ui()

func _open_card(id: String) -> void:
	cv_hold = ""
	cv_show = false
	card_view = id
	cv_t0 = fx_clock
	if aim >= 0:
		message = "카드를 고르세요"
	aim = -1
	help_node.queue_redraw()
	if mode == "battle":
		_build_battle_ui()

func _close_card() -> void:
	card_view = ""
	cv_hold = ""
	suppress_click = false
	help_node.queue_redraw()
	queue_redraw()

# 그 자리에 있는 카드: [카드, 그냥 눌러도 열리는지]. 없으면 []
func _card_here(p: Vector2) -> Array:
	match mode:
		"battle":
			if pile_view in ["draw", "discard"]:
				var pc := _pile_cells()
				for i in range(pc.size() - 1, -1, -1):
					if (pc[i][1] as Rect2).has_point(p):
						return [pc[i][0], true]
			elif pile_view == "" and info_on != "ghost" and not winning and not game_over:
				for i in range(hand.size() - 1, -1, -1):
					if card_rect(i).has_point(p):
						return [hand[i], false]
		"deck":
			for side in deck_views.size():
				var v: Control = deck_views[side]
				if is_instance_valid(v) and Rect2(v.position, v.size).has_point(p):
					var id := _deck_at(side, p - v.position)
					if id != "":
						return [id, false]
		"reward":
			for i in reward_opts.size():
				if Rect2(_reward_x(i), 140, 260, 266).has_point(p):
					return [reward_opts[i], true]
		"shop":
			if not discard_mode:
				for i in shop_offer.size():
					if Rect2(414 + i * 270, 140, 260, 264).has_point(p):
						return [shop_offer[i], true]
		"bag":
			if bag_tab == 0 and Rect2(890, 142, 290, 290).has_point(p):
				var list := _bag_list()
				if not list.is_empty():
					return [list[clampi(bag_sel, 0, list.size() - 1)], true]
		"event":
			if event_id == "smith" and smith_got != "" and Rect2(814, 352, 260, 266).has_point(p):
				return [smith_got, true]
	return []

func _input(event: InputEvent) -> void:
	if tall or help_page >= 0 or show_t >= 0.0:
		return
	if event is InputEventMouseMotion and cv_hold != "":
		if (make_input_local(event) as InputEventMouse).position.distance_to(cv_from) > 12.0:
			cv_hold = ""
		return
	if not (event is InputEventMouseButton):
		return
	if not event.pressed:
		cv_hold = ""
		return
	if not (event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]):
		return
	var kp: Vector2 = (make_input_local(event) as InputEventMouse).position
	if kw_on != "":   # 뜻 창: 아무 데나 누르면 닫힘. 창 밖이면 그 자리도 같이 눌림 (칸으로 움직이기 등)
		var kin := kw_box.has_point(kp)
		kw_on = ""
		help_node.queue_redraw()
		if kin:
			get_viewport().set_input_as_handled()
			return
	if event.button_index == MOUSE_BUTTON_LEFT and pile_view == "" and st_view == "" and info_on != "ghost":
		var kw := _kw_at(kw_help if card_view != "" else kw_main, kp)
		if kw != "":
			_kw_open(kw, kp)
			get_viewport().set_input_as_handled()
			return
	if card_view != "":
		if not cv_show and CV_BTN.has_point((make_input_local(event) as InputEventMouse).position):
			cv_show = true
			cv_t0 = fx_clock
			help_node.queue_redraw()
		else:
			_close_card()
		get_viewport().set_input_as_handled()
		return
	var p: Vector2 = (make_input_local(event) as InputEventMouse).position
	var c := _card_here(p)
	if c.is_empty():
		return
	if c[1] or event.button_index == MOUSE_BUTTON_RIGHT:
		_open_card(c[0])
		get_viewport().set_input_as_handled()
	elif mode == "deck":
		cv_hold = c[0]
		cv_time = 0.0
		cv_from = p

func _draw_card_view() -> void:
	var n := help_node
	var f := KFONT
	var r := CV_R if cv_show else CV_SMALL
	var id := card_view
	var c: Dictionary = CARDS[id]
	n.draw_rect(Rect2(-position, get_viewport_rect().size).grow(20), Color(0.05, 0.03, 0.05, 0.72))
	_ready_panel()
	if panel_box != null:
		n.draw_style_box(panel_box, r)
	else:
		n.draw_rect(r, Color(0.14, 0.1, 0.11))
	_paint_card(f, id, Rect2(r.position + Vector2(34, 40), CARD_SZ), false, false, n)
	var x := r.position.x + 196
	var w := r.size.x - 226
	n.draw_string(f, Vector2(x, r.position.y + 58), c["name"], HORIZONTAL_ALIGNMENT_LEFT, w, 28, Color(1, 0.9, 0.6))
	n.draw_string(f, Vector2(x, r.position.y + 88), card_tip(id).split("\n")[1], HORIZONTAL_ALIGNMENT_LEFT, w, 16, Color(0.78, 0.76, 0.74))
	var y := r.position.y + 122
	_rich(n, f, Vector2(x, y), c["desc"], w, 21, Color(0.97, 0.95, 0.92))
	y += f.get_multiline_string_size(c["desc"], HORIZONTAL_ALIGNMENT_LEFT, w, 21).y + 2
	for k in ST_FOE:
		if k in String(c["desc"]) and y < r.position.y + 236:
			n.draw_multiline_string(f, Vector2(x, y), "%s: %s" % [k, ST_FOE[k]], HORIZONTAL_ALIGNMENT_LEFT, w, 15, 2, EMO_COL[k])
			y += f.get_multiline_string_size("%s: %s" % [k, ST_FOE[k]], HORIZONTAL_ALIGNMENT_LEFT, w, 15).y + 2
	if not cv_show:
		n.draw_style_box(_plank_box(Color.WHITE), CV_BTN)
		n.draw_string(f, Vector2(CV_BTN.position.x, CV_BTN.position.y + 35), _scene_word(id), HORIZONTAL_ALIGNMENT_CENTER, CV_BTN.size.x, 21, INK)
		n.draw_string(f, Vector2(r.position.x, r.end.y - 14), "밖을 누르면 닫혀요", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, Color(0.65, 0.63, 0.62))
		return
	_scene(n, f, id, Rect2(r.position + Vector2(30, 268), Vector2(r.size.x - 60, 232)), cv_t0)
	var note := "색칠된 칸 = 이 카드가 닿는 칸" if SCENE.get(id, {}).has("r") or SCENE.get(id, {}).has("ln") else "나한테 바로 쓰는 카드예요"
	n.draw_string(f, Vector2(r.position.x, r.end.y - 48), note, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 17, Color(0.85, 0.83, 0.8))
	n.draw_string(f, Vector2(r.position.x, r.end.y - 24), "아무 데나 누르면 닫혀요", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, Color(0.65, 0.63, 0.62))

func _scene_reach(d: Dictionary, h: Vector2i) -> bool:
	if h == Vector2i.ZERO:
		return false
	if d.has("ln"):
		return on_straight_line(Vector2i.ZERO, h, d["ln"])
	return d.has("r") and dist(h, Vector2i.ZERO) >= int(d["r"][0]) and dist(h, Vector2i.ZERO) <= int(d["r"][1])

func _hexagon(c: Vector2, s: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 6:
		pts.append(c + Vector2.from_angle(deg_to_rad(60.0 * i - 30.0)) * s)
	return pts

# 글자가 살짝 떠오르며 나타남
func _scene_say(ci: CanvasItem, f: Font, t: float, from: float, at: Vector2, tx: String, col: Color, r: Rect2, sz := 18, till := 2.6) -> void:
	if tx == "" or t < from or t > till:
		return
	var up := minf((t - from) * 40.0, 8.0)
	var w := f.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var p := Vector2(clampf(at.x - w / 2.0, r.position.x + 5, r.end.x - w - 5), maxf(at.y - up, r.position.y + sz + 1)).round()
	ci.draw_string_outline(f, p, tx, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 6, Color(0.08, 0.06, 0.08))
	ci.draw_string(f, p, tx, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)

func _scene_man(ci: CanvasItem, t: Texture2D, feet: Vector2, src := Rect2()) -> void:
	if t == null:
		return
	var sz := (t.get_size() if src.size == Vector2.ZERO else src.size) * PX
	var at := Rect2((feet - Vector2(sz.x / 2.0, sz.y)).round(), sz)
	if src.size == Vector2.ZERO:
		ci.draw_texture_rect(t, at, false)
	else:
		ci.draw_texture_rect_region(t, at, src)

# 카드를 쓰는 모습 (되풀이). 싸움판과 같은 크기의 칸과 그림을 씀
func _scene(ci: CanvasItem, f: Font, id: String, r: Rect2, t0 := 0.0) -> void:
	ci.draw_rect(r, Color(0.09, 0.07, 0.09))
	var d: Dictionary = SCENE.get(id, {})
	var c: Dictionary = CARDS[id]
	var t := fmod(fx_clock - t0, 2.8)
	var W := SIZE * sqrt(3.0)
	var tall_box := r.size.y > 200.0
	# 귀신이 서는 칸까지 다 보이게 가운데로
	var g0 := int(d.get("g", 0))
	var far := maxi(g0, maxi(int(d.get("mv", 0)), int(d.get("me", 0))))
	var room := floori((r.size.x - W) / W)
	if d.has("r"):
		far = maxi(far, mini(int(d["r"][1]), room))
	elif d.has("ln"):
		far = maxi(far, mini(int(d["ln"]), room))
	var o := Vector2(r.get_center().x - W * far / 2.0, r.get_center().y + 8.0 if tall_box else r.end.y - 30.0)
	var reach_col: Color = KIND_COLOR.get(c.get("kind", ""), Color(0.4, 0.9, 0.8)) if c["type"] != "soothe" else Color(0.75, 0.55, 1.0)
	for q in range(-8, 9):
		for k in range(-2, 3):
			var h := Vector2i(q, k)
			var p := o + Vector2(W * (q + k * 0.5), SIZE * 1.5 * k)
			var top_ok := p.y - SIZE >= r.position.y - (0.0 if tall_box else 6.0) and (p.y + SIZE <= r.end.y or (not tall_box and k == 0))
			if p.x - W / 2.0 < r.position.x or p.x + W / 2.0 > r.end.x or not top_ok or (not tall_box and k != 0):
				continue
			var pts := _hexagon(p, SIZE - 2.0)
			if not tall_box:   # 낮은 칸에서는 아래가 잘리지 않게 납작하게
				for i in pts.size():
					pts[i].y = p.y + (pts[i].y - p.y) * 0.62
			ci.draw_colored_polygon(pts, Color(0.2, 0.16, 0.16))
			if _scene_reach(d, h):
				ci.draw_colored_polygon(pts, Color(reach_col, 0.34))
			pts.append(pts[0])
			ci.draw_polyline(pts, Color(reach_col, 0.9) if _scene_reach(d, h) else Color(0.36, 0.33, 0.42), 2.0)
	var at := func(v: float) -> Vector2: return o + Vector2(W * v, 0)
	# 움직임
	var hits := int(d.get("n", 1)) if d.has("d") else 0
	var trap: bool = d.has("put") and d.has("mv")
	var hit_at := 1.45 if trap else 0.75
	var gx := float(g0)
	var mx := 0.0
	if d.has("mv"):
		var m0 := 1.05 if trap else (0.6 if id in ["s_play", "s_swap", "s_firewind", "b_umbrella", "b_knot"] else 1.0)
		gx = lerpf(g0, float(d["mv"]), smoothstep(m0, m0 + 0.4, t))
		mx = lerpf(0.0, float(d.get("me", 0)), smoothstep(m0, m0 + 0.4, t))
	elif id == "rope":
		gx = g0 - 0.45 * sin(PI * clampf((t - 1.0) / 0.5, 0.0, 1.0))
	var guard_it: bool = d.has("guard")
	if guard_it:
		gx = g0 - 0.4 * sin(PI * clampf((t - 0.6) / 0.35, 0.0, 1.0))
	# 놓는 것
	for fq in d.get("fire", []):
		if gx > float(fq) + 0.6 and marks.has("item_fire"):
			var fz: Vector2 = marks["item_fire"].get_size() * PX
			ci.draw_texture_rect(marks["item_fire"], Rect2(((at.call(float(fq)) as Vector2) - fz / 2.0).round(), fz), false)
	if d.has("put") and t > 0.55 and marks.has(d["put"]):
		var pz: Vector2 = marks[d["put"]].get_size() * PX
		ci.draw_texture_rect(marks[d["put"]], Rect2(((at.call(float(d["at"])) as Vector2) - pz / 2.0).round(), pz), false)
	# 귀신
	var gp: Vector2 = at.call(gx)
	var flash := false
	for k in hits:
		var ht := hit_at + k * 0.25
		if t >= ht and t < ht + 0.09:
			flash = true
		if t >= ht and t < ht + 0.25 and not d.has("mv"):
			gp.x += roundf(sin(PI * (t - ht) / 0.25) * 4.0) * PX
	if d.has("back") and t >= 1.2 and t < 1.29:
		flash = true
	if d.has("g"):
		var gt := _art_of(String(g.get("name", "찢어진 우산")) if mode == "battle" else "찢어진 우산")
		if gt != null:
			_scene_man(ci, _white(gt) if flash else gt, gp + Vector2(0, 14 + sin(fx_clock * 2.2) * 2.0))
	# 나: 때리는 카드는 공격 동작
	var feet: Vector2 = (at.call(mx) as Vector2) + Vector2(0, 18)
	var swing: bool = c["type"] == "attack" and t >= 0.45 and t < 0.45 + ATK_FRAME_TIME * 4.5
	if swing and player_atk_tex != null:
		var fw := player_atk_tex.get_width() / 4.0
		_scene_man(ci, player_atk_tex, feet, Rect2(fw * mini(int((t - 0.45) / ATK_FRAME_TIME), 3), 0, fw, player_atk_tex.get_height()))
	else:
		_scene_man(ci, player_tex, feet)
	if guard_it and int(d["guard"]) > 0:
		ci.draw_arc(at.call(0.0) as Vector2, 27, 0, TAU, 32, EMO_COL["방어"], 3.0)
	# 나한테서 귀신으로 가는 점선
	if d.has("g") and not guard_it and g0 > 1 and t > 0.45 and t < 1.0 and not d.has("put"):
		var a: Vector2 = (at.call(0.35) as Vector2) + Vector2(0, -18)
		var b: Vector2 = (at.call(g0 - 0.35) as Vector2) + Vector2(0, -18)
		var len_k := clampf((t - 0.45) / 0.3, 0.0, 1.0)
		var dots := maxi(3, int(a.distance_to(b) / 14.0))
		for i in dots:
			if float(i) / dots <= len_k:
				ci.draw_rect(Rect2((a.lerp(b, float(i) / dots)).round(), Vector2(6, 4)), reach_col.lightened(0.35))
	# 글자
	var head := gp + Vector2(0, -66)
	var after := hit_at + 0.25 * maxi(hits - 1, 0) + (0.55 if hits > 0 else 0.0)   # 피해 숫자가 지나간 뒤에 다음 글
	for k in hits:
		_scene_say(ci, f, t, hit_at + k * 0.25, head + Vector2(k * 34 - (hits - 1) * 17, 14), "-%d" % int(d["d"]), Color(1, 0.6, 0.5), r, 24, after if d.has("say") else 2.6)
	_scene_say(ci, f, t, after, head + Vector2(0, 14), d.get("say", ""), Color(0.86, 0.72, 1.0) if c["type"] == "soothe" else Color(1, 0.9, 0.6), r, 17)
	var mh: Vector2 = (at.call(mx) as Vector2) + Vector2(0, -62)
	if guard_it:
		_scene_say(ci, f, t, 0.8, mh + Vector2(0, 14), "막음 %d" % int(d["guard"]) if int(d["guard"]) > 0 else "-5", EMO_COL["방어"] if int(d["guard"]) > 0 else Color(1, 0.55, 0.5), r)
		if d.has("back"):
			_scene_say(ci, f, t, 1.2, head + Vector2(0, 14), "-%d 되돌림" % int(d["back"]), Color(1, 0.55, 0.5), r)
	_scene_say(ci, f, t, 1.3 if guard_it else 0.75, mh + Vector2(0, -4 if guard_it else 12), d.get("my", ""), Color(0.7, 0.95, 1.0), r, 17)
	ci.draw_rect(r, Color(0.45, 0.32, 0.22), false, 2.0)
