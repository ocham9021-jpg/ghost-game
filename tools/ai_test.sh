# 시험용 AI(못함/보통/잘함) 돌리는 도구. ai_test.txt 를 main.gd 뒤에 붙여서 실행함
# 쓰는 법: bash ai3.sh 맞는피해 걷기피해 판수
cd /home/claude/gg; H=${1:-5}; M=${2:-10}; R=${3:-40}; K=${4:-'"처음 덱", "쌓기 덱"'}; D=tAI$H
[ -d $D ] || cp -r tB $D
K=$K H=$H M=$M R=$R D=$D python3 - <<'P'
import os,re
e=os.environ;s=open('repo/main.gd').read()
s=re.sub(r'const HIT_DMG := \d+','const HIT_DMG := '+e['H'],s);s=re.sub(r'const MARCH_DMG := \d+','const MARCH_DMG := '+e['M'],s)
k='func _ready() -> void:\n';i=s.index(k)+len(k)
open(e['D']+'/main.gd','w').write(s[:i]+"	call_deferred('_sim')\n"+s[i:]+'\nconst REPS := '+e['R']+'\nconst DECKS := ['+e['K']+']\n'+open('ai3.gd').read())
P
G=gd/Godot_v4.7-stable_linux.x86_64
timeout 60 $G --headless --path $D --import 2>&1 | grep -A2 "SCRIPT ERROR\|Parse"
timeout 560 $G --headless --path $D 2>&1 | grep "^R|\|ERROR\|at:"|sort | uniq | head -60
