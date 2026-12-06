# Chi-square goodness-of-fit test: do observed offspring counts fit an expected ratio?
# This is how geneticists (and later readers of Mendel) judge whether data agree with 3:1,
# 9:3:3:1, and so on. p is computed exactly from the chi-square distribution.
extends Reference

# 5% critical values of chi-square for 1..8 degrees of freedom (standard table).
const CRITICAL_05 = [3.841, 5.991, 7.815, 9.488, 11.070, 12.592, 14.067, 15.507]


# observed: Array of counts; expected_fractions: Array of fractions (summing to 1), same order.
static func chi_square(observed: Array, expected_fractions: Array) -> Dictionary:
	var n = 0.0
	for o in observed:
		n += o
	var chi2 = 0.0
	var rows = []
	for i in observed.size():
		var e = n * expected_fractions[i]
		var term = 0.0
		if e > 0.0:
			term = pow(observed[i] - e, 2) / e
		chi2 += term
		rows.append({"observed": observed[i], "expected": e, "term": term})
	var df = observed.size() - 1
	var p = 1.0 if df < 1 else upper_gamma_q(df / 2.0, chi2 / 2.0)
	var crit = CRITICAL_05[df - 1] if df >= 1 and df <= CRITICAL_05.size() else 0.0
	return {"n": n, "chi2": chi2, "df": df, "p": p, "critical_05": crit,
		"fits": p >= 0.05, "rows": rows}


# Regularized upper incomplete gamma function Q(a, x) = P(chi2 > 2x) for df = 2a.
# Series for x < a + 1, continued fraction otherwise (Numerical Recipes, ch. 6.2).
static func upper_gamma_q(a: float, x: float) -> float:
	if x <= 0.0:
		return 1.0
	if x < a + 1.0:
		var ap = a
		var s = 1.0 / a
		var d = s
		for _i in 300:
			ap += 1.0
			d *= x / ap
			s += d
			if abs(d) < abs(s) * 1e-12:
				break
		return 1.0 - s * exp(-x + a * log(x) - log_gamma(a))
	var b = x + 1.0 - a
	var c = 1.0 / 1e-300
	var dd = 1.0 / b
	var h = dd
	for i in range(1, 300):
		var an = -i * (i - a)
		b += 2.0
		dd = an * dd + b
		if abs(dd) < 1e-300:
			dd = 1e-300
		c = b + an / c
		if abs(c) < 1e-300:
			c = 1e-300
		dd = 1.0 / dd
		var delta = dd * c
		h *= delta
		if abs(delta - 1.0) < 1e-12:
			break
	return exp(-x + a * log(x) - log_gamma(a)) * h


# Lanczos approximation of ln(Gamma(x)), x > 0.
static func log_gamma(x: float) -> float:
	var cof = [76.18009172947146, -86.50532032941677, 24.01409824083091,
		-1.231739572450155, 0.1208650973866179e-2, -0.5395239384953e-5]
	var y = x
	var tmp = x + 5.5
	tmp -= (x + 0.5) * log(tmp)
	var ser = 1.000000000190015
	for c in cof:
		y += 1.0
		ser += c / y
	return -tmp + log(2.5066282746310005 * ser / x)


# Plain-language reading of a test result, for beginners.
static func explain(t: Dictionary) -> String:
	var p_txt = "p = %.3f" % t.p if t.p >= 0.001 else "p < 0.001"
	if t.fits:
		return "χ² = %.2f with %d degree%s of freedom, %s. Because p ≥ 0.05, the difference from the expected ratio is small enough to be explained by chance: the data FIT the ratio." % [
			t.chi2, t.df, "" if t.df == 1 else "s", p_txt]
	return "χ² = %.2f with %d degree%s of freedom, %s. Because p < 0.05, a difference this big would happen by chance less than 5%% of the time: the data do NOT fit the ratio well." % [
		t.chi2, t.df, "" if t.df == 1 else "s", p_txt]
