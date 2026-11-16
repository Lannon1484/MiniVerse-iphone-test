import re,sys,os,glob,collections
root=sys.argv[1]
files=[f for f in glob.glob(root+'/**/*.gd',recursive=True)]
issues=collections.defaultdict(list)
def strip(src):
    out=[];i=0;n=len(src);st=None
    while i<n:
        c=src[i]
        if st:
            if c=='\\' and st!='"""': out.append('  ');i+=2;continue
            if src.startswith(st,i): out.append(' '*len(st));i+=len(st);st=None;continue
            out.append('\n' if c=='\n' else ' ');i+=1;continue
        if c=='#':
            while i<n and src[i]!='\n': out.append(' ');i+=1
            continue
        if src.startswith('"""',i): st='"""';out.append('   ');i+=3;continue
        if c in '"\'': st=c;out.append(' ');i+=1;continue
        out.append(c);i+=1
    return ''.join(out)
classes=collections.defaultdict(list)
godot3=[r'\byield\s*\(',r'^\s*export\s+var',r'^\s*onready\s+var',r'\bsetget\b',r'\.empty\(\)',r'\brand_range\(',r'\bOS\.get_ticks_msec',r'\.instance\(\)',r'\bPool\w+Array\b',r'\brect_(min_size|size|position)\b',r'\bmargin_(left|right|top|bottom)\b\s*=',r'\bupdate\(\)\s*$',r'\.connect\(\s*"[^"]+"\s*,\s*self\s*,',r'\bstr2var\b',r'get_tree\(\)\.change_scene\(',r'\bVisibilityNotifier',r'\bKinematicBody']
allfuncs={}
for f in files:
    raw=open(f,encoding='utf-8',errors='replace').read()
    rel=os.path.relpath(f,root)
    code=strip(raw)
    lines=raw.split('\n')
    # tab/space mix
    t=sum(1 for l in lines if l.startswith('\t'));s=sum(1 for l in lines if l.startswith(' '))
    if t and s: issues[rel].append(f'MIXED indentation: {t} tab lines, {s} space lines')
    # bracket balance
    stack=[];pairs={')':'(',']':'[','}':'{'}
    for ln,l in enumerate(code.split('\n'),1):
        for c in l:
            if c in '([{':stack.append((c,ln))
            elif c in ')]}':
                if not stack or stack[-1][0]!=pairs[c]: issues[rel].append(f'Unbalanced {c} at line {ln}');stack=[];break
                stack.pop()
    if stack: issues[rel].append(f'Unclosed {stack[-1][0]} from line {stack[-1][1]}')
    m=re.search(r'^class_name\s+(\w+)',code,re.M)
    if m: classes[m.group(1)].append(rel)
    for ln,l in enumerate(code.split('\n'),1):
        for p in godot3:
            if re.search(p,l): issues[rel].append(f'Godot3-ism line {ln}: {raw.split(chr(10))[ln-1].strip()[:90]}')
        if re.search(r':=\s*(?:\w+\.)?(?:get|get_value|parse_string|get_meta|pop_back|pop_front|values\(\)\[)',l) and ':=' in l:
            issues[rel].append(f'Possible Variant-infer (:=) line {ln}: {raw.split(chr(10))[ln-1].strip()[:90]}')
    allfuncs[rel]=set(re.findall(r'^\s*(?:static\s+)?func\s+(\w+)',code,re.M))
for c,fs in classes.items():
    if len(fs)>1: issues['(project)'].append(f'Duplicate class_name {c}: {fs}')
# res paths
for f in files+glob.glob(root+'/**/*.tscn',recursive=True)+[root+'/project.godot']:
    raw=open(f,encoding='utf-8',errors='replace').read()
    for m in re.finditer(r'res://[A-Za-z0-9_./%-]+',raw):
        p=m.group(0)
        if '%' in p: continue
        if not os.path.exists(os.path.join(root,p[6:])) and not p.endswith(('_','/')):
            issues[os.path.relpath(f,root)].append(f'Missing resource {p}')
# bare calls in each file vs defined funcs
builtins=set('''print push_error push_warning str int float bool abs min max mini maxi minf maxf clamp clampi clampf lerp lerpf round roundi floor floori ceil ceili sqrt pow sin cos tan atan2 randf randi randf_range randi_range randomize seed range load preload len typeof is_instance_valid is_equal_approx is_zero_approx Color Vector2 Vector2i Vector3 Rect2 Rect2i Array Dictionary String StringName NodePath PackedStringArray PackedByteArray PackedVector2Array PackedColorArray PackedInt32Array PackedFloat32Array Callable Signal Transform2D fmod fposmod posmod snappedf snapped wrapi wrapf move_toward sign signi absf absi deg_to_rad rad_to_deg inverse_lerp remap smoothstep ease var_to_str str_to_var assert printerr await super randfn pingpong Time JSON ConfigFile FileAccess DirAccess OS Input Engine ResourceLoader Image ImageTexture AudioStreamWAV Gradient Tween var2str is_nan is_inf bytes_to_var var_to_bytes hash lerp_angle angle_difference sinh cosh tanh asin acos atan log exp'''.split())
for rel,fs in allfuncs.items():
    raw=open(os.path.join(root,rel),encoding='utf-8',errors='replace').read()
    code=strip(raw)
    # inherited: only flag in files extending RefCounted/Control calling truly unknown names
    known=fs|builtins
    # include funcs from same-class siblings? skip; check names defined anywhere
    anyfunc=set().union(*allfuncs.values())
    for ln,l in enumerate(code.split('\n'),1):
        if re.match(r'\s*(func|class|signal|const|enum)\b',l) and not l.strip().startswith('func'): continue
        for m in re.finditer(r'(?<![\w.@$])([a-z_]\w*)\s*\(',l):
            n=m.group(1)
            if n in ('func','if','elif','while','for','match','and','or','not','in','return','is','as') : continue
            if n in known or n=='else' or re.match(r'(draw_|get_|set_|add_|queue_|remove_|create_|call_|accept_|is_|has_|move_|emit|connect|disconnect|grab|release|show|hide|update|duplicate|reparent|propagate|make_|warp_|force_|find_|to_|apply_|mouse_|rotate|scale|translate|notification|free|ceilf|floorf|roundf|snapped|print|queue)',n): continue
            if n in anyfunc:
                issues[rel].append(f'Call to {n}() defined only in another file (line {ln})')
            else:
                issues[rel].append(f'Bare call to unknown {n}() line {ln}')
# dedupe+report
tot=0
for rel in sorted(issues):
    seen=set();u=[]
    for i in issues[rel]:
        if i not in seen: seen.add(i);u.append(i)
    print(f'== {rel} ({len(u)})')
    for i in u[:25]: print('  ',i)
    tot+=len(u)
print('TOTAL',tot)
