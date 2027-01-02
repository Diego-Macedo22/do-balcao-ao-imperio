// Baixa o jogo em pedaços guardados no aparelho (web/pedacos.py) e mostra uma tela de verdade enquanto isso.
// Antes cada versão nova baixava 280 MB inteiros. Agora só vem o que mudou, comprimido; o motor (32 MB) quase nunca muda.
// Sem DecompressionStream (Safari antigo) ou sem a lista, tudo segue pelo caminho de antes: o arquivo inteiro.
(function () {
  var CASA = "dbai-pedacos", JUNTOS = 6;
  var T = {
    pt: { baixa: "Baixando o que mudou: {a} de {b} MB", tudo: "Primeira vez: baixando {a} de {b} MB. Depois fica guardado", abre: "Abrindo as portas...", rede: "A internet caiu. Tentando de novo...",
      dicas: ["Lave as mãos, afie a faca e respire: a primeira hora é sempre a pior.", "Freguês zangado sai falando mal. Freguês feliz traz a família.", "O Seu Bigode está de olho. Fique de olho nele também.", "Vassoura serve pra varrer. Dizem que serve pra mais coisas.", "No quiosque, sombra vale tanto quanto cerveja gelada."] },
    en: { baixa: "Downloading what changed: {a} of {b} MB", tudo: "First time: downloading {a} of {b} MB. It stays saved after that", abre: "Opening the doors...", rede: "Connection dropped. Trying again...",
      dicas: ["Wash your hands, sharpen the knife and breathe: the first hour is always the worst.", "An angry customer talks. A happy one brings the family.", "Mr. Bigode is watching you. Watch him back.", "A broom is for sweeping. People say it does other things too.", "At the beach kiosk, shade is worth as much as a cold drink."] },
    es: { baixa: "Descargando lo que cambió: {a} de {b} MB", tudo: "Primera vez: descargando {a} de {b} MB. Después queda guardado", abre: "Abriendo las puertas...", rede: "Se cortó internet. Probando otra vez...",
      dicas: ["Lávate las manos, afila el cuchillo y respira: la primera hora siempre es la peor.", "Un cliente enojado habla. Uno feliz trae a la familia.", "Don Bigode te vigila. Vigílalo tú también.", "La escoba sirve para barrer. Dicen que sirve para más cosas.", "En el quiosco, la sombra vale tanto como una bebida fría."] }
  };
  var L = T[(navigator.language || "pt").slice(0, 2)] || T.pt;
  var baixados = 0, aBaixar = 0, prontos = 0, total = 0, guardado = false, caiu = false;

  // --- A tela ---
  var tela, barra, texto, dica, falhou = false;
  function montar() {
    if (tela || !document.body) return;
    var e = document.createElement("style");
    e.textContent = "#dbai-carga{position:fixed;inset:0;z-index:5;background:#2a1c16 url(capa.jpg) center/cover no-repeat;font-family:system-ui,-apple-system,sans-serif;color:#fff4e0;display:flex;align-items:flex-end;transition:opacity .5s}" +
      "#dbai-carga>div{width:100%;box-sizing:border-box;padding:16px max(28px,env(safe-area-inset-right)) max(20px,env(safe-area-inset-bottom)) max(28px,env(safe-area-inset-left));background:rgba(36,23,18,.9);border-top:5px solid #ff7a3d}" +
      "#dbai-carga b{font-size:22px;display:block;margin-bottom:10px}#dbai-carga .t{height:16px;border-radius:8px;background:rgba(255,255,255,.18);overflow:hidden}" +
      "#dbai-carga .t i{display:block;height:100%;width:0;border-radius:8px;background:#ff9a5c;transition:width .25s linear}#dbai-carga p{margin:9px 0 0;font-size:15px;color:#e9cfa8}#dbai-carga p.d{color:#fff4e0;font-size:16px;min-height:2.6em;max-width:calc(50% - 90px)}" +
      "#dbai-carga .t.abre i{width:100%!important;background:linear-gradient(90deg,#ff9a5c 25%,#ffd2ad 50%,#ff9a5c 75%);background-size:200% 100%;animation:dbai 1.2s linear infinite}@keyframes dbai{to{background-position:-200% 0}}" +
      "@media (prefers-reduced-motion:reduce){#dbai-carga .t.abre i{animation:none}}#status{background:none!important}#status-splash,#status-progress{visibility:hidden!important}";
    document.head.appendChild(e);
    tela = document.createElement("div");
    tela.id = "dbai-carga";
    tela.innerHTML = '<div><b>Do Balcão ao Império</b><div class="t"><i></i></div><p role="status"></p><p class="d"></p></div>';
    document.body.appendChild(tela);
    barra = tela.querySelector("i"); texto = tela.querySelector("p"); dica = tela.querySelector(".d");
    var k = Math.floor(Math.random() * L.dicas.length);
    var troca = function () { dica.textContent = L.dicas[k++ % L.dicas.length]; };
    troca();
    var r = setInterval(troca, 6000);
    var some = new MutationObserver(function () {
      if (document.getElementById("status")) return;
      some.disconnect(); erros.disconnect(); clearInterval(r);
      tela.style.opacity = 0;
      setTimeout(function () { tela.remove(); }, 550);
    });
    some.observe(document.body, { childList: true });
    // A inicialização do motor pode terminar antes de DOMContentLoaded.
    var mensagens = L === T.en ? ["WebGL 2 unavailable. Enable hardware acceleration or try another browser.", "Could not start the game.", "Try again"] :
      L === T.es ? ["WebGL 2 no disponible. Activa la aceleración gráfica o prueba otro navegador.", "No se pudo iniciar el juego.", "Reintentar"] :
      ["WebGL 2 indisponível. Ative a aceleração gráfica ou tente outro navegador.", "Não foi possível iniciar o jogo.", "Tentar novamente"];
    var erros = new MutationObserver(conferir);
    function conferir() {
      var aviso = document.getElementById("status-notice");
      var motivo = aviso && aviso.textContent.trim();
      if (!motivo || falhou) return;
      falhou = true;
      erros.disconnect(); some.disconnect(); clearInterval(r);
      barra.parentNode.hidden = true;
      texto.setAttribute("role", "alert");
      texto.textContent = mensagens[/webgl/i.test(motivo) ? 0 : 1];
      dica.textContent = motivo;
      var botao = document.createElement("button");
      botao.textContent = mensagens[2];
      botao.style.cssText = "font:inherit;padding:12px 20px;border:0;border-radius:10px;background:#ff9a5c;color:#27170f";
      botao.onclick = function () { window.location.reload(); };
      dica.parentNode.appendChild(botao);
    }
    erros.observe(document.body, { childList: true, subtree: true, characterData: true });
    conferir();
    pintar();
  }
  function mb(x) { return (x / 1e6).toFixed(x < 1e7 ? 1 : 0); }
  function pintar() {
    if (!tela || falhou) return;
    var fim = total > 0 && prontos >= total;
    barra.parentNode.className = fim ? "t abre" : "t";
    barra.style.width = (total ? 100 * prontos / total : 2) + "%";
    texto.textContent = caiu ? L.rede : fim || aBaixar === 0 ? L.abre : (guardado ? L.baixa : L.tudo).replace("{a}", mb(baixados)).replace("{b}", mb(aBaixar));
  }
  if (document.body) montar(); else document.addEventListener("DOMContentLoaded", montar);

  // --- Os pedaços ---
  if (!window.DecompressionStream || !window.ReadableStream || !window.Response) return;
  var rede = window.fetch.bind(window);
  var usados = {};
  var casa = window.caches ? caches.open(CASA).catch(function () { return null; }) : Promise.resolve(null);
  if (navigator.storage && navigator.storage.persist) navigator.storage.persist().catch(function () {});

  function abrir(resposta) { return new Response(resposta.body.pipeThrough(new DecompressionStream("gzip"))).arrayBuffer(); }
  function espera(ms) { return new Promise(function (r) { setTimeout(r, ms); }); }

  function pegar(p, vez) {
    var url = "p/" + p[0] + ".gz";
    return casa.then(function (c) {
      return (c ? c.match(url) : Promise.resolve(null)).then(function (g) {
        if (g) return abrir(g).then(function (b) { if (b.byteLength !== p[1]) throw 0; return b; }).catch(function () { return c.delete(url).then(function () { return pegar(p, vez); }); });
        return rede(url).then(function (r) {
          if (!r.ok) throw new Error(url);
          return r.arrayBuffer();
        }).then(function (z) {
          return abrir(new Response(z)).then(function (b) {
            if (b.byteLength !== p[1]) throw new Error(url);
            caiu = false; baixados += p[2];
            if (c) c.put(url, new Response(z, { headers: { "Content-Type": "application/gzip" } })).catch(function () {});
            return b;
          });
        }).catch(function (e) {
          if (vez >= 8) throw e;
          caiu = true; pintar();
          return espera(600 * vez).then(function () { return pegar(p, vez + 1); });
        });
      });
    }).then(function (b) { return b; });
  }

  function juntar(url) {
    return rede(url + ".json").then(function (r) { if (!r.ok) throw 0; return r.json(); }).then(function (lista) {
      return casa.then(function (c) { return c ? c.keys() : []; }).then(function (tem) {
        var ha = {};
        tem.forEach(function (q) { ha[q.url.split("/").pop()] = 1; });
        lista.partes.forEach(function (p) {
          usados[p[0] + ".gz"] = 1;
          if (ha[p[0] + ".gz"]) guardado = true; else aBaixar += p[2];
        });
        total += lista.total;
        pintar();
        var i = 0, fila = [];
        var mais = function () {
          while (fila.length < JUNTOS && i < lista.partes.length) {
            var q = pegar(lista.partes[i++], 1);
            q.catch(function () {});
            fila.push(q);
          }
        };
        mais();
        var corpo = new ReadableStream({
          pull: function (ctl) {
            if (!fila.length) { ctl.close(); if (/\.pck$/.test(url)) setTimeout(limpar, 20000); return; }
            return fila.shift().then(function (b) { mais(); prontos += b.byteLength; pintar(); ctl.enqueue(new Uint8Array(b)); });
          }
        });
        return new Response(corpo, { headers: { "Content-Type": /\.wasm$/.test(url) ? "application/wasm" : "application/octet-stream", "Content-Length": String(lista.total) } });
      });
    });
  }

  // o que nenhuma parte desta versão usa sai do aparelho
  function limpar() {
    casa.then(function (c) {
      if (c) c.keys().then(function (tem) { tem.forEach(function (q) { if (!usados[q.url.split("/").pop()]) c.delete(q); }); });
    });
  }

  window.fetch = function (u, o) {
    if (typeof u === "string" && /\.(pck|wasm)$/.test(u)) return juntar(u).catch(function () { return rede(u, o); });
    return rede(u, o);
  };
})();
