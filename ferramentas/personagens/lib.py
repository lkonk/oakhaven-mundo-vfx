import json,struct,os,numpy as np
def ler(p):
    if p.endswith('.gltf'):
        j=json.load(open(p));b=open(os.path.join(os.path.dirname(p),j['buffers'][0]['uri'].replace('%20',' ')),'rb').read();return j,b
    d=open(p,'rb').read();l=struct.unpack('<I',d[12:16])[0];j=json.loads(d[20:20+l]);return j,d[28+l:]
T={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32};N={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def acc(j,b,i):
    a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];o=v.get('byteOffset',0)+a.get('byteOffset',0);n=N[a['type']]
    return np.frombuffer(b,T[a['componentType']],a['count']*n,o).reshape(-1,n)
