// ES5 for the original iPad. Each web origin keeps its own language.
var HomePadLocale = (function () {
    "use strict";
    var storageKey="homepad.language", supported=["en","de","fr","it"], lang="en",
        picker=document.getElementById("language"), saved, match;
    try { saved=window.localStorage.getItem(storageKey); } catch (ignore) {}
    if (!saved) {
        try {
            match=document.cookie.match(/(?:^|; )homepad\.language=(en|de|fr|it)(?:;|$)/);
            if (match) { saved=match[1]; }
        } catch (ignore) {}
    }
    if (supported.indexOf(saved)>=0) { lang=saved; }
    function text(key) {
        if (lang==="de" || !Object.prototype.hasOwnProperty.call(HomePadStrings,key)) { return key; }
        return HomePadStrings[key][lang] || HomePadStrings[key].en || key;
    }
    // Translate the static template once, before any user content is inserted.
    function visit(node) {
        var key, child;
        if (node.nodeType===3) {
            key=node.nodeValue.replace(/^\s+|\s+$/g,"");
            if (key) { node.nodeValue=node.nodeValue.replace(key,text(key)); }
        } else if (node.nodeType===1 && !/^(SCRIPT|STYLE|OPTION)$/.test(node.tagName)) {
            if (node.hasAttribute("aria-label")) {
                node.setAttribute("aria-label",text(node.getAttribute("aria-label")));
            }
            for (child=node.firstChild;child;child=child.nextSibling) { visit(child); }
        }
    }
    function save() {
        var code=picker.value, stored=false;
        if (code===lang || supported.indexOf(code)<0) { return; }
        try {
            window.localStorage.setItem(storageKey,code);
            stored=window.localStorage.getItem(storageKey)===code;
        } catch (ignore) {}
        if (!stored) {
            try {
                document.cookie=storageKey+"="+code+"; path=/; max-age=31536000; SameSite=Lax";
                stored=document.cookie.indexOf(storageKey+"="+code)!==-1;
            } catch (ignore) {}
        }
        if (stored) { window.location.reload(); }
        else { window.alert(text("Safari blockiert lokalen Speicher und Cookies. Die Auswahl gilt nur bis zum Neuladen.")); }
    }
    document.documentElement.lang=lang;
    visit(document.documentElement);
    picker.value=lang;
    return {code:lang, text:text, save:save};
}());
function t(key) { return HomePadLocale.text(key); }
