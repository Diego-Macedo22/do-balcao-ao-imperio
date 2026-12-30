(function () {
  var FOLGA = 14;
  var lista = [];
  var avisar = function () {};
  var atual = null;
  var esperando = null;
  var fim = 0;
  var dedos = {};
  var barra, campo, ok;

  var focar = HTMLElement.prototype.focus;
  HTMLElement.prototype.focus = function (o) {
    if (atual && this !== campo) return;
    focar.call(this, o);
  };

  var montar = function () {
    if (barra) return;
    var estilo = document.createElement("style");
    estilo.textContent =
      "#tj-barra{position:fixed;left:0;right:0;top:0;z-index:20;display:none;gap:8px;align-items:center;box-sizing:border-box;" +
      "padding:8px calc(env(safe-area-inset-right) + 12px) 8px calc(env(safe-area-inset-left) + 12px);background:rgba(30,22,18,.94)}" +
      "#tj-campo{flex:1;min-width:0;height:44px;box-sizing:border-box;padding:0 12px;border:2px solid #2BA6A0;border-radius:12px;background:#fff;color:#222;" +
      "font:18px system-ui,-apple-system,sans-serif;-webkit-user-select:text;user-select:text;outline:none}" +
      "#tj-ok{height:44px;min-width:64px;border:0;border-radius:12px;background:#2BA6A0;color:#fff;font:600 17px system-ui,-apple-system,sans-serif;touch-action:manipulation}";
    document.head.appendChild(estilo);
    barra = document.createElement("div");
    barra.id = "tj-barra";
    campo = document.createElement("input");
    campo.id = "tj-campo";
    campo.type = "text";
    campo.setAttribute("autocomplete", "off");
    campo.setAttribute("autocorrect", "off");
    campo.setAttribute("spellcheck", "false");
    campo.setAttribute("enterkeyhint", "done");
    ok = document.createElement("button");
    ok.id = "tj-ok";
    ok.type = "button";
    ok.textContent = "OK";
    barra.appendChild(campo);
    barra.appendChild(ok);
    document.body.appendChild(barra);
    campo.addEventListener("input", function () {
      if (atual) avisar("texto", atual.id, campo.value);
    });
    campo.addEventListener("keydown", function (e) {
      e.stopPropagation();
      if (e.key === "Enter" && !e.isComposing) {
        e.preventDefault();
        fechar("enviar");
      }
    });
    campo.addEventListener("keyup", function (e) { e.stopPropagation(); });
    campo.addEventListener("blur", function () {
      var era = atual;
      setTimeout(function () {
        if (era && atual === era && document.activeElement !== campo) fechar("fim");
      }, 250);
    });
    ok.addEventListener("click", function () { fechar("enviar"); });
    if (window.visualViewport) {
      window.visualViewport.addEventListener("resize", posicionar);
      window.visualViewport.addEventListener("scroll", posicionar);
    }
  };

  var posicionar = function () {
    if (atual && window.visualViewport) barra.style.top = Math.max(0, window.visualViewport.offsetTop) + "px";
  };

  var abrir = function (c, comTeclado) {
    montar();
    esperando = null;
    atual = c;
    if (c.max > 0) campo.maxLength = c.max;
    else campo.removeAttribute("maxlength");
    campo.placeholder = c.dica || "";
    campo.value = c.texto || "";
    barra.style.display = "flex";
    posicionar();
    if (comTeclado) {
      focar.call(campo, { preventScroll: true });
      campo.setSelectionRange(c.tudo ? 0 : campo.value.length, campo.value.length);
    }
    avisar("abriu", c.id, campo.value);
  };

  var fechar = function (como) {
    if (!atual) return;
    var c = atual;
    atual = null;
    fim = Date.now();
    campo.blur();
    barra.style.display = "none";
    window.scrollTo(0, 0);
    var tela = document.getElementById("canvas");
    if (tela) tela.focus();
    if (como) avisar(como, c.id, campo.value);
  };

  var achar = function (id) {
    for (var i = 0; i < lista.length; i++) if (lista[i].id === id) return lista[i];
    return null;
  };

  var embaixo = function (x, y) {
    var tela = document.getElementById("canvas");
    if (!tela) return null;
    var r = tela.getBoundingClientRect();
    var px = (x - r.left) / r.width;
    var py = (y - r.top) / r.height;
    for (var i = lista.length - 1; i >= 0; i--) {
      var c = lista[i];
      if (px >= c.x && px <= c.x + c.l && py >= c.y && py <= c.y + c.a) return c;
    }
    return null;
  };

  var ultimo = 0;
  var naBarra = function (e) { return !!(barra && e.target && barra.contains(e.target)); };

  window.addEventListener("touchstart", function (e) {
    if (naBarra(e)) return;
    for (var i = 0; i < e.changedTouches.length; i++) {
      var t = e.changedTouches[i];
      dedos[t.identifier] = { x: t.clientX, y: t.clientY, andou: false };
    }
  }, { capture: true, passive: true });

  window.addEventListener("touchmove", function (e) {
    for (var i = 0; i < e.changedTouches.length; i++) {
      var t = e.changedTouches[i];
      var d = dedos[t.identifier];
      if (d && Math.abs(t.clientX - d.x) + Math.abs(t.clientY - d.y) > FOLGA) d.andou = true;
    }
  }, { capture: true, passive: true });

  window.addEventListener("touchend", function (e) {
    for (var i = 0; i < e.changedTouches.length; i++) {
      var t = e.changedTouches[i];
      var d = dedos[t.identifier];
      delete dedos[t.identifier];
      if (!d) continue;
      if (d.andou) {
        esperando = null;
        continue;
      }
      ultimo = Date.now();
      var c = embaixo(d.x, d.y) || (esperando !== null ? achar(esperando) : null);
      if (c && !(atual && atual.id === c.id)) {
        fechar("fim");
        abrir(c, true);
      } else if (c) {
        focar.call(campo, { preventScroll: true });
      } else {
        fechar("fim");
      }
    }
  }, { capture: true, passive: true });

  window.addEventListener("touchcancel", function (e) {
    for (var i = 0; i < e.changedTouches.length; i++) delete dedos[e.changedTouches[i].identifier];
    esperando = null;
  }, { capture: true, passive: true });

  window.TecladoJogo = {
    ligar: function (f) { avisar = f; },
    campos: function (texto) { lista = JSON.parse(texto); },
    foco: function (id) {
      if (atual && atual.id === id) return;
      if (Object.keys(dedos).length) {
        esperando = id;
      } else if (Date.now() - ultimo < 1000 && Date.now() - fim > 1000) {
        var c = achar(id);
        if (c) abrir(c, false);
      }
    },
    trocar: function (id, texto) {
      if (atual && atual.id === id && campo.value !== texto) campo.value = texto;
    },
    fechar: function (id) {
      if (atual && atual.id === id) fechar("");
    }
  };
})();
