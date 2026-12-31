// O motor (emscripten) pergunta à placa, a cada quadro, qual framebuffer está ligado e se o recorte está aceso. No Safari cada
// pergunta dessas é uma espera: o jogo para até a placa de vídeo pôr em dia tudo o que já foi pedido. A resposta é sempre o que
// o próprio jogo mandou por último, então ela sai daqui, sem incomodar ninguém.
(function () {
  var P = window.WebGL2RenderingContext && WebGL2RenderingContext.prototype;
  if (!P || P.dbaiLeve) return;
  P.dbaiLeve = true;
  var RECORTE = 0x0C11, FB = 0x8D40, FB_DESENHO = 0x8CA9, FB_LEITURA = 0x8CA8, Q_DESENHO = 0x8CA6, Q_LEITURA = 0x8CAA;
  var bind = P.bindFramebuffer, liga = P.enable, desliga = P.disable, pega = P.getParameter, apaga = P.deleteFramebuffer;
  P.bindFramebuffer = function (alvo, fb) {
    if (alvo === FB || alvo === FB_DESENHO) this._fbD = fb || null;
    if (alvo === FB || alvo === FB_LEITURA) this._fbL = fb || null;
    bind.call(this, alvo, fb);
  };
  P.deleteFramebuffer = function (fb) {
    if (fb && this._fbD === fb) this._fbD = null;
    if (fb && this._fbL === fb) this._fbL = null;
    apaga.call(this, fb);
  };
  P.enable = function (q) { if (q === RECORTE) this._rec = true; liga.call(this, q); };
  P.disable = function (q) { if (q === RECORTE) this._rec = false; desliga.call(this, q); };
  P.getParameter = function (q) {
    if (q === RECORTE) return this._rec === true;
    if (q === Q_DESENHO) return this._fbD || null;
    if (q === Q_LEITURA) return this._fbL || null;
    return pega.call(this, q);
  };
  // Cada programa da placa era compilado um por um, com o jogo parado perguntando "compilou?" depois de cada metade. Sem a
  // pergunta, as duas metades e a ligação seguem juntas; se alguma falhar, a ligação (essa sim conferida) acusa.
  var COMPILOU = 0x8B81, ps = P.getShaderParameter;
  P.getShaderParameter = function (sh, q) { return q === COMPILOU ? true : ps.call(this, sh, q); };
})();
