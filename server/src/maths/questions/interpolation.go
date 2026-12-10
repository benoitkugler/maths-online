package questions

import (
	"regexp"
	"strings"

	"github.com/benoitkugler/maths-online/server/src/maths/expression"
	"github.com/benoitkugler/maths-online/server/src/maths/questions/client"
)

// Interpolated is a string with $<static math>$ or &<expression>&
// delimiters, with && are allowed in $$.
// Also, $$ ... $$ may be used to define a FormulaBlock, and
// # ... # to define NumberFieldBlock.
//
// An expression part starting with =, such as &=A+1&, is evaluated after
// parameter substitution and the resulting value is displayed instead of the
// symbolic expression.
// Expressions inside \[ ... \] are interpolated as raw LaTeX: the delimiters
// are preserved and no $...$ is added around the substituted expressions.
type Interpolated string

const (
	iText uint8 = iota
	iFormula
	iNumberField
)

type textChunck struct {
	s    string
	kind uint8
}

func splitNumberField(text string) (out []textChunck) {
	for i := strings.IndexByte(text, '#'); i != -1; i = strings.IndexByte(text, '#') {
		before, after := text[:i], text[i+1:]
		close := strings.IndexByte(after, '#')
		if close == -1 {
			out = append(out, textChunck{s: text, kind: iText})
			return out
		}
		expr := after[:close]
		if before != "" {
			out = append(out, textChunck{s: before, kind: iText})
		}
		out = append(out, textChunck{s: expr, kind: iNumberField})
		text = after[close+1:]
	}
	if text != "" {
		out = append(out, textChunck{s: text, kind: iText})
	}
	return out
}

// parseFormula looks for $$ $$ lines and # # chunks
func (s Interpolated) parseFormula() (out []textChunck) {
	if s == "" {
		// always return at least one chunk
		return []textChunck{{"", iText}}
	}
	lines := strings.Split(string(s), "\n")
	var (
		currentLines []string
		tmp          []textChunck
	)
	for _, line := range lines {
		lineT := strings.TrimSpace(line)
		if lineT != "$$" && strings.HasPrefix(lineT, "$$") && strings.HasSuffix(lineT, "$$") {
			// found a formula
			if len(currentLines) != 0 {
				tmp = append(tmp, textChunck{strings.Join(currentLines, "\n"), iText})
				currentLines = nil
			}
			tmp = append(tmp, textChunck{lineT[2 : len(lineT)-2], iFormula})
		} else {
			currentLines = append(currentLines, line)
		}
	}
	if len(currentLines) != 0 {
		tmp = append(tmp, textChunck{strings.Join(currentLines, "\n"), iText})
	}

	// parse lines again to look for #
	for _, line := range tmp {
		if line.kind == iFormula {
			out = append(out, line)
			continue
		}
		out = append(out, splitNumberField(line.s)...)
	}
	return out
}

// Parse extracts each parts of the interpolated string,
// as well as parsing expressions found.
// It returns an error for invalid expressions
func (s Interpolated) Parse() (TextParts, error) {
	// First, extract \[ ... \] regions as raw math.
	displayParts := splitByDisplayMath(string(s))
	var out TextParts
	for _, c := range displayParts {
		// Inside a \[ ... \] region, keep the content as-is and only
		// look for &...& expressions to interpolate; no $...$ wrapping.
		if c.rawMath {
			// The chunk is either the opening \[, closing \], or text between them.
			// We still need to split out any &...& expressions inside.
			for _, part := range splitByExpression(c) {
				part.rawMath = true
				if part.Kind == Expression && strings.HasPrefix(part.Content, "=") {
					part.Content = part.Content[1:]
					part.forceEval = true
				}
				if part.Kind == Expression {
					_, err := expression.ParseCompound(part.Content)
					if err != nil {
						return nil, err
					}
				}
				out = append(out, part)
			}
			continue
		}
		// Outside any \[ ... \], apply the normal $...$ / &...& splitting.
		latex := splitByLaTeX(c.Content)
		for _, l := range latex {
			for _, part := range splitByExpression(l) {
				if part.Kind == Expression && strings.HasPrefix(part.Content, "=") {
					part.Content = part.Content[1:]
					part.forceEval = true
				}
				if part.Kind == Expression {
					_, err := expression.ParseCompound(part.Content)
					if err != nil {
						return nil, err
					}
				}
				out = append(out, part)
			}
		}
	}
	return out, nil
}

func (s Interpolated) Instantiate(params expression.Vars) (client.TextLine, error) {
	parsed, err := s.Parse()
	if err != nil {
		return nil, err
	}
	return parsed.instantiate(params)
}

// InstantiateAndMerge parse, instantiate and merge all the chunks back.
// this will produce the expected output on the client if all the contents are to be displayed in the
// same mode
func (s Interpolated) InstantiateAndMerge(params expression.Vars) (string, error) {
	parsed, err := s.Parse()
	if err != nil {
		return "", err
	}
	return parsed.instantiateAndMerge(params)
}

var (
	reLaTeX       = regexp.MustCompile(`\$([^$]+)\$`)
	reExpression  = regexp.MustCompile(`&([^&\n]+)&`)
	reDisplayMath = regexp.MustCompile(`(?s)\\\[.*?\\\]`)
)

func splitByRegexp(re *regexp.Regexp, s string, kindMatch, kindDefault TextKind) (out []TextPart) {
	var cursor int
	for _, indexes := range re.FindAllStringSubmatchIndex(s, -1) {
		startOuter, endOuter := indexes[0], indexes[1]
		startInner, endInner := startOuter, endOuter
		if len(indexes) >= 4 { // the pattern has a capture group
			startInner, endInner = indexes[2], indexes[3]
		}
		if startOuter > cursor {
			out = append(out, TextPart{Content: s[cursor:startOuter], Kind: kindDefault})
		}
		out = append(out, TextPart{Kind: kindMatch, Content: s[startInner:endInner]})
		cursor = endOuter
	}

	if len(s) > cursor {
		out = append(out, TextPart{Content: s[cursor:], Kind: kindDefault})
	}

	return out
}

// return either Text or StaticMath
func splitByLaTeX(s string) (out []TextPart) {
	return splitByRegexp(reLaTeX, s, StaticMath, Text)
}

func splitByExpression(t TextPart) []TextPart {
	return splitByRegexp(reExpression, t.Content, Expression, t.Kind)
}

// splitByDisplayMath extracts \[ ... \] regions, keeping their delimiters.
// They are flagged as raw math so that expressions inside are not wrapped
// in $...$ when rendered. Uses splitByRegexp internally.
func splitByDisplayMath(s string) (out []TextPart) {
	out = splitByRegexp(reDisplayMath, s, Text, Text)
	// Mark chunks that are entire \[ ... \] regions as raw math.
	for i := range out {
		c := out[i].Content
		if len(c) >= 2 && c[0] == '\\' && c[1] == '[' &&
			len(c) >= 3 && c[len(c)-2] == '\\' && c[len(c)-1] == ']' {
			out[i].rawMath = true
		}
	}
	return out
}
