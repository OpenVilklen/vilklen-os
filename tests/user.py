#!/usr/bin/env python3
"""Boot the ISO from its own menu, log in by typing, check the desktop, then power off or reboot."""
import socket, subprocess, sys, time, shutil

fw = sys.argv[1]                       # bios | uefi
power = 'poweroff' if fw == 'bios' else 'reboot'
log = f'user-{fw}.log'
args = ['sudo', 'qemu-system-x86_64', '-enable-kvm', '-m', '1024', '-smp', '1', '-vga', 'vmware', '-display', 'none',
        '-no-reboot', '-cdrom', 'vilklen-os.iso', '-serial', f'file:{log}', '-monitor', f'unix:/tmp/mon-{fw},server,nowait']
if fw == 'uefi':
    shutil.copy('/usr/share/OVMF/OVMF_VARS_4M.fd', 'vars-user.fd')
    args += ['-machine', 'q35', '-drive', 'if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd',
             '-drive', 'if=pflash,format=raw,file=vars-user.fd']
q = subprocess.Popen(args)
time.sleep(3)
subprocess.run(['sudo', 'chmod', '777', f'/tmp/mon-{fw}'], check=True)
mon = socket.socket(socket.AF_UNIX)
mon.connect(f'/tmp/mon-{fw}')

KEYS = {' ': 'spc', '-': 'minus', '/': 'slash', '.': 'dot', ';': 'semicolon', '=': 'equal', '|': 'shift-backslash',
        '&': 'shift-7', '>': 'shift-dot', '$': 'shift-4', '(': 'shift-9', ')': 'shift-0'}

def cmd(c):
    mon.sendall((c + '\n').encode())
    time.sleep(0.12)

def line(text, wait):
    for c in text:
        cmd('sendkey ' + KEYS.get(c, 'shift-' + c.lower() if c.isupper() else c))
    cmd('sendkey ret')
    time.sleep(wait)

time.sleep(12); cmd('sendkey ret')     # default boot menu entry
time.sleep(120)
line('user', 2); line('live', 60)
cmd('sendkey ctrl-alt-t'); time.sleep(20)
line('(echo CHECK init=$(cat /proc/1/comm); for p in vdesk openbox pipewire wireplumber lxpolkit; do '
     'pgrep -x $p >/dev/null && echo CHECK $p=up; done; command -v pavucontrol; echo CHECK end) | sudo tee /dev/ttyS0', 10)
line(power, 1)
try:
    q.wait(timeout=90)
    stopped = True
except subprocess.TimeoutExpired:
    stopped = False
    cmd(f'screendump user-{fw}-stuck.ppm')
    cmd('quit')
    q.wait(timeout=30)

out = subprocess.run(['sudo', 'cat', log], capture_output=True).stdout.decode(errors='replace')
print('\n'.join(l for l in out.splitlines() if 'CHECK' in l or 'pavucontrol' in l))
want = ['CHECK init=vinit', 'CHECK vdesk=up', 'CHECK openbox=up', 'CHECK pipewire=up', 'CHECK wireplumber=up',
        '/usr/bin/pavucontrol', 'CHECK end']
problems = [w for w in want if w not in out]
if 'CHECK lxpolkit=up' in out:
    problems.append('polkit agent is running without logind')
if not stopped:
    problems.append(f'{power} did not stop the machine')
if problems:
    sys.exit(f'FAIL {fw}: {problems}')
print(f'PASS {fw}: login, desktop, sound services and {power}')
