from panel import Panel, COUNT, WIDTH, HEIGHT, PITCH, STEP, left, top, hit
from std.testing import assert_equal, assert_true


def main() raises:
    var p = Panel()
    assert_equal(len(p.keys), COUNT)
    for i in range(COUNT):
        assert_true(left(i) >= 0 and left(i) + PITCH <= WIDTH)
        assert_true(top(i) >= 0 and top(i) + STEP <= HEIGHT)
        assert_equal(hit(left(i), top(i)), i)
        assert_equal(hit(left(i) + PITCH - 4, top(i) + STEP - 4), i)
        assert_equal(hit(left(i) + PITCH - 1, top(i)), -1)
        assert_true(p.label(i).byte_length() > 0)
        p.control(258, False, 0)
        assert_equal(p.focus, i)
    p.control(258, False, 0)
    p.character(32, 0)
    assert_equal(p.bench.line, "sin(")
    p.pointer(17, True, False, 1)
    assert_equal(p.held, 17)
    p.pointer(18, False, True, 1)
    assert_equal(p.bench.line, "sin(")
    for i in [26, 31, 4, 41]:
        p.pointer(i, True, False, 2)
        p.pointer(i, False, True, 2)
        assert_true(p.focus == i and p.flash > 2 and p.held == -1)
    assert_equal(p.bench.line, "sin(30)")
    assert_true(abs(p.bench.answer - 0.5) < 1e-12)
    for code in [50, 215, 51, 247, 50, 8722, 49]:
        p.character(code, 3)
    p.control(257, False, 3)
    assert_equal(p.bench.answer, Float64(2))
    print("Panel geometry, labels, focus and input passed")
