(function () {
    "use strict";
    var views = ["today","dev","mac","house","frame","clock"],
        icons = {git:10,system:11,news:12,claude:1,gemini:1,mail:12,codex:1,tests:19,build:16,network:18,
                 services:14,docker:16,home:3,printing:16,brain:17,agenda:15},
        days = [t("Sonntag"),t("Montag"),t("Dienstag"),t("Mittwoch"),t("Donnerstag"),t("Freitag"),t("Samstag")],
        months = [t("Januar"),t("Februar"),t("März"),t("April"),t("Mai"),t("Juni"),t("Juli"),t("August"),t("September"),t("Oktober"),t("November"),t("Dezember")],
        index = 0, dark = false, rotate = 0, config = null, data = {}, delta = 0,
        nextView = 0, nextPhoto = 0, counter = 0, previous = "", minute = "", i;
    var pinned=false, manual=false, fullscreen=false, fill=false, swipe=null, pollTimer, cancelPoll;
    try { pinned=PanelSetup.restore() && window.sessionStorage.getItem("homepad.frame")==="yes"; } catch (ignore) {}
    try { fill=window.localStorage.getItem("homepad.fill")==="yes"; } catch (ignore) {}
    function pin(value) {
        pinned=value;
        try {
            if (value && PanelSetup.restore()) { window.sessionStorage.setItem("homepad.frame","yes"); }
            else { window.sessionStorage.removeItem("homepad.frame"); }
        } catch (ignore) {}
    }
    function el(id) { return document.getElementById(id); }
    function now() { return new Date().getTime(); }
    function pad(n) { return (n < 10 ? "0" : "") + n; }
    function node(parent,tag,cls,text) {
        var child = document.createElement(tag);
        child.className = cls;
        if (typeof text !== "undefined") { child.appendChild(document.createTextNode(String(text))); }
        parent.appendChild(child);
        return child;
    }
    function clear(parent) {
        while (parent.firstChild) { parent.removeChild(parent.firstChild); }
    }
    var detailKey="", pendingList=null, headlineScroll=0;
    function cancelList() {
        var request=pendingList;
        pendingList=null;
        if (request) { request.abort(); }
    }
    function loadList(path,ready) {
        var request=new XMLHttpRequest(), timer;
        cancelList();
        pendingList=request;
        function done(result) {
            window.clearTimeout(timer);
            if (pendingList!==request) { return; }
            pendingList=null;
            ready(result);
        }
        timer=window.setTimeout(function () { done(null); request.abort(); },15000);
        request.onreadystatechange=function () {
            var value=null;
            if (request.readyState!==4) { return; }
            if (request.status===200) {
                try { value=JSON.parse(request.responseText); } catch (ignore) {}
            }
            done(value);
        };
        try {
            request.open("GET",path,true);
            request.send(null);
        } catch (ignore) { done(null); }
    }
    function closeList() {
        cancelList();
        detailKey="";
        el("story").style.display="none";
        el("top").inert=el("main").inert=el("nav").inert=false;
        clear(el("listBody"));
        nextView=now()+rotate*1000;
    }
    function readArticle(group,n) {
        var item=group.entries[n], body=el("listBody"), text, link;
        headlineScroll=body.scrollTop;
        el("back").style.display="inline-block";
        el("source").textContent="SRF News";
        clear(body);
        body.scrollTop=0;
        node(body,"h2","articleTitle",item.title);
        text=node(body,"div","article",t("Artikel wird geladen …"));
        if (item.link) {
            link=node(body,"a","original",t("Original bei SRF öffnen ↗"));
            link.href=item.link;
            link.target="_blank";
            link.rel="noopener noreferrer";
        }
        loadList("/article/"+group.version+"/"+n,function (paragraphs) {
            var j;
            if (!paragraphs) { text.textContent=t("Artikeltext nicht verfügbar."); return; }
            clear(text);
            for (j=0;j<paragraphs.length;j++) { node(text,"p","",paragraphs[j]); }
        });
    }
    function entryTitle(value) {
        return value==="Ohne Titel" || value==="Ohne Betreff" || value==="Unbekannt"?t(value):value;
    }
    function weatherText(value) {
        return value.split(" · ").map(function (part) {
            return t(part).replace(/^Regen /,t("Regen ")).replace(/^Wind (?!bis )/,t(" · Wind ").slice(3))
                .replace(/^Wind bis /,t(" · Wind bis ").slice(3)).replace(/^Sonne /,t("Sonne "));
        }).join(" · ");
    }
    function weatherLine(line,index) {
        var shortDays=["So","Mo","Di","Mi","Do","Fr","Sa"], day, match;
        if (index===3) { return t("Regen ")+line; }
        if (index===0 && HomePadLocale.code!=="de") {
            match=line.match(/^([A-Za-z]+)\.? (.+)$/);
            if (match) {
                day=shortDays.indexOf(match[1]);
                if (day>=0) { return days[day].slice(0,3)+" "+match[2]; }
            }
        }
        return t(line);
    }
    function listEntry(body,group,n) {
        var item=group.entries[n], news=detailKey==="news",
            row=node(body,news?"button":"div","listRow");
        if (item.detail) { node(row,"span","entryDetail",item.detail==="Ohne Termin"?t(item.detail):item.detail); }
        node(row,"span","entryName",detailKey==="weather"?weatherText(item.title):entryTitle(item.title));
        if (news) { row.onclick=function () { readArticle(group,n); }; }
    }
    function forecast(body,groups) {
        var grid=node(body,"div","week"), info=node(body,"p","sun"), hours=node(body,"div","hours");
        function choose(n) {
            var j;
            for (j=0;j<groups.length;j++) { grid.children[j].setAttribute("aria-pressed",String(j===n)); }
            info.textContent=weatherText(groups[n].subtitle);
            clear(hours);
            for (j=0;j<groups[n].entries.length;j++) { listEntry(hours,groups[n],j); }
            body.scrollTop=0;
        }
        groups.forEach(function (day,n) {
            var button=node(grid,"button","");
            day.title.split(" · ").forEach(function (line,i) { node(button,"span","",weatherLine(line,i)); });
            button.onclick=function () { choose(n); };
        });
        if (data.weather.note) { node(body,"p","rain",data.weather.note.replace(/^Ab /,t("Ab ")).replace(" Uhr mindestens 50 % Niederschlagswahrscheinlichkeit",t(" Uhr mindestens 50 % Niederschlagswahrscheinlichkeit"))); }
        body.insertBefore(hours,null);
        choose(0);
    }
    function showList(key,scroll) {
        var body=el("listBody");
        detailKey=key;
        el("story").style.display="block";
        el("top").inert=el("main").inert=el("nav").inert=true;
        el("source").textContent=key==="agenda"?t("Termine, Aufgaben und Mail"):t(data[key].title);
        el("back").style.display="none";
        el("close").focus();
        body.textContent=t("Lädt …");
        loadList("/lists/"+key,function (groups) {
            var i,j,group,title;
            if (!groups) { body.textContent=t("Liste nicht verfügbar. Bitte erneut öffnen."); return; }
            clear(body);
            if (key==="weather") {
                el("source").textContent=t(data.weather.place)+t(" · 7 Tage · Open-Meteo");
                forecast(body,groups);
                return;
            }
            if (data[key].rows && (key==="codex" || key==="gemini" || key==="claude")) {
                for (i=0;i<data[key].rows.length;i++) {
                    node(body,"span","summary",data[key].rows[i].map(t).join(" · "));
                }
            }
            for (i=0;i<groups.length;i++) {
                group=groups[i];
                title=group.title;
                if (title==="Termine") { title=t("Termine · 30 Tage"); }
                if (title==="Mail") { title=t("Ungelesene Mails"); }
                if (key==="services") { title=t("Lauschende TCP-Ports"); }
                if (key!=="news") { node(body,"h3","",t(title)+" ("+group.total+")"); }
                for (j=0;j<group.entries.length;j++) { listEntry(body,group,j); }
            }
            body.scrollTop=scroll || 0;
        });
    }
    function preview(box,key,item) {
        var groups=item.lists, i,j,group,line,entry,part,time,button;
        button=node(box,"button","listOpen");
        button.setAttribute("aria-label",t(item.title)+t(" · Liste öffnen"));
        button.onclick=function () { showList(key,0); };
        if (key==="services") { return; }
        if (key==="news") {
            for (i=0;i<groups[0].entries.length;i++) {
                node(node(box,"div","news"),"span","",groups[0].entries[i].title);
            }
            return;
        }
        if (key==="agenda" || key==="mail") {
            for (i=0;i<item.rows.length;i++) {
                line=item.rows[i];
                part=node(box,"div","miniGroup");
                group=null;
                for (j=0;j<groups.length;j++) {
                    if (line[0].indexOf(groups[j].title)!==-1 ||
                        (line[0]==="Ungelesen" && groups[j].title==="Mail")) { group=groups[j]; }
                }
                if (!group) {
                    node(part,"strong","",t(line[0]));
                    node(part,"span","",t(line[1]));
                    continue;
                }
                node(part,"strong","",t(group.title)+" · "+group.total);
                for (j=0;j<group.entries.length;j++) {
                    entry=group.entries[j];
                    time=group.title==="Mail"?"":entry.detail+"  ";
                    node(part,"div","miniEntry",time+entryTitle(entry.title));
                }
            }
            return;
        }
        if (item.rows && item.rows.length) { node(box,"div","activeCount",item.rows[0].map(t).join(" · ")); }
        for (i=0;i<groups[0].entries.length;i++) {
            entry=groups[0].entries[i];
            line=node(box,"div","topic");
            node(line,"strong","",entry.detail.slice(-5));
            node(line,"span","",entry.title);
        }
    }
    function dockerTable(parent,items,details) {
        var table=node(parent,"table","containers"), row=node(table,"tr",""), j, item;
        node(row,"th","",t("Container"));
        node(row,"th","cpu","CPU");
        node(row,"th","memory","RAM");
        if (details) {
            node(row,"th","limit",t("RAM-Limit"));
            node(row,"th","percent","RAM %");
        }
        for (j=0;j<items.length;j++) {
            item=items[j];
            row=node(table,"tr","");
            node(node(row,"td",""),"span","containerName",item.name);
            node(row,"td","",item.cpu || "–");
            node(row,"td","",item.memory || "–");
            if (details) {
                node(row,"td","",item.limit || "–");
                node(row,"td","",item.memoryPercent || "–");
            }
        }
    }
    function closeDocker() {
        el("dockerDetails").style.display="none";
        el("top").inert=el("main").inert=el("nav").inert=false;
        clear(el("dockerList"));
        nextView=now()+rotate*1000;
    }
    function showDocker() {
        var item=data.docker, list=el("dockerList"), scroll=list.scrollTop;
        if (!item || !item.containers) { closeDocker(); return; }
        clear(list);
        el("dockerTitle").textContent="Docker · "+item.containers.length+t(" aktiv");
        if (item.note) { node(list,"div","note",t(item.note).replace("GiB frei",t("GiB frei"))); }
        if (item.containers.length) { dockerTable(list,item.containers,true); }
        else { node(list,"div","note",t("Keine laufenden Container")); }
        if (el("dockerDetails").style.display!=="block") {
            el("dockerDetails").style.display="block";
            el("top").inert=el("main").inert=el("nav").inert=true;
            el("dockerClose").focus();
        }
        list.scrollTop=scroll;
    }
    function card(key,n) {
        var item = data[key], box = node(el("cards"),"div","card c"+n),
            title = node(box,"h2",""), j, row, pair, meter, openButton;
        node(node(title,"b",""),"span","ico i"+(icons[key] || 16));
        node(title,"span","",t(item.title));
        if (key==="docker" && item.containers && item.containers.length) {
            node(title,"span","count",item.containers.length+t(" aktiv ›"));
            dockerTable(box,item.containers.slice(0,3),false);
            openButton=node(box,"button","dockerOpen");
            openButton.setAttribute("aria-label",t("Alle Docker-Container und Auslastung anzeigen"));
            openButton.onclick=showDocker;
            return;
        }
        if (item.lists && item.lists.length) {
            node(title,"span","more","›");
            preview(box,key,item);
            if (key!=="services") { return; }
        }
        if (item.loading) { node(box,"div","note",t("Lädt …")); }
        if (item.rows) {
            for (j=0;j<item.rows.length;j++) {
                pair=item.rows[j];
                row=node(box,"div","row");
                node(row,"strong","",t(pair[1]));
                node(row,"span","",t(pair[0]));
            }
        }
        if (item.meters) {
            for (j=0;j<item.meters.length;j++) {
                pair=item.meters[j];
                row=node(box,"div","meter "+pair[0].toLowerCase());
                node(row,"strong","",pair[1]+" %");
                node(row,"span","",t(pair[0]));
                meter=node(row,"span","track");
                node(meter,"i","").style.width=pair[1]+"%";
            }
        }
        if (item.note) { node(box,"div","note",t(item.note).replace("GiB frei",t("GiB frei"))); }
    }
    function render() {
        var slots=config.slots[views[index]], j, weather=data.weather, area=el("weather"),
            key=String(index), temp, icon;
        if (!slots) { return; }
        for (j=0;j<slots.length;j++) { key+=JSON.stringify(data[slots[j]]); }
        if (!index) { key+=JSON.stringify(weather); }
        if (previous===key) { return; }
        previous=key;
        clear(el("cards"));
        for (j=0;j<slots.length;j++) { card(slots[j],j); }
        clear(area);
        if (weather && typeof weather.temp==="number") {
            temp=node(area,"strong","");
            icon=weather.code===0 ? 9 : (weather.code<=2 ? 20 : 13);
            node(temp,"span","ico i"+icon);
            node(temp,"span","",weather.temp+"°");
            node(area,"div","",t(weather.place)+" · "+t(weather.label));
            node(area,"small","",t("7 Tage › · Open-Meteo"));
        } else if (weather && weather.note) { node(area,"div","",t("Wetter nicht verfügbar")); }
    }
    function fit() {
        var image=el("photo"), frame=el("frame"), w=image.naturalWidth, h=image.naturalHeight,
            scale=fill ? Math.max : Math.min, ratio;
        if (!w || !h || index!==4) { return; }
        ratio=scale(frame.clientWidth/w,frame.clientHeight/h);
        image.style.width=Math.round(w*ratio)+"px";
        image.style.height=Math.round(h*ratio)+"px";
        image.style.left=Math.round((frame.clientWidth-w*ratio)/2)+"px";
        image.style.top=Math.round((frame.clientHeight-h*ratio)/2)+"px";
    }
    function buttons() {
        document.body.className=views[index]+(dark?" dark":"")+(fullscreen?" fullscreen":"");
        el("frame").setAttribute("aria-label",fullscreen?t("Bedienelemente einblenden"):t("Vollbild öffnen"));
        el("contain").setAttribute("aria-pressed",String(!fill));
        el("cover").setAttribute("aria-pressed",String(fill));
        el("theme").firstChild.className="ico i"+(dark?9:8);
        el("play").className=rotate?"active":"";
        el("play").firstChild.className="ico i"+(rotate?7:6);
        el("mode").textContent=rotate?t("Pause"):"Auto";
    }
    function setFill(value) {
        fill=value;
        try { window.localStorage.setItem("homepad.fill",fill?"yes":"no"); } catch (ignore) {}
        buttons();
        fit();
    }
    function advancePhoto() {
        nextPhoto=now()+config.slide*1000;
        el("photo").src="/picture/"+(counter++);
    }
    function enableSwipe(frame) {
        // Copy coordinates because older Safari versions can reuse Touch objects.
        frame.addEventListener("touchstart",function (event) {
            var finger=event.touches[0];
            swipe=event.touches.length===1 ? {x:finger.clientX,y:finger.clientY} : null;
        },false);
        frame.addEventListener("touchmove",function (event) {
            var finger=event.touches[0], dx, dy;
            if (!swipe || event.touches.length!==1) { swipe=null; return; }
            dx=Math.abs(finger.clientX-swipe.x);
            dy=Math.abs(finger.clientY-swipe.y);
            if (dy>12 && dy>dx) { swipe=null; return; }
            if (dx>10) { event.preventDefault(); }
        },false);
        frame.addEventListener("touchcancel",function () { swipe=null; },false);
        frame.addEventListener("touchend",function (event) {
            var start=swipe, finger=event.changedTouches[0], distance;
            swipe=null;
            if (!start || event.touches.length || !config || index!==4) { return; }
            distance=start.x-finger.clientX;
            if (distance>=48 && distance>1.5*Math.abs(finger.clientY-start.y)) {
                event.preventDefault();
                advancePhoto();
            }
        },false);
    }
    function tick() {
        var t=now(), d=new Date(t+delta), label=pad(d.getUTCHours())+":"+pad(d.getUTCMinutes()), day;
        if (minute!==label) {
            minute=label;
            day=days[d.getUTCDay()]+", "+d.getUTCDate()+(HomePadLocale.code==="de"?". ":" ")+months[d.getUTCMonth()];
            el("time").textContent=label;
            el("date").textContent=day;
            clear(el("heading"));
            node(el("heading"),"span","",label);
            node(el("heading"),"b","",el("v-"+views[index]).lastChild.textContent);
        }
        if (config && rotate && t>=nextView && el("story").style.display!=="block"
                && el("dockerDetails").style.display!=="block" && el("setup").style.display!=="block") {
            select((index+1)%views.length);
            return;
        }
        if (config && index===4 && !swipe && t>=nextPhoto) { advancePhoto(); }
    }
    function select(n) {
        fullscreen=n===4;
        if (index!==n) { nextPhoto=0; swipe=null; }
        el("v-"+views[index]).className="";
        if (index===4 && n!==4) {
            el("photo").removeAttribute("src");
            el("photo").style.display="none";
            el("empty").textContent=t("Bild wird geladen …");
        }
        index=n;
        el("v-"+views[index]).className="active";
        nextView=now()+rotate*1000;
        minute="";
        buttons();
        if (fullscreen) { fit(); }
        if (config) { render(); }
        tick();
    }
    function update(reply) {
        var c=reply.config, start=index, oldDocker=data.docker, oldItem=data[detailKey];
        PanelSetup.configure(reply);
        data=reply.data;
        if (detailKey) {
            if (!data[detailKey] || !data[detailKey].lists) { closeList(); }
            else if (el("back").style.display==="none" &&
                    JSON.stringify(oldItem.lists)!==JSON.stringify(data[detailKey].lists)) {
                showList(detailKey,el("listBody").scrollTop);
            }
        }
        if (el("dockerDetails").style.display==="block" && JSON.stringify(oldDocker)!==JSON.stringify(data.docker)) {
            showDocker();
        }
        delta=reply.time+reply.offset*1000-now();
        if (!config || c.theme!==config.theme) { dark=c.theme==="dark"; }
        if (!pinned && (!config || c.rotate!==config.rotate)) { rotate=c.rotate; nextView=now()+rotate*1000; }
        if (pinned) { start=4; }
        else if (!config && !manual) { start=views.indexOf(c.start); }
        if (config && c.photos!==config.photos) {
            el("photo").style.display="none";
            nextPhoto=0;
            counter=0;
        }
        if (!config || start!==index) { config=c; select(start); }
        else { config=c; buttons(); render(); tick(); }
    }
    function poll() {
        var req=new XMLHttpRequest(), finished=false, timer, layout=PanelSetup.layout();
        window.clearTimeout(pollTimer);
        if (cancelPoll) { cancelPoll(); }
        cancelPoll=function () {
            finished=true;
            window.clearTimeout(timer);
            req.abort();
        };
        function done(ok) {
            var reply=null;
            if (finished) { return; }
            finished=true;
            cancelPoll=null;
            window.clearTimeout(timer);
            if (ok) {
                try { reply=JSON.parse(req.responseText); update(reply); }
                catch (e) { ok=false; }
            }
            el("connection").textContent=ok?t("Verbunden"):t("Offline · letzter Stand");
            el("signal").className=ok?"live":"";
            pollTimer=window.setTimeout(poll,ok && reply.waiting?2000:10000);
        }
        timer=window.setTimeout(function () { done(false); req.abort(); },12000);
        req.onreadystatechange=function () {
            if (req.readyState===4) { done(req.status===200); }
        };
        try {
            req.open("GET","/data?t="+now(),true);
            if (layout!=="{}") { req.setRequestHeader("X-HomePad-Layout",layout); }
            req.send(null);
        } catch (e) { done(false); }
    }
    for (i=0;i<views.length;i++) {
        (function (n) { el("v-"+views[n]).onclick=function () {
            manual=true;
            pin(n===4);
            if (pinned) { rotate=0; }
            select(n);
        }; }(i));
    }
    PanelSetup.init(function () { return index; },function (apply) {
        nextView=now()+rotate*1000;
        if (apply) {
            pin(pinned);
            poll();
        }
    });
    el("theme").onclick=function () { dark=!dark; buttons(); };
    el("weather").onclick=function () { if (data.weather && data.weather.lists) { showList("weather"); } };
    el("close").onclick=closeList;
    el("back").onclick=function () { showList("news",headlineScroll); };
    el("story").onkeydown=function (event) { if (event.keyCode===27) { closeList(); } };
    el("dockerClose").onclick=closeDocker;
    el("dockerDetails").onclick=function (event) { if (event.target===this) { closeDocker(); } };
    el("dockerDetails").onkeydown=function (event) { if (event.keyCode===27) { closeDocker(); } };
    enableSwipe(el("frame"));
    el("frame").onclick=function () {
        fullscreen=!fullscreen;
        buttons();
        fit();
    };
    el("contain").onclick=function () { setFill(false); };
    el("cover").onclick=function () { setFill(true); };
    el("play").onclick=function () {
        pin(false);
        rotate=rotate?0:((config && config.rotate)||60);
        if (!rotate && index===4) { pin(true); }
        nextView=now()+rotate*1000;
        buttons();
    };
    el("photo").onload=function () { fit(); this.style.display="block"; el("empty").textContent=""; };
    el("photo").onerror=function () { this.style.display="none"; el("empty").textContent=t("Kein Bild verfügbar"); };
    window.onresize=fit;
    window.onorientationchange=function () { window.setTimeout(fit,400); };
    // Never flash the Today page while waiting for the first configuration.
    if (pinned) { select(4); }
    else { document.body.className="loading"; }
    window.setInterval(tick,1000);
    poll();
}());
