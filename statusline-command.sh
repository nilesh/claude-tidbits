#!/usr/bin/env python3
import json, sys, subprocess, os, time

data = json.load(sys.stdin)
model = data['model']['display_name']
directory = os.path.basename(data['workspace']['current_dir'])
cost = data.get('cost', {}).get('total_cost_usd', 0) or 0
pct = int(data.get('context_window', {}).get('used_percentage', 0) or 0)
duration_ms = data.get('cost', {}).get('total_duration_ms', 0) or 0

CYAN, GREEN, YELLOW, RED, RESET = '\033[1;36m', '\033[1;32m', '\033[1;33m', '\033[1;31m', '\033[0m'

bar_color = RED if pct >= 90 else YELLOW if pct >= 70 else GREEN
filled = pct // 10
bar = '█' * filled + '░' * (10 - filled)

mins, secs = duration_ms // 60000, (duration_ms % 60000) // 1000

CACHE_FILE = "/tmp/statusline-git-cache"
CACHE_MAX_AGE = 5  # seconds

def cache_is_stale():
    if not os.path.exists(CACHE_FILE):
        return True
    return time.time() - os.path.getmtime(CACHE_FILE) > CACHE_MAX_AGE

if cache_is_stale():
    try:
        subprocess.check_output(['git', 'rev-parse', '--git-dir'], stderr=subprocess.DEVNULL)
        b = subprocess.check_output(['git', 'branch', '--show-current'], text=True, stderr=subprocess.DEVNULL).strip()
        r = subprocess.check_output(['git', 'remote', 'get-url', 'origin'], text=True, stderr=subprocess.DEVNULL).strip()
        with open(CACHE_FILE, 'w') as f:
            f.write(f"{b}|{r}")
    except:
        with open(CACHE_FILE, 'w') as f:
            f.write("|")

with open(CACHE_FILE) as f:
    branch, remote = f.read().strip().split('|', 1)

if remote:
    if remote.startswith('git@'):
        remote = remote.replace(':', '/').replace('git@', 'https://').removesuffix('.git')
    elif remote.endswith('.git'):
        remote = remote.removesuffix('.git')
    dir_display = f"\033]8;;{remote}\033\\📁 {directory}\033]8;;\033\\"
else:
    dir_display = f"📁 {directory}"

branch_display = f" | 🌿 {branch}" if branch else ""

print(f"{CYAN}[{model}]{RESET} {dir_display}{branch_display}")
print(f"{bar_color}{bar}{RESET} {pct}% | {YELLOW}${cost:.2f}{RESET} | ⏱️ {mins}m {secs}s")
