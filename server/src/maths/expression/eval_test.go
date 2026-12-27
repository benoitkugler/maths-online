package expression

import (
	"math"
	"math/rand"
	"reflect"
	"testing"

	tu "github.com/benoitkugler/maths-online/server/src/utils/testutils"
)

func TestEvalMissingVariable(t *testing.T) {
	e := mustParse(t, "x + y")
	_, err := e.Evaluate(Vars{NewVar('x'): NewNb(7)})
	if err == nil {
		t.Fatal()
	}
	_ = err.Error()
}

func TestExpression_PartialEvaluate(t *testing.T) {
	tests := []struct {
		expr string
		vars Vars
		want string
	}{
		{"(A+1)*2^n", Vars{NewVar('A'): NewNb(2)}, `3 \times {2}^{n}`},
		{"A+1", Vars{NewVar('A'): NewNb(3)}, "4"},
		{"1/3+A", Vars{NewVar('A'): MustParse("1/3")}, `\frac{2}{3}`},
		{"n+1", nil, "n + 1"},
	}
	for _, tt := range tests {
		e := mustParse(t, tt.expr)
		got, err := e.PartialEvaluate(tt.vars)
		if err != nil {
			t.Fatalf("%s: %v", tt.expr, err)
		}
		if out := got.AsLaTeX(); out != tt.want {
			t.Errorf("%s: got %q, want %q", tt.expr, out, tt.want)
		}
	}
}

func TestRoundFloat(t *testing.T) {
	tests := []struct {
		args float64
		want float64
	}{
		{1, 1},
		{1.123, 1.123},
		{1 - 7./100, 0.93},
		{1908 * (1 - 68./100), 610.56},
	}
	for _, tt := range tests {
		if got := RoundFloat(tt.args); got != tt.want {
			t.Errorf("RoundFloat() = %v, want %v", got, tt.want)
		}
	}
}

func TestPrecision(t *testing.T) {
	if !AreFloatEqual(mustEvaluate("3 * (1 - (0.25 + 0.1)) / 4", nil), 0.4875) {
		t.Fatal("precision error")
	}
	if !AreFloatEqual(mustEvaluate("1 - 7/100", nil), 0.93) {
		t.Fatal("precision error")
	}
	if !AreFloatEqual(mustEvaluate("1908 * (1 - 68/100)", nil), 610.56) {
		t.Fatal("precision error")
	}

	// Note : we could use math.Big with a large precision to better handle
	// floating point arithmetic issues, but is seems not worth it, especially
	// since we almost never want the student to precise more than 8 digits

	// b := big.NewFloat(0.25)
	// b.SetPrec(100)
	// b.Add(b, big.NewFloat(0.1))
	// fmt.Println(b)
	// b.Sub(big.NewFloat(1), b)
	// fmt.Println(b)
	// b.Mul(big.NewFloat(0).SetPrec(100).SetInt(big.NewInt(3)), b)
	// fmt.Println(b)
	// b.Quo(b, big.NewFloat(4))
	// fmt.Println(b.Float64())
}

func Test_Expression_eval(t *testing.T) {
	tests := []struct {
		expr     string
		bindings Vars
		want     float64
	}{
		{
			"3 + 2", nil, 5,
		},
		// {
		// 	"3 * (1 - (0.25 + 0.1)) / 4", nil, 0.4875,
		// },
		{
			"3 + exp(0)", nil, 4,
		},
		{
			"1!", nil, 1,
		},
		{
			"5!", nil, 2 * 3 * 4 * 5,
		},
		{
			"(2 * 3)!", nil, 2 * 3 * 4 * 5 * 6,
		},
		{
			"sin(0)", nil, 0,
		},
		{
			"cos(0)", nil, 1,
		},
		{
			"tan(0)", nil, 0,
		},
		{
			"asin(0)", nil, 0,
		},
		{
			"acos(1)", nil, 0,
		},
		{
			"atan(0)", nil, 0,
		},
		{
			"abs(-3)", nil, 3,
		},
		{
			"floor(-3)", nil, -3,
		},
		{
			"floor(-3.5)", nil, -4,
		},
		{
			"floor(3)", nil, 3,
		},
		{
			"floor(3.8)", nil, 3,
		},
		{
			"ln(e)", nil, 1,
		},
		{
			"4/2", nil, 2,
		},
		{
			"4/3", nil, 4. / 3,
		},
		{
			"4/3", nil, 4. / 3,
		},
		{
			"4 * 3", nil, 12,
		},
		{
			"4 ^ 3", nil, 64,
		},
		{
			"\u03C0 / 2", nil, math.Pi / 2,
		},
		{
			"1 + 2 * (3 + 2)", nil, 11,
		},
		{
			"1 + 1 * 3 ^ 3 * 2 - 1", nil, 54,
		},
		{
			"x + 2", Vars{NewVar('x'): NewNb(4)}, 6,
		},
		{
			"2 + 0 * randInt(1;3)", nil, 2,
		},
		{
			"4 * sgn(-1)", nil, -4,
		},
		{
			"sqrt(16) * sqrt(9)", nil, 4 * 3,
		},
		{
			"2 * sqrt(16) * sqrt(9) * sqrt(25)", nil, 2 * 4 * 3 * 5,
		},
		{
			"4 * sgn(-1) * sgn(1) * sgn(0)", nil, 0,
		},
		{
			"2 * randPrime(8; 12)", nil, 22,
		},
		{
			"2 * randInt(8; a)", Vars{NewVar('a'): NewNb(8)}, 16,
		},
		{
			"2 * randChoice(8)", nil, 16,
		},
		{
			"0 * randChoice(8; -1)", nil, 0,
		},
		{
			"1 + choiceFrom(2+3;4/4;7; 2)", nil, 1 + 1,
		},
		{
			"0 * randDecDen( )", nil, 0,
		},
		{
			"randDecDen(100; 100)", nil, 100,
		},
		{
			"2 * isPrime(8)", nil, 0,
		},
		{
			"2 * isPrime(11)", nil, 2,
		},
		{
			"2 * isPrime(-11)", nil, 2,
		},
		{
			"2 * isPrime(11.4)", nil, 0,
		},
		{
			"8 % 3", nil, 2,
		},
		{
			"8.2 % 3", nil, 0, // error, actually
		},
		{
			"11 // 3", nil, 3,
		},
		{
			"8.2 // 3", nil, 0, // error, actually
		},
		{
			"acos(7/sqrt(98)) * 180 / " + string(piRune), nil, 45,
		},
		{
			"sqrt(sqrt(98)^2 - 7^2)", nil, 7,
		},
		{
			"1 * (a==1) + 2 * (a==2) + 3*(a==3)", Vars{NewVar('a'): NewNb(2)}, 2,
		},
		{
			"1 * (a^2 - b^2 - c^2 == 0) + 2*(b^2 - a^2 - c^2 == 0) + 3*(c^2 - a^2 - b^2 == 0)", Vars{
				NewVar('a'): NewNb(8),  // BC
				NewVar('b'): NewNb(12), // AC
				NewVar('c'): NewNb(4),  // AB
			}, 0,
		},
		{
			"1 * (a^2 - b^2 - c^2 == 0) + 2*(b^2 - a^2 - c^2 == 0) + 3*(c^2 - a^2 - b^2 == 0)", Vars{
				NewVar('a'): NewNb(3), // BC
				NewVar('b'): NewNb(4), // AC
				NewVar('c'): NewNb(5), // AB
			}, 3,
		},
		{"3! n", Vars{NewVar('n'): newNb(4)}, 24},
		{"round(2.235; 2)", nil, 2.24},
		{"min(2.235; 2)", nil, 2},
		{"max(-2; 1.4; 5)", nil, 5},
		{"(1<2) + (3>3) + (2<=1) + (4.4>=4)", nil, 2},
		{"binom(2; 4)", nil, 6},
		{"sum(k; 1; n; k)", Vars{NewVar('n'): newNb(10)}, 10 * 11 / 2},        // n(n+1)/2
		{"sum(k; n; 1; k)", Vars{NewVar('n'): newNb(10)}, 10 * 11 / 2},        // n(n+1)/2
		{"sum(k; 2; n; k)", Vars{NewVar('n'): newNb(10)}, 10*11/2 - 1},        // n(n+1)/2
		{"sum(k; 1; n; k^2)", Vars{NewVar('n'): newNb(10)}, 10 * 11 * 21 / 6}, // n(n+1)(2n+1)/6
		// sum with 'external' parameter
		{"sum(k; 1; 10; k^n)", Vars{NewVar('n'): newNb(1)}, 10 * 11 / 2},     // n(n+1)/2
		{"prod(k; 1; n; k)", Vars{NewVar('n'): newNb(5)}, 1 * 2 * 3 * 4 * 5}, // 5!
		// https://github.com/benoitkugler/maths-online/issues/307
		{"coeff(A;1;1)", Vars{NewVar('A'): mustParse(t, "[[1]]")}, 1},
		// https://github.com/benoitkugler/maths-online/issues/452
		{"10^(-1)", nil, 0.1},
		{"2^-3", nil, 0.125},
		{"(-2/3)^(-3)", nil, -3.375},
		{"0^(-1)", nil, math.Inf(1)}, // like 1/0
		{"(20/100)^(-10)", nil, 9765625},
		// too large for an exact fraction
		{"round(1000*(1+2/100)^10; 2)", nil, 1218.99},
		{"10^(-19)", nil, 1e-19},
		{"10^20", nil, 1e20},
	}
	for _, tt := range tests {
		expr := mustParse(t, tt.expr)
		got, err := expr.Evaluate(tt.bindings)
		if err != nil {
			t.Fatal(err)
		}
		if got != tt.want {
			t.Errorf("node.eval(%s) = %v, want %v", tt.expr, got, tt.want)
		}
	}
}

func TestExpression_Evaluate_err(t *testing.T) {
	tests := []struct {
		expr     string
		bindings Vars
	}{
		{
			"randInt(1;b)", nil,
		},
		{
			"randPrime(1;b)", nil,
		},
		{
			"randInt(a;b)", nil,
		},
		{
			"randDecDen(101;101)", nil,
		},
		{
			"randInt(a;3)", Vars{NewVar('a'): NewNb(6)},
		},
		{
			"randPrime(a;3)", Vars{NewVar('a'): NewNb(-6)},
		},
		{
			"randPrime(a;9)", Vars{NewVar('a'): NewNb(8)},
		},
		{"coeff([[1; 2];[3;4]]; 2; 10)", nil},
		{"coeff([[1; 2];[3;4]]; 10; 1)", nil},
		{"a_{1}", nil},
		{"binom(1.2; 3)", nil},
		{"binom(1; 3.2)", nil},
		{"sum(1; a; 3; k^2)", nil},
		{"sum(1; 1; 3; k^2)", nil},
		{"sum(k; 1; 10; a^2)", nil},
		{"sum(k; a; 3; k^2)", nil},
		{"sum(k; 3; a; k^2)", nil},
		{"sum(k; 1; n; k^2)", Vars{NewVar('n'): NewNb(1.2)}},
	}
	for _, tt := range tests {
		expr := mustParse(t, tt.expr)
		_, err := expr.Evaluate(tt.bindings)
		if err == nil {
			t.Fatal("expected error on", tt.expr)
		}

	}
}

func Test_Expression_simplifyNumbers(t *testing.T) {
	tests := []struct {
		expr string
		want string
	}{
		{"3 + x", "3 + x"}, // no op
		{"3 + 2", "5"},
		{"3 - 2", "1"},
		{"x - 0", "x"},
		{"x + 0", "x"},
		{"0+x", "x"},
		{"x * 0", "0"},
		{"0*x", "0"},
		{"0/x", "0"},
		{"x * 1", "x"},
		{"x / 1", "x"},
		{"x ^ 1", "x"},
		{"1 ^ x", "1"},
		{"- 2", "-2"},
		{"3 / 4", "3 / 4"},
		{"1 + 2*(5 - 3 + 4)", "13"},
		{"1 + x + 2", "1 + x + 2"}, // need commutativity, not handled by simplifyNumbers
	}
	for _, tt := range tests {
		expr := mustParse(t, tt.expr)
		expr.simplify0And1()
		expr.simplifyNumbers()

		want := mustParse(t, tt.want)
		want.simplifyNumbers()
		if !reflect.DeepEqual(expr, want) {
			t.Errorf("node.simplifyNumbers() = %v, want %v", expr, tt.want)
		}
	}
}

func Test_isPrime(t *testing.T) {
	primes := sieveOfEratosthenes(1, 1000)
	for _, p := range primes {
		if !isPrime(p) {
			t.Fatal(p)
		}
	}
}

func TestIsDecimal(t *testing.T) {
	atom := specialFunction{kind: randDenominator}
	for range [200]int{} {
		n, err := atom.eval(nil, nil, nil)
		if err != nil {
			t.Fatal(err)
		}
		if _, is := IsInt(n.eval() * 10_000); !is {
			t.Fatal(n)
		}
		if n.eval() <= 0 || n.eval() > 100 {
			t.Fatal(n)
		}
	}
}

func TestExpression_Extrema(t *testing.T) {
	tests := []struct {
		expr       string
		from       float64
		to         float64
		want       float64
		isDiscrete bool
	}{
		{
			"x", -2, 2, 2, false,
		},
		{
			"cos(x)", -2, 2, 1, false,
		},
		{
			"exp(x)", -2, 10, math.Exp(10), false,
		},
		{
			"sqrt(x)", -2, 2, -1, false,
		},
		{
			"(-1)^x + (x/2)^2", -2, 2, 2, true,
		},
	}
	for _, tt := range tests {
		expr := mustParse(t, tt.expr)
		fn := FunctionDefinition{
			FunctionExpr: FunctionExpr{Function: expr, Variable: NewVar('x')},
			From:         tt.from, To: tt.to,
		}
		if got := fn.extrema(tt.isDiscrete); got != tt.want {
			t.Errorf("Expression.Extrema() = %v, want %v", got, tt.want)
		}
	}
}

func Test_isFloatExceedingPrecision(t *testing.T) {
	tests := []struct {
		args float64
		want bool
	}{
		{1, false},
		{1.1456, false},
		{1.145678, false},
		{1.12345678, false},
		{1.12345678901, true},
		{103304.93, false},
		{1. / 3, true},
		{-1. / 3, true},
		{-0.55, false},
	}
	for _, tt := range tests {
		if got := isFloatExceedingPrecision(tt.args); got != tt.want {
			t.Errorf("isFloatExceedingPrecision() = %v, want %v", got, tt.want)
		}
	}

	for range [200]int{} {
		v := 1000 * rand.Float64()
		if vr := roundTo(v, 2); isFloatExceedingPrecision(vr) {
			t.Fatal(vr, v)
		}
	}
}

func Test_roundTo(t *testing.T) {
	tests := []struct {
		v      float64
		digits int
		want   float64
	}{
		{2.256, 1, 2.3},
		{2.224, 1, 2.2},
		{2, 1, 2},
		{-1.123, 2, -1.12},
		{-1.98, 0, -2},
	}
	for _, tt := range tests {
		if got := roundTo(tt.v, tt.digits); got != tt.want {
			t.Errorf("roundTo() = %v, want %v", got, tt.want)
		}
	}
}

func Test_sumRat(t *testing.T) {
	tests := []struct {
		r1   rat
		r2   rat
		want rat
	}{
		{
			rat{1, 2}, rat{3, 2}, rat{8, 4},
		},
		{
			rat{-2, 2}, rat{5, 2}, rat{6, 4},
		},
		{
			rat{3, 2}, rat{7, 9}, rat{3*9 + 7*2, 18},
		},
	}
	for _, tt := range tests {
		if got := sumRat(tt.r1, tt.r2); !reflect.DeepEqual(got, tt.want) {
			t.Errorf("sumRat() = %v, want %v", got, tt.want)
		}
	}
}

func Test_rat_reduce(t *testing.T) {
	tests := []struct {
		p    int
		q    int
		want rat
	}{
		{8, 4, rat{2, 1}},
		{12, 8, rat{3, 2}},
		{6, -3, rat{-2, 1}},
	}
	for _, tt := range tests {
		r := rat{
			p: tt.p,
			q: tt.q,
		}
		r.reduce()
		if r != tt.want {
			t.Errorf("sumRat() = %v, want %v", r, tt.want)
		}
	}
}

func TestReal_toExpr(t *testing.T) {
	for _, input := range []struct {
		rat  real
		expr string
	}{
		{rat: real{rat: rat{3, 49}, isRational: true}, expr: "3 / 49"},
		{rat: real{rat: rat{6, 49}, isRational: true}, expr: "6 / 49"},
		{rat: real{rat: rat{2, 8}, isRational: true}, expr: "1 / 4"},
	} {
		expected := mustParse(t, input.expr)
		tu.Assert(t, input.rat.toExpr().equals(expected))
	}
}

func TestExpr_IsFraction(t *testing.T) {
	tests := []struct {
		expr string
		want bool
	}{
		{"1", false},
		{"(2x+1)/3", true},
		{"(2x+1)/(4x+1)", true},
		{"2x / 8", false},
	}
	for _, tt := range tests {
		expr := mustParse(t, tt.expr)
		if got := expr.IsFraction(); got != tt.want {
			t.Errorf("Expr.IsFraction() = %v, want %v", got, tt.want)
		}
	}
}

func TestEvalCycle(t *testing.T) {
	// cycles may still happen after instantiation
	// this test checks that when evaluating, they are correctly rejected
	expr := mustParse(t, "a+1")
	vars := Vars{NewVar('a'): newVarExpr('a')}
	_, err := expr.Evaluate(vars)
	tu.Assert(t, err != nil)
	_ = err.Error()
}

func TestExpr_reduce(t *testing.T) {
	tests := []struct {
		expr string
		want string
	}{
		{"2", "2"},
		{"A_{2*3}", "A_{6}"},
		{"A_{2*3 + k}", "A_{6 + k}"},
	}
	for _, tt := range tests {
		expr := mustParse(t, tt.expr)
		expr.reduce()
		tu.Assert(t, expr.String() == tt.want)
	}
}
