// Mount the server-rendered discussion inside the Arena's existing React shell.
// No iframe, second header, separate account, or full-page navigation.
window.ArenaCommunityView = function ArenaCommunityView({path, compact, identity, login}) {
  const host = React.useRef(null);
  const [retry, setRetry] = React.useState(0);
  const [active, setActive] = React.useState(() => matchMedia("(max-width: 767px)").matches === compact);
  React.useEffect(() => {
    const media = matchMedia("(max-width: 767px)");
    const change = () => setActive(media.matches === compact);
    media.addEventListener("change", change);
    return () => media.removeEventListener("change", change);
  }, [compact]);
  React.useEffect(() => {
    if (!active) return;
    const controller = new AbortController();
    let discussion;
    const target = host.current;
    target.textContent = document.documentElement.lang === "en" ? "Loading discussions…" : "Загружаем обсуждения…";
    (async () => {
      const response = await fetch(path, {signal:controller.signal, credentials:"same-origin"});
      if (!response.ok) throw new Error("Discussion unavailable");
      const doc = new DOMParser().parseFromString(await response.text(), "text/html");
      discussion = doc.querySelector("[data-community]");
      if (!discussion) throw new Error("Discussion unavailable");
      discussion.dataset.embedded = "1";
      discussion.communityLogin = login;
      // Load only the discussion's styles and its compiled first-party module.
      for (const style of doc.querySelectorAll("style")) {
        if (!style.textContent.includes(".community") || document.querySelector("[data-arena-discussion-style]")) continue;
        const copy = document.createElement("style"); copy.dataset.arenaDiscussionStyle = "1"; copy.textContent = style.textContent; document.head.append(copy);
      }
      for (const link of doc.querySelectorAll('link[rel="stylesheet"]')) {
        const url = new URL(link.getAttribute("href"), location.origin);
        if (url.origin !== location.origin || !url.pathname.startsWith("/_astro/")) continue;
        if (!document.querySelector(`link[href="${url.pathname}"]`)) { const copy = document.createElement("link"); copy.rel = "stylesheet"; copy.href = url.pathname; document.head.append(copy); }
      }
      if (controller.signal.aborted) return;
      target.replaceChildren(discussion);
      target.onclick = event => {
        const anchor = event.target.closest("a");
        if (!anchor || event.button || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
        const url = new URL(anchor.href);
        if (url.origin !== location.origin) return;
        const topic = url.pathname.match(/^\/(?:en\/)?community(?:\/([^/]+))?$/);
        const news = url.pathname.match(/^\/(?:en\/)?blog(?:\/([^/]+))?$/);
        if (!topic && !news) return;
        event.preventDefault();
        location.hash = topic ? "forum" + (topic[1] ? "/" + topic[1] : "") : "blog" + (news[1] ? "/" + news[1] : "");
      };
      for (const script of doc.querySelectorAll('script[type="module"][src]')) {
        const url = new URL(script.getAttribute("src"), location.origin);
        if (url.origin === location.origin && url.pathname.startsWith("/_astro/")) await import(url.href);
      }
      if (!controller.signal.aborted) window.arenaMountCommunity(discussion);
    })().catch(error => {
      if (error.name !== "AbortError" && !controller.signal.aborted) {
        target.textContent = document.documentElement.lang === "en" ? "Could not load discussions. Please reopen Forum." : "Не удалось загрузить обсуждения. Откройте форум ещё раз.";
        const button = document.createElement("button");
        button.textContent = document.documentElement.lang === "en" ? "Retry" : "Повторить";
        button.onclick = () => setRetry(value => value + 1);
        target.append(document.createElement("br"), button);
      }
    });
    return () => { controller.abort(); discussion?.communityCleanup?.(); target.onclick = null; target.replaceChildren(); };
  }, [path, active, retry]);
  React.useEffect(() => { window.dispatchEvent(new Event("arena:identity")); }, [identity]);
  return React.createElement("div", {ref:host, className:"arena-community-view", style:{maxWidth:"1040px", margin:"0 auto", padding:compact ? "20px 16px 40px" : "28px 64px 52px"}});
};
