"""ForeverCube test suite.

Runs the addon inside a small WoW API mock with a real Lua 5.1 runtime (lupa)
and checks the solvers on many random scrambles.

    pip install lupa
    python tests/run_tests.py            # quick run
    python tests/run_tests.py --full     # more scrambles
"""
import os
import sys

from lupa import lua51

HERE = os.path.dirname(os.path.abspath(__file__))
ADDON = os.path.dirname(HERE)
FULL = "--full" in sys.argv


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def toc_files():
    files = []
    for line in read(os.path.join(ADDON, "ForeverCube.toc")).splitlines():
        line = line.strip()
        if line and not line.startswith("#"):
            files.append(line)
    return files


def new_runtime(locale=None, with_mock=True):
    lua = lua51.LuaRuntime()
    if with_mock:
        lua.execute(read(os.path.join(HERE, "wowmock.lua")))
        if locale:
            lua.execute("MOCK.locale = '%s'" % locale)
    loader = lua.eval("function(src, name) local f, err = loadstring(src, '@' .. name); if not f then error(err) end; return f end")
    return lua, loader


def load_addon(lua, loader, files):
    for f in files:
        loader(read(os.path.join(ADDON, f)), f)("ForeverCube", lua.table())


def run_scenario(name, locale=None):
    lua, loader = new_runtime(locale)
    load_addon(lua, loader, toc_files())
    return lua.execute(read(os.path.join(HERE, name)))


SOLVER_CHECK = r'''
local n, method, runs = ...
local Cube, S = ForeverCube.Cube, ForeverCube.Solver
math.randomseed(1234 + n)
local fails, total = 0, 0
for i = 1, runs do
  local c = Cube.New(n); Cube.Scramble(c)
  local steps = S.SolveCube(c, method)
  if not steps then fails = fails + 1 else
    for _, st in ipairs(steps) do
      local a, l, q = st.axis, st.layer, st.q
      if not a then
        local f, m = st.tok:sub(1, 1), st.tok:sub(2)
        local qq = (m == "" and 1) or (m == "'" and -1) or 2
        a, l, q = Cube.FaceMove(n, f, 1, qq)
      end
      Cube.Turn(c, a, l, q)
    end
    if not Cube.IsSolved(c) then fails = fails + 1 end
    total = total + #steps
  end
end
return fails, total / math.max(1, runs - fails)
'''


def solver_check(n, method, runs):
    lua, loader = new_runtime(with_mock=False)
    load_addon(lua, loader, ["Cube.lua", "Solver.lua", "Solver4.lua"])
    fails, avg = lua.execute(SOLVER_CHECK, n, method, runs)
    return int(fails), float(avg)


def main():
    failed = False
    for scen, locale in [("scenario.lua", None), ("scenario2.lua", None), ("scenario3.lua", None),
                         ("scenario3.lua", "enUS"), ("scenario4.lua", None), ("scenario5.lua", None)]:
        try:
            run_scenario(scen, locale)
            print("PASS %s %s" % (scen, locale or "deDE"))
        except Exception as e:  # noqa: BLE001 - report every failure
            failed = True
            print("FAIL %s %s: %s" % (scen, locale or "deDE", e))
    scale = 4 if FULL else 1
    for n, method, runs in [(2, "beginner", 200), (3, "beginner", 200), (3, "speed", 100),
                            (4, "beginner", 20), (4, "speed", 15)]:
        fails, avg = solver_check(n, method, runs * scale)
        status = "PASS" if fails == 0 else "FAIL"
        failed = failed or fails > 0
        print("%s solver %dx%d %-8s runs=%d fails=%d avg turns=%.1f" % (status, n, n, method, runs * scale, fails, avg))
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
