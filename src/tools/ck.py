import subprocess,re,sys
for f in sys.argv[1:]:
    for k in range(40):
        o=subprocess.run(f'timeout 20 godot --headless --path . --check-only --script {f}',shell=True,capture_output=True,text=True); o=o.stdout+o.stderr
        ms=set(re.findall(r'Cannot infer the type of "(\w+)" variable.*?\n.*?res://(\w+\.gd):(\d+)',o))
        if not ms: break
        for v,g,n in ms:
            L=open(g).read().split('\n'); i=int(n)-1; L[i]=re.sub(r'\bvar '+v+r' :=','var '+v+' =',L[i],count=1); open(g,'w').write('\n'.join(L))
    print(f,k,[ (a[:140],b) for a,b in re.findall(r'(?:Parse|Compile) Error: (.*?)\n.*?res://(\w+\.gd:\d+)',o)][:12])
