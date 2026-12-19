// Exercise language selection and generate the README images from synthetic data.
const assert = require("node:assert/strict");
const {webkit, chromium} = require(process.env.PLAYWRIGHT_MODULE || "playwright");
const languages = {
    en: ["Today", "Customize", "Save", "Network", "Clock"],
    de: ["Heute", "Anpassen", "Speichern", "Netzwerk", "Uhr"],
    fr: ["Aujourd’hui", "Adapter", "Enregistrer", "Réseau", "Horloge"],
    it: ["Oggi", "Personalizza", "Salva", "Rete", "Orologio"]
};
const slots = {
    today:["agenda","system","git"],dev:["codex","claude","gemini","git","build","tests"],
    mac:["system","network","services","docker"],house:["home","printing","brain","agenda"]
};
const data = {
    weather:{place:"Zürich",temp:18,code:1,label:"Meist klar"},
    system:{title:"Mac",meters:[["CPU","24"],["RAM","61"],["Disk","42"]],note:"214 GiB frei"},
    git:{title:"Git",rows:[["Repositories","12"],["Geändert","3"],["Sauber","9"],["Ungeprüft","0"]]},
    agenda:{title:"Kalender & Aufgaben",rows:[["Termine heute","4"],["Offene Aufgaben","7"],["Mail ungelesen","2"]]},
    network:{title:"Netzwerk",rows:[["Empfangen","4.24 GiB"],["Gesendet","1.17 GiB"],["Schnittstelle","en0 · kumuliert"]]},
    services:{title:"Dienste",rows:[["Prozesse","326"],["TCP-Ports","11"],["Mac aktiv seit","16.06. · 09:20"]]},
    docker:{title:"Docker",containers:[{name:"api",cpu:"1.4%",memory:"82 MiB"},{name:"cache",cpu:"0.8%",memory:"48 MiB"},{name:"database",cpu:"2.3%",memory:"187 MiB"}]},
    codex:{title:"Codex",rows:[["Aktiv in 15 Min.","3"],["Vermutlich laufend","2"],["Unklar","0"]]},
    claude:{title:"Claude Code",rows:[["Aktiv in 15 Min.","1"],["Zuletzt","18.06. · 09:37"]]},
    gemini:{title:"Antigravity / Gemini",rows:[["Aktiv in 15 Min.","2"],["Zuletzt","18.06. · 09:34"]]},
    build:{title:"Xcode",rows:[["Letzter Build","18.06. · 09:31"],["Fehler","0"],["Warnungen","1"]]},
    tests:{title:"Tests",rows:[["Testende","18.06. · 09:32"],["Bestanden","42"],["Fehlgeschlagen","0"],["Gesamt","42"]]},
    home:{title:"Smart Home",rows:[["Apple Home","21 °C"],["HA · Licht an","4"]]},
    printing:{title:"3D-Druck",rows:[["G-Code-Dateien","12"]]},
    brain:{title:"Second Brain",rows:[["Markdown-Dateien","428"]]}
};
const example={time:Date.UTC(2026,5,18,9,41),offset:0,waiting:false,data,
    widgets:Object.fromEntries(Object.entries(data).map(([k,v])=>[k,v.title])),
    config:{start:"today",theme:"light",rotate:0,slide:45,slots}};
async function run(engine) {
    const browser=await engine.launch();
    try {
        const page=await browser.newPage({viewport:{width:1024,height:768}});
        const errors=[];
        page.on("pageerror",e=>errors.push(e.message));
        page.setDefaultTimeout(7000);
        await page.route("**/data?*",r=>r.fulfill({json:example}));
        await page.route("**/picture/*",r=>r.fulfill({path:"Sources/HomePad/Web/static/day.jpg",contentType:"image/jpeg"}));
        await page.goto("http://127.0.0.1:8787/");
        const admin=await browser.newPage();
        admin.on("pageerror",e=>errors.push(e.message));
        await admin.goto("http://127.0.0.1:8788/");
        for (const [lang,[today,custom,save,network,clock]] of Object.entries(languages)) {
            if(lang!=="en") {
                await page.click("#customize");
                await page.selectOption("#language",lang);
                await page.click("#saveSetup");
                await admin.selectOption("#language",lang);
            }
            await page.waitForSelector('html[lang="'+lang+'"] #customize:enabled');
            await admin.waitForSelector('html[lang="'+lang+'"] footer button:enabled');
            assert.equal(await admin.textContent("footer button"),save);
            assert.equal(await page.textContent("#customize"),custom);
            assert.equal(await page.textContent("#v-today"),today);
            assert.equal(await page.textContent("#v-clock"),clock);
            await page.click("#v-today");
            const screenshot=async name=>{
                if (engine===webkit && lang==="en" && process.env.SCREENSHOTS==="1")
                    await page.screenshot({path:"docs/"+name+".png"});
            };
            await screenshot("Heute");
            await page.click("#v-mac");
            assert.equal(await page.textContent(".c1 h2"),network);
            await page.click("#theme");
            await page.click("#v-dev");
            await screenshot("Development");
            await page.setViewportSize({width:768,height:1024});
            await page.click("#v-mac");
            await screenshot("Hochformat");
            await page.click("#theme");
            await page.click("#customize");
            assert.equal(await page.textContent("#saveSetup"),save);
            await screenshot("Customize");
            await page.click("#cancelSetup");
            await page.setViewportSize({width:1024,height:768});
            assert.deepEqual(errors,[]);
            console.log(engine.name(),lang,"OK");
        }
    } finally { await browser.close(); }
}
(async()=>{ for (const engine of [webkit,chromium]) await run(engine); })().catch(e=>{console.error(e);process.exitCode=1;});
