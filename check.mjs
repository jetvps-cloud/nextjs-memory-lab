import {chromium} from 'playwright-core'
import {pathToFileURL} from 'node:url'
import assert from 'node:assert/strict'
const browser = await chromium.launch({executablePath: process.env.CHROME || '/usr/bin/google-chrome'})
try {
  const page = await browser.newPage({javaScriptEnabled: false})
  await page.route('http://**/*', route => route.abort())
  await page.route('https://**/*', route => route.abort())
  for(const id of [1,32,64,96]){
    await page.goto(pathToFileURL('out/'+id+'.html').href)
    assert.equal(await page.locator('h1').innerText(),'Category '+id)
    assert.equal(await page.locator('li').count(),100)
  }
} finally { await browser.close() }
