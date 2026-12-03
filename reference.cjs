const {chromium}=require('playwright-core');
(async()=>{const browser=await chromium.launch({executablePath:process.env.CHROME,headless:true,args:['--no-sandbox','--enable-unsafe-swiftshader','--use-gl=angle','--use-angle=swiftshader']});
const page=await browser.newPage({viewport:{width:2600,height:3200}});
await page.goto('https://www.figma.com/design/p3AUPQUi9cNf88TDd5QH63?node-id=1-1508',{waitUntil:'domcontentloaded',timeout:85000});await page.waitForTimeout(14000);
const fs=require('fs');fs.mkdirSync('capture',{recursive:true});fs.writeFileSync('capture/title.txt',(await page.title())+'\n'+(await page.locator('body').innerText()).slice(0,12000));
await page.keyboard.press('Escape');await page.keyboard.press('Shift+1');await page.waitForTimeout(2500);await page.screenshot({path:'capture/overview.jpg',quality:92});await browser.close()})().catch(e=>{console.error(e);process.exit(1)});