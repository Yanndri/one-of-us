# Makes small character pictures 4 times bigger with sharp edges, and saves over them.
# All character art in the game is this big, and its sprites are at scale 0.25. The other tools here
# (cut_faces, cut_talk_faces, cut_hands, add_lashes) still make small pictures, so run this on what they make:
#   python tools/make_bigger.py assets/faces/face_new.png
# Only once per picture! Needs pillow, numpy and scipy.
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd


def crisp(ch, K, k=2.6):
    # ch: float 2D at source size -> K times bigger, edges as crisp as at the new size
    pad=np.pad(ch,3,mode='edge')
    up=nd.zoom(pad,K,order=3,mode='nearest',grid_mode=True)
    up=nd.gaussian_filter(up,0.9)
    lin=np.repeat(np.repeat(pad,K,0),K,1)
    n=2*K+1+2
    lo=nd.minimum_filter(lin,n); hi=nd.maximum_filter(lin,n)
    lo=nd.gaussian_filter(lo,2); hi=nd.gaussian_filter(hi,2)
    rng=hi-lo
    t=np.clip((up-lo)/np.maximum(rng,1e-3),0,1)
    s=np.clip((t-.5)*k+.5,0,1)
    w=np.clip((rng-20)/40,0,1)
    out=up*(1-w)+(lo+s*rng)*w
    return np.clip(out,0,255)[3*K:-3*K,3*K:-3*K]
def bigger(im, K):
    a=np.asarray(im.convert('RGBA')).astype(float)
    al=a[...,3]
    if (al>127).any():
        idx=nd.distance_transform_edt(al<200 if (al>=200).any() else al<1,return_indices=True)[1]
        rgb=a[...,:3][idx[0],idx[1]]
    else: rgb=a[...,:3]
    # soft pixels keep their own colour when they are inside the drawing
    out=np.dstack([crisp(rgb[...,i],K) for i in range(3)]+[crisp(al,K)])
    return Image.fromarray(out.round().astype('uint8'),'RGBA')


if __name__ == "__main__":
    for path in sys.argv[1:]:
        small = Image.open(path)
        if max(small.size) > 130:
            print("already big, skipped:", path)
            continue
        bigger(small, 4).save(path, optimize=True)
        print("made bigger:", path)
