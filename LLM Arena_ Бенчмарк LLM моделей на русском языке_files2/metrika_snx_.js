(function (w, d) {
  "use strict";

  const COUNTER_ID = 97912612;
  const ALLOWED_GOALS = new Set([
    "arena2_battle_accepted",
    "arena2_responses_ready",
    "arena2_vote_accepted",
    "arena2_repeat_battle_accepted",
    "arena2_second_vote_accepted",
    "arena2_prompt_moderated",
  ]);

  // Keep analytics fail-open for the product: blockers or provider outages must
  // never affect an Arena request. Only fixed, reviewed event names are allowed;
  // prompts, model IDs, battle IDs and user identifiers are never transmitted.
  w.arenaMetrikaGoal = function (goal) {
    if (!ALLOWED_GOALS.has(goal) || typeof w.ym !== "function") return false;
    try {
      w.ym(COUNTER_ID, "reachGoal", goal);
      return true;
    } catch (_) {
      return false;
    }
  };

  w.ym = w.ym || function () { (w.ym.a = w.ym.a || []).push(arguments); };
  w.ym.l = Date.now();
  if (![...d.scripts].some((script) => script.src === "https://mc.yandex.ru/metrika/tag.js")) {
    const script = d.createElement("script");
    script.async = true;
    script.src = "https://mc.yandex.ru/metrika/tag.js";
    const first = d.getElementsByTagName("script")[0];
    first.parentNode.insertBefore(script, first);
  }

  // User prompts and auth data may be sensitive. Session Replay, click maps and
  // outbound-link tracking are intentionally disabled; body markup additionally
  // opts every field/form out. The product sends only the allowlisted,
  // server-confirmed funnel events above.
  w.ym(COUNTER_ID, "init", {
    accurateTrackBounce: true,
    clickmap: false,
    trackHash: false,
    trackLinks: false,
    webvisor: false,
    sendTitle: true,
  });
})(window, document);
