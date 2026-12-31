// The engine ships gzipped as engine.bin; unpack it when Godot asks for index.wasm.
{
  const real = window.fetch.bind(window);
  window.fetch = async (what, opts) => {
    const url = typeof what === 'string' ? what : what.url;
    if (!/index\.wasm$/.test(url)) return real(what, opts);
    const r = await real(url.replace(/index\.wasm$/, 'engine.bin'), opts);
    if (!r.ok) return r;
    return new Response(r.body.pipeThrough(new DecompressionStream('gzip')), { headers: { 'Content-Type': 'application/wasm' } });
  };
}
