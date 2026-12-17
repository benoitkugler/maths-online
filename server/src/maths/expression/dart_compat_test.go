package expression

import "testing"

func TestIsDartSupported(t *testing.T) {
	cases := []struct {
		input     string
		supported bool
	}{
		{"2x + 3", true},
		{"4 / (2x)", true},
		{"x ^ 2 + 4 / 8", true},
		{"-e^(-x)", true},
		{"x_1 + y_AB", true},
		{"π + e", true},
		{"inf", true},
		{"sqrt(abs(x))", true},
		{"log(x)", true},
		{"ln(x)", true},
		{"exp(x)", true},
		{"sin(x) + cos(y) + tan(z)", true},
		{"asin(x)", true},
		{"arcsin(x)", true},
		{"acos(x)", true},
		{"arccos(x)", true},
		{"atan(x)", true},
		{"arctan(x)", true},

		{"x == 2", false},
		{"x >= 2", false},
		{"x % 2", false},
		{"x // 2", false},
		{"n!", false},
		{"A ∪ B", false},
		{"A ∩ B", false},
		{"¬A", false},
		{"floor(x)", false},
		{"sgn(x)", false},
		{"isPrime(x)", false},
		{"forceDecimal(x)", false},
		{"det(A)", false},
		{"trace(A)", false},
		{"inv(A)", false},
		{"trans(A)", false},
		{"randInt(1; 5)", false},
		{"sum(k; 1; 3; k)", false},
		{"round(x; 2)", false},
		{"x_{1}", false},
		{`"sym"`, false},
		{"λ", false}, // non-ASCII variables are rejected by the client bridge
	}

	for _, c := range cases {
		got := MustParse(c.input).IsDartSupported()
		if got != c.supported {
			t.Errorf("IsDartSupported(%q) = %v, want %v", c.input, got, c.supported)
		}
	}
}

func TestIsDartSupportedAST(t *testing.T) {
	if !((*Expr)(nil)).IsDartSupported() {
		t.Error("nil expression should be supported")
	}

	// A supported expression with one unsupported leaf is rejected.
	withSpecial := &Expr{atom: plus, left: newNb(1), right: &Expr{
		atom: specialFunction{kind: randInt, args: []*Expr{newNb(1), newNb(2)}},
	}}
	if withSpecial.IsDartSupported() {
		t.Error("expression containing randInt should not be supported")
	}

	if (&Expr{atom: matrix{{newNb(1), newNb(2)}}}).IsDartSupported() {
		t.Error("matrix should not be supported")
	}
	if (&Expr{atom: roundFunc{nbDigits: 2}, right: newNb(1)}).IsDartSupported() {
		t.Error("round should not be supported")
	}
	if !(&Expr{atom: minus, right: newNb(1)}).IsDartSupported() {
		t.Error("unary minus should be supported")
	}
}
