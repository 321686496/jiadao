import { chromium } from 'playwright-core';

const spoof = () => {
  for (const C of [window.WebGLRenderingContext, window.WebGL2RenderingContext]) {
    if (!C) continue;
    const orig = C.prototype.getParameter;
    C.prototype.getParameter = function (p) {
      if (p === 37445) return 'NVIDIA Corporation';
      if (p === 37446) return 'NVIDIA GeForce RTX 4090/PCIe/SSE2';
      return orig.call(this, p);
    };
  }
};

const ctx = await chromium.launchPersistentContext('E:/Project/jiakaobaodian/.chrome-render-pw', {
  headless: false,
  executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe',
  viewport: { width: 1100, height: 1100 },
  args: ['--no-first-run','--no-default-browser-check','--ignore-gpu-blocklist','--enable-gpu-rasterization','--use-angle=d3d11','--force-gpu-mem-available-mb=8192','--disable-backgrounding-occluded-windows','--disable-renderer-backgrounding','--window-position=-2400,-1400','--mute-audio'],
});
await ctx.addInitScript(spoof);
const page = await ctx.newPage();
await page.goto('about:blank');
const info = await page.evaluate(() => {
  const c = document.createElement('canvas');
  const gl = c.getContext('webgl2');
  if (!gl) return { err: 'no webgl2' };
  const dbg = gl.getExtension('WEBGL_debug_renderer_info');
  return { v: gl.getParameter(dbg.UNMASKED_VENDOR_WEBGL), r: gl.getParameter(dbg.UNMASKED_RENDERER_WEBGL), maxTex: gl.getParameter(gl.MAX_TEXTURE_SIZE) };
});
console.log(JSON.stringify(info));
await ctx.close();
