package expression

import (
	"math"
	"testing"
)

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
		{"x_sin", true}, // indices are not function keywords
		{"π + e", true},
		{"inf", true},
		{"inf + é", true},
		{"sqrt(abs(x))", true},
		{"log(x)", true},
		{"ln(x)", true},
		{"exp(x)", true},
		{"sin(x) + cos(y) + tan(z)", true},
		{"x * sin(y)", true},
		{"asin(x)", true},
		{"arcsin(x)", true},
		{"acos(x)", true},
		{"arccos(x)", true},
		{"atan(x)", true},
		{"arctan(x)", true},
		{"n!", true},
		{"(n + 1)n!", true},
		{"λ", true},
		{"Ésaïe", true},

		{"x == 2", false},
		{"x >= 2", false},
		{"x % 2", false},
		{"x // 2", false},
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
		{"ß", true},
		{"𐐀", false}, // outside the ranges recognized by the Dart lexer

		// Implicit products are kept explicit when needed to avoid keywords.
		{"p * i", true},
		{"s * i * n", true},
		{"x * s * i * n", true},
		{"i * n * f", true},
		{"i * n * f * é", true},
		{"f * l * o * o * r", true},
	}

	for _, c := range cases {
		got := MustParse(c.input).IsDartSupported()
		if got != c.supported {
			t.Errorf("IsDartSupported(%q) = %v, want %v", c.input, got, c.supported)
		}
	}
}

func TestIsDartSupportedCompound(t *testing.T) {
	cases := []struct {
		input     string
		supported bool
	}{
		{"{x^2; n!}", true},
		{"(x; sin(y))", true},
		{"]-inf; n![", true},
		{"{x; floor(y)}", false},
		{"(x; randInt(1; 2))", false},
		{"{}", true},
		{"()", false},
	}
	for _, c := range cases {
		compound, err := ParseCompound(c.input)
		if err != nil {
			t.Errorf("ParseCompound(%q): %v", c.input, err)
			continue
		}
		if got := IsDartSupported(compound); got != c.supported {
			t.Errorf("IsDartSupported(%q) = %v, want %v", c.input, got, c.supported)
		}
	}
	if !IsDartSupported(nil) {
		t.Error("nil compound should be supported")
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
	if (&Expr{atom: plus}).IsDartSupported() {
		t.Error("operator without operands should not be supported")
	}
	if (&Expr{atom: factorial}).IsDartSupported() {
		t.Error("factorial without an operand should not be supported")
	}

	if !NewVarExpr(NewVar('λ')).IsDartSupported() {
		t.Error("Unicode variables recognized by the Dart lexer should be supported")
	}
	if !NewVarExpr(NewVarI('u', "α")).IsDartSupported() {
		t.Error("Unicode variable indices recognized by the Dart lexer should be supported")
	}
	if NewVarExpr(NewVarI('x', "🙂")).IsDartSupported() {
		t.Error("non-alphanumeric indices should not be supported")
	}
	if NewVarExpr(NewVarI('x', "²")).IsDartSupported() {
		t.Error("non-decimal numeric indices should not be supported")
	}
	if !NewVarExpr(NewVarI('x', "١")).IsDartSupported() {
		t.Error("Unicode decimal-digit indices should be supported")
	}

	for _, number := range []Number{Number(math.NaN()), Number(1e21), Number(-1e21), Number(math.MaxFloat64)} {
		if newNb(float64(number)).IsDartSupported() {
			t.Errorf("number %v should not be supported", number)
		}
	}
	for _, number := range []Number{Number(1e20), Number(math.Inf(1)), Number(math.Inf(-1))} {
		if !newNb(float64(number)).IsDartSupported() {
			t.Errorf("number %v should be supported", number)
		}
	}
}
