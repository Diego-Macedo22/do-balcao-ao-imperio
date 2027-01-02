const vm = require("node:vm");
const fs = require("node:fs");
const assert = require("node:assert/strict");
const codigo = fs.readFileSync("web/carga.js", "utf8");
for (const [language, retry] of [["pt", "Tentar novamente"], ["es", "Reintentar"], ["en", "Try again"]]) {
  for (const imediato of [true, false]) {
    const aviso = { textContent: imediato ? "WebGL2 unavailable" : "" };
    const observadores = [];
    let recargas = 0, botao;
    const texto = {setAttribute() {}};
    const dica = {parentNode:{appendChild(b) { botao = b; }}};
    const tela = {querySelector(s) {return s === "i" ? {parentNode:{}, style:{}} : s === "p" ? texto : dica;}};
    const pai = {appendChild() {}};
    vm.runInNewContext(codigo, {
      navigator:{language}, window:{location:{reload(){recargas++;}}},
      document:{head:pai, body:pai, createElement(t){return t === "div" ? tela : {style:{}};},
        getElementById(id){return id === "status-notice" ? aviso : {};}},
      MutationObserver:class {constructor(f){observadores.push(f);} observe(){} disconnect(){}},
      setInterval(){}, clearInterval(){}
    });
    if (!imediato) {
      aviso.textContent = "WebGL2 unavailable";
      observadores.forEach(f => f());
    }
    assert.equal(dica.textContent, aviso.textContent);
    assert.match(texto.textContent, /WebGL 2/);
    assert.equal(botao.textContent, retry);
    assert.equal(recargas, 0);
    botao.onclick();
    assert.equal(recargas, 1);
  }
}
console.log("6/6");
