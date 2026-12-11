pragma Singleton

import QtQuick
import Caelestia.Config
import "translations.js" as Trs

// Local drop-in replacement for Caelestia's compiled Translator singleton.
// The shell sources are Chinese; this singleton keeps the Chinese text as the
// source language and provides an English dictionary, so switching
// `GlobalConfig.general.language` between auto/English/Chinese updates the UI.
QtObject {
    id: root

    readonly property string systemLanguage: Qt.locale().name
    readonly property string resolvedLanguage: root.language || root.systemLanguage
    readonly property var locale: Qt.locale(root.resolvedLanguage)
    readonly property var supportedLanguages: ["en", "zh_CN"]

    // Readable and writable so the Region & Language page can assign it.
    property string language: GlobalConfig.general.language || root.systemLanguage

    onLanguageChanged: {
        const normalized = root.language === root.systemLanguage ? "" : root.language;
        if ((GlobalConfig.general.language || "") !== normalized)
            GlobalConfig.general.language = normalized;
    }

    function setLanguage(lang: string): void {
        root.language = lang || "";
    }

    function _isEnglish(): bool {
        return root.resolvedLanguage.toLowerCase().startsWith("en");
    }

    function _lookup(text: string): string {
        if (!_isEnglish() || !text.length)
            return text;
        const translated = Trs.en[text];
        return translated === undefined ? text : translated;
    }

    function _substN(text: string, n: int): string {
        if (n < 0)
            return text;
        return text.replace(/%Ln/g, Number(n).toLocaleString(root.locale)).replace(/%n/g, String(n));
    }

    function tr(text: string): string {
        return _lookup(text);
    }

    function trCtx(text: string, context: string): string {
        return _lookup(text);
    }

    function trN(text: string, plural: string, n: int): string {
        if (!_isEnglish())
            return _substN(text, n);
        return _substN(_lookup(n === 1 ? text : (plural || text)), n);
    }

    function trCtxN(text: string, plural: string, n: int, context: string): string {
        return trN(text, plural, n);
    }

    // Marked strings use control characters to carry context/plural/args, matching
    // Caelestia's util/i18n encoding.
    function _marked(text: string, plural: string, n: int, context: string, args: var): string {
        let out = "\u0001";
        const list = args || [];
        for (let i = 0; i < list.length; ++i)
            out += list[i] + "\u0002";
        if (context && context.length)
            out += context + "\u0004";
        out += text;
        if (n >= 0)
            out += "\u0003" + (plural || "") + "\u0003" + n;
        return out;
    }

    function _parseMarked(text: string): var {
        let body = text.slice(1);
        let args = [];
        let context = "";
        let plural = "";
        let n = -1;
        const lastArg = body.lastIndexOf("\u0002");
        if (lastArg >= 0) {
            args = body.slice(0, lastArg).split("\u0002");
            body = body.slice(lastArg + 1);
        }
        const ctxEnd = body.indexOf("\u0004");
        if (ctxEnd >= 0) {
            context = body.slice(0, ctxEnd);
            body = body.slice(ctxEnd + 1);
        }
        const parts = body.split("\u0003");
        const src = parts[0];
        if (parts.length === 3) {
            plural = parts[1];
            n = parseInt(parts[2], 10);
        }
        return {
            text: src,
            plural: plural,
            context: context,
            args: args,
            n: n
        };
    }

    function mark(text: string, args: var): string {
        return _marked(text, "", -1, "", args);
    }

    function markCtx(text: string, context: string, args: var): string {
        return _marked(text, "", -1, context, args);
    }

    function markN(text: string, plural: string, n: int, args: var): string {
        return _marked(text, plural, n, "", args);
    }

    function markCtxN(text: string, plural: string, n: int, context: string, args: var): string {
        return _marked(text, plural, n, context, args);
    }

    function _renderArg(arg: string): string {
        return arg.charCodeAt(0) === 1 ? trMarked(arg) : arg;
    }

    function trMarked(text: string): string {
        if (!text || text.charCodeAt(0) !== 1)
            return text; // upstream also leaves unmarked strings alone
        const m = _parseMarked(text);
        let out = m.text;
        if (m.n >= 0 && m.plural.length && (_isEnglish() ? m.n !== 1 : false))
            out = m.plural;
        out = _lookup(out);
        out = _substN(out, m.n);
        for (let i = 0; i < m.args.length; ++i)
            out = out.replace("%" + (i + 1), _renderArg(m.args[i]));
        return out;
    }

    function formatDateTime(date: date, fmt: var): string {
        return date.toLocaleString(root.locale, fmt);
    }
}
