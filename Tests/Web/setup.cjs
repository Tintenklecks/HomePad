// Exercises the real read-only panel endpoint without writing Mac settings.
const assert = require("node:assert/strict");
const {webkit,chromium} = require(process.env.PLAYWRIGHT_MODULE || "playwright");
const base = "http://127.0.0.1:8787/";

async function test(engine, blockStorage) {
    const browser = await engine.launch();
    try {
        const page = await browser.newPage({hasTouch:true,viewport:{width:1024,height:672}});
        page.setDefaultTimeout(9000);
        const errors = [];
        page.on("pageerror",e=>errors.push(String(e)));
        if (blockStorage) await page.addInitScript(()=>{
            Object.defineProperty(window,"localStorage",{get(){throw Error("Storage disabled");}});
        });
        const defaults = (await (await page.request.get(base+"data")).json()).config;
        const widget = defaults.slots.today[0]==="network"?"system":"network";
        await page.route("**/picture/*",r=>r.fulfill({path:"Sources/HomePad/Web/static/day.jpg",contentType:"image/jpeg"}));
        await page.goto(base);
        await page.waitForSelector("#customize:enabled",{state:"attached"});
        if (await page.isVisible("#frame")) await page.tap("#frame");
        await page.tap("#customize");
        assert.equal(await page.locator("#setupSlots select").count(),17);
        assert.equal(await page.isChecked("#restoreFrame"),true);
        await page.selectOption("#startView","today");
        await page.selectOption("#autoView","0");
        await page.uncheck("#restoreFrame");
        await page.tap("#page-0");
        await page.selectOption('[name="today.0"]', widget);
        await page.tap("#page-1");
        await page.selectOption('[name="dev.2"]',"docker");
        for(const [width,height] of [[1024,672],[768,1024],[1024,768]]) {
            await page.setViewportSize({width,height});
            assert.equal(await page.locator("#setupSlots select:visible").count(),6);
            assert.ok(await page.locator("#setupBody").evaluate(b=>b.scrollWidth<=b.clientWidth+1));
        }
        const updated = page.waitForResponse(r=>r.url().includes("/data?") && r.request().headers()["x-homepad-layout"]);
        await page.tap("#saveSetup");
        const reply = await (await updated).json();
        assert.equal(reply.config.slots.today[0],widget);
        assert.equal(reply.config.slots.dev[2],"docker");
        assert.deepEqual(reply.defaultSlots,defaults.slots);
        assert.ok(reply.data[widget]);
        assert.deepEqual((await (await page.request.get(base+"data")).json()).config,defaults);
        if (blockStorage) assert.ok((await page.context().cookies()).some(c=>c.name==="homepad.layout"));
        else assert.equal((await page.context().cookies()).some(c=>c.name==="homepad.layout"),false);
        await page.tap("#v-frame");
        await page.waitForSelector("#photo:visible");
        await page.reload();
        await page.waitForSelector("body.today",{state:"attached"});
        assert.equal(await page.locator(".c0 h2").textContent(),widget==="network"?"Network":"Mac");
        await page.tap("#customize");
        assert.equal(await page.inputValue("#autoView"),"0");
        assert.equal(await page.isChecked("#restoreFrame"),false);
        await page.tap("#resetSetup");
        await page.tap("#cancelSetup");
        await page.tap("#customize");
        assert.equal(await page.inputValue('[name="today.0"]'),widget);
        await page.tap("#resetSetup");
        const reset = page.waitForResponse(r=>r.url().includes("/data?") && !r.request().headers()["x-homepad-layout"]);
        await page.tap("#saveSetup");
        assert.deepEqual((await (await reset).json()).config,defaults);
        await page.reload();
        await page.waitForSelector("body."+defaults.start,{state:"attached"});
        assert.deepEqual(errors,[]);
        console.log(engine.name(),blockStorage?"cookie":"localStorage","OK");
    } finally { await browser.close(); }
}
(async()=>{for(const engine of [webkit,chromium]) for(const blocked of [false,true]) await test(engine,blocked);})()
    .catch(e=>{console.error(e);process.exitCode=1;});
