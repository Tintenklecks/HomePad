// Per-browser display preferences. Source access stays on the Mac.
var PanelSetup = (function () {
    "use strict";
    var key="homepad.layout", names=[t("Heute"),t("Entwicklung"),t("System"),t("Zuhause"),t("Bilder"),t("Uhr")],
        pages=["today","dev","mac","house","frame","clock"], seconds=[0,30,60,120,300],
        intervals=[t("Aus"),t("30 Sekunden"),t("1 Minute"),t("2 Minuten"),t("5 Minuten")],
        saved=read(), defaults, choices, macStart, macRotate, change;

    function el(id) { return document.getElementById(id); }
    function cookie() {
        var parts=document.cookie.split(";"), j, part;
        for (j=0;j<parts.length;j++) {
            part=parts[j].replace(/^\s+/,"");
            if (part.indexOf(key+"=")===0) { return decodeURIComponent(part.slice(key.length+1)); }
        }
        return "";
    }
    function read() {
        var value="", prefs, slots={}, position, id;
        try { value=window.localStorage.getItem(key); } catch (ignore) {}
        try { if (!value) { value=cookie(); } } catch (ignore) {}
        try { prefs=JSON.parse(value); } catch (ignore) {}
        prefs=prefs || {};
        for (position in (prefs.slots || {})) {
            id=prefs.slots[position];
            if (/^(today|dev|mac|house)\.[0-5]$/.test(position) &&
                    typeof id==="string" && /^[a-z][a-z0-9-]{1,39}$/.test(id)) {
                slots[position]=id;
            }
        }
        return {start:pages.indexOf(prefs.start)>=0?prefs.start:"",restore:prefs.restore!==false,
            rotate:seconds.indexOf(prefs.rotate)>=0?prefs.rotate:null,slots:slots};
    }
    function persist() {
        var text=JSON.stringify(saved), expiry=new Date();
        try {
            window.localStorage.setItem(key,text);
            if (window.localStorage.getItem(key)===text) {
                try { document.cookie=key+"=; path=/; expires=Thu, 01 Jan 1970 00:00:00 GMT"; } catch (ignore) {}
                return true;
            }
        } catch (ignore) {}
        try {
            expiry.setFullYear(expiry.getFullYear()+1);
            document.cookie=key+"="+encodeURIComponent(text)+"; path=/; expires="+expiry.toUTCString();
            return cookie()===text;
        } catch (ignore) { return false; }
    }
    function option(field,value,title) {
        var opt=document.createElement("option");
        opt.value=String(value);
        opt.textContent=title;
        field.appendChild(opt);
    }
    function switchPage(n) {
        var j;
        for (j=0;j<4;j++) {
            el("page-"+j).setAttribute("aria-pressed",String(j===n));
            el("slots-"+j).style.display=j===n?"block":"none";
        }
    }
    function page(n,slots) {
        var button=document.createElement("button"), group=document.createElement("div"),
            ids=Object.keys(choices), j,k,label,field,position,id;
        button.id="page-"+n;
        button.textContent=names[n];
        button.onclick=function () { switchPage(n); };
        el("setupPages").appendChild(button);
        group.id="slots-"+n;
        group.className="slotGrid "+pages[n];
        el("setupSlots").appendChild(group);
        ids.sort(function (a,b) { return choices[a].localeCompare(choices[b]); });
        for (j=0;j<slots.length;j++) {
            position=pages[n]+"."+j;
            label=document.createElement("label");
            label.textContent=t("Platz ")+(j+1);
            field=document.createElement("select");
            field.name=position;
            option(field,"","Mac · "+choices[slots[j]]);
            for (k=0;k<ids.length;k++) {
                id=ids[k];
                option(field,id,choices[id]);
            }
            field.value=choices[saved.slots[position]]?saved.slots[position]:"";
            label.appendChild(field);
            group.appendChild(label);
        }
    }
    function open(index) {
        var first=el("startView"), auto=el("autoView"), j;
        el("language").value=HomePadLocale.code;
        first.options.length=auto.options.length=0;
        option(first,"","Mac · "+names[pages.indexOf(macStart)]);
        option(auto,"","Mac · "+intervals[seconds.indexOf(macRotate)]);
        for (j=0;j<pages.length;j++) { option(first,pages[j],names[j]); }
        for (j=0;j<seconds.length;j++) { option(auto,seconds[j],intervals[j]); }
        first.value=saved.start;
        el("restoreFrame").checked=saved.restore;
        auto.value=saved.rotate===null?"":String(saved.rotate);
        el("setupPages").textContent="";
        el("setupSlots").textContent="";
        for (j=0;j<4;j++) { page(j,defaults[pages[j]]); }
        switchPage(index<4?index:0);
        el("storageNote").textContent=t("Die Auswahl gilt nur für diesen Browser unter ")+window.location.host+".";
        el("setup").style.display="block";
        el("setupBody").scrollTop=0;
        el("top").inert=el("main").inert=el("nav").inert=true;
        el("cancelSetup").focus();
    }
    function close(apply) {
        el("setup").style.display="none";
        el("top").inert=el("main").inert=el("nav").inert=false;
        el("customize").focus();
        change(apply);
    }
    el("resetSetup").onclick=function () {
        var fields=el("setup").getElementsByTagName("select"), j;
        for (j=0;j<fields.length;j++) { fields[j].value=""; }
        el("language").value="en";
        el("restoreFrame").checked=true;
        el("storageNote").textContent=t("Zum Übernehmen der Mac-Vorgaben auf „Speichern“ tippen.");
    };
    el("saveSetup").onclick=function () {
        var fields=el("setupSlots").getElementsByTagName("select"), j, slots={}, auto=el("autoView").value;
        for (j=0;j<fields.length;j++) {
            if (fields[j].value) { slots[fields[j].name]=fields[j].value; }
        }
        saved={start:el("startView").value,restore:el("restoreFrame").checked,
            rotate:auto===""?null:Number(auto),slots:slots};
        if (!persist()) {
            window.alert(t("Safari blockiert lokalen Speicher und Cookies. Die Auswahl gilt nur bis zum Neuladen."));
        }
        HomePadLocale.save();
        close(true);
    };
    el("cancelSetup").onclick=function () { close(false); };
    el("setup").onkeydown=function (event) { if (event.keyCode===27) { close(false); } };
    return {
        init:function (current,callback) {
            change=callback;
            el("customize").onclick=function () { open(current()); };
        },
        configure:function (reply) {
            defaults=reply.defaultSlots || reply.config.slots;
            choices=reply.widgets;
            Object.keys(choices || {}).forEach(function (id) { choices[id]=t(choices[id]); });
            macStart=reply.config.start;
            macRotate=reply.config.rotate;
            el("customize").disabled=!choices;
            if (saved.start) { reply.config.start=saved.start; }
            if (saved.rotate!==null) { reply.config.rotate=saved.rotate; }
        },
        restore:function () { return saved.restore; },
        layout:function () { return JSON.stringify(saved.slots); }
    };
}());
