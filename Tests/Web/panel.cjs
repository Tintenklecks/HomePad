// Run against a local HomePad instance. All settings writes are intercepted.
const assert = require("node:assert/strict");
const { webkit, chromium } = require(process.env.PLAYWRIGHT_MODULE || "playwright");
const base = "http://127.0.0.1:8787/";
async function swipePhoto(page, dx, dy, mode) {
    return page.locator("#photo").evaluate((photo,[dx,dy,mode])=>{
        const start = {clientX:520,clientY:350};
        const end = {clientX:520+dx,clientY:350+dy};
        function send(type,touches,changed) {
            const event = new Event(type,{bubbles:true,cancelable:true});
            Object.assign(event,{touches,changedTouches:[changed]});
            photo.dispatchEvent(event);
            return event.defaultPrevented;
        }
        send("touchstart",[start],start);
        if (mode==="multi") send("touchstart",[start,end],end);
        send("touchmove",[end],end);
        if (mode==="cancel") send("touchcancel",[],end);
        return send("touchend",[],end);
    },[dx,dy,mode]);
}
async function checkPhoto(page, fullscreen, fill) {
    const {width,height} = page.viewportSize();
    await page.waitForFunction(()=>{
        const image=document.querySelector("#photo");
        return image.complete && image.naturalWidth>0;
    });
    const frame = await page.locator("#frame").boundingBox();
    const photo = await page.locator("#photo").boundingBox();
    const [w,h] = await page.locator("#photo").evaluate(img=>[img.naturalWidth,img.naturalHeight]);
    assert.ok(w && h);
    assert.equal(await page.isVisible("#top"),!fullscreen);
    assert.equal(await page.isVisible("#nav"),!fullscreen);
    if (fullscreen) assert.deepEqual(frame,{x:0,y:0,width,height});
    else {
        assert.ok(frame.width<width && frame.height<height);
        assert.equal(await page.getAttribute("#cover","aria-pressed"),String(fill));
        const sizing = await page.locator("#sizing").boundingBox();
        assert.ok(sizing.x+sizing.width <= (await page.locator("#tools").boundingBox()).x);
    }
    const ratio = (fill ? Math.max : Math.min)(frame.width/w,frame.height/h);
    assert.ok(Math.abs(photo.width-w*ratio)<=1 && Math.abs(photo.height-h*ratio)<=1);
    for (const [axis,size] of [["x","width"],["y","height"]]) {
        assert.ok(Math.abs(photo[axis]+photo[size]/2-frame[axis]-frame[size]/2)<=1);
    }
}
async function exercise(engine) {
    const browser = await engine.launch();
    try {
        const page = await browser.newPage({viewport:{width:1024,height:768},hasTouch:true});
        const errors = [];
        page.on("pageerror", e => errors.push(String(e)));
        page.setDefaultTimeout(13000);
        const data = await (await page.request.get(base+"data")).json();
        data.config.start = "today";
        data.config.rotate = 30;
        data.config.slide = 15;
        data.waiting = false;
        await page.route("**/picture/*", route => route.request().url().endsWith("/1")
            ? route.fulfill({body:'<svg xmlns="http://www.w3.org/2000/svg" width="600" height="900"><rect width="600" height="900" fill="teal"/></svg>',contentType:"image/svg+xml"})
            : route.fulfill({path:"Sources/HomePad/Web/static/day.jpg",contentType:"image/jpeg"}));
        await page.route("**/data?*", route => route.fulfill({json:data}));
        await page.clock.install();
        await page.goto(base);
        await page.waitForSelector("body.today",{state:"attached"});
        await page.click("#v-frame");
        await page.waitForSelector("#photo:visible");
        const first = await page.getAttribute("#photo","src");
        await checkPhoto(page,true,false);
        await page.touchscreen.tap(5,5);
        await checkPhoto(page,false,false);
        await page.tap("#cover");
        await checkPhoto(page,false,true);
        await page.tap("#frame");
        assert.equal(await page.getAttribute("#photo","src"),first);
        await checkPhoto(page,true,true);
        await page.clock.fastForward(91000);
        await page.waitForFunction(()=>document.querySelector("#photo").naturalHeight===900);
        assert.notEqual(await page.getAttribute("#photo","src"),first);
        assert.equal(await page.getAttribute("#v-frame","class"),"active");
        await checkPhoto(page,true,true);
        await page.setViewportSize({width:768,height:1024});
        await page.waitForFunction(()=>document.querySelector("#photo").width===768);
        await checkPhoto(page,true,true);
        await page.tap("#frame");
        await checkPhoto(page,false,true);
        await page.tap("#contain");
        await page.tap("#v-frame");
        await checkPhoto(page,true,false);
        await page.tap("#photo");
        await page.tap("#cover");
        await page.reload();
        await page.waitForSelector("#photo:visible");
        await checkPhoto(page,true,true);
        await page.clock.fastForward(310000);
        assert.equal(await page.getAttribute("#v-frame","class"),"active");
        await page.tap("#frame");
        await page.tap("#contain");
        await page.click("#play");
        await page.clock.fastForward(31000);
        await page.waitForSelector("body.clock",{state:"attached"});
        await page.click("#v-house");
        await page.clock.fastForward(31000);
        await page.waitForSelector("#photo:visible");
        await checkPhoto(page,true,false);
        await page.clock.fastForward(31000);
        await page.waitForSelector("body.clock",{state:"attached"});
        await page.click("#play");
        await page.click("#v-dev");
        assert.equal(await page.locator(".card").count(),6);
        for (const [width,height] of [[1024,768],[768,1024],[1180,820],[820,1180],[1024,672]]) {
            await page.setViewportSize({width,height});
            const boxes = await page.locator(".card").evaluateAll(nodes => nodes.map(n => {
                const r=n.getBoundingClientRect();
                return {x:r.x,y:r.y,right:r.right,bottom:r.bottom,overflow:n.scrollHeight-n.clientHeight,title:n.querySelector("h2").textContent};
            }));
            for(const [i,a] of boxes.entries()) {
                assert.ok(a.overflow<=1,JSON.stringify({width,height,a}));
                for(const b of boxes.slice(i+1)) {
                    assert.ok(a.x>=b.right || a.right<=b.x || a.y>=b.bottom || a.bottom<=b.y);
                }
            }
        }
        const group = (title,total,label)=>({title,total,version:"v1",
            entries:Array.from({length:total},(_,i)=>({title:label+" "+(i+1),detail:"19.12. 10:30"}))});
        const lists = {
            agenda:[group("Termine",3,"Teamsitzung"),group("Aufgaben",4,"Einkauf"),group("Mail",346,"Neu im Posteingang")],
            codex:[group("Letzte Themen",10,"Code aktualisieren")],
            services:[group("TCP-Ports",30,"Programm")],
            news:[group("SRF News",90,"Meldung")]
        };
        lists.news[0].entries.forEach(e=>{ e.link="https://www.srf.ch/news/example"; delete e.detail; });
        lists.services[0].entries.forEach((e,i)=>e.detail=String(i+8000));
        data.config.start="today";
        data.config.slots.today=["agenda","services","news"];
        data.config.slots.dev[0]="codex";
        data.data.agenda={title:"Kalender & Aufgaben",rows:[["Termine · 30 Tage","3"],["Offene Aufgaben","4"],["Mail ungelesen","346"]]};
        data.data.news={title:"SRF News"};
        data.data.codex={title:"Codex",rows:[["Aktiv in 15 Min.","2"]]};
        data.data.services={title:"Dienste",rows:[["TCP-Ports","30"]]};
        for(const [key,groups] of Object.entries(lists)) {
            data.data[key].lists=groups.map(g=>({...g,entries:g.entries.slice(0,2)}));
        }
        await page.route("**/lists/*",route=>route.fulfill({json:lists[route.request().url().split("/").pop()]}));
        await page.route("**/article/v1/9",route=>route.fulfill({json:["Erster Absatz","Zweiter Absatz"]}));
        await page.reload();
        await page.waitForSelector(".miniEntry");
        assert.equal(await page.locator(".miniEntry").count(),6);
        for(const [width,height] of [[1024,768],[768,1024],[768,928],[1024,672]]) {
            await page.setViewportSize({width,height});
            const dimensions=await page.locator(".card").first().evaluate(b=>[b.clientHeight,b.scrollHeight]);
            assert.ok(dimensions[1]<=dimensions[0]+1,JSON.stringify({width,height,dimensions}));
        }
        await page.tap(".c0 .listOpen");
        await page.waitForSelector("#listBody .listRow");
        assert.equal(await page.locator("#listBody .listRow").count(),353);
        await page.clock.fastForward(31000);
        await page.waitForSelector("body.today",{state:"attached"});
        delete data.data.agenda.lists;
        await page.clock.fastForward(11000);
        await page.waitForSelector("#story",{state:"hidden"});
        assert.equal(await page.locator("#listBody .listRow").count(),0);
        await page.tap(".c1 .listOpen");
        await page.waitForSelector("#listBody .entryDetail");
        assert.equal(await page.locator("#listBody .entryDetail").last().textContent(),"8029");
        await page.tap("#close");
        await page.tap(".c2 .listOpen");
        await page.waitForSelector("#listBody button");
        assert.equal(await page.locator("#listBody button").count(),90);
        await page.locator("#listBody button").nth(9).tap();
        await page.waitForSelector(".article p");
        assert.equal(await page.locator(".articleTitle").textContent(),"Meldung 10");
        await page.tap("#back");
        await page.waitForSelector("#listBody button");
        await page.tap("#close");
        await page.tap("#v-dev");
        assert.equal(await page.locator(".c0 .topic").count(),2);
        await page.tap(".c0 .listOpen");
        await page.waitForSelector("#listBody .listRow");
        assert.equal(await page.locator("#listBody .listRow").count(),10);
        await page.tap("#close");
        const containers = Array.from({length:16},(_,i)=>({
            name:i===3?"worker-"+"x".repeat(90):"homepad-service-worker-"+i,
            cpu:"153.42%",memory:"381.3MiB",limit:"7.748GiB",memoryPercent:"4.81%"
        }));
        data.data.docker = {title:"Docker",rows:[["Container aktiv","16"]],containers};
        data.config.slots.mac[3] = "docker";
        data.config.start = "mac";
        await page.reload();
        await page.waitForSelector(".dockerOpen");
        for (const [width,height] of [[1024,672],[768,1024],[1024,768]]) {
            await page.setViewportSize({width,height});
            assert.equal(await page.locator(".card .containers tr").count(),4);
            assert.ok(await page.locator(".dockerOpen").evaluate(b=>b.parentNode.scrollHeight<=b.parentNode.clientHeight+1));
            await page.tap(".dockerOpen");
            assert.equal(await page.locator("#dockerList tr").count(),17);
            assert.deepEqual(await page.locator("#dockerList tr").nth(4).locator("td").allTextContents(),
                [containers[3].name,"153.42%","381.3MiB","7.748GiB","4.81%"]);
            assert.ok(await page.locator("#dockerList").evaluate(el=>el.scrollHeight>el.clientHeight && el.scrollWidth<=el.clientWidth));
            await page.tap("#dockerClose");
        }
        await page.tap(".dockerOpen");
        containers[0].cpu = "2.30%";
        await page.clock.fastForward(31000);
        await page.waitForSelector('#dockerList td:text("2.30%")');
        assert.ok(await page.locator("body.mac").count());
        data.data.docker = {title:"Docker",note:"Am Mac unter Zugriffe aktivieren."};
        await page.clock.fastForward(11000);
        await page.waitForSelector("#dockerDetails",{state:"hidden"});
        assert.equal(await page.locator(".containers").count(),0);
        data.config.start = "frame";
        data.config.rotate = 0;
        await page.reload();
        await page.waitForSelector("#photo:visible");
        await checkPhoto(page,true,false);
        await page.tap("#frame");
        await page.clock.fastForward(16000);
        await page.waitForFunction(()=>document.querySelector("#photo").naturalHeight===900);
        await checkPhoto(page,false,false);
        for (const gesture of [[-24,0],[120,5],[-90,190],[-150,0,"cancel"],[-150,0,"multi"]]) {
            assert.equal(await swipePhoto(page,...gesture),false);
            assert.equal(await page.getAttribute("#photo","src"),"/picture/1");
        }
        await page.clock.fastForward(10000);
        assert.equal(await swipePhoto(page,-170,15),true);
        await page.waitForFunction(()=>document.querySelector("#photo").naturalWidth===1440);
        await checkPhoto(page,false,false);
        await page.clock.fastForward(7000);
        assert.equal(await page.getAttribute("#photo","src"),"/picture/2");
        await page.tap("#frame");
        assert.equal(await swipePhoto(page,-135,-20),true);
        assert.equal(await page.getAttribute("#photo","src"),"/picture/3");
        await checkPhoto(page,true,false);
        await page.clock.fastForward(16000);
        assert.equal(await page.getAttribute("#photo","src"),"/picture/4");
        await page.tap("#frame");
        await page.tap("#v-today");
        await page.waitForSelector("body.today",{state:"attached"});
        const admin = await browser.newPage();
        admin.on("pageerror", e => errors.push(String(e)));
        let saved;
        await admin.route("**/settings",route=>{
            saved=route.request().postDataJSON();
            return route.fulfill({json:{saved:true}});
        });
        await admin.goto("http://127.0.0.1:8788/");
        await admin.fill('input[placeholder="e.g. Zofingen"]',"Zofingen");
        await admin.getByText("Search",{exact:true}).click();
        await admin.getByText("Location found. Save to apply.",{exact:true}).waitFor({timeout:12000});
        await admin.click("footer button");
        await admin.waitForSelector('output:text("Saved")');
        assert.equal(saved.location.country,"Switzerland");
        assert.equal(saved.place,"Zofingen");
        assert.equal(saved.slots.dev.length,6);
        assert.deepEqual(errors,[]);
        console.log(engine.name(), "OK:", saved.location.name, saved.location.admin1);
    } finally { await browser.close(); }
}
(async()=>{for(const engine of [webkit,chromium]) await exercise(engine);})().catch(error=>{console.error(error);process.exitCode=1;});
