"""把几个 GLB 拼到一副骨架上。用法：join.py 输出.glb 模型:动画:缩放:x ...  每个模型只能有一个 skin。"""
import json, struct, sys, copy
SIZE={5120:1,5121:1,5122:2,5123:2,5125:4,5126:4}; NUM={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def load(p):
    b=open(p,'rb').read(); n=struct.unpack_from('<I',b,12)[0]; j=json.loads(b[20:20+n]); o=20+n
    m=struct.unpack_from('<I',b,o)[0]; return j,b[o+8:o+8+m]
def read(j,bin_,i):
    a=j['accessors'][i]; v=j['bufferViews'][a['bufferView']]; n=NUM[a['type']]; s=SIZE[a['componentType']]
    f={5121:'B',5123:'H',5126:'f',5125:'I'}[a['componentType']]; step=v.get('byteStride',n*s); at=v.get('byteOffset',0)+a.get('byteOffset',0)
    return [struct.unpack_from('<%d%s'%(n,f),bin_,at+k*step) for k in range(a['count'])]
out={'asset':{'version':'2.0'},'scene':0,'nodes':[{'name':'root','children':[]}],'meshes':[],'accessors':[],'bufferViews':[],'buffers':[],'materials':[],'textures':[],'images':[],'samplers':[],'skins':[{'joints':[0],'skeleton':0}],'animations':[{'name':'walk','channels':[],'samplers':[]}]}
blob=bytearray(); ibm=[(1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1)]; meshes=[]
def add(data,kind,comp,rows,target=None):
    while len(blob)%4: blob.append(0)
    out['bufferViews'].append({'buffer':0,'byteOffset':len(blob),'byteLength':len(data)}); blob.extend(data)
    out['accessors'].append({'bufferView':len(out['bufferViews'])-1,'componentType':comp,'count':rows,'type':kind}); return len(out['accessors'])-1
for spec in sys.argv[2:]:
    path,clip,scale,x=spec.split(':'); j,b=load(path); base=len(out['nodes']); joints=len(out['skins'][0]['joints'])
    while len(blob)%4: blob.append(0)
    shift=len(blob); blob.extend(b); views=len(out['bufferViews']); accs=len(out['accessors'])
    for v in j['bufferViews']: v=dict(v,buffer=0,byteOffset=v.get('byteOffset',0)+shift); out['bufferViews'].append(v)
    for a in j['accessors']:
        a=dict(a); 
        if 'bufferView' in a: a['bufferView']+=views
        out['accessors'].append(a)
    img,tex,mat,smp=len(out['images']),len(out['textures']),len(out['materials']),len(out['samplers'])
    for i in j.get('images',[]): out['images'].append(dict(i,bufferView=i['bufferView']+views))
    out['samplers']+=j.get('samplers',[])
    for t in j.get('textures',[]): out['textures'].append({'source':t['source']+img,**({'sampler':t['sampler']+smp} if 'sampler' in t else {})})
    for m in j.get('materials',[]):
        m={'name':m.get('name','m'),'pbrMetallicRoughness':copy.deepcopy(m.get('pbrMetallicRoughness',{}))}
        p=m['pbrMetallicRoughness']; p.pop('metallicRoughnessTexture',None)
        if 'baseColorTexture' in p: p['baseColorTexture']={'index':p['baseColorTexture']['index']+tex}
        out['materials'].append(m)
    tag=path.split('/')[-1][:3].lower(); holder=len(out['nodes'])+len(j['nodes'])
    for n in j['nodes']:
        n=dict(n); n['name']=tag+'_'+n.get('name','n').replace('mixamorig:','')
        if 'children' in n: n['children']=[c+base for c in n['children']]
        if 'mesh' in n:
            if 'skin' in n: meshes.append(n['mesh']+len(out['meshes']))
            n.pop('mesh'); n.pop('skin',None)
        n.pop('camera',None); out['nodes'].append(n)
    s=float(scale); out['nodes'].append({'name':tag+'_place','translation':[float(x),0,0],'scale':[s,s,s],'children':[r+base for r in j['scenes'][j.get('scene',0)]['nodes']]})
    out['nodes'][0]['children'].append(holder)
    skin=j['skins'][0]; out['skins'][0]['joints']+=[k+base for k in skin['joints']]; ibm+=read(j,b,skin['inverseBindMatrices'])
    done={}
    for m in j['meshes']:
        m=copy.deepcopy(m)
        for p in m['primitives']:
            p['attributes']={k:v for k,v in p['attributes'].items() if k in('POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0')}
            if 'JOINTS_0' in p['attributes']:
                q=p['attributes']['JOINTS_0']
                if q not in done:
                    rows=read(j,b,q); done[q]=add(b''.join(struct.pack('<4H',*[v+joints for v in r]) for r in rows),'VEC4',5123,len(rows))
            for k in p['attributes']: p['attributes'][k]=done[p['attributes'][k]] if k=='JOINTS_0' else p['attributes'][k]+accs
            if 'indices' in p: p['indices']+=accs
            if 'material' in p: p['material']+=mat
            p.pop('targets',None); p.pop('extensions',None)
        m.pop('weights',None); out['meshes'].append(m)
    an=[a for a in j['animations'] if clip in ('*',a.get('name'))][0]; A=out['animations'][0]; ns=len(A['samplers'])
    for q in an['samplers']: A['samplers'].append(dict(q,input=q['input']+accs,output=q['output']+accs))
    for c in an['channels']:
        if c['target']['path']!='weights': A['channels'].append({'sampler':c['sampler']+ns,'target':{'node':c['target']['node']+base,'path':c['target']['path']}})
out['skins'][0]['inverseBindMatrices']=add(b''.join(struct.pack('<16f',*m) for m in ibm),'MAT4',5126,len(ibm))
tops=[0]
for m in meshes: out['nodes'].append({'name':'mesh%d'%m,'mesh':m,'skin':0}); tops.append(len(out['nodes'])-1)
out['scenes']=[{'nodes':tops}]
for k in ('images','textures','samplers'):
    if not out[k]: out.pop(k)
while len(blob)%4: blob.append(0)
out['buffers']=[{'byteLength':len(blob)}]; t=json.dumps(out,separators=(',',':')).encode(); t+=b' '*(-len(t)%4)
open(sys.argv[1],'wb').write(struct.pack('<4sII',b'glTF',2,28+len(t)+len(blob))+struct.pack('<I4s',len(t),b'JSON')+t+struct.pack('<I4s',len(blob),b'BIN\0')+blob)
print('joints',len(out['skins'][0]['joints']),'meshes',len(meshes),'bytes',len(blob))
