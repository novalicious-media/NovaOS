#!/usr/bin/env python3
"""Typt tekst in een QEMU-pc via de monitor. Gebruik: typ.py <monitor-socket> <tekst>  (\\n = Enter)"""
import socket, sys, time
N = {' ': 'spc', '-': 'minus', '=': 'equal', '/': 'slash', '.': 'dot', ',': 'comma', ';': 'semicolon', "'": 'apostrophe', '\\': 'backslash',
     '`': 'grave_accent', '[': 'bracket_left', ']': 'bracket_right', '\n': 'ret'}
S = {'|': 'backslash', '>': 'dot', '<': 'comma', '~': 'grave_accent', '&': '7', '*': '8', '$': '4', '"': 'apostrophe', '_': 'minus', '(': '9', ')': '0',
     '!': '1', '?': 'slash', ':': 'semicolon', '+': 'equal', '%': '5', '{': 'bracket_left', '}': 'bracket_right', '#': '3', '@': '2', '^': '6'}
s = socket.socket(socket.AF_UNIX); s.connect(sys.argv[1]); time.sleep(.3); s.recv(65536)
for c in sys.argv[2].replace('\\n', '\n'):
    k = 'shift-' + S[c] if c in S else 'shift-' + c.lower() if c.isupper() else N.get(c, c)
    s.sendall(f'sendkey {k} 30\n'.encode()); time.sleep(.09)
time.sleep(.5)
