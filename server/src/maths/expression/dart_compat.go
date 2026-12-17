package expression

// IsDartSupported reports whether expr can be represented by the Dart
// expression bridge used by the student app's math keyboard
// (eleve/lib/questions/expression_bridge.dart). It is meant to be used at
// authoring time to reject expressions the client will not be able to edit.
//
// The supported subset is: numbers, the π and e constants, single ASCII-letter
// variables with a short alphanumeric index, the operators + - * / ^, and the
// functions log (ln), exp, sin, cos, tan, asin (arcsin), acos (arccos),
// atan (arctan), abs and sqrt.
//
// Keep this list in sync with the Dart bridge: a node accepted here must have
// a conversion to/from math_expressions on the Dart side.
func (expr *Expr) IsDartSupported() bool {
	if expr == nil {
		return true
	}
	if !expr.left.IsDartSupported() || !expr.right.IsDartSupported() {
		return false
	}

	switch atom := expr.atom.(type) {
	case Number:
		return true
	case constant:
		return atom == piConstant || atom == eConstant
	case operator:
		switch atom {
		case plus, minus, mult, div, pow:
			return true
		}
		return false
	case function:
		switch atom {
		case logFn, expFn, sinFn, cosFn, tanFn, asinFn, acosFn, atanFn, absFn, sqrtFn:
			return true
		}
		return false
	case Variable:
		return isDartSupportedVariable(atom)
	default:
		// indice, roundFunc, matrix and specialFunction are never editable.
		return false
	}
}

func isDartSupportedVariable(v Variable) bool {
	// Name == 0 is a custom symbol; indices of non-letter runes are not
	// recognized by the client either.
	if !isASCIILetter(v.Name) {
		return false
	}
	for _, r := range v.Indice {
		if !isASCIIAlnum(r) {
			return false
		}
	}
	return true
}

func isASCIILetter(r rune) bool {
	return (r >= 'a' && r <= 'z') || (r >= 'A' && r <= 'Z')
}

func isASCIIAlnum(r rune) bool {
	return isASCIILetter(r) || (r >= '0' && r <= '9')
}
