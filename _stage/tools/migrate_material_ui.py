"""把 lib 下所有 dart 的 flutter material/cupertino import 迁到 material_ui / cupertino_ui。

用法： python migrate_material_ui.py <lib 目录>
"""
import io
import os
import sys

MAT_OLD = 'package:flutter/material.dart'
MAT_NEW = 'package:material_ui/material_ui.dart'
CUP_OLD = 'package:flutter/cupertino.dart'
CUP_NEW = 'package:cupertino_ui/cupertino_ui.dart'


def main(lib):
    n_mat = n_cup = 0
    for root, dirs, files in os.walk(lib):
        dirs[:] = [d for d in dirs if d != 'gen']
        for f in sorted(files):
            if not f.endswith('.dart'):
                continue
            p = os.path.join(root, f)
            s = io.open(p, encoding='utf-8').read()
            o = s
            if MAT_OLD in s:
                n_mat += 1
            if CUP_OLD in s:
                n_cup += 1
            s = s.replace(MAT_OLD, MAT_NEW).replace(CUP_OLD, CUP_NEW)
            if s != o:
                io.open(p, 'w', encoding='utf-8', newline='\n').write(s)
    print('material imports rewritten in %d files, cupertino in %d' % (n_mat, n_cup))

    p = os.path.join(lib, 'core', 'theme', 'app_theme.dart')
    s = io.open(p, encoding='utf-8').read()
    old = "import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoThemeData;"
    new = ("import 'package:cupertino_ui/cupertino_ui.dart'\n"
           "    show CupertinoPageTransitionsBuilder, CupertinoThemeData;")
    if old in s:
        s = s.replace(old, new)
        io.open(p, 'w', encoding='utf-8', newline='\n').write(s)
        print('app_theme.dart: cupertino show list widened')
    else:
        print('app_theme.dart: import line not in expected shape ->')
        print('   ' + '\n   '.join(s.split('\n')[:4]))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1] if len(sys.argv) > 1 else '.'))
