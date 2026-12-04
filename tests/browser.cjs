const { chromium } = require('/Users/lotte/.hermes/cache/scratch/bell-browser/node_modules/playwright-core');
(async () => {
 const browser = await chromium.launch({executablePath:'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', headless:true, args:['--enable-unsafe-swiftshader','--no-sandbox']});
 const page = await browser.newPage({viewport:{width:960,height:1000}, deviceScaleFactor:1});
 const errors=[]; page.on('console', m=>{if(m.type()==='error') errors.push(m.text())}); page.on('pageerror',e=>errors.push(String(e)));
 await page.goto('http://127.0.0.1:8176/',{waitUntil:'load'});
 await page.waitForTimeout(12000);
 console.log('desktop', await page.evaluate(()=>({canvas:[document.querySelector('canvas').width,document.querySelector('canvas').height], running:!!engine.rtenv, isolation:crossOriginIsolated})),errors);
 await page.screenshot({path:'/Users/lotte/.hermes/cache/scratch/bell-desktop.png',timeout:30000});
 await page.keyboard.press('Enter'); await page.waitForTimeout(500);
 await page.screenshot({path:'/Users/lotte/.hermes/cache/scratch/bell-tutorial.png',timeout:30000});
 await page.keyboard.press('Enter'); await page.waitForTimeout(500);
 await page.screenshot({path:'/Users/lotte/.hermes/cache/scratch/bell-play.png',timeout:30000});
 await page.setViewportSize({width:320,height:640}); await page.waitForTimeout(500);
 await page.screenshot({path:'/Users/lotte/.hermes/cache/scratch/bell-mobile.png',timeout:30000});
 console.log('mobile', await page.evaluate(()=>({canvas:document.querySelector('canvas').getBoundingClientRect().toJSON(),inner:[innerWidth,innerHeight]})), errors);
 await browser.close();
})().catch(e=>{console.error(e);process.exit(1)});
