// Renders many frames of one shader in a single browser session (the shader compiles once).
// usage: node runseq.js <job.json>
// job: {"shaders":"a.glsl,b.glsl","W":420,"H":420,"AA":3,"base":{uniforms},"frames":[{"out":"f.png","u":{uniforms}}]}
const { chromium } = require('playwright');
const fs = require('fs'), path = require('path');
(async () => {
  const job = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
  const common = fs.readFileSync(path.join(__dirname, 'common.glsl'), 'utf8');
  const src = job.shaders.split(',').map(f => fs.readFileSync(path.join(__dirname, f), 'utf8')).join('\n');
  const frag = '#version 300 es\nprecision highp float;\n' + common + '\n' + src;
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--disable-gpu-watchdog'] });
  const p = await b.newPage();
  p.on('console', m => console.log('page:', m.text()));
  await p.evaluate(({ frag, W, H, AA }) => {
    const c = document.createElement('canvas'); c.width = W; c.height = H; document.body.appendChild(c);
    const gl = c.getContext('webgl2', { preserveDrawingBuffer: true, premultipliedAlpha: false, alpha: true, antialias: false });
    const sh = (type, s) => { const o = gl.createShader(type); gl.shaderSource(o, s); gl.compileShader(o); if (!gl.getShaderParameter(o, gl.COMPILE_STATUS)) throw new Error(gl.getShaderInfoLog(o)); return o; };
    const pr = gl.createProgram();
    gl.attachShader(pr, sh(gl.VERTEX_SHADER, '#version 300 es\nin vec2 a;void main(){gl_Position=vec4(a,0,1);}'));
    gl.attachShader(pr, sh(gl.FRAGMENT_SHADER, frag));
    gl.linkProgram(pr); if (!gl.getProgramParameter(pr, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(pr));
    gl.useProgram(pr);
    const bf = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, bf);
    gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
    const loc = gl.getAttribLocation(pr, 'a'); gl.enableVertexAttribArray(loc); gl.vertexAttribPointer(loc, 2, gl.FLOAT, false, 0, 0);
    const set = (n, v) => { const l = gl.getUniformLocation(pr, n); if (l === null) return; if (typeof v === 'number') (Number.isInteger(v) && n.startsWith('i') ? gl.uniform1i(l, v) : gl.uniform1f(l, v)); else if (v.length === 2) gl.uniform2fv(l, v); else if (v.length === 3) gl.uniform3fv(l, v); else gl.uniform4fv(l, v); };
    window.R = async U => {
      set('uRes', [W, H]); gl.uniform1i(gl.getUniformLocation(pr, 'uAA'), AA);
      for (const k in U) set(k, U[k]);
      gl.disable(gl.SCISSOR_TEST); gl.viewport(0, 0, W, H); gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT);
      gl.enable(gl.SCISSOR_TEST);
      const T = 96;
      for (let y = 0; y < H; y += T) for (let x = 0; x < W; x += T) {
        gl.scissor(x, y, Math.min(T, W - x), Math.min(T, H - y));
        gl.drawArrays(gl.TRIANGLES, 0, 3);
        gl.finish();
        await new Promise(r => setTimeout(r, 0));
      }
      return c.toDataURL('image/png');
    };
  }, { frag, W: job.W, H: job.H, AA: job.AA });
  const T0 = Date.now();
  for (const f of job.frames) {
    const t0 = Date.now();
    const res = await p.evaluate(U => window.R(U), Object.assign({}, job.base || {}, f.u || {}));
    fs.mkdirSync(path.dirname(f.out), { recursive: true });
    fs.writeFileSync(f.out, Buffer.from(res.split(',')[1], 'base64'));
    if (job.verbose) console.log('rendered', f.out, ((Date.now() - t0) / 1000).toFixed(1) + 's');
  }
  console.log('frames', job.frames.length, 'in', ((Date.now() - T0) / 1000).toFixed(0) + 's');
  await b.close();
})().catch(e => { console.error(e.message || e); process.exit(1); });
