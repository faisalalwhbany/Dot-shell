#!/usr/bin/env python3
import argparse, re, os, tempfile, json


def format_value(value):
    if value in ('true', 'false'):
        return value
    try:
        float(value)
        return value
    except ValueError:
        return f'"{value}"'


_IDENT_RE = re.compile(r'^[A-Za-z_][A-Za-z0-9_]*$')


def format_field(name):
    if not _IDENT_RE.match(name):
        return f'["{name}"]'
    return name


def lua_str(s):
    # ✅ تهريب آمن للنصوص داخل استدعاءات Lua الموضعية (bind وغيرها)
    return '"' + str(s).replace('\\', '\\\\').replace('"', '\\"') + '"'


def generate_config_line(key, value):
    key_parts = key.split(':')

    def build(parts, val):
        field = format_field(parts[0])
        if len(parts) == 1:
            return f'{field}={format_value(val)}'
        return f'{field}={{{build(parts[1:], val)}}}'

    return f'hl.config({{{build(key_parts, value)}}})\n'


def generate_animation_line(value):
    parts = [p.strip() for p in value.split(',')]
    name = parts[0]
    onoff = parts[1] if len(parts) > 1 else '0'
    enabled = onoff in ('1', 'true', 'True')

    if not enabled:
        return f'hl.animation({{ leaf = "{name}", enabled = false }})\n', name

    speed = parts[2] if len(parts) > 2 else '1'
    curve_field = parts[3] if len(parts) > 3 else 'bezier:default'

    if ':' in curve_field:
        ctype, cname = curve_field.split(':', 1)
    else:
        ctype, cname = 'bezier', curve_field

    field_name = 'spring' if ctype == 'spring' else 'bezier'
    style = ','.join(parts[4:]).strip() if len(parts) > 4 else ''

    fields = [f'leaf = "{name}"', 'enabled = true', f'speed = {speed}', f'{field_name} = "{cname}"']
    if style:
        fields.append(f'style = "{style}"')

    return f'hl.animation({{ {", ".join(fields)} }})\n', name


def generate_curve_line(value):
    parts = [p.strip() for p in value.split(',')]
    name = parts[0]
    ctype = parts[1] if len(parts) > 1 else 'bezier'

    if ctype == 'spring':
        mass = parts[2] if len(parts) > 2 else '1'
        stiffness = parts[3] if len(parts) > 3 else '100'
        dampening = parts[4] if len(parts) > 4 else '15'
        return (
            f'hl.curve("{name}", {{ type = "spring", mass = {mass}, '
            f'stiffness = {stiffness}, dampening = {dampening} }})\n',
            name
        )

    nums = parts[2:6]
    while len(nums) < 4:
        nums.append('0')
    x0, y0, x1, y1 = nums
    return (
        f'hl.curve("{name}", {{ type = "bezier", '
        f'points = {{ {{{x0}, {y0}}}, {{{x1}, {y1}}} }} }})\n',
        name
    )


def lua_scalar(v):
    if isinstance(v, bool):
        return 'true' if v else 'false'
    if isinstance(v, (int, float)):
        return str(v)
    return '"' + str(v).replace('"', '\\"') + '"'


def generate_gesture_line(value):
    data = json.loads(value)
    fingers = data.get('fingers', 3)
    direction = data.get('direction', 'horizontal')
    action = data.get('action', 'workspace')
    mods = data.get('mods', '') or ''
    scale = data.get('scale')
    disable_inhibit = data.get('disableInhibit', False)
    extra = data.get('extra', {}) or {}

    fields = [
        f'fingers = {int(fingers)}',
        f'direction = "{direction}"',
        f'action = "{action}"'
    ]

    if mods:
        fields.append(f'mods = "{mods}"')
    if scale is not None and str(scale) != '':
        fields.append(f'scale = {scale}')
    if disable_inhibit:
        fields.append('disable_inhibit = true')
    for k, v in extra.items():
        if v is None or v == '':
            continue
        fields.append(f'{format_field(k)} = {lua_scalar(v)}')

    match_id = f'gesture::{fingers}:{direction}:{mods}'
    line = 'hl.gesture({ ' + ', '.join(fields) + ' }) -- id:' + match_id + '\n'
    return line, match_id


# ✅ مطابق للتوثيق الرسمي: https://wiki.hypr.land/Configuring/Basics/Binds/
#   hl.bind(keys, dispatcher)
#   hl.bind(keys, dispatcher, { flag1 = true, flag2 = true, description = "..." })
#
# ✅ دعم "enabled": عند تعطيل الاختصار من الواجهة، يُكتب السطر نفسه لكن
# معلَّقاً بـ "-- " في بداية السطر بدل حذفه — يبقى تعريف الاختصار محفوظاً
# في الملف ويمكن إعادة تفعيله لاحقاً، وتعليق التعريف (id) في نهاية السطر
# يبقى كما هو فيستمر البحث/الاستبدال بالعمل بشكل صحيح في كلتا الحالتين.
def generate_bind_line(value):
    data = json.loads(value)
    key_spec = data.get('keySpec', '') or ''
    dispatcher_expr = (data.get('dispatcherExpr', '') or '').strip()
    description = data.get('description', '') or ''
    extra_flags = data.get('extraFlags', []) or []
    enabled = data.get('enabled', True)

    opt_fields = []
    if data.get('locked'):
        opt_fields.append('locked = true')
    if data.get('repeating'):
        opt_fields.append('repeating = true')
    if data.get('mouse'):
        opt_fields.append('mouse = true')
    for flag in extra_flags:
        if flag:
            opt_fields.append(f'{flag} = true')
    if description:
        opt_fields.append(f'description = {lua_str(description)}')

    args = [lua_str(key_spec), dispatcher_expr if dispatcher_expr else 'hl.dsp.exec_cmd("")']
    if opt_fields:
        args.append('{ ' + ', '.join(opt_fields) + ' }')

    match_id = f'bind::{key_spec}'
    line = 'hl.bind(' + ', '.join(args) + ') -- id:' + match_id + '\n'
    if not enabled:
        line = '-- ' + line
    return line, match_id


def build_entry(key, value):
    if key == 'animation':
        line, name = generate_animation_line(value)
        return line, f'animation::{name}'
    if key == 'bezier':
        line, name = generate_curve_line(value)
        return line, f'bezier::{name}'
    if key == 'gesture':
        line, match_id = generate_gesture_line(value)
        return line, match_id
    if key == 'bind':
        line, match_id = generate_bind_line(value)
        return line, match_id
    return generate_config_line(key, value), key


def build_entry_pattern(match_id):
    if match_id.startswith('animation::'):
        name = match_id.split('::', 1)[1]
        return re.compile(r'hl\.animation\(\{\s*leaf\s*=\s*"' + re.escape(name) + r'"')
    if match_id.startswith('bezier::'):
        name = match_id.split('::', 1)[1]
        return re.compile(r'hl\.curve\(\s*"' + re.escape(name) + r'"')
    if match_id.startswith('gesture::'):
        return re.compile(re.escape('-- id:' + match_id) + r'\s*$')
    if match_id.startswith('bind::'):
        return re.compile(re.escape('-- id:' + match_id) + r'\s*$')
    parts = match_id.split(':')
    pats = []
    for p in parts:
        field = re.escape(format_field(p))
        pats.append(rf'\s*{field}\s*=')
    return re.compile(r'hl\.config\(\{\s*' + r'\{'.join(pats))


# ── ترتيب حرج: يجب أن تُكتب كل تعريفات hl.curve(...) قبل أي
# استخدام لها في hl.animation(...) — لأن Lua ينفّذ الملف من الأعلى
# للأسفل. إن أُضيف تعريف منحنى جديد بعد أن كان سطر animation الذي
# يستخدمه موجوداً مسبقاً في مكان سابق من الملف، يظهر خطأ
# "no such bezier/spring" لأن التعريف يقع بعد نقطة الاستخدام.
# الحل: بعد كل كتابة، نعيد ترتيب الملف بحيث تُجمَّع كل أسطر
# hl.curve(...) في المقدمة (بالترتيب النسبي نفسه بينها) قبل أي
# أسطر أخرى، لضمان أن كل منحنى مُعرَّف قبل استخدامه دائماً.
def reorder_curves_first(lines):
    curve_lines = [l for l in lines if l.lstrip().startswith('hl.curve(')]
    other_lines = [l for l in lines if not l.lstrip().startswith('hl.curve(')]
    return curve_lines + other_lines


def edit_config(file_path, set_args, reset_args):
    lines = []
    if os.path.exists(file_path):
        with open(file_path, 'r') as f:
            lines = f.readlines()

    entries = {}
    for k, v in (set_args or []):
        line, match_id = build_entry(k, v)
        entries[match_id] = line

    reset_patterns = {k: build_entry_pattern(k) for k in (reset_args or [])}
    entry_patterns = {mid: build_entry_pattern(mid) for mid in entries}

    new_lines, found = [], set()
    for line in lines:
        matched = False

        for _key, pat in reset_patterns.items():
            if pat.search(line):
                matched = True
                break
        if matched:
            continue

        for match_id, pat in entry_patterns.items():
            if pat.search(line):
                new_lines.append(entries[match_id])
                found.add(match_id)
                matched = True
                break

        if not matched:
            new_lines.append(line)

    for match_id, line in entries.items():
        if match_id not in found:
            new_lines.append(line)

    new_lines = reorder_curves_first(new_lines)

    os.makedirs(os.path.dirname(os.path.abspath(file_path)), exist_ok=True)
    tmp = None
    try:
        with tempfile.NamedTemporaryFile('w', dir=os.path.dirname(os.path.abspath(file_path)), delete=False) as tf:
            tf.writelines(new_lines)
            tmp = tf.name
        os.replace(tmp, file_path)
    except Exception:
        if tmp and os.path.exists(tmp):
            os.remove(tmp)
        raise


if __name__ == '__main__':
    ap = argparse.ArgumentParser()
    ap.add_argument('--file', default='~/.config/hypr/hyprland/shellOverrides/main.lua')
    ap.add_argument('--set', nargs=2, action='append', metavar=('KEY', 'VALUE'))
    ap.add_argument('--reset', action='append', metavar='KEY')
    args = ap.parse_args()
    file_path = os.path.expanduser(args.file)
    set_args = [(k, v) for k, v in (args.set or []) if v != '[[EMPTY]]']
    reset_args = [k for k, v in (args.set or []) if v == '[[EMPTY]]'] + (args.reset or [])
    if not set_args and not reset_args:
        print('Error: nothing to do')
        exit(1)
    edit_config(file_path, set_args, reset_args)