# 쓰는 법: 저장소 폴더에서 python3 tools/vis.py
# 싸움판 그림이 바닥에 안 묻히는지 잼. 전체 20 이상, 가장자리 15 이상이면 통과
# 바닥은 밝기 14~27, 흩어짐 5.5 이하면 통과
from PIL import Image
import numpy as np,cv2
A='art/'
lab=lambda a:cv2.cvtColor((a/255).astype('float32'),cv2.COLOR_RGB2LAB)
def fl(n): 
    a=np.asarray(Image.open(A+f'floors/floor_{n}.png').convert('RGB')).astype(float)*.72;return lab(a).reshape(-1,3)
def score(p,f):
    a=np.asarray(Image.open(A+p+'.png').convert('RGBA'));m=(a[:,:,3]>128).astype('uint8')
    L=lab(a[:,:,:3].astype(float));e=m-cv2.erode(np.pad(m,1),np.ones((3,3),'uint8'),iterations=3)[1:-1,1:-1]
    F=fl(f);mu=F.mean(0);d=np.sqrt(((L[m>0].mean(0)-mu)**2).sum());b=np.sqrt(((L[e>0].mean(0)-mu)**2).sum())
    return round(float(d),1),round(float(b),1),round(float(L[m>0][:,0].mean()-mu[0]),1)
G=[('찢어진 우산','umbrella','rain_yard'),('버려진 인형','doll','attic'),('불탄 부채','fan','scorched'),('금 간 항아리','jar','jar_yard'),('깨진 거울','mirror','maru'),('녹슨 가위','scissors','sewing'),('짚신 왼짝','shoe_left','jar_yard'),('짚신 오른짝','shoe_right','jar_yard'),('거짓을 쓴 붓','brush','maru'),('구겨진 문서','paper','maru'),('우두머리 거울','mirror_boss','shrine_stone'),('잡귀','minion','rain_yard')]
O=[('나무','tree','rain_yard'),('기와 담','wall','rain_yard'),('궤짝','chest','attic'),('병풍','screen','attic'),('불탄 기둥','pillar','scorched'),('항아리','jar','jar_yard'),('경대','vanity','maru'),('베틀','loom','sewing'),('빨래 걸이','rack','sewing'),('불상','buddha','shrine_stone'),('석등','lantern','shrine_stone')]
for f in 'rain_yard attic scorched jar_yard maru sewing shrine_stone'.split():
    for k in ('','_2'):
        L=fl(f+k);m,d=L[:,0].mean(),L[:,0].std();print('바닥',f+k,'밝기 %.1f 흩어짐 %.1f'%(m,d),'통과' if 14<=m+.5 and m<=27 and d<=5.5 else '안됨')
for d,l in (('ghosts/',G),('obstacles/',O)):
    for n,f,x in l:
        a,b,c=score(d+f,x);print(n,'전체',a,'가장자리',b,'통과' if a>=20 and b>=15 else '안됨')
