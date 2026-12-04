const {chromium}=require('/Users/lotte/.hermes/cache/scratch/bell-browser/node_modules/playwright-core');
const path='/Users/lotte/.hermes/cache/scratch/';
(async()=>{
 const browser=await chromium.launch({executablePath:'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',headless:true,args:['--enable-unsafe-swiftshader','--disable-dev-shm-usage']});
 const errors=[];
 const page=await browser.newPage({viewport:{width:480,height:800}});
 page.on('console',m=>{if(m.type()==='error') errors.push(m.text())});page.on('pageerror',e=>errors.push(e.message));
 await page.goto('http://127.0.0.1:8176/');await page.waitForTimeout(5500);
 async function shot(name){await page.screenshot({path:path+'bell-'+name+'.png'});console.log('SHOT',name)}
 await shot('title-final'); await page.mouse.click(240,530);await page.waitForTimeout(250);await shot('tutorial-final');
 await page.mouse.click(240,685);await page.waitForTimeout(250);await shot('start-final');
 const xs=[170,245,320],ys=[320,405,490];
 for(let i=0;i<3;i++){
  await page.mouse.click(xs[i],ys[i]+27);await page.waitForTimeout(i===0?1300:750);await page.keyboard.press('Space');await page.waitForTimeout(1700);await shot('bell'+i);
 }
 await page.waitForTimeout(500);await shot('interlude-final');
 for(let a=1;a<3;a++){
  await page.mouse.click(240,660);await page.waitForTimeout(400);await shot('arena'+(a+1)+'-start');
  const xx=a===1?[215,310,175]:[310,175,260], yy=a===1?[300,390,480]:[340,420,500];
  for(let b=0;b<3;b++){
   await page.mouse.click(xx[b],yy[b]+27);await page.waitForTimeout(b===0?1450:1050);await page.keyboard.press('Space');await page.waitForTimeout(2100);await shot('arena'+(a+1)+'-bell'+b);
  }
  await shot(a===1?'interlude2':'win-final');
 }
 await page.reload();await page.waitForTimeout(5500);await shot('saved-final');
 await page.mouse.click(240,530);await page.waitForTimeout(200);await page.mouse.click(240,685);await page.waitForTimeout(350);await shot('restart-final');
 console.log('errors',JSON.stringify(errors));
 const mobile=await browser.newPage({viewport:{width:320,height:640},isMobile:true,hasTouch:true,deviceScaleFactor:1});const me=[];
 mobile.on('console',m=>{if(m.type()==='error') me.push(m.text())});
 await mobile.goto('http://127.0.0.1:8176/');await mobile.waitForTimeout(5500);await mobile.screenshot({path:path+'bell-mobile-final.png'});
 const box=await mobile.locator('canvas').boundingBox();console.log('mobile canvas',box);
 // Godot's aspect-keep content is centered vertically inside the canvas.
 const gx=x=>box.x+x*box.width/480, gy=y=>box.y+(box.height-box.width*800/480)/2+y*box.width/480;
 await mobile.touchscreen.tap(gx(240),gy(530));await mobile.waitForTimeout(250);await mobile.touchscreen.tap(gx(240),gy(690));await mobile.waitForTimeout(300);
 await mobile.touchscreen.tap(gx(170),gy(347));await mobile.waitForTimeout(1200);await mobile.touchscreen.tap(gx(380),gy(700));await mobile.waitForTimeout(1600);await mobile.screenshot({path:path+'bell-mobile-play-final.png'});console.log('mobile errors',JSON.stringify(me));
 await browser.close();if(errors.length||me.length)process.exitCode=1;
})().catch(e=>{console.error(e);process.exitCode=1});
