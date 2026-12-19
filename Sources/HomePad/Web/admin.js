document.getElementById("language").onchange=HomePadLocale.save;
const form = document.querySelector("form");
form.onsubmit = async event => {
    event.preventDefault();
    const config = {slots:{},intervals:{}};
    for (const [name, value] of new FormData(form)) {
        const [field, key] = name.split(".");
        if (field === "slots") (config.slots[key] ??= []).push(value);
        else if (field === "intervals") config.intervals[key] = Number(value);
        else if (name === "photos") config.photos = value === "personal";
        else config[name] = ["slide","rotate"].includes(name) ? Number(value) : value;
    }
    const location = form.elements.place.selectedOptions[0].locationData;
    if (location) config.location = location;
    const status = document.querySelector("output");
    try {
        const response = await fetch("/settings", {method:"POST",
            headers:{"Content-Type":"application/json","X-HomePad":form.dataset.token},
            body:JSON.stringify(config)});
        status.textContent = response.ok ? t("Gespeichert") : t("Bitte Einstellungen prüfen und Seite neu laden.");
    } catch { status.textContent = t("Server nicht erreichbar"); }
};

async function load() {
    const response = await fetch('/configuration');
    const {config, providers, places} = await response.json();
    const views = {today:t("Heute"),dev:t("Entwicklung"),mac:t("System"),house:t("Zuhause"),frame:t("Bilder"),clock:t("Uhr")};
    function add(parent, tag, text) {
        const el = document.createElement(tag);
        if (text) el.textContent = text;
        parent.appendChild(el);
        return el;
    }
    function section(title, info) {
        const section=add(document.querySelector('#sections'),'section');
        add(section,'h2',title);
        if(info) add(section,'p',info);
        const grid=add(section,'div');
        grid.className='grid';
        return grid;
    }
    function select(grid,title,name,choices,current) {
        const field=add(add(grid,'label',title),'select');
        field.name=name;
        for (const [key,label] of Object.entries(choices)) {
            const opt=add(field,'option',label);
            opt.value=key;
            opt.selected=key===String(current);
        }
        return field;
    }
    function number(grid,title,name,value,min,max) {
        const input=add(add(grid,'label',title),'input');
        Object.assign(input,{type:'number',name,value,min,max,required:true});
    }
    const display=section(t("Anzeige"),t("Eigene Bilder aus ~/Library/Application Support/HomePad/Bilder sind bei aktivem Freigabeordner für das zugelassene Netz sichtbar."));
    select(display,t("Startansicht"),"start",views,config.start);
    select(display,t("Farbschema"),"theme",{light:t("Hell"),dark:t("Dunkel")},config.theme);
    select(display,t("Ansichtswechsel"),"rotate",{0:t("Aus"),30:t("30 Sekunden"),60:t("1 Minute"),120:t("2 Minuten"),300:t("5 Minuten")},config.rotate);

    select(display,t("Bilderrahmen"),"photos",{system:t("macOS-Motive"),personal:t("Freigabeordner")},config.photos?"personal":"system");
    number(display,t("Bildwechsel in Sekunden"),"slide",config.slide,15,3600);
    const weather=section(t("Wetterort"),t("Ortsname oder Postleitzahl mit Open-Meteo und GeoNames suchen. Treffer auswählen und unten speichern."));
    const query=add(add(weather,"label",t("Ort oder Postleitzahl")),"input");
    query.placeholder=t("z. B. Zofingen");
    query.maxLength=90;
    const search=add(weather,"button",t("Suchen"));
    search.type="button";
    const place=select(weather,t("Ausgewählter Ort"),"place",Object.fromEntries(places.map(k=>[k,t(k)])),config.place);
    function option(item) {
        const label=[item.name,item.admin1,item.country].filter(Boolean).join(", ");
        const opt=add(place,"option",label);
        opt.locationData=item;
        opt.value=item.name;
        return opt;
    }
    if(config.location) option(config.location).selected=true;
    const info=add(weather.parentNode,"p");
    info.setAttribute("role","status");
    search.onclick=async () => {
        const name=query.value.trim();
        if(name.length<2) { info.textContent=t("Bitte mindestens zwei Zeichen eingeben."); return; }
        search.disabled=true;
        info.textContent=t("Suche läuft …");
        try {
            const response=await fetch("/places",{method:"POST",
                headers:{"Content-Type":"application/json","X-HomePad":form.dataset.token,"X-HomePad-Language":HomePadLocale.code},
                body:JSON.stringify(name)});
            if(!response.ok) throw Error();
            const results=await response.json();
            for(const opt of [...place.options]) if(opt.locationData && !opt.selected) opt.remove();
            if(results.length===1) {
                option(results[0]).selected=true;
                info.textContent=t("Ort gefunden. Zum Übernehmen speichern.");
            } else if(results.length) {
                results.forEach(option);
                info.textContent=t("Mehrere Treffer. Bitte unter „Ausgewählter Ort“ den passenden Eintrag wählen.");
                place.focus();
            } else info.textContent=t("Kein Treffer. Der bisherige Ort bleibt ausgewählt.");
        } catch { info.textContent=t("Suche fehlgeschlagen. Bitte Verbindung prüfen."); }
        finally { search.disabled=false; }
    };
    query.onkeydown=event=>{if(event.key==="Enter"){event.preventDefault();search.click();}};
    const widgets=Object.fromEntries(providers.filter(p=>p.id!=="weather").map(p=>[p.id,t(p.title)]));
    for(const key of ["today","dev","mac","house"]){
        const grid=section(views[key]);
        config.slots[key].forEach((value,i)=>select(grid,t("Platz ")+(i+1),"slots."+key,widgets,value));
    }
    const intervals=section(t("Abrufintervalle in Sekunden"),t("Weitere Plugins kannst du über das HomePad-Menü am Mac freigeben. Nur ausgewählte Quellen werden abgerufen."));
    for(const p of providers) number(intervals,t(p.title),"intervals."+p.id,config.intervals[p.id],p.minimum,86400);
    form.querySelector('footer button').disabled=false;
    form.querySelector('output').textContent="";
}
load().catch(()=>form.querySelector('output').textContent=t("Einstellungen konnten nicht geladen werden."));
