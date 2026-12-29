package expression

import (
	"math"
	"unicode"
)

// IsDartSupported reports whether compound and all its sub-expressions can be
// represented by the Dart expression bridge used by the student app's math
// keyboard (eleve/lib/questions/expression_bridge.dart).
func IsDartSupported(compound Compound) bool {
	if compound == nil {
		return true
	}
	switch c := compound.(type) {
	case Vector:
		if len(c) == 0 {
			return false
		}
	case Interval:
		if c.Left == nil || c.Right == nil {
			return false
		}
	case *Expr:
		if c == nil {
			return false
		}
	}
	for _, expr := range compound.Expressions() {
		if expr == nil || !expr.IsDartSupported() {
			return false
		}
	}
	return true
}

// IsDartSupported reports whether expr can be represented by the Dart
// expression bridge used by the student app's math keyboard
// (eleve/lib/questions/expression_bridge.dart). It is meant to be used at
// authoring time to reject expressions the client will not be able to edit.
//
// The supported subset is: finite numbers below 1e21 in absolute value,
// infinities, the π and e constants, single-letter variables recognized by the
// Dart lexer with alphanumeric indices, the operators + - * / ^ and factorial,
// and the functions log (ln), exp, sin, cos, tan, asin (arcsin), acos (arccos),
// atan (arctan), abs and sqrt.
//
// Keep this list in sync with the Dart bridge: a node accepted here must have
// a conversion to/from the editable TeX representation on the Dart side.
func (expr *Expr) IsDartSupported() bool {
	if !isDartSupportedAST(expr) {
		return false
	}
	if expr == nil {
		return true
	}

	// Check both the authoring AST and the simplified form sent to the client.
	// Serialization itself is responsible for round-trip-safe implicit
	// multiplication.
	simplified := expr.Copy()
	simplified.DefaultSimplify()
	return isDartSupportedAST(simplified)
}

func isDartSupportedAST(expr *Expr) bool {
	if expr == nil {
		return true
	}
	if !isDartSupportedAST(expr.left) || !isDartSupportedAST(expr.right) {
		return false
	}

	switch atom := expr.atom.(type) {
	case Number:
		return expr.left == nil && expr.right == nil && isDartSupportedNumber(atom)
	case constant:
		return expr.left == nil && expr.right == nil && (atom == piConstant || atom == eConstant)
	case operator:
		switch atom {
		case plus, minus:
			return expr.right != nil
		case mult, div, pow:
			return expr.left != nil && expr.right != nil
		case factorial:
			return expr.left != nil && expr.right == nil
		}
		return false
	case function:
		return expr.left == nil && expr.right != nil && isDartSupportedFunction(atom)
	case Variable:
		return expr.left == nil && expr.right == nil && isDartSupportedVariable(atom)
	default:
		// indice, roundFunc, matrix and specialFunction are never editable.
		return false
	}
}

func isDartSupportedNumber(number Number) bool {
	// Number.String rounds before formatting. Dart switches to exponential
	// notation at 1e21, which its server-format lexer cannot read back.
	value := float64(number)
	if math.IsNaN(value) {
		return false
	}
	if math.IsInf(value, 0) {
		return true
	}
	n := RoundFloat(value)
	if math.IsNaN(n) || math.IsInf(n, 0) {
		// Rounding a very large finite float can overflow to infinity.
		return false
	}
	return math.Abs(n) < 1e21
}

func isDartSupportedFunction(fn function) bool {
	switch fn {
	case logFn, expFn, sinFn, cosFn, tanFn, asinFn, acosFn, atanFn, absFn, sqrtFn:
		return true
	}
	return false
}

func isDartSupportedVariable(v Variable) bool {
	if !isDartLetter(v.Name) {
		return false
	}
	for _, r := range v.Indice {
		if !isDartIndexChar(r) {
			return false
		}
	}
	return true
}

func isDartIndexChar(r rune) bool {
	// The server-format lexer has broader Unicode ranges than the TeX
	// editor. Subscripts must also be letters or decimal digits to survive
	// the editor's _subscriptIndex validation.
	return (isDartLetter(r) || (r >= '0' && r <= '9')) &&
		(unicode.IsLetter(r) || unicode.IsDigit(r))
}

// isDartLetter mirrors _Lexer._isLetter in expression_bridge.dart. In
// particular, the Dart server-format parser recognizes only these Unicode
// ranges, even though the TeX editor itself can display other single runes.
func isDartLetter(r rune) bool {
	if isASCIILetter(r) {
		return true
	}
	return (r >= 0x00C0 && r <= 0x02FF) ||
		(r >= 0x0370 && r <= 0x1FFF) ||
		(r >= 0x3040 && r <= 0x30FF) ||
		(r >= 0x4E00 && r <= 0x9FFF)
}

func isASCIILetter(r rune) bool {
	return (r >= 'a' && r <= 'z') || (r >= 'A' && r <= 'Z')
}
