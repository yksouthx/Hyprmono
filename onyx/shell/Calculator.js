.pragma library

function evaluate(input) {
    let text = String(input || "")
        .replace(/\s+/g, "")
        .replace(/×/g, "*")
        .replace(/÷/g, "/")
        .replace(/−/g, "-");
    if (text.length === 0)
        return { "ok": false, "error": "empty expression" };

    let index = 0;
    const constants = { "pi": Math.PI, "e": Math.E };
    const functions = {
        "sqrt": Math.sqrt,
        "abs": Math.abs,
        "sin": Math.sin,
        "cos": Math.cos,
        "tan": Math.tan,
        "log": Math.log10,
        "ln": Math.log,
        "round": Math.round,
        "floor": Math.floor,
        "ceil": Math.ceil
    };

    function fail(message) {
        throw new Error(message);
    }

    function parseExpression() {
        let value = parseTerm();
        while (index < text.length && (text[index] === "+" || text[index] === "-")) {
            const operator = text[index++];
            const right = parseTerm();
            value = operator === "+" ? value + right : value - right;
        }
        return value;
    }

    function parseTerm() {
        let value = parsePower();
        while (index < text.length && (text[index] === "*" || text[index] === "/" || text[index] === "%")) {
            const operator = text[index++];
            const right = parsePower();
            if ((operator === "/" || operator === "%") && right === 0)
                fail("division by zero");
            if (operator === "*")
                value *= right;
            else if (operator === "/")
                value /= right;
            else
                value %= right;
        }
        return value;
    }

    function parsePower() {
        let value = parseUnary();
        if (index < text.length && text[index] === "^") {
            index++;
            value = Math.pow(value, parsePower());
        }
        return value;
    }

    function parseUnary() {
        if (index < text.length && text[index] === "-") {
            index++;
            return -parseUnary();
        }
        if (index < text.length && text[index] === "+") {
            index++;
            return parseUnary();
        }
        return parsePrimary();
    }

    function parsePrimary() {
        if (index >= text.length)
            fail("unexpected end");
        if (text[index] === "(") {
            index++;
            const value = parseExpression();
            if (text[index] !== ")")
                fail("missing )");
            index++;
            return value;
        }
        if (/[0-9.]/.test(text[index])) {
            let start = index;
            while (index < text.length && /[0-9.]/.test(text[index]))
                index++;
            const value = Number(text.substring(start, index));
            if (!isFinite(value))
                fail("invalid number");
            return value;
        }
        if (/[a-zA-Z]/.test(text[index])) {
            let start = index;
            while (index < text.length && /[a-zA-Z]/.test(text[index]))
                index++;
            const name = text.substring(start, index).toLowerCase();
            if (functions[name]) {
                if (text[index] !== "(")
                    fail("missing ( after " + name);
                index++;
                const argument = parseExpression();
                if (text[index] !== ")")
                    fail("missing )");
                index++;
                return functions[name](argument);
            }
            if (constants[name] !== undefined)
                return constants[name];
            fail("unknown name " + name);
        }
        fail("unexpected character " + text[index]);
    }

    try {
        const value = parseExpression();
        if (index !== text.length)
            fail("unexpected " + text[index]);
        if (!isFinite(value))
            fail("result is not finite");
        return { "ok": true, "value": value };
    } catch (error) {
        return { "ok": false, "error": String(error.message || error) };
    }
}

function format(value) {
    if (!isFinite(value))
        return "—";
    if (Math.abs(value) >= 1e12 || (Math.abs(value) < 1e-6 && value !== 0))
        return value.toExponential(6).replace(/\.?0+e/, "e");
    let text = value.toFixed(10);
    text = text.replace(/0+$/, "").replace(/\.$/, "");
    return text === "" ? "0" : text;
}
